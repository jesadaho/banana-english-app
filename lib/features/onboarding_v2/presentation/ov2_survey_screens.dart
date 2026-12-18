import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../../settings/domain/default_avatars.dart';
import '../data/onboarding_v2_actions.dart';
import '../domain/onboarding_v2_state.dart';
import '../domain/onboarding_version.dart';
import 'widgets/ov2_motion.dart';
import 'widgets/ov2_widgets.dart';

void _back(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

// ─── 02 · Name (1/3) ────────────────────────────────────────────────────────

class Ov2NameScreen extends ConsumerStatefulWidget {
  const Ov2NameScreen({super.key});

  @override
  ConsumerState<Ov2NameScreen> createState() => _Ov2NameScreenState();
}

class _Ov2NameScreenState extends ConsumerState<Ov2NameScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focus;
  Timer? _focusTimer;

  /// Free characters only — no locks or prices during onboarding.
  late final List<DefaultAvatar> _avatars = DefaultAvatars.all
      .where((a) => a.isFree && !a.hidden)
      .toList(growable: false);
  late final PageController _pages;
  late int _avatarIndex;

  @override
  void initState() {
    super.initState();
    final picked = ref.read(onboardingV2Provider).avatarId ??
        ref.read(avatarIdProvider);
    final start = _avatars.indexWhere((a) => a.id == picked);
    _avatarIndex = start < 0 ? 0 : start;
    _pages = PageController(
      initialPage: _avatarIndex,
      viewportFraction: 0.36,
    );
    _focus = FocusNode();
    _controller = TextEditingController(
      text: ref.read(onboardingV2Provider).displayName,
    )..addListener(() => setState(() {}));
    OnboardingV2Actions.logStep(ref, 'name');
    _focusTimer = Timer(Ov2Motion.focusAfterTransition, () {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _focus.dispose();
    _controller.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    // Kept in memory only: saving the name to prefs marks onboarding done.
    final notifier = ref.read(onboardingV2Provider.notifier);
    notifier.setName(name);
    final avatarId = _avatars[_avatarIndex].id;
    notifier.setAvatar(avatarId);
    if (!ref.read(onboardingV2Provider).preview) {
      unawaited(ref.read(avatarIdProvider.notifier).setAvatarId(avatarId));
      unawaited(
        ref
            .read(userRepositoryProvider)
            .selectAvatar(avatarId)
            .then<void>((_) {}, onError: (Object _) {}),
      );
    }
    FocusScope.of(context).unfocus();
    context.push(OnboardingV2Routes.aboutYou);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final hasName = _controller.text.trim().isNotEmpty;
    return Ov2Scaffold(
      step: 1,
      onBack: () => _back(context, '/welcome'),
      scrollBody: false,
      body: Builder(
        builder: (context) {
          final m = Ov2Scale.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Ov2Title(ContentLocaleResolver.ov2NameTitle(locale)),
              SizedBox(height: m(14)),
              // LINE-style picker: swipe, center one is the choice.
              Ov2Enter(
                delay: Ov2Motion.contentDelay,
                duration: Ov2Motion.content,
                translateY: Ov2Motion.contentDy,
                child: _AvatarCarousel(
                  avatars: _avatars,
                  controller: _pages,
                  size: m(100),
                  english: ContentLocaleResolver.isEnglish(locale),
                  onChanged: (i) {
                    AppHaptics.selection();
                    setState(() => _avatarIndex = i);
                  },
                ),
              ),
              SizedBox(height: m(14)),
              Ov2Enter(
                delay: Ov2Motion.contentDelay,
                duration: Ov2Motion.content,
                translateY: Ov2Motion.contentDy,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: false,
                  maxLength: AppConstants.displayNameMaxLength,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.words,
                  onSubmitted: (_) => _next(),
                  style: m.text(Ov2Text.label).copyWith(
                    fontSize: m(14),
                    fontWeight: FontWeight.w400,
                  ),
                  decoration: InputDecoration(
                    hintText: ContentLocaleResolver.ov2NameHint(locale),
                    hintStyle: m.text(Ov2Text.body).copyWith(fontSize: m(14)),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: m(15),
                      vertical: m(14),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(m(13)),
                      borderSide:
                          const BorderSide(color: Ov2Colors.fieldBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(m(13)),
                      borderSide: const BorderSide(
                        color: Ov2Colors.yellow,
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          );
        },
      ),
      bottom: Ov2PrimaryButton(
        label: ContentLocaleResolver.ov2ContinueCta(locale),
        onPressed: hasName ? _next : null,
      ),
    );
  }
}

class _AvatarCarousel extends StatelessWidget {
  const _AvatarCarousel({
    required this.avatars,
    required this.controller,
    required this.size,
    required this.english,
    required this.onChanged,
  });

  final List<DefaultAvatar> avatars;
  final PageController controller;
  final double size;
  final bool english;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size * 1.12,
      child: PageView.builder(
        controller: controller,
        itemCount: avatars.length,
        onPageChanged: onChanged,
        itemBuilder: (context, index) {
          return AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final page = controller.hasClients &&
                      controller.position.haveDimensions
                  ? controller.page ?? controller.initialPage.toDouble()
                  : controller.initialPage.toDouble();
              final t = (page - index).abs().clamp(0.0, 1.0);
              return Opacity(
                opacity: 1 - 0.45 * t,
                child: Transform.scale(scale: 1 - 0.28 * t, child: child),
              );
            },
            child: Center(
              child: Semantics(
                button: true,
                label: avatars[index].nameFor(english: english),
                child: GestureDetector(
                  onTap: () => controller.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                  ),
                  child: CatalogAvatar(avatarId: avatars[index].id, size: size),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── 03 · About you (2/3, skippable) ────────────────────────────────────────

class Ov2AboutYouScreen extends ConsumerStatefulWidget {
  const Ov2AboutYouScreen({super.key});

  @override
  ConsumerState<Ov2AboutYouScreen> createState() => _Ov2AboutYouScreenState();
}

class _Ov2AboutYouScreenState extends ConsumerState<Ov2AboutYouScreen> {
  static const _genders = ['female', 'male', 'prefer_not_say'];
  static const _ages = ['under_18', '18_24', '25_34', '35_44', '45_plus'];

  String? _gender;
  String? _age;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(onboardingV2Provider);
    _gender = s.gender;
    _age = s.ageRange;
    OnboardingV2Actions.logStep(ref, 'about_you');
  }

  void _skip() {
    OnboardingV2Actions.logStep(ref, 'about_you_skipped');
    context.push(OnboardingV2Routes.source);
  }

  Future<void> _next() async {
    final gender = _gender;
    final age = _age;
    if (gender == null || age == null || _saving) return;
    setState(() => _saving = true);
    ref
        .read(onboardingV2Provider.notifier)
        .setAboutYou(gender: gender, ageRange: age);
    try {
      await OnboardingV2Actions.saveAboutYou(
        ref,
        gender: gender,
        ageRange: age,
      );
    } catch (e) {
      // Optional data: never block the flow on a failed save.
      debugPrint('onboarding v2 about-you save failed: $e');
    }
    if (!mounted) return;
    setState(() => _saving = false);
    context.push(OnboardingV2Routes.source);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    return Ov2Scaffold(
      step: 2,
      onBack: () => _back(context, OnboardingV2Routes.name),
      onSkip: _skip,
      skipLabel: ContentLocaleResolver.ov2Skip(locale),
      body: Builder(
        builder: (context) {
          final m = Ov2Scale.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Ov2Title(
                ContentLocaleResolver.ov2AboutYouTitle(locale),
                subtitle: ContentLocaleResolver.ov2AboutYouSubtitle(locale),
              ),
              SizedBox(height: m(18)),
              Ov2Enter(
                delay: Ov2Motion.genderTitleDelay,
                duration: Ov2Motion.sectionTitle,
                translateY: Ov2Motion.subtitleDy,
                child: Text(
                  ContentLocaleResolver.aboutYouSurveyGenderHeading(locale),
                  style: m.text(Ov2Text.heading),
                ),
              ),
              SizedBox(height: m(10)),
              Ov2ChipGrid(
                columns: 3,
                itemCount: _genders.length,
                itemBuilder: (i) => Ov2Chip(
                  label: ContentLocaleResolver.aboutYouGenderLabel(
                    _genders[i],
                    locale,
                  ),
                  selected: _gender == _genders[i],
                  enterDelay:
                      Ov2Motion.genderPillDelay + Ov2Motion.pillStagger * i,
                  onTap: () => setState(() => _gender = _genders[i]),
                ),
              ),
              SizedBox(height: m(16)),
              Ov2Enter(
                delay: Ov2Motion.ageTitleDelay,
                duration: Ov2Motion.sectionTitle,
                translateY: Ov2Motion.subtitleDy,
                child: Text(
                  ContentLocaleResolver.ov2AboutYouAgeHeading(locale),
                  style: m.text(Ov2Text.heading),
                ),
              ),
              SizedBox(height: m(10)),
              Ov2ChipGrid(
                columns: 2,
                itemCount: _ages.length,
                itemBuilder: (i) => Ov2Chip(
                  label: ContentLocaleResolver.aboutYouAgeRangeLabel(
                    _ages[i],
                    locale,
                  ),
                  selected: _age == _ages[i],
                  enterDelay:
                      Ov2Motion.agePillDelay + Ov2Motion.pillStagger * i,
                  onTap: () => setState(() => _age = _ages[i]),
                ),
              ),
            ],
          );
        },
      ),
      bottom: Ov2PrimaryButton(
        label: ContentLocaleResolver.ov2ContinueCta(locale),
        loading: _saving,
        onPressed: _gender != null && _age != null ? _next : null,
      ),
    );
  }
}

// ─── 04 · Acquisition source (3/3) ──────────────────────────────────────────

class Ov2SourceScreen extends ConsumerStatefulWidget {
  const Ov2SourceScreen({super.key});

  @override
  ConsumerState<Ov2SourceScreen> createState() => _Ov2SourceScreenState();
}

class _Ov2SourceScreenState extends ConsumerState<Ov2SourceScreen> {
  static const _sources = [
    'facebook',
    'tiktok',
    'instagram',
    'threads',
    'friend_line',
    'google',
    'app_store',
    'other',
  ];

  static const _social = {
    'facebook',
    'tiktok',
    'instagram',
    'threads',
  };

  static const _details = [
    'ad',
    'creator',
    'friend_share',
    'organic',
    'other',
  ];

  String? _source;
  String? _detail;
  bool _saving = false;

  bool get _needsDetail => _source != null && _social.contains(_source);
  bool get _canContinue =>
      _source != null && (!_needsDetail || _detail != null);

  @override
  void initState() {
    super.initState();
    _source = ref.read(onboardingV2Provider).acquisitionSource;
    OnboardingV2Actions.logStep(ref, 'source');
  }

  Future<void> _next() async {
    final source = _source;
    if (source == null || _saving) return;
    if (_needsDetail && _detail == null) return;
    setState(() => _saving = true);
    ref.read(onboardingV2Provider.notifier).setSource(source);
    try {
      await OnboardingV2Actions.saveAcquisitionSource(
        ref,
        source,
        detail: _needsDetail ? _detail : null,
      );
    } catch (e) {
      debugPrint('onboarding v2 source save failed: $e');
    }
    if (!mounted) return;
    setState(() => _saving = false);
    context.push(OnboardingV2Routes.path);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    return Ov2Scaffold(
      step: 3,
      compactStepper: true,
      onBack: () => _back(context, OnboardingV2Routes.aboutYou),
      body: Builder(
        builder: (context) {
          final m = Ov2Scale.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Ov2Title(
                ContentLocaleResolver.acquisitionSourceSurveyTitle(locale),
                subtitle:
                    ContentLocaleResolver.acquisitionSourceSurveySubtitle(
                  locale,
                ),
              ),
              SizedBox(height: m(12)),
              Ov2ChipGrid(
                columns: 1,
                itemCount: _sources.length,
                itemBuilder: (i) => Ov2Chip(
                  label: ContentLocaleResolver.acquisitionSourceOptionLabel(
                    _sources[i],
                    locale,
                  ),
                  selected: _source == _sources[i],
                  enterDelay:
                      Ov2Motion.contentDelay + Ov2Motion.cardStagger * i,
                  onTap: () => setState(() {
                    if (_source != _sources[i]) _detail = null;
                    _source = _sources[i];
                  }),
                ),
              ),
              if (_needsDetail) ...[
                SizedBox(height: m(16)),
                Text(
                  ContentLocaleResolver.acquisitionDetailSurveyTitle(locale),
                  style: m.text(Ov2Text.label).copyWith(
                    fontSize: m(14),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: m(8)),
                Ov2ChipGrid(
                  columns: 1,
                  itemCount: _details.length,
                  itemBuilder: (i) => Ov2Chip(
                    label: ContentLocaleResolver.acquisitionDetailOptionLabel(
                      _details[i],
                      locale,
                    ),
                    selected: _detail == _details[i],
                    enterDelay:
                        Ov2Motion.contentDelay + Ov2Motion.cardStagger * i,
                    onTap: () => setState(() => _detail = _details[i]),
                  ),
                ),
              ],
            ],
          );
        },
      ),
      bottom: Ov2PrimaryButton(
        label: ContentLocaleResolver.ov2ContinueCta(locale),
        loading: _saving,
        onPressed: _canContinue ? _next : null,
      ),
    );
  }
}
