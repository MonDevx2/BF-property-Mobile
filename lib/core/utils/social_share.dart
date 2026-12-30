import '../../models/growth_models.dart';
import '../../models/property_model.dart';

class SocialShareTargets {
  final Uri facebook;
  final Uri line;
  final Uri x;
  final Uri whatsapp;
  final Uri telegram;

  const SocialShareTargets({
    required this.facebook,
    required this.line,
    required this.x,
    required this.whatsapp,
    required this.telegram,
  });

  Uri byChannel(String channel) {
    switch (channel) {
      case 'facebook':
        return facebook;
      case 'line':
        return line;
      case 'x':
        return x;
      case 'whatsapp':
        return whatsapp;
      default:
        return telegram;
    }
  }
}

class SocialShareHelper {
  SocialShareHelper._();

  static bool isValidShareUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed.length > 1000) return false;
    if (RegExp(r'[\x00-\x20<>"\\]').hasMatch(trimmed)) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) return false;
    if (uri.scheme == 'https') return uri.host.isNotEmpty;
    if (uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1' || uri.host == '10.0.2.2')) {
      return true;
    }
    return false;
  }

  static SocialShareTargets? buildTargets({
    required String url,
    required String title,
    String? caption,
    List<String> hashtags = const [],
  }) {
    if (!isValidShareUrl(url)) return null;
    final text = (caption ?? title).trim();
    final clipped = text.length > 400 ? text.substring(0, 400) : text;
    final tagParam = hashtags
        .map((t) => t.replaceAll(RegExp(r'^#+'), '').replaceAll(RegExp(r'\s+'), ''))
        .where((t) => t.isNotEmpty)
        .take(6)
        .join(',');

    return SocialShareTargets(
      facebook: Uri.https('www.facebook.com', '/sharer/sharer.php', {
        'u': url,
        if (clipped.isNotEmpty) 'quote': clipped,
      }),
      line: Uri.https('social-plugins.line.me', '/lineit/share', {
        'url': url,
        if (clipped.isNotEmpty) 'text': clipped,
      }),
      x: Uri.https('twitter.com', '/intent/tweet', {
        'text': title.length > 220 ? title.substring(0, 220) : title,
        'url': url,
        if (tagParam.isNotEmpty) 'hashtags': tagParam,
      }),
      whatsapp: Uri.https('wa.me', '/', {
        'text': text.contains(url) ? text : '$text\n$url',
      }),
      telegram: Uri.https('t.me', '/share/url', {
        'url': url,
        if (clipped.isNotEmpty) 'text': clipped,
      }),
    );
  }

  static ({String caption, List<String> hashtags}) buildPropertyCaption({
    required PropertyModel property,
    required String formattedPrice,
    required String url,
    required String langCode,
  }) {
    final isRent = property.isRent;
    final unit = property.propertyType == 3
        ? (langCode == 'th' ? 'ตร.ม.' : 'sq.m')
        : (langCode == 'th' ? 'ตร.ว.' : 'sq.wah');
    final location = [property.district, property.province]
        .where((s) => s.isNotEmpty)
        .join(', ');
    final intentTag = isRent
        ? (langCode == 'th' ? 'ให้เช่า' : langCode == 'zh' ? '出租' : 'ForRent')
        : (langCode == 'th' ? 'ขาย' : langCode == 'zh' ? '出售' : 'ForSale');
    final provinceTag = property.province.replaceAll(RegExp(r'\s+'), '');
    final hashtags = ['BFproperty', intentTag, if (provinceTag.isNotEmpty) provinceTag];

    if (langCode == 'th') {
      final badge = isRent ? '[ให้เช่า]' : '[ประกาศขาย]';
      return (
        caption:
            '$badge ${property.name}\nราคา: $formattedPrice\nทำเล: $location\n'
            'รายละเอียด: ${property.bedrooms} ห้องนอน · ${property.bathrooms} ห้องน้ำ · ${property.propertySize} $unit\n'
            'ดูเพิ่มเติม: $url\n${hashtags.map((t) => '#$t').join(' ')}',
        hashtags: hashtags,
      );
    }
    if (langCode == 'zh') {
      final badge = isRent ? '[精选出租]' : '[精选出售]';
      return (
        caption:
            '$badge ${property.name}\n价格: $formattedPrice\n位置: $location\n'
            '户型: ${property.bedrooms} 卧 · ${property.bathrooms} 卫 · ${property.propertySize} $unit\n'
            '详情链接: $url\n${hashtags.map((t) => '#$t').join(' ')}',
        hashtags: hashtags,
      );
    }
    final badge = isRent ? '[FOR RENT]' : '[FOR SALE]';
    return (
      caption:
          '$badge ${property.name}\nPrice: $formattedPrice\nLocation: $location\n'
          'Specs: ${property.bedrooms} Bed · ${property.bathrooms} Bath · ${property.propertySize} $unit\n'
          'View details: $url\n${hashtags.map((t) => '#$t').join(' ')}',
      hashtags: hashtags,
    );
  }

  static ({String caption, List<String> hashtags}) buildAgentCaption({
    required AgentSummary agent,
    required String url,
    required String langCode,
  }) {
    const hashtags = ['BFproperty', 'VerifiedAgent', 'ThailandRealEstate'];
    final lines = <String>[];
    if (langCode == 'th') {
      lines.add(
        '${agent.isVerifiedAgent ? '✅ นายหน้ายืนยันตัวตน' : 'โปรไฟล์นายหน้า'} — ${agent.displayName}',
      );
      if (agent.agencyName?.isNotEmpty == true) lines.add('สังกัด: ${agent.agencyName}');
      if (agent.licenseNo?.isNotEmpty == true) lines.add('เลขใบอนุญาต: ${agent.licenseNo}');
      lines.add('อัตราการตอบกลับ: ${agent.responseRate}% · ประกาศ ${agent.listingCount} รายการ');
      lines.add('ดูบัตรรับรอง: $url');
    } else if (langCode == 'zh') {
      lines.add(
        '${agent.isVerifiedAgent ? '✅ 认证经纪人' : '经纪人主页'} — ${agent.displayName}',
      );
      if (agent.agencyName?.isNotEmpty == true) lines.add('所属机构: ${agent.agencyName}');
      if (agent.licenseNo?.isNotEmpty == true) lines.add('执业编号: ${agent.licenseNo}');
      lines.add('回复率: ${agent.responseRate}% · 房源 ${agent.listingCount}');
      lines.add('查看证书: $url');
    } else {
      lines.add(
        '${agent.isVerifiedAgent ? '✅ Verified Agent' : 'Agent Profile'} — ${agent.displayName}',
      );
      if (agent.agencyName?.isNotEmpty == true) lines.add('Agency: ${agent.agencyName}');
      if (agent.licenseNo?.isNotEmpty == true) lines.add('License: ${agent.licenseNo}');
      lines.add('Response Rate: ${agent.responseRate}% · ${agent.listingCount} active listings');
      lines.add('View certificate: $url');
    }
    lines.add(hashtags.map((t) => '#$t').join(' '));
    return (caption: lines.join('\n'), hashtags: hashtags);
  }
}
