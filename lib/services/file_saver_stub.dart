import 'dart:io';

/// پیاده‌سازی دانلود فایل برای پلتفرم‌های غیروب (دسکتاپ و موبایل)
Future<void> saveTextFile({
  required String fileName,
  required String content,
}) async {
  try {
    final file = File(fileName);
    await file.writeAsString(content);
  } catch (e) {
    // ignore
  }
}
