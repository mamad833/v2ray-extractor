import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v2ray_telegram_extractor/main.dart';

void main() {
  testWidgets('HomePage renders and extracts configs in offline paste tab', (tester) async {
    await tester.pumpWidget(const V2RayExtractorApp());

    // بررسی عنوان و تب‌ها
    expect(find.text('V2Ray Telegram Web Extractor'), findsOneWidget);
    expect(find.text('استخراج مستقیم از آیدی چنل'), findsOneWidget);
    expect(find.text('استخراج از متن کپی‌شده (آفلاین)'), findsOneWidget);

    // بررسی وجود گزینه‌های تعداد پیام در تب اول
    expect(find.text('50 پیام'), findsOneWidget);
    expect(find.text('شروع استخراج کانفیگ‌ها'), findsOneWidget);

    // سوییچ به تب استخراج آفلاین
    await tester.tap(find.text('استخراج از متن کپی‌شده (آفلاین)'));
    await tester.pumpAndSettle();

    expect(find.text('استخراج کانفیگ‌ها از متن'), findsOneWidget);

    // وارد کردن یک کانفیگ نمونه و زدن دکمه استخراج
    await tester.enterText(
      find.byType(TextField).first,
      'vless://a1b2c3d4-e5f6-7890-abcd-ef1234567890@1.2.3.4:443#Test-Widget-Node',
    );
    await tester.tap(find.text('استخراج کانفیگ‌ها از متن'));
    await tester.pumpAndSettle();

    // بررسی نمایش نتیجه و دکمه دانلود
    expect(find.text('دانلود فایل تکست (.txt)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Test-Widget-Node'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Test-Widget-Node'), findsOneWidget);
  });
}
