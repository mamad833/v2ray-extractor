import 'package:flutter_test/flutter_test.dart';
import 'package:v2ray_telegram_extractor/models/v2ray_config.dart';
import 'package:v2ray_telegram_extractor/services/v2ray_parser.dart';

void main() {
  group('V2Ray Extractor Tests', () {
    test('Extracts VLESS configs correctly', () {
      const sampleText = '''
        کانفیگ جدید پرسرعت:
        vless://a1b2c3d4-e5f6-7890-abcd-ef1234567890@1.2.3.4:443?security=reality&sni=example.com&fp=chrome&pbk=xyz#Iran-Server-1
        برای تست استفاده کنید.
      ''';

      final configs = V2RayParser.extractFromText(sampleText);
      expect(configs.length, 1);
      expect(configs.first.protocol, V2RayProtocol.vless);
      expect(configs.first.name, 'Iran-Server-1');
      expect(configs.first.protocolLabel, 'VLESS');
    });

    test('Extracts VMESS configs correctly', () {
      // base64 of {"add":"1.2.3.4","port":"443","id":"abcd","ps":"My-VMess-Node"}
      const base64Vmess = 'eyJhZGQiOiIxLjIuMy40IiwicG9ydCI6IjQ0MyIsImlkIjoiYWJjZCIsInBzIjoiTXktVk1lc3MtTm9kZSJ9';
      const sampleText = 'کانفیگ وی‌مس: vmess://$base64Vmess';

      final configs = V2RayParser.extractFromText(sampleText);
      expect(configs.length, 1);
      expect(configs.first.protocol, V2RayProtocol.vmess);
      expect(configs.first.name, 'My-VMess-Node');
    });

    test('Extracts multiple mixed protocols from HTML message', () {
      const htmlText = '''
        <div class="tgme_widget_message_text">
          کانفیگ‌های اختصاصی امروز:<br/>
          <code>trojan://pass123@server.com:443#Trojan-Fast</code><br/>
          <code>ss://YWVzLTI1Ni1nY206cGFzc3dvcmQ=@1.2.3.4:8388#Shadowsocks-Node</code><br/>
          <code>hy2://user:pass@hy2.example.com:443#Hysteria2-Gaming</code>
        </div>
      ''';

      final configs = V2RayParser.extractFromText(htmlText);
      expect(configs.length, 3);
      expect(configs[0].protocol, V2RayProtocol.trojan);
      expect(configs[0].name, 'Trojan-Fast');
      expect(configs[1].protocol, V2RayProtocol.shadowsocks);
      expect(configs[1].name, 'Shadowsocks-Node');
      expect(configs[2].protocol, V2RayProtocol.hysteria2);
      expect(configs[2].name, 'Hysteria2-Gaming');
    });
  });
}
