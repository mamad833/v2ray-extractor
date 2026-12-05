import 'dart:convert';

/// انواع پروتکل‌های پشتیبانی شده
enum V2RayProtocol {
  vmess,
  vless,
  trojan,
  shadowsocks,
  shadowsocksR,
  hysteria2,
  hysteria,
  tuic,
  wireguard,
  unknown,
}

/// مدل داده برای نگهداری مشخصات هر کانفیگ استخراج شده (Pure Dart بدون وابستگی به فلاتر)
class V2RayConfig {
  final String raw;
  final V2RayProtocol protocol;
  final String name;
  final String? messageId;
  final DateTime? date;

  V2RayConfig({
    required this.raw,
    required this.protocol,
    required this.name,
    this.messageId,
    this.date,
  });

  /// برچسب فارسی/انگلیسی پروتکل جهت نمایش در UI
  String get protocolLabel {
    switch (protocol) {
      case V2RayProtocol.vmess:
        return 'VMESS';
      case V2RayProtocol.vless:
        return 'VLESS';
      case V2RayProtocol.trojan:
        return 'TROJAN';
      case V2RayProtocol.shadowsocks:
        return 'SHADOWSOCKS';
      case V2RayProtocol.shadowsocksR:
        return 'SSR';
      case V2RayProtocol.hysteria2:
        return 'HYSTERIA 2';
      case V2RayProtocol.hysteria:
        return 'HYSTERIA';
      case V2RayProtocol.tuic:
        return 'TUIC';
      case V2RayProtocol.wireguard:
        return 'WIREGUARD';
      case V2RayProtocol.unknown:
        return 'CONFIG';
    }
  }

  /// مقدار عددی رنگ (ARGB Hex) برای نشان هر پروتکل در UI
  int get protocolColorValue {
    switch (protocol) {
      case V2RayProtocol.vmess:
        return 0xFF238636; // Green
      case V2RayProtocol.vless:
        return 0xFF1F6FEB; // Blue
      case V2RayProtocol.trojan:
        return 0xFFA371F7; // Purple
      case V2RayProtocol.shadowsocks:
        return 0xFFF0883E; // Orange
      case V2RayProtocol.shadowsocksR:
        return 0xFFDA3633; // Red
      case V2RayProtocol.hysteria2:
      case V2RayProtocol.hysteria:
        return 0xFFDB61A2; // Pink
      case V2RayProtocol.tuic:
        return 0xFF56D364; // Light Green
      case V2RayProtocol.wireguard:
        return 0xFF388BFD; // Cyan/Blue
      case V2RayProtocol.unknown:
        return 0xFF8B949E; // Gray
    }
  }

  /// ایجاد شیء از روی رشته خام لینک
  factory V2RayConfig.fromRaw(String raw, {String? messageId, DateTime? date}) {
    final trimmed = raw.trim();
    final lower = trimmed.toLowerCase();
    V2RayProtocol protocol = V2RayProtocol.unknown;
    String name = 'Unknown Config';

    if (lower.startsWith('vmess://')) {
      protocol = V2RayProtocol.vmess;
      name = _parseVmessName(trimmed);
    } else if (lower.startsWith('vless://')) {
      protocol = V2RayProtocol.vless;
      name = _parseUriFragment(trimmed);
    } else if (lower.startsWith('trojan://')) {
      protocol = V2RayProtocol.trojan;
      name = _parseUriFragment(trimmed);
    } else if (lower.startsWith('ss://')) {
      protocol = V2RayProtocol.shadowsocks;
      name = _parseUriFragment(trimmed);
    } else if (lower.startsWith('ssr://')) {
      protocol = V2RayProtocol.shadowsocksR;
      name = _parseSsrName(trimmed);
    } else if (lower.startsWith('hy2://') || lower.startsWith('hysteria2://')) {
      protocol = V2RayProtocol.hysteria2;
      name = _parseUriFragment(trimmed);
    } else if (lower.startsWith('hysteria://')) {
      protocol = V2RayProtocol.hysteria;
      name = _parseUriFragment(trimmed);
    } else if (lower.startsWith('tuic://')) {
      protocol = V2RayProtocol.tuic;
      name = _parseUriFragment(trimmed);
    } else if (lower.startsWith('wireguard://') || lower.startsWith('wg://')) {
      protocol = V2RayProtocol.wireguard;
      name = _parseUriFragment(trimmed);
    }

    return V2RayConfig(
      raw: trimmed,
      protocol: protocol,
      name: name,
      messageId: messageId,
      date: date,
    );
  }

  /// استخراج نام کانفیگ VMess از JSON Base64
  static String _parseVmessName(String vmessUri) {
    try {
      final base64Part = vmessUri.substring('vmess://'.length);
      final normalized = base64.normalize(base64Part);
      final decodedBytes = base64.decode(normalized);
      final jsonStr = utf8.decode(decodedBytes, allowMalformed: true);
      final dynamic map = json.decode(jsonStr);
      if (map is Map && map.containsKey('ps')) {
        final ps = map['ps']?.toString();
        if (ps != null && ps.trim().isNotEmpty) {
          return ps.trim();
        }
      }
    } catch (_) {}
    return 'VMess Config';
  }

  /// استخراج نام بعد از کاراکتر # برای لینک‌های URI استاندارد
  static String _parseUriFragment(String uriStr) {
    try {
      final hashIndex = uriStr.indexOf('#');
      if (hashIndex != -1 && hashIndex < uriStr.length - 1) {
        final encodedName = uriStr.substring(hashIndex + 1);
        final decoded = Uri.decodeComponent(encodedName).trim();
        if (decoded.isNotEmpty) {
          return decoded;
        }
      }
    } catch (_) {}
    return 'Server Config';
  }

  /// استخراج نام ShadowsocksR
  static String _parseSsrName(String ssrUri) {
    try {
      final base64Part = ssrUri.substring('ssr://'.length);
      final normalized = base64.normalize(base64Part);
      final decoded = utf8.decode(base64.decode(normalized), allowMalformed: true);
      final remarksIndex = decoded.indexOf('remarks=');
      if (remarksIndex != -1) {
        final remarksPart = decoded.substring(remarksIndex + 'remarks='.length).split('&').first;
        final remarksDecoded = utf8.decode(base64.decode(base64.normalize(remarksPart)), allowMalformed: true);
        return remarksDecoded;
      }
    } catch (_) {}
    return 'SSR Config';
  }
}
