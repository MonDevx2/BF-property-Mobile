import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

class _QrVersionSpec {
  final int version;
  final int size;
  final int dataCodewords;
  final int ecCodewordsPerBlock;
  final int blocks;
  final List<int> alignment;

  const _QrVersionSpec({
    required this.version,
    required this.size,
    required this.dataCodewords,
    required this.ecCodewordsPerBlock,
    required this.blocks,
    required this.alignment,
  });
}

const List<_QrVersionSpec> _qrVersionSpecs = [
  _QrVersionSpec(version: 1, size: 21, dataCodewords: 19, ecCodewordsPerBlock: 7, blocks: 1, alignment: []),
  _QrVersionSpec(version: 2, size: 25, dataCodewords: 34, ecCodewordsPerBlock: 10, blocks: 1, alignment: [6, 18]),
  _QrVersionSpec(version: 3, size: 29, dataCodewords: 55, ecCodewordsPerBlock: 15, blocks: 1, alignment: [6, 22]),
  _QrVersionSpec(version: 4, size: 33, dataCodewords: 80, ecCodewordsPerBlock: 20, blocks: 1, alignment: [6, 26]),
  _QrVersionSpec(version: 5, size: 37, dataCodewords: 108, ecCodewordsPerBlock: 26, blocks: 1, alignment: [6, 30]),
  _QrVersionSpec(version: 6, size: 41, dataCodewords: 136, ecCodewordsPerBlock: 18, blocks: 2, alignment: [6, 34]),
  _QrVersionSpec(version: 7, size: 45, dataCodewords: 156, ecCodewordsPerBlock: 20, blocks: 2, alignment: [6, 22, 38]),
  _QrVersionSpec(version: 8, size: 49, dataCodewords: 194, ecCodewordsPerBlock: 24, blocks: 2, alignment: [6, 24, 42]),
  _QrVersionSpec(version: 9, size: 53, dataCodewords: 232, ecCodewordsPerBlock: 30, blocks: 2, alignment: [6, 26, 46]),
  _QrVersionSpec(version: 10, size: 57, dataCodewords: 274, ecCodewordsPerBlock: 18, blocks: 4, alignment: [6, 28, 50]),
];

// ECC Level L (01), Mask 0 (000) BCH(15,5) ^ 0x5412
const int _formatInfoLMask0 = 0x77c4;

class _GfTables {
  static final Uint8List exp = Uint8List(512);
  static final Uint8List log = Uint8List(256);
  static bool _ready = false;

  static void ensure() {
    if (_ready) return;
    int x = 1;
    for (int i = 0; i < 255; i++) {
      exp[i] = x;
      log[x] = i;
      x <<= 1;
      if ((x & 0x100) != 0) x ^= 0x11d;
    }
    for (int i = 255; i < 512; i++) {
      exp[i] = exp[i - 255];
    }
    _ready = true;
  }

  static int mul(int a, int b) {
    if (a == 0 || b == 0) return 0;
    return exp[log[a] + log[b]];
  }
}

Uint8List _rsGeneratorPoly(int degree) {
  _GfTables.ensure();
  var poly = Uint8List.fromList([1]);
  for (int i = 0; i < degree; i++) {
    final next = Uint8List(poly.length + 1);
    final factor = _GfTables.exp[i];
    for (int j = 0; j < poly.length; j++) {
      next[j] ^= poly[j];
      next[j + 1] ^= _GfTables.mul(poly[j], factor);
    }
    poly = next;
  }
  return poly;
}

Uint8List _rsEncode(Uint8List data, int ecCount) {
  final gen = _rsGeneratorPoly(ecCount);
  final res = Uint8List(ecCount);
  for (int i = 0; i < data.length; i++) {
    final factor = data[i] ^ res[0];
    for (int k = 0; k < ecCount - 1; k++) {
      res[k] = res[k + 1];
    }
    res[ecCount - 1] = 0;
    if (factor != 0) {
      for (int j = 0; j < ecCount; j++) {
        res[j] ^= _GfTables.mul(gen[j + 1], factor);
      }
    }
  }
  return res;
}

int _encodeVersionBits(int version) {
  int v = version << 12;
  for (int i = 17; i >= 12; i--) {
    if ((v & (1 << i)) != 0) {
      v ^= 0x1f25 << (i - 12);
    }
  }
  return (version << 12) | v;
}

_QrVersionSpec _pickVersion(int byteLen) {
  for (final spec in _qrVersionSpecs) {
    final lenBits = spec.version <= 9 ? 8 : 16;
    if (4 + lenBits + byteLen * 8 <= spec.dataCodewords * 8) {
      return spec;
    }
  }
  return _qrVersionSpecs.last;
}

