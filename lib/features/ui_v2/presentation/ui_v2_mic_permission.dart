import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import 'ui_v2_chrome.dart';

class UiV2MicPermissionBody extends StatelessWidget {
  const UiV2MicPermissionBody({
    super.key,
    required this.locale,
    required this.permanentlyDenied,
    required this.checking,
    required this.onBack,
    required this.onAllow,
    required this.onOpenSettings,
  });

  final ContentLocale locale;
  final bool permanentlyDenied;
  final bool checking;
  final VoidCallback onBack;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    return ColoredBox(
      color: UiV2Colors.page,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  color: UiV2Colors.ink,
                ),
              ),
            ),
            const SizedBox(height: 34),
            SizedBox(
              width: 210,
              height: 210,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6F5FC),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -6,
                    height: 202,
                    child: ClipPath(
                      clipper: const _MicTeacherClipper(),
                      child: Image.asset(
                        'assets/images/ui_v2/teacher-bust.png',
                        fit: BoxFit.fitHeight,
                        alignment: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: UiV2Colors.yellow,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(
                            color: UiV2Colors.page,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.mic_none_rounded,
                        size: 36,
                        color: UiV2Colors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 26, 30, 0),
              child: Column(
                children: [
                  Text(
                    ContentLocaleResolver.uiV2MicTitle(locale),
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: UiV2Colors.ink,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ContentLocaleResolver.uiV2MicBody(locale),
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 16,
                      color: UiV2Colors.muted,
                    ),
                  ),
                  if (permanentlyDenied) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: UiV2Colors.warnBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ContentLocaleResolver.uiV2MicDenied(locale),
                        textAlign: TextAlign.center,
                        style: textStyle(
                          fontSize: 14,
                          color: UiV2Colors.warnFg,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Column(
                children: [
                  UiV2PrimaryButton(
                    label: permanentlyDenied
                        ? ContentLocaleResolver.micPermissionOpenSettingsCta(
                            locale,
                          )
                        : ContentLocaleResolver.uiV2MicAllow(locale),
                    enabled: !checking,
                    textStyle: textStyle,
                    onPressed: checking
                        ? null
                        : (permanentlyDenied ? onOpenSettings : onAllow),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: onBack,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      ContentLocaleResolver.micPermissionBackCta(locale),
                      style: textStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: UiV2Colors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MicTeacherClipper extends CustomClipper<Path> {
  const _MicTeacherClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width / 2, size.height - 105 + 6),
          radius: 105,
        ),
      );
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
