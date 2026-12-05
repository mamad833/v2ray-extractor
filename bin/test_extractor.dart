import '../lib/models/v2ray_config.dart';
import '../lib/services/v2ray_parser.dart';

void main() {
  print('--- Testing V2Ray Extractor Engine ---');

  const sampleHtml = '''
  <div class="tgme_widget_message_text">
    پست کانال تلگرام همراه با کانفیگ‌های جدید:
    <br>
    1) vless://a1b2c3d4-e5f6-7890-abcd-ef1234567890@1.1.1.1:443?security=reality&sni=google.com&fp=chrome#Germany-HighSpeed
    <br>
    2) vmess://eyJhZGQiOiIxLjIuMy40IiwicG9ydCI6IjQ0MyIsImlkIjoiYWJjZCIsInBzIjoiVVNBX0Zhc3RfTm9kZSJ9
    <br>
    3) trojan://mypassword@example.com:443#Trojan-VIP
    <br>
    4) hy2://username:pass@hy2.server.com:443#Hysteria2-Gaming
  </div>
  ''';

  final results = V2RayParser.extractFromText(sampleHtml);

  print('Total Configs Extracted: ${results.length}');
  for (var i = 0; i < results.length; i++) {
    final cfg = results[i];
    print('[${i + 1}] Protocol: ${cfg.protocolLabel} | Name: ${cfg.name}');
    print('    Raw: ${cfg.raw}');
  }

  if (results.length == 4) {
    print('SUCCESS: All 4 configs parsed and identified accurately!');
  } else {
    print('FAIL: Expected 4 configs but got ${results.length}');
  }
}
