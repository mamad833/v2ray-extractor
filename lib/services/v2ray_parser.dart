import '../models/v2ray_config.dart';

/// کلاس کمکی برای استخراج و تمیزسازی پیوندهای V2Ray از متن یا HTML
class V2RayParser {
  // الگوی جامع برای شناسایی پروتکل‌های متداول
  static final RegExp _configPattern = RegExp(
    r'(vmess|vless|trojan|ss|ssr|hy2|hysteria2|hysteria|tuic|wireguard|wg):\/\/[^\s<>"' "'" r']+',
    caseSensitive: false,
  );

  /// استخراج لیست کانفیگ‌ها از متن پیام تلگرام
  static List<V2RayConfig> extractFromText(
    String rawText, {
    String? messageId,
    DateTime? date,
  }) {
    if (rawText.isEmpty) return [];

    // ۱. جایگزینی کاراکترهای اسکیپ شده HTML
    final sanitizedText = _cleanHtml(rawText);

    final List<V2RayConfig> results = [];
    final matches = _configPattern.allMatches(sanitizedText);

    for (final match in matches) {
      var uri = match.group(0);
      if (uri != null) {
        uri = _sanitizeUri(uri);
        if (_isValidV2RayUri(uri)) {
          results.add(V2RayConfig.fromRaw(
            uri,
            messageId: messageId,
            date: date,
          ));
        }
      }
    }

    return results;
  }

  /// تمیزکاری تگ‌ها و مقادیر HTML
  static String _cleanHtml(String html) {
    var text = html;
    text = text.replaceAll(RegExp(r'<br\s*[\/]?>', caseSensitive: false), '\n');
    text = text.replaceAll('&amp;', '&');
    text = text.replaceAll('&lt;', '<');
    text = text.replaceAll('&gt;', '>');
    text = text.replaceAll('&quot;', '"');
    text = text.replaceAll('&#39;', "'");
    text = text.replaceAll('&nbsp;', ' ');
    // حذف تگ‌های HTML باقی‌مانده در صورت وجود
    text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
    return text;
  }

  /// حذف کاراکترهای اضافه از انتهای لینک (مانند پرانتز، نقطه، کاما)
  static String _sanitizeUri(String uri) {
    var clean = uri.trim();
    while (clean.endsWith('.') ||
        clean.endsWith(',') ||
        clean.endsWith(';') ||
        clean.endsWith(')') ||
        clean.endsWith(']') ||
        clean.endsWith('}') ||
        clean.endsWith('>') ||
        clean.endsWith('"') ||
        clean.endsWith("'")) {
      clean = clean.substring(0, clean.length - 1);
    }
    return clean;
  }

  /// بررسی مقدماتی برای معتبر بودن ساختار لینک
  static bool _isValidV2RayUri(String uri) {
    if (uri.length < 15) return false;
    final lower = uri.toLowerCase();
    return lower.startsWith('vmess://') ||
        lower.startsWith('vless://') ||
        lower.startsWith('trojan://') ||
        lower.startsWith('ss://') ||
        lower.startsWith('ssr://') ||
        lower.startsWith('hy2://') ||
        lower.startsWith('hysteria2://') ||
        lower.startsWith('hysteria://') ||
        lower.startsWith('tuic://') ||
        lower.startsWith('wireguard://') ||
        lower.startsWith('wg://');
  }
}
