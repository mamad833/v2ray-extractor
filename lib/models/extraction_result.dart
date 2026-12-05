import 'v2ray_config.dart';

/// نتیجه نهایی عملیات استخراج از چنل تلگرام
class ExtractionResult {
  final String channelUsername;
  final String? channelTitle;
  final String? channelAvatarUrl;
  final int totalMessagesScanned;
  final List<V2RayConfig> configs;
  final DateTime extractedAt;

  ExtractionResult({
    required this.channelUsername,
    this.channelTitle,
    this.channelAvatarUrl,
    required this.totalMessagesScanned,
    required this.configs,
    required this.extractedAt,
  });

  /// تعداد کل کانفیگ‌ها
  int get totalConfigs => configs.length;

  /// آمار تفکیکی بر اساس پروتکل
  Map<V2RayProtocol, int> get protocolStats {
    final map = <V2RayProtocol, int>{};
    for (final config in configs) {
      map[config.protocol] = (map[config.protocol] ?? 0) + 1;
    }
    return map;
  }

  /// خروجی کل کانفیگ‌ها به صورت متن یکپارچه برای دانلود فایل txt یا کپی
  String toExportText() {
    final buffer = StringBuffer();
    buffer.writeln('# -------------------------------------------------------------');
    buffer.writeln('# V2Ray Configs Extracted from Telegram Channel: @$channelUsername');
    buffer.writeln('# Extraction Date: ${extractedAt.toIso8601String()}');
    buffer.writeln('# Total Messages Scanned: $totalMessagesScanned');
    buffer.writeln('# Total Configs Found: $totalConfigs');
    buffer.writeln('# -------------------------------------------------------------\n');

    for (final config in configs) {
      buffer.writeln(config.raw);
    }

    return buffer.toString();
  }
}