Uint8List _buildCodewords(List<int> bytes, _QrVersionSpec spec) {
  final lenBits = spec.version <= 9 ? 8 : 16;
  final maxBytes = (spec.dataCodewords * 8 - 4 - lenBits) ~/ 8;
  final clipped = bytes.length > maxBytes ? bytes.sublist(0, maxBytes) : bytes;

  final bits = <int>[];
  void pushBits(int val, int count) {
    for (int i = count - 1; i >= 0; i--) {
      bits.add((val >> i) & 1);
    }
  }

  pushBits(0x4, 4); // Byte mode
  pushBits(clipped.length, lenBits);
  for (final b in clipped) {
    pushBits(b, 8);
  }

  final maxBits = spec.dataCodewords * 8;
  final term = math.min(4, maxBits - bits.length);
  for (int i = 0; i < term; i++) {
    bits.add(0);
  }
  while (bits.length % 8 != 0) {
    bits.add(0);
  }

  final data = Uint8List(spec.dataCodewords);
  int idx = 0;
  for (int i = 0; i < bits.length; i += 8) {
    int val = 0;
    for (int j = 0; j < 8; j++) {
      val = (val << 1) | bits[i + j];
    }
    data[idx++] = val;
  }
  const pads = [0xec, 0x11];
  int padIdx = 0;
  while (idx < spec.dataCodewords) {
    data[idx++] = pads[padIdx++ % 2];
  }

  final blockSize = spec.dataCodewords ~/ spec.blocks;
  final dataBlocks = <Uint8List>[];
  final ecBlocks = <Uint8List>[];
  int offset = 0;
  for (int b = 0; b < spec.blocks; b++) {
    final extra = b >= spec.blocks - (spec.dataCodewords % spec.blocks) ? 1 : 0;
    final len = blockSize + extra;
    final slice = Uint8List.fromList(data.sublist(offset, offset + len));
    offset += len;
    dataBlocks.add(slice);
    ecBlocks.add(_rsEncode(slice, spec.ecCodewordsPerBlock));
  }

  final out = <int>[];
  final maxDataLen = dataBlocks.map((d) => d.length).reduce(math.max);
  for (int i = 0; i < maxDataLen; i++) {
    for (final blk in dataBlocks) {
      if (i < blk.length) out.add(blk[i]);
    }
  }
  for (int i = 0; i < spec.ecCodewordsPerBlock; i++) {
    for (final blk in ecBlocks) {
      out.add(blk[i]);
    }
  }
  return Uint8List.fromList(out);
}

/// Pure-Dart ISO/IEC 18004 QR code encoder (Byte mode, ECC L, Versions 1..10, Mask 0).
List<List<bool>> encodeQrMatrix(String text) {
  final bytes = utf8.encode(text);
  final spec = _pickVersion(bytes.length);
  final size = spec.size;
  final modules = List.generate(size, (_) => List.filled(size, false));
  final reserved = List.generate(size, (_) => List.filled(size, false));

  void setFunc(int r, int c, bool dark) {
    if (r < 0 || r >= size || c < 0 || c >= size) return;
    modules[r][c] = dark;
    reserved[r][c] = true;
  }

  void drawFinder(int top, int left) {
    for (int dy = -1; dy <= 7; dy++) {
      for (int dx = -1; dx <= 7; dx++) {
        final r = top + dy;
        final c = left + dx;
        if (r < 0 || r >= size || c < 0 || c >= size) continue;
        final isBorder = dx == -1 || dx == 7 || dy == -1 || dy == 7;
        final isDark = !isBorder &&
            (dx == 0 ||
                dx == 6 ||
                dy == 0 ||
                dy == 6 ||
                (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4));
        setFunc(r, c, isDark);
      }
    }
  }

  drawFinder(0, 0);
  drawFinder(0, size - 7);
  drawFinder(size - 7, 0);

  for (final ar in spec.alignment) {
    for (final ac in spec.alignment) {
      if ((ar == 6 && ac == 6) ||
          (ar == 6 && ac == size - 7) ||
          (ar == size - 7 && ac == 6)) {
        continue;
      }
      for (int dy = -2; dy <= 2; dy++) {
        for (int dx = -2; dx <= 2; dx++) {
          setFunc(ar + dy, ac + dx, math.max(dx.abs(), dy.abs()) != 1);
        }
      }
    }
  }

  for (int i = 8; i < size - 8; i++) {
    setFunc(6, i, i.isEven);
    setFunc(i, 6, i.isEven);
  }

  setFunc(size - 8, 8, true);

  for (int i = 0; i <= 8; i++) {
    if (i != 6) {
      setFunc(8, i, false);
      setFunc(i, 8, false);
    }
  }
  for (int i = 0; i < 8; i++) {
    setFunc(8, size - 1 - i, false);
  }
  for (int i = 0; i < 7; i++) {
    setFunc(size - 1 - i, 8, false);
  }

  if (spec.version >= 7) {
    final vBits = _encodeVersionBits(spec.version);
    for (int i = 0; i < 18; i++) {
      final dark = ((vBits >> i) & 1) == 1;
      final r = i ~/ 3;
      final c = size - 11 + (i % 3);
      setFunc(r, c, dark);
      setFunc(c, r, dark);
    }
  }

  final codewords = _buildCodewords(bytes, spec);
  int bitIdx = 0;
  final totalBits = codewords.length * 8;
  bool upward = true;
  for (int col = size - 1; col >= 1; col -= 2) {
    if (col == 6) col--;
    for (int step = 0; step < size; step++) {
      final r = upward ? size - 1 - step : step;
      for (int dc = 0; dc < 2; dc++) {
        final c = col - dc;
        if (reserved[r][c]) continue;
        bool bit = false;
        if (bitIdx < totalBits) {
          bit = ((codewords[bitIdx >> 3] >> (7 - (bitIdx & 7))) & 1) == 1;
          bitIdx++;
        }
        modules[r][c] = (r + c).isEven ? !bit : bit;
      }
    }
    upward = !upward;
  }

  // Exact ISO/IEC 18004 format info placement (bit 0 at (0,8) & (8,size-1), bit 14 at (8,0) & (size-1,8))
  for (int i = 0; i < 15; i++) {
    final dark = ((_formatInfoLMask0 >> i) & 1) == 1;
    if (i < 6) {
      modules[i][8] = dark;
    } else if (i == 6) {
      modules[7][8] = dark;
    } else if (i == 7) {
      modules[8][8] = dark;
    } else if (i == 8) {
      modules[8][7] = dark;
    } else {
      modules[8][14 - i] = dark;
    }

    if (i < 8) {
      modules[8][size - 1 - i] = dark;
    } else {
      modules[size - 15 + i][8] = dark;
    }
  }

  return modules;
}
