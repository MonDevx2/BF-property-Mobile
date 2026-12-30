import 'package:flutter/material.dart';

import '../core/utils/qr_matrix.dart';

class QrCodeView extends StatelessWidget {
  final String data;
  final double size;
  final Color foreground;
  final Color background;
  final int quietZone;

  const QrCodeView({
    super.key,
    required this.data,
    this.size = 180,
    this.foreground = const Color(0xFF0F172A),
    this.background = Colors.white,
    this.quietZone = 2,
  });

  @override
  Widget build(BuildContext context) {
    final matrix = encodeQrMatrix(data);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: CustomPaint(
        size: Size(size, size),
        painter: _QrPainter(
          matrix: matrix,
          foreground: foreground,
          background: background,
          quietZone: quietZone,
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final List<List<bool>> matrix;
  final Color foreground;
  final Color background;
  final int quietZone;

  _QrPainter({
    required this.matrix,
    required this.foreground,
    required this.background,
    required this.quietZone,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = matrix.length;
    final total = n + quietZone * 2;
    final cell = size.width / total;
    final bgPaint = Paint()..color = background;
    final fgPaint = Paint()..color = foreground;
    canvas.drawRect(Offset.zero & size, bgPaint);

    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (matrix[r][c]) {
          canvas.drawRect(
            Rect.fromLTWH(
              (c + quietZone) * cell,
              (r + quietZone) * cell,
              cell + 0.35,
              cell + 0.35,
            ),
            fgPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.matrix != matrix || oldDelegate.foreground != foreground;
}
