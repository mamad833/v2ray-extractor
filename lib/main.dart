import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'ui/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const V2RayExtractorApp());
}

class V2RayExtractorApp extends StatelessWidget {
  const V2RayExtractorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'V2Ray Telegram Web Extractor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomePage(),
      ),
    );
  }
}
