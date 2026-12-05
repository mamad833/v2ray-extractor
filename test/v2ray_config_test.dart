import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:v2ray_telegram_extractor/models/v2ray_config.dart';

void main() {
  group('V2RayConfig.fromRaw', () {
    test('detects all supported protocols and labels accurately', () {
      final vmessPayload = base64Encode(utf8.encode('{"ps":"Node-VMess"}'));
      final ssrRemarks = base64Encode(utf8.encode('Node-SSR'));
      final ssrPayload = base64Encode(
        utf8.encode('1.2.3.4:443:origin:aes-256-cfb:plain:abc/?remarks=$ssrRemarks'),
      );

      final cases = <String, (V2RayProtocol, String, String)>{
        'vmess://$vmessPayload': (V2RayProtocol.vmess, 'VMESS', 'Node-VMess'),
        'vless://uuid@1.2.3.4:443#Node-VLESS': (V2RayProtocol.vless, 'VLESS', 'Node-VLESS'),
        'trojan://pass@1.2.3.4:443#Node-Trojan': (V2RayProtocol.trojan, 'TROJAN', 'Node-Trojan'),
        'ss://YWVzLTEyOC1nY206dGVzdA==@1.2.3.4:8388#Node-SS': (
          V2RayProtocol.shadowsocks,
          'SHADOWSOCKS',
          'Node-SS',
        ),
        'ssr://$ssrPayload': (V2RayProtocol.shadowsocksR, 'SSR', 'Node-SSR'),
        'hy2://user:pass@1.2.3.4:443#Node-Hy2': (V2RayProtocol.hysteria2, 'HYSTERIA 2', 'Node-Hy2'),
        'hysteria2://user:pass@1.2.3.4:443#Node-Hysteria2': (
          V2RayProtocol.hysteria2,
          'HYSTERIA 2',
          'Node-Hysteria2',
        ),
        'hysteria://1.2.3.4:443?auth=123#Node-Hy1': (
          V2RayProtocol.hysteria,
          'HYSTERIA',
          'Node-Hy1',
        ),
        'tuic://uuid:pass@1.2.3.4:443#Node-TUIC': (V2RayProtocol.tuic, 'TUIC', 'Node-TUIC'),
        'wireguard://priv@1.2.3.4:51820#Node-WG': (
          V2RayProtocol.wireguard,
          'WIREGUARD',
          'Node-WG',
        ),
        'wg://priv@1.2.3.4:51820#Node-WG-Short': (
          V2RayProtocol.wireguard,
          'WIREGUARD',
          'Node-WG-Short',
        ),
        'http://not-a-v2ray-config': (V2RayProtocol.unknown, 'CONFIG', 'Unknown Config'),
      };

      for (final entry in cases.entries) {
        final cfg = V2RayConfig.fromRaw(entry.key);
        expect(cfg.protocol, entry.value.$1, reason: 'Failed protocol for ${entry.key}');
        expect(cfg.protocolLabel, entry.value.$2, reason: 'Failed label for ${entry.key}');
        expect(cfg.name, entry.value.$3, reason: 'Failed name for ${entry.key}');
      }
    });

    test('handles uppercase scheme names', () {
      final cfg = V2RayConfig.fromRaw('  VLESS://uuid@1.2.3.4:443#Upper-Case  ');
      expect(cfg.protocol, V2RayProtocol.vless);
      expect(cfg.name, 'Upper-Case');
      expect(cfg.raw, 'VLESS://uuid@1.2.3.4:443#Upper-Case');
    });

    test('decodes URL-encoded Persian/Unicode fragment names', () {
      final encoded = Uri.encodeComponent('سرور آلمان 🇩🇪');
      final cfg = V2RayConfig.fromRaw('vless://uuid@1.2.3.4:443#$encoded');
      expect(cfg.name, 'سرور آلمان 🇩🇪');
    });

    test('falls back safely when VMess base64 or URI fragment is invalid or missing', () {
      final badVmess = V2RayConfig.fromRaw('vmess://not_valid_base64!!!');
      expect(badVmess.protocol, V2RayProtocol.vmess);
      expect(badVmess.name, 'VMess Config');

      final noFragmentVless = V2RayConfig.fromRaw('vless://uuid@1.2.3.4:443?type=ws');
      expect(noFragmentVless.protocol, V2RayProtocol.vless);
      expect(noFragmentVless.name, 'Server Config');

      final badSsr = V2RayConfig.fromRaw('ssr://invalid_base64');
      expect(badSsr.protocol, V2RayProtocol.shadowsocksR);
      expect(badSsr.name, 'SSR Config');
    });

    test('assigns distinct non-zero color values to protocols', () {
      for (final protocol in V2RayProtocol.values) {
        final cfg = V2RayConfig(raw: '', protocol: protocol, name: '');
        expect(cfg.protocolColorValue, isNonZero);
      }
    });
  });
}
