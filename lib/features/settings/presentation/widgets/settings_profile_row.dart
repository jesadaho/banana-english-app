import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar.dart';

/// Small profile row at the top of Settings (replaces the big profile card,
/// which now lives on the Edit profile page). Tap → Edit profile.
class SettingsProfileRow extends StatelessWidget {
  const SettingsProfileRow({
    super.key,
    required this.userName,
    required this.locale,
    required this.onTap,
  });

  final String userName;
  final ContentLocale locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              const UserAvatar(size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      english ? 'Edit name and character' : 'แก้ชื่อและตัวละคร',
                      style: textStyle(fontSize: 12, color: AppColors.mutedGray),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.mutedGray),
            ],
          ),
        ),
      ),
    );
  }
}
