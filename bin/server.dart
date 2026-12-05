import 'dart:io';

/// یک وب‌سرور و پروکسی ساده محلی بر پایه استاندارد dart:io (بدون نیاز به هیچ پکیج اضافی)
/// برای کسانی که می‌خواهند برنامه را کاملاً لوکال و بدون هیچ پروکسی شخص ثالثی اجرا کنند.
void main(List<String> args) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '8080') ?? 8080;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  print('====================================================');
  print(' V2Ray Telegram Local Proxy & Server is running!');
  print(' Address: http://localhost:$port');
  print('====================================================');

  await for (HttpRequest request in server) {
    _handleRequest(request);
  }
}

Future<void> _handleRequest(HttpRequest request) async {
  // اضافه کردن هدرهای CORS به کلیه پاسخ‌ها
  request.response.headers.add('Access-Control-Allow-Origin', '*');
  request.response.headers.add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  request.response.headers.add('Access-Control-Allow-Headers', '*');

  if (request.method == 'OPTIONS') {
    request.response.statusCode = HttpStatus.ok;
    await request.response.close();
    return;
  }

  final path = request.uri.path;

  // اندپوئینت پروکسی برای دریافت محتوای تلگرام وب
  // مثال: /proxy?url=https://t.me/s/channel_name
  if (path == '/proxy') {
    final targetUrl = request.uri.queryParameters['url'];
    if (targetUrl == null || targetUrl.isEmpty) {
      request.response.statusCode = HttpStatus.badRequest;
      request.response.write('Missing "url" parameter');
      await request.response.close();
      return;
    }

    try {
      final client = HttpClient();
      client.findProxy = HttpClient.findProxyFromEnvironment;
      final targetUri = Uri.parse(targetUrl);
      final clientReq = await client.getUrl(targetUri);
      clientReq.headers.add(
        'User-Agent',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
      );
      final clientRes = await clientReq.close();

      request.response.statusCode = clientRes.statusCode;
      request.response.headers.contentType = ContentType.html;
      await clientRes.pipe(request.response);
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.write('Error proxying request: $e');
      await request.response.close();
    }
    return;
  }

  // سرویس فایل‌های استاتیک وب (در صورت بیلد شدن پروژه در پوشه build/web)
  final staticFile = File('build/web${path == '/' ? '/index.html' : path}');
  if (await staticFile.exists()) {
    final mimeType = _getMimeType(staticFile.path);
    request.response.headers.contentType = ContentType.parse(mimeType);
    await staticFile.openRead().pipe(request.response);
    return;
  }

  request.response.statusCode = HttpStatus.ok;
  request.response.headers.contentType = ContentType.html;
  request.response.write('''
<!DOCTYPE html>
<html lang="fa" dir="rtl">
<head><meta charset="utf-8"><title>V2Ray Server</title></head>
<body style="font-family:sans-serif;background:#0d1117;color:#fff;text-align:center;padding:50px;">
  <h2>سرور محلی V2Ray فعال است</h2>
  <p>برای مشاهده وب‌اپلیکیشن، پروژه را با دستور <code>flutter run -d chrome</code> اجرا کنید.</p>
</body>
</html>
''');
  await request.response.close();
}

String _getMimeType(String path) {
  if (path.endsWith('.html')) return 'text/html';
  if (path.endsWith('.js')) return 'application/javascript';
  if (path.endsWith('.css')) return 'text/css';
  if (path.endsWith('.json')) return 'application/json';
  if (path.endsWith('.png')) return 'image/png';
  if (path.endsWith('.svg')) return 'image/svg+xml';
  return 'text/plain';
}
