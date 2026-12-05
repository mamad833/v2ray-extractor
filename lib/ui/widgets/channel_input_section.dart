import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class ChannelInputSection extends StatelessWidget {
  final TextEditingController controller;
  final int selectedMessageCount;
  final ValueChanged<int> onMessageCountChanged;
  final VoidCallback onSubmit;
  final bool isLoading;

  const ChannelInputSection({
    super.key,
    required this.controller,
    required this.selectedMessageCount,
    required this.onMessageCountChanged,
    required this.onSubmit,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // هدر بخش با چیدمان ریسپانسیو
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: AppTheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'کانال تلگرام هدف',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'آیدی یا لینک کانال عمومی تلگرام را وارد کنید',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // فیلد ورودی آیدی چنل
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                return TextField(
                  controller: controller,
                  enabled: !isLoading,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    hintText: 'e.g. @v2ray_configs or t.me/s/my_channel',
                    prefixIcon: const Icon(Icons.alternate_email_rounded, color: AppTheme.textSecondary, size: 20),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 14 : 20,
                      vertical: isMobile ? 12 : 16,
                    ),
                    suffixIcon: value.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18, color: AppTheme.textSecondary),
                            onPressed: isLoading ? null : () => controller.clear(),
                          )
                        : null,
                  ),
                  onSubmitted: (_) {
                    if (!isLoading) onSubmit();
                  },
                );
              },
            ),
            const SizedBox(height: 16),

            // انتخاب تعداد پیام‌های اسکن (پیش‌فرض ۵۰)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                const Text(
                  'تعداد پیام‌ها:',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                ...[20, 50, 100, 150].map((count) {
                  final isSelected = selectedMessageCount == count;
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: isLoading ? null : () => onMessageCountChanged(count),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12 : 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary.withOpacity(0.18)
                              : AppTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? AppTheme.primary : AppTheme.border,
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected) ...[
                              const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 5),
                            ],
                            Text(
                              '$count پیام',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: isMobile ? 12 : 13,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
            const SizedBox(height: 20),

            // دکمه شروع استخراج
            ElevatedButton(
              onPressed: isLoading ? null : onSubmit,
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: isMobile ? 14 : 16),
              ),
              child: isLoading
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'در حال دریافت و اسکن پیام‌ها...',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bolt_rounded, size: 20),
                        SizedBox(width: 6),
                        Text('شروع استخراج کانفیگ‌ها'),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
