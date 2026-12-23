import 'package:flutter/material.dart';

import '../../core/config/content_locale.dart';
import '../../core/theme/app_theme.dart';
import '../ui_v2/presentation/ui_v2_chrome.dart';

/// The white popup card at the bottom, with its close button.
class ConversationStartCard extends StatelessWidget {
  const ConversationStartCard({
    super.key,
    required this.child,
    required this.onClose,
    required this.closeLabel,
  });

  final Widget child;
  final VoidCallback onClose;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 34, 22, 14),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.topCenter,
                  child: SizedBox(width: double.infinity, child: child),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  onPressed: onClose,
                  tooltip: closeLabel,
                  icon: const Icon(Icons.close_rounded, size: 22),
                  color: UiV2Colors.muted,
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// While the mission is loading.
class ConversationStartWaiting extends StatelessWidget {
  const ConversationStartWaiting({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 168,
      child: Center(
        child: SizedBox.square(
          dimension: 26,
          child: CircularProgressIndicator(
              strokeWidth: 3, color: Color(0xFFC98A00)),
        ),
      ),
    );
  }
}

/// A small second choice under the start button.
class ConversationStartLink {
  const ConversationStartLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Title, one line of goal, and the button that shows what it costs.
class ConversationStartDetails extends StatelessWidget {
  const ConversationStartDetails({
    super.key,
    required this.locale,
    required this.title,
    required this.goal,
    required this.cost,
    required this.onStart,
    this.badge,
    this.busy = false,
    this.links = const [],
  });

  final ContentLocale locale;
  final String title;
  final String goal;
  final int cost;
  final VoidCallback onStart;
  final String? badge;
  final bool busy;
  final List<ConversationStartLink> links;

  @override
  Widget build(BuildContext context) {
    final text = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (badge != null) ...[
          Text(
            badge!,
            style: text(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: UiV2Colors.gold,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text(
            fontSize: 24,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: UiV2Colors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          goal,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text(
            fontSize: 15,
            height: 1.45,
            color: UiV2Colors.muted,
          ),
        ),
        const SizedBox(height: 18),
        UiV2PrimaryButton(
          label: ContentLocaleResolver.openingStartLabel(locale),
          cost: cost,
          enabled: !busy,
          onPressed: onStart,
          textStyle: text,
        ),
        if (links.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final link in links)
                TextButton.icon(
                  onPressed: busy ? null : link.onTap,
                  icon: Icon(link.icon, size: 18),
                  label: Text(link.label),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: const Color(0xFF6B5543),
                    textStyle: text(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// In the details' place when the conversation did not load.
class ConversationStartError extends StatelessWidget {
  const ConversationStartError({
    super.key,
    required this.locale,
    required this.onRetry,
  });

  final ContentLocale locale;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final text = en ? AppTheme.latin : AppTheme.thai;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          en ? "Couldn't load this mission" : 'โหลดภารกิจไม่สำเร็จ',
          textAlign: TextAlign.center,
          style: text(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: UiV2Colors.ink,
          ),
        ),
        const SizedBox(height: 16),
        UiV2PrimaryButton(
          label: en ? 'Try again' : 'ลองใหม่',
          onPressed: onRetry,
          textStyle: text,
        ),
      ],
    );
  }
}
