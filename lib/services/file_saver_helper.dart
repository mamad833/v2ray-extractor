import 'file_saver_stub.dart'
    if (dart.library.html) 'file_saver_web.dart' as platform_file_saver;

/// تابع همه‌منظوره جهت ذخیره و دانلود فایل متنی در پلتفرم وب و دسکتاپ
class FileSaverHelper {
  static Future<void> downloadTextFile({
    required String fileName,
    required String content,
  }) async {
    await platform_file_saver.saveTextFile(
      fileName: fileName,
      content: content,
    );
  }
}
