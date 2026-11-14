import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';

class TeacherGreetingCard extends StatelessWidget {
  const TeacherGreetingCard({
    super.key,
    required this.userName,
    this.greetingMessage,
  });

  final String userName;
  final String? greetingMessage;

  @override
  Widget build(BuildContext context) {
    final message = greetingMessage ??
        'สวัสดีครับพี่$userName วันนี้ด่านสั่งกาแฟพร้อมแล้วนะ แวะมาเก็บกล้วยกัน!';

    return FlatCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('💬', style: AppTheme.emoji(18)),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'ครูพี่บีทักทาย',
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.landingBrown,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '"$message"',
            style: AppTheme.thai(
              fontSize: 15,
              height: 1.5,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
