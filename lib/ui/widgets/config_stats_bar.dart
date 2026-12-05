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
                  _buildFilterPill(
                    label: 'همه (${result.totalConfigs})',
                    isSelected: selectedFilter == null,
                    isMobile: isMobile,
                    onTap: () => onFilterChanged(null),
                  ),
                  const SizedBox(width: 8),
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
                      padding: const EdgeInsets.only(left: 8.0),
                      child: _buildFilterPill(
                        label: '${dummyConfig.protocolLabel} ($count)',
                        dotColor: Color(dummyConfig.protocolColorValue),
                        isSelected: isSelected,
                        isMobile: isMobile,
                        onTap: () => onFilterChanged(isSelected ? null : protocol),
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

  Widget _buildFilterPill({
    required String label,
    Color? dotColor,
    required bool isSelected,
    required bool isMobile,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 11 : 13,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primary.withOpacity(0.18) : AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppTheme.primary : AppTheme.border,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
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
  }
}
