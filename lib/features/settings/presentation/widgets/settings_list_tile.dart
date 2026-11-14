import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class SettingsListTile extends StatelessWidget {
  const SettingsListTile({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.onDoubleTap,
    this.showChevron = true,
    this.enabled = true,
    this.locale = ContentLocale.th,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final bool showChevron;
  final bool enabled;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final layout = SettingsLayout.of(context);
    final labelColor = enabled ? AppColors.charcoal : AppColors.mutedGray;
    final valueColor = enabled ? AppColors.textBody : AppColors.mutedGray;
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        onDoubleTap: enabled ? onDoubleTap : null,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: layout.rowHeight,
          child: Row(
            children: [
              Container(
                width: layout.iconSize,
                height: layout.iconSize,
                decoration: BoxDecoration(
                  color: AppColors.settingsIconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 20,
                  color: enabled
                      ? AppColors.settingsIconForeground
                      : AppColors.mutedGray,
                ),
              ),
              SizedBox(width: layout.iconTextGap),
              Expanded(
                child: Text(
                  label,
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (value != null) ...[
                SizedBox(width: layout.valueChevronGap),
                Text(
                  value!,
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: valueColor,
                  ),
                ),
              ],
              if (showChevron) ...[
                SizedBox(width: layout.valueChevronGap),
                Icon(
                  Icons.chevron_right_rounded,
                  color: enabled ? AppColors.mutedGray : AppColors.cardBorder,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsSectionCard extends StatelessWidget {
  const SettingsSectionCard({
    super.key,
    required this.title,
    required this.titleIcon,
    required this.children,
    this.locale = ContentLocale.th,
  });

  final String title;
  final IconData titleIcon;
  final List<Widget> children;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final layout = SettingsLayout.of(context);
    final titleStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    final pad = layout.cardPadding;

    return Container(
      padding: EdgeInsets.fromLTRB(pad, pad, pad, AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                titleIcon,
                size: 18,
                color: AppColors.landingBrown.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: titleStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.landingBrown,
                ),
              ),
            ],
          ),
          SizedBox(height: layout.isCompact ? 10 : AppSpacing.sm),
          ...children,
        ],
      ),
    );
  }
}
