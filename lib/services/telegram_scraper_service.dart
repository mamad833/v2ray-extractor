import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import '../models/extraction_result.dart';
import '../models/v2ray_config.dart';
import 'v2ray_parser.dart';

/// سرویس استخراج مستقیم اطلاعات و کانفیگ‌ها از تلگرام وب
class TelegramScraperService {
  /// پاکسازی آیدی چنل ورودی (حذف @ یا آدرس t.me)
  static String cleanChannelUsername(String input) {
    var cleaned = input.trim();
    if (cleaned.startsWith('https://')) cleaned = cleaned.substring(8);
    if (cleaned.startsWith('http://')) cleaned = cleaned.substring(7);
    if (cleaned.startsWith('t.me/s/')) cleaned = cleaned.substring(7);
    if (cleaned.startsWith('t.me/')) cleaned = cleaned.substring(5);
    if (cleaned.startsWith('telegram.me/')) cleaned = cleaned.substring(12);
    if (cleaned.startsWith('@')) cleaned = cleaned.substring(1);
    final slashIndex = cleaned.indexOf('/');
    if (slashIndex != -1) {
      cleaned = cleaned.substring(0, slashIndex);
    }
    return cleaned.trim();
  }

  /// استخراج کانفیگ‌ها از چنل
  static Future<ExtractionResult> scrapeChannel({
    required String channelInput,
    int targetMessageCount = 50,
    http.Client? client,
    void Function(int currentScanned, int target, String status)? onProgress,
  }) async {
    final username = cleanChannelUsername(channelInput);
    if (username.isEmpty) {
      throw Exception('لطفاً آیدی چنل تلگرام را به درستی وارد کنید.');
    }

    onProgress?.call(0, targetMessageCount, 'در حال برقراری ارتباط با تلگرام وب برای کانال @$username...');

    final activeClient = client ?? http.Client();
    final shouldCloseClient = client == null;

    final List<V2RayConfig> collectedConfigs = [];
    final Set<String> seenRawConfigs = {};
    int totalScanned = 0;
    String? channelTitle;
    String? channelAvatar;
    int? oldestMessageId;

    // تشخیص اینکه آیا از سرور لوکال دارت استفاده شود یا اتصال مستقیم
    String? preferredProxyPrefix;

    try {
      while (totalScanned < targetMessageCount) {
        final baseTelegramUrl = oldestMessageId != null
            ? 'https://t.me/s/$username?before=$oldestMessageId'
            : 'https://t.me/s/$username';

        onProgress?.call(
          totalScanned,
          targetMessageCount,
          'در حال دریافت پیام‌ها (تاکنون $totalScanned از $targetMessageCount پیام بررسی شد)...',
        );

        http.Response? response;
        String? lastError;

        // لیست مسیرهای فراخوانی به ترتیب اولویت:
        // ۱. اگر قبلاً پروکسی محلی کار کرده، همان را استفاده کن
        // ۲. پروکسی محلی روی پورت ۸۰۸۰ (در صورت اجرای bin/server.dart)
        // ۳. پروکسی محلی نسبی (/proxy?url=)
        // ۴. اتصال مستقیم به تلگرام وب
        final candidateUrls = <String>[];
        if (preferredProxyPrefix != null) {
          candidateUrls.add('$preferredProxyPrefix${Uri.encodeComponent(baseTelegramUrl)}');
        } else {
          candidateUrls.add('/proxy?url=${Uri.encodeComponent(baseTelegramUrl)}');
          candidateUrls.add('http://localhost:8080/proxy?url=${Uri.encodeComponent(baseTelegramUrl)}');
          candidateUrls.add(baseTelegramUrl);
        }

        for (final url in candidateUrls) {
          try {
            final res = await activeClient.get(
              Uri.parse(url),
              headers: {
                'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
                'User-Agent':
                    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
              },
            ).timeout(const Duration(seconds: 8));

            if (res.statusCode == 200 && res.body.contains('tgme_widget_message')) {
              response = res;
              if (url.contains('/proxy?url=')) {
                preferredProxyPrefix = url.substring(0, url.indexOf('/proxy?url=') + '/proxy?url='.length);
              }
              break;
            }
          } catch (e) {
            lastError = e.toString();
          }
        }

        if (response == null || response.statusCode != 200) {
          throw Exception(
            'ارتباط با تلگرام وب (t.me) برقرار نشد.\n\n'
            '⚠️ دلایل احتمالی:\n'
            '۱. دامنه تلگرام در اینترنت شما فیلتر است؛ لطفاً فیلترشکن خود را متصل نمایید.\n'
            '۲. مرورگر کروم اجازه درخواست مستقیم بین سایتی را نمی‌دهد. برای حل قطعی:\n'
            '   - یا پروژه را با دستور زیر در کروم اجرا کنید:\n'
            '     flutter run -d chrome --web-browser-flag "--disable-web-security"\n'
            '   - یا وب‌سرور داخلی را اجرا کنید: dart bin/server.dart\n'
            '   - یا به راحتی متن پیام‌ها را کپی کرده و در تب «استخراج از متن کپی‌شده» قرار دهید.\n'
            '${lastError != null ? "جزئیات فنی: $lastError" : ""}',
          );
        }

        final document = html_parser.parse(response.body);

        // استخراج عنوان و تصویر کانال
        if (channelTitle == null) {
          final titleElem = document.querySelector('.tgme_channel_info_header_title span') ??
              document.querySelector('.tgme_channel_info_header_title');
          channelTitle = titleElem?.text.trim();

          final avatarImg = document.querySelector('.tgme_page_photo_image img');
          channelAvatar = avatarImg?.attributes['src'];
        }

        // دریافت پیام‌ها
        final messageWraps = document.querySelectorAll('.tgme_widget_message_wrap');
        if (messageWraps.isEmpty) {
          final notFoundElem = document.querySelector('.tgme_page_description');
          if (notFoundElem != null && notFoundElem.text.contains('not exist')) {
            throw Exception('کانالی با آیدی @$username یافت نشد یا دسترسی عمومی ندارد.');
          }
          break;
        }

        int newOldestId = -1;

        for (final wrap in messageWraps.reversed) {
          if (totalScanned >= targetMessageCount) break;

          final msgNode = wrap.querySelector('.tgme_widget_message');
          final dataPost = msgNode?.attributes['data-post'];
          String? messageId;
          if (dataPost != null && dataPost.contains('/')) {
            messageId = dataPost.split('/').last;
            final intId = int.tryParse(messageId);
            if (intId != null) {
              if (newOldestId == -1 || intId < newOldestId) {
                newOldestId = intId;
              }
            }
          }

          DateTime? messageDate;
          final timeNode = wrap.querySelector('time.time');
          final datetimeAttr = timeNode?.attributes['datetime'];
          if (datetimeAttr != null) {
            messageDate = DateTime.tryParse(datetimeAttr);
          }

          final textNode = wrap.querySelector('.tgme_widget_message_text');
          final rawHtml = textNode?.innerHtml ?? '';

          final configsInMsg = V2RayParser.extractFromText(
            rawHtml,
            messageId: messageId,
            date: messageDate,
          );

          for (final cfg in configsInMsg) {
            if (!seenRawConfigs.contains(cfg.raw)) {
              seenRawConfigs.add(cfg.raw);
              collectedConfigs.add(cfg);
            }
          }

          totalScanned++;
        }

        if (newOldestId == -1 || newOldestId == oldestMessageId) {
          break;
        }

        oldestMessageId = newOldestId;
      }
    } finally {
      if (shouldCloseClient) {
        activeClient.close();
      }
    }

    onProgress?.call(
      totalScanned,
      targetMessageCount,
      'استخراج به پایان رسید. $totalScanned پیام بررسی و ${collectedConfigs.length} کانفیگ پیدا شد.',
    );

    return ExtractionResult(
      channelUsername: username,
      channelTitle: channelTitle ?? '@$username',
      channelAvatarUrl: channelAvatar,
      totalMessagesScanned: totalScanned,
      configs: collectedConfigs,
      extractedAt: DateTime.now(),
    );
  }
}
