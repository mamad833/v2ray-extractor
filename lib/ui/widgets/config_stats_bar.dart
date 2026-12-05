import 'package:flutter/material.dart';
import '../../models/extraction_result.dart';
import '../../models/v2ray_config.dart';
import '../../theme/app_theme.dart';

class ConfigStatsBar extends StatelessWidget {
  final ExtractionResult result;
  final V2RayProtocol? selectedFilter;
  final ValueChanged<V2RayProtocol?> onFilterChanged;
  final VoidCallback onDownloadTxt;
  final VoidCallback onCopyAll;

  const ConfigStatsBar({
    super.key,
    required this.result,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onDownloadTxt,
    required this.onCopyAll,
  });

  @override
  Widget build(BuildContext context) {
    final stats = result.protocolStats;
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

            // دکمه‌های عملیاتی (به صورت ستونی در موبایل و سطری در دسکتاپ)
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
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: onCopyAll,
                    icon: const Icon(Icons.copy_all_rounded, size: 18),
                    label: const Text('کپی همه کانفیگ‌ها'),
                  ),
                  const SizedBox(width: 10),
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
            const SizedBox(height: 14),

            // چیپ‌های فیلتر بر اساس پروتکل (با اسکرول افقی نرم)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      'همه (${result.totalConfigs})',
                      style: TextStyle(fontSize: isMobile ? 11 : 12),
                    ),
                    selected: selectedFilter == null,
                    onSelected: (_) => onFilterChanged(null),
                  ),
                  const SizedBox(width: 6),
                  ...stats.entries.map((entry) {
                    final protocol = entry.key;
                    final count = entry.value;
                    final isSelected = selectedFilter == protocol;

                    final dummyConfig = V2RayConfig(
                      raw: '',
                      protocol: protocol,
                      name: '',
                    );

                    return Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: FilterChip(
                        visualDensity: VisualDensity.compact,
                        avatar: CircleAvatar(
                          backgroundColor: Color(dummyConfig.protocolColorValue),
                          radius: 4,
                        ),
                        label: Text(
                          '${dummyConfig.protocolLabel} ($count)',
                          style: TextStyle(fontSize: isMobile ? 11 : 12),
                        ),
                        selected: isSelected,
                        onSelected: (_) => onFilterChanged(isSelected ? null : protocol),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
