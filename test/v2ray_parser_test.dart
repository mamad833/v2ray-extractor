import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:v2ray_telegram_extractor/models/v2ray_config.dart';
import 'package:v2ray_telegram_extractor/services/v2ray_parser.dart';

void main() {
  group('V2RayParser.extractFromText', () {
    test('returns empty list for empty or unrelated text', () {
      expect(V2RayParser.extractFromText(''), isEmpty);
      expect(V2RayParser.extractFromText('سلام به همگی! لینک سایت https://example.com'), isEmpty);
    });

    test('extracts single VLESS config with query params and fragment', () {
      const text = '''
        کانفیگ جدید پرسرعت:
        vless://a1b2c3d4-e5f6-7890-abcd-ef1234567890@1.2.3.4:443?security=reality&sni=example.com&fp=chrome#Iran-Server-1
        موفق باشید.
      ''';

      final configs = V2RayParser.extractFromText(text, messageId: '42');
      expect(configs.length, 1);
      expect(configs.first.protocol, V2RayProtocol.vless);
      expect(configs.first.name, 'Iran-Server-1');
      expect(configs.first.messageId, '42');
    });

    test('extracts VMess config and decodes Base64 name', () {
      final base64Vmess = base64Encode(
        utf8.encode('{"add":"1.2.3.4","port":"443","id":"abcd","ps":"My-VMess-Node"}'),
      );
      final configs = V2RayParser.extractFromText('کانفیگ: vmess://$base64Vmess');

      expect(configs.length, 1);
      expect(configs.first.protocol, V2RayProtocol.vmess);
      expect(configs.first.name, 'My-VMess-Node');
    });

    test('sanitizes HTML tags, entities, and trailing punctuation', () {
      const htmlText = '''
        <div class="tgme_widget_message_text">
          لیست امروز:<br/>
          <code>vless://11111111-2222-3333-4444-555555555555@1.2.3.4:443?type=ws&amp;security=tls#Germany</code>.<br>
          (trojan://pass123@server.com:443#Trojan-Fast),<br/>
          &quot;hy2://user:pass@hy2.example.com:443#Hysteria2-Gaming&quot;;
        </div>
      ''';

      final configs = V2RayParser.extractFromText(htmlText);
      expect(configs.length, 3);
      expect(
        configs[0].raw,
        'vless://11111111-2222-3333-4444-555555555555@1.2.3.4:443?type=ws&security=tls#Germany',
      );
      expect(configs[1].raw, 'trojan://pass123@server.com:443#Trojan-Fast');
      expect(configs[2].raw, 'hy2://user:pass@hy2.example.com:443#Hysteria2-Gaming');
    });

    test('ignores too-short or malformed protocol stubs', () {
      const text = 'vless://abc trojan://12 vmess://short';
      expect(V2RayParser.extractFromText(text), isEmpty);
    });
  });
}
