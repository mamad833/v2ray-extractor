import 'package:flutter/material.dart';
import '../../models/extraction_result.dart';
import '../../models/v2ray_config.dart';
import '../../theme/app_theme.dart';

/// نوار فیلتر پروتکل‌ها با چیدمان Wrap جهت جلوگیری از مشکلات اسکرول افقی
class ProtocolFilterBar extends StatelessWidget {
  final ExtractionResult result;
  final V2RayProtocol? selectedFilter;
  final ValueChanged<V2RayProtocol?> onFilterChanged;

  const ProtocolFilterBar({
    super.key,
    required this.result,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final stats = result.protocolStats;
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildFilterPill(
          label: 'همه (${result.totalConfigs})',
          isSelected: selectedFilter == null,
          isMobile: isMobile,
          onTap: () => onFilterChanged(null),
        ),
        ...stats.entries.map((entry) {
          final protocol = entry.key;
          final count = entry.value;
          final isSelected = selectedFilter == protocol;

          final dummyConfig = V2RayConfig(
            raw: '',
            protocol: protocol,
            name: '',
          );

          return _buildFilterPill(
            label: '${dummyConfig.protocolLabel} ($count)',
            dotColor: Color(dummyConfig.protocolColorValue),
            isSelected: isSelected,
            isMobile: isMobile,
            onTap: () => onFilterChanged(isSelected ? null : protocol),
          );
        }),
      ],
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
