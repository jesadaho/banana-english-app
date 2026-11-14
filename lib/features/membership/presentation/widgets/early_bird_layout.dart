import 'package:flutter/material.dart';

import '../../domain/presale_config.dart';
import '../membership_theme.dart';
import 'membership_comparison_table.dart';

/// Shared layout for screens 01 (offer) and 06 (purchase): scrolling card +
/// copy + perks, with a fixed gradient footer.
class EarlyBirdLayout extends StatefulWidget {
  const EarlyBirdLayout({
    super.key,
    required this.config,
    required this.invite,
    required this.title,
    required this.subtitle,
    required this.footer,
    required this.onClose,
    this.footerHeight = 188,
    this.trailing,
    this.hideWhenScrolled,
  });

  final PresaleConfig config;
  final String invite;
  final String title;
  final String subtitle;
  final List<Widget> footer;
  final VoidCallback onClose;

  /// Bottom scroll padding so content clears the footer (mock: 188 / 145).
  final double footerHeight;

  /// Extra content under the perks table.
  final Widget? trailing;

  /// Footer widget hidden once the user scrolls (mock `.is-scrolled`).
  final Widget? hideWhenScrolled;

  @override
  State<EarlyBirdLayout> createState() => _EarlyBirdLayoutState();
}

class _EarlyBirdLayoutState extends State<EarlyBirdLayout> {
  final _scroll = ScrollController();
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final next = _scroll.offset > 16;
      if (next != _scrolled) setState(() => _scrolled = next);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final c = widget.config;
    return Scaffold(
      backgroundColor: MembershipColors.background,
      body: DecoratedBox(
        decoration: membershipBackground(MembershipPalette.proMax),
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(
                      20, 0, 20, widget.footerHeight + bottomInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 36,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _CloseButton(onTap: widget.onClose),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 2, 0, 4),
                        child: SizedBox(
                          height: 240,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFF7AF27)
                                      .withValues(alpha: 0.12),
                                  blurRadius: 44,
                                  spreadRadius: -12,
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/membership/early_bird_card.webp',
                              fit: BoxFit.contain,
                              semanticLabel:
                                  'บัตร Banana English Pro Max Early Bird Edition สีดำทอง',
                            ),
                          ),
                        ),
                      ),
                      Text(widget.invite,
                          textAlign: TextAlign.center,
                          style: membershipText(10,
                              weight: FontWeight.w700,
                              color: MembershipColors.earlyInvite,
                              letterSpacing: 1.2)),
                      const SizedBox(height: 7),
                      Text(widget.title,
                          textAlign: TextAlign.center,
                          style: membershipText(22,
                              weight: FontWeight.w700, height: 1.35)),
                      const SizedBox(height: 2),
                      Text('Banana Pro Max',
                          textAlign: TextAlign.center,
                          style: membershipText(27,
                              weight: FontWeight.w700,
                              color: MembershipColors.earlyProduct,
                              height: 1.2)),
                      const SizedBox(height: 10),
                      Text(widget.subtitle,
                          textAlign: TextAlign.center,
                          style: membershipText(12,
                              color: MembershipColors.earlySub, height: 1.5)),
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(
                            text: '฿${c.priceThb} ',
                            style: membershipText(47,
                                weight: FontWeight.w700,
                                color: MembershipColors.earlyPrice,
                                height: 1.15),
                          ),
                          TextSpan(
                            text: '/ ปี',
                            style: membershipText(15,
                                color: const Color(0xFFF3EAD4)),
                          ),
                        ]),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 3),
                      Text('เฉลี่ยเพียง ฿${c.monthlyText}/เดือน',
                          textAlign: TextAlign.center,
                          style: membershipText(12,
                              color: const Color(0xFFBFC0C7))),
                      const SizedBox(height: 12),
                      const MembershipComparisonTable(
                        plan: MembershipPlan.proMax,
                        earlyBird: true,
                      ),
                      if (widget.trailing != null) widget.trailing!,
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(20, 24, 20, 20 + bottomInset),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        MembershipColors.background.withValues(alpha: 0),
                        MembershipColors.background,
                      ],
                      stops: const [0, 0.12],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...widget.footer,
                      if (widget.hideWhenScrolled != null)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 180),
                          child: _scrolled
                              ? const SizedBox(width: double.infinity)
                              : widget.hideWhenScrolled!,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'ปิด',
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Center(
            child: Text('×',
                style: membershipText(23, color: MembershipColors.text)),
          ),
        ),
      ),
    );
  }
}

/// `.fine` footnote.
class MembershipFine extends StatelessWidget {
  const MembershipFine(this.text, {super.key, this.top = 9});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Text(text,
          textAlign: TextAlign.center,
          style:
              membershipText(9, color: const Color(0xFFA0A1AB), height: 1.5)),
    );
  }
}

/// `.secondary` text button.
class MembershipSecondaryButton extends StatelessWidget {
  const MembershipSecondaryButton(
      {super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        minimumSize: const Size.fromHeight(36),
        foregroundColor: MembershipColors.secondary,
      ),
      child: Text(label,
          style: membershipText(12, color: MembershipColors.secondary)),
    );
  }
}
