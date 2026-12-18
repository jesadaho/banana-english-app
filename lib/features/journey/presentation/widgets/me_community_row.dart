import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// LINE Open Chat entry on Me — the Settings community card's icon, title
/// and link, as one row (no description). Hidden when Remote Config turns LINE off.
class MeCommunityRow extends ConsumerWidget {
  const MeCommunityRow({super.key});

  static const _lineOpenChatAsset = 'assets/images/settings/line_open_chat.webp';

  Future<void> _open(BuildContext context, ContentLocale locale) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final launched = await launchUrl(
        Uri.parse(AppConstants.communityLineUrl),
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
      throw Exception('launchUrl returned false');
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsCommunityOpenFailed(error, locale),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled =
        ref.watch(featureFlagsProvider).valueOrNull?.lineOpenChatEnabled ?? true;
    if (!enabled) return const SizedBox.shrink();
    final locale = ref.watch(contentLocaleProvider);
    final textStyle =
        ContentLocaleResolver.isEnglish(locale) ? AppTheme.latin : AppTheme.thai;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(context, locale),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  _lineOpenChatAsset,
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ContentLocaleResolver.settingsCommunityTitle(locale),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.lineOpenChatGreen,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
