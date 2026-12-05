import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:v2ray_telegram_extractor/services/telegram_scraper_service.dart';

void main() {
  group('TelegramScraperService.cleanChannelUsername', () {
    test('normalizes various Telegram channel URLs and handles', () {
      expect(TelegramScraperService.cleanChannelUsername('@v2ray_configs'), 'v2ray_configs');
      expect(TelegramScraperService.cleanChannelUsername('v2ray_configs'), 'v2ray_configs');
      expect(TelegramScraperService.cleanChannelUsername('  https://t.me/s/v2ray_configs  '), 'v2ray_configs');
      expect(TelegramScraperService.cleanChannelUsername('https://t.me/v2ray_configs/1234'), 'v2ray_configs');
      expect(TelegramScraperService.cleanChannelUsername('http://telegram.me/my_chan/'), 'my_chan');
      expect(TelegramScraperService.cleanChannelUsername('   '), '');
    });
  });

  group('TelegramScraperService.scrapeChannel', () {
    test('throws when channel username is empty', () async {
      expect(
        () => TelegramScraperService.scrapeChannel(channelInput: '   '),
        throwsException,
      );
    });

    test('scrapes channel metadata, deduplicates configs, and paginates with ?before=', () async {
      final requestedUrls = <String>[];

      final mockClient = MockClient((request) async {
        requestedUrls.add(request.url.toString());

        // صفحه اول: پیام‌های ۱۰۲ و ۱۰۱ (دارای کانفیگ تکراری برای تست حذف تکرار)
        if (!request.url.toString().contains('before')) {
          return http.Response('''
            <html>
              <div class="tgme_channel_info_header_title"><span>Free V2Ray Channel</span></div>
              <div class="tgme_page_photo_image"><img src="https://cdn.example.com/avatar.jpg" /></div>
              <div class="tgme_widget_message_wrap">
                <div class="tgme_widget_message" data-post="test_chan/101">
                  <div class="tgme_widget_message_text">
                    vless://11111111-1111-1111-1111-111111111111@1.1.1.1:443#Node-101
                  </div>
                  <time class="time" datetime="2026-12-05T10:00:00+00:00"></time>
                </div>
              </div>
              <div class="tgme_widget_message_wrap">
                <div class="tgme_widget_message" data-post="test_chan/102">
                  <div class="tgme_widget_message_text">
                    vless://11111111-1111-1111-1111-111111111111@1.1.1.1:443#Node-101<br/>
                    trojan://secretpass@2.2.2.2:443#Node-102
                  </div>
                  <time class="time" datetime="2026-12-05T11:00:00+00:00"></time>
                </div>
              </div>
            </html>
          ''', 200);
        }

        // صفحه دوم با ?before=101: پیام ۱۰۰
        return http.Response('''
          <html>
            <div class="tgme_widget_message_wrap">
              <div class="tgme_widget_message" data-post="test_chan/100">
                <div class="tgme_widget_message_text">
                  hy2://user:pass@3.3.3.3:443#Node-100
                </div>
                <time class="time" datetime="2026-12-05T09:00:00+00:00"></time>
              </div>
            </div>
          </html>
        ''', 200);
      });

      final progressUpdates = <(int, int)>[];

      final result = await TelegramScraperService.scrapeChannel(
        channelInput: 'https://t.me/s/test_chan',
        targetMessageCount: 3,
        client: mockClient,
        onProgress: (scanned, target, _) {
          progressUpdates.add((scanned, target));
        },
      );

      expect(result.channelUsername, 'test_chan');
      expect(result.channelTitle, 'Free V2Ray Channel');
      expect(result.channelAvatarUrl, 'https://cdn.example.com/avatar.jpg');
      expect(result.totalMessagesScanned, 3);
      // از ۴ لینک موجود در ۳ پیام، ۱ مورد تکراری باید حذف شده باشد -> ۳ کانفیگ یکتا
      expect(result.totalConfigs, 3);
      expect(result.configs.map((c) => c.name), ['Node-101', 'Node-102', 'Node-100']);

      // بررسی فراخوانی صفحه دوم با پارامتر before=101
      expect(requestedUrls.length, 2);
      expect(Uri.decodeComponent(requestedUrls[1]), contains('before=101'));
      expect(progressUpdates.last, (3, 3));
    });

    test('throws helpful error when all endpoints fail', () async {
      final failingClient = MockClient((_) async => http.Response('Server Error', 500));

      expect(
        () => TelegramScraperService.scrapeChannel(
          channelInput: 'test_chan',
          targetMessageCount: 10,
          client: failingClient,
        ),
        throwsException,
      );
    });
  });
}
