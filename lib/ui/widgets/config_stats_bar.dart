import 'package:flutter/material.dart';
import '../../models/extraction_result.dart';
import '../../models/v2ray_config.dart';
import '../../theme/app_theme.dart';
import 'protocol_filter_bar.dart';

class ConfigStatsBar extends StatelessWidget {
  final ExtractionResult result;
  final V2RayProtocol? selectedFilter;
  final ValueChanged<V2RayProtocol?> onFilterChanged;
  final VoidCallback onDownloadTxt;
  final VoidCallback onCopyAll;
  final bool showFilters;

  const ConfigStatsBar({
    super.key,
    required this.result,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onDownloadTxt,
    required this.onCopyAll,
    this.showFilters = true,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 14.0 : 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // مشخصات چنل و خلاصه کانفیگ‌ها
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primary.withOpacity(0.2),
                  radius: isMobile ? 18 : 22,
                  child: result.channelAvatarUrl != null
                      ? ClipOval(
                          child: Image.network(
                            result.channelAvatarUrl!,
                            width: isMobile ? 36 : 44,
                            height: isMobile ? 36 : 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.telegram,
                              color: AppTheme.primary,
                              size: 24,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.telegram,
                          color: AppTheme.primary,
                          size: 24,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.channelTitle ?? '@${result.channelUsername}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isMobile ? 15 : 17,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${result.totalConfigs} کانفیگ از ${result.totalMessagesScanned} پیام اخیر',
                        style: TextStyle(
                          fontSize: isMobile ? 12 : 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(color: AppTheme.border, height: 24),

            // دکمه‌های عملیاتی
            if (isMobile) ...[
              ElevatedButton.icon(
                onPressed: onDownloadTxt,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('دانلود فایل تکست (.txt)'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onCopyAll,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.copy_all_rounded, size: 18),
                label: const Text('کپی همه کانفیگ‌ها'),
              ),
            ] else ...[
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: onCopyAll,
                    icon: const Icon(Icons.copy_all_rounded, size: 18),
                    label: const Text('کپی همه کانفیگ‌ها'),
                  ),
                  ElevatedButton.icon(
                    onPressed: onDownloadTxt,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                    ),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('دانلود فایل تکست (.txt)'),
                  ),
                ],
              ),
            ],

            if (showFilters) ...[
              const SizedBox(height: 14),
              ProtocolFilterBar(
                result: result,
                selectedFilter: selectedFilter,
                onFilterChanged: onFilterChanged,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
