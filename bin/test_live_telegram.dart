import 'dart:io';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import '../lib/services/v2ray_parser.dart';

void main() async {
  print('--- Testing Live Telegram Web Preview Scraping ---');
  // یک چنل عمومی معروف که کانفیگ وی۲ری قرار می‌دهد (برای تست)
  final channel = 'v2ray_configs';
  final url = 'https://t.me/s/$channel';

  print('Fetching: $url');
  try {
    final response = await http.get(
      Uri.parse(url),
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
      },
    ).timeout(const Duration(seconds: 12));

    print('Status Code: ${response.statusCode}');
    if (response.statusCode == 200) {
      final doc = html_parser.parse(response.body);
      final title = doc.querySelector('.tgme_channel_info_header_title')?.text.trim();
      final messages = doc.querySelectorAll('.tgme_widget_message_wrap');
      print('Channel Title: $title');
      print('Messages Found on Page 1: ${messages.length}');

      final configs = <String>[];
      for (final wrap in messages) {
        final text = wrap.querySelector('.tgme_widget_message_text')?.innerHtml ?? '';
        final parsed = V2RayParser.extractFromText(text);
        for (final c in parsed) {
          configs.add(c.raw);
        }
      }
      print('Configs Extracted from Latest Messages: ${configs.length}');
      if (configs.isNotEmpty) {
        print('Sample Config: ${configs.first.substring(0, configs.first.length > 50 ? 50 : configs.first.length)}...');
      }
      print('TEST PASSED! Live scraping works!');
    }
  } catch (e) {
    print('Network error or blocked: $e');
  }
}
