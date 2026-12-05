import 'package:flutter_test/flutter_test.dart';
import 'package:v2ray_telegram_extractor/models/extraction_result.dart';
import 'package:v2ray_telegram_extractor/models/v2ray_config.dart';

void main() {
  group('ExtractionResult', () {
    test('computes totalConfigs and protocolStats accurately', () {
      final result = ExtractionResult(
        channelUsername: 'test_channel',
        channelTitle: 'Test Channel',
        totalMessagesScanned: 50,
        extractedAt: DateTime.utc(2026, 12, 5, 10, 30),
        configs: [
          V2RayConfig.fromRaw('vless://uuid1@1.1.1.1:443#A'),
          V2RayConfig.fromRaw('vless://uuid2@2.2.2.2:443#B'),
          V2RayConfig.fromRaw('trojan://pass@3.3.3.3:443#C'),
          V2RayConfig.fromRaw('hy2://user:pass@4.4.4.4:443#D'),
        ],
      );

      expect(result.totalConfigs, 4);
      expect(result.protocolStats[V2RayProtocol.vless], 2);
      expect(result.protocolStats[V2RayProtocol.trojan], 1);
      expect(result.protocolStats[V2RayProtocol.hysteria2], 1);
      expect(result.protocolStats[V2RayProtocol.vmess], isNull);
    });

    test('toExportText includes metadata header and every config line', () {
      final result = ExtractionResult(
        channelUsername: 'v2ray_configs',
        totalMessagesScanned: 50,
        extractedAt: DateTime.utc(2026, 12, 5, 10, 30),
        configs: [
          V2RayConfig.fromRaw('vless://uuid1@1.1.1.1:443#Server1'),
          V2RayConfig.fromRaw('trojan://pass@2.2.2.2:443#Server2'),
        ],
      );

      final exported = result.toExportText();

      expect(exported, contains('@v2ray_configs'));
      expect(exported, contains('Total Messages Scanned: 50'));
      expect(exported, contains('Total Configs Found: 2'));
      expect(exported, contains('2026-12-05T10:30:00.000Z'));
      expect(exported, contains('vless://uuid1@1.1.1.1:443#Server1'));
      expect(exported, contains('trojan://pass@2.2.2.2:443#Server2'));
    });
  });
}
