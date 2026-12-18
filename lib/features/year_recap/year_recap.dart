import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/catalog_avatar.dart';
import '../events/data/events_repository.dart';
import '../settings/domain/default_avatars.dart';
import 'year_recap_deadline.dart';

const _assets = 'assets/images/year_recap';
const _gold = Color(0xFFF0CE87);
const _paper = Color(0xFFFFF5DD);
const _dark = Color(0xFF231D18);
const _border = Color(0xFF8D7141);
const _lightBone = Color(0xFFE8E8E8);
const _yellow = Color(0xFFFFD54A);
const _icons = ['stat-mic.png', 'stat-flame.png', 'stat-calendar.png'];
const _title = 'ที่สุดแห่งปี 2026';

@visibleForTesting
DateTime Function() yearRecapNow = DateTime.now;

/// Instant Path and Me disappear. Null hides them. While Remote Config is
/// still loading, the default deadline stays visible. Path can also be
/// closed earlier for one account.
final yearRecapHidesAtProvider = Provider<DateTime?>((ref) {
  final flags = ref.watch(featureFlagsProvider);
  if (!flags.hasValue) return yearRecapHidesAtDefault;
  return parseYearRecapHidesAt(flags.requireValue.yearRecapHidesAt);
});

bool yearRecapCampaignOpen(DateTime? hidesAt) =>
    hidesAt != null && yearRecapNow().isBefore(hidesAt);
final _thousands = RegExp(r'(\d)(?=(?:\d{3})+$)');

String _formattedCount(int value) =>
    value.toString().replaceAllMapped(_thousands, (match) => '${match[1]},');

class YearRecap {
  const YearRecap({
    required this.headline,
    required this.footer,
    required this.title,
    required this.award,
    required this.stats,
    this.displayName,
    this.avatarId,
  });

  final String headline;
  final String footer;
  final String title;
  final String award;
  final List<int> stats;
  final String? displayName;
  final String? avatarId;

  factory YearRecap.fromJson(Map<String, dynamic> data) {
    final result = data['recap'] as Map<String, dynamic>;
    final achievement = result['achievement'] as Map<String, dynamic>;
    final stats = result['stats'] as Map<String, dynamic>;
    return YearRecap(
      headline: achievement['headline'] as String,
      footer: achievement['footer'] as String,
      title: achievement['title'] as String,
      award: achievement['award'] as String,
      stats: [
        stats['speaking'] as int,
        stats['streak'] as int,
        stats['practiceDays'] as int,
      ],
      displayName: result['displayName'] as String?,
      avatarId: result['avatarId'] as String?,
    );
  }
}

final yearRecapProvider = FutureProvider.autoDispose<YearRecap?>((ref) async {
  ref.watch(anonymousUserIdProvider);
  final dio = ref.watch(dioProvider);
  try {
    final response = await dio.get<Map<String, dynamic>>('/year-recap/2026');
    return YearRecap.fromJson(response.data ?? const {});
  } on DioException catch (error) {
    if (error.response?.statusCode == 404) return null;
    rethrow;
  }
});

class YearRecapEntry extends ConsumerStatefulWidget {
  const YearRecapEntry({super.key, this.compact = false});

  final bool compact;

  @override
  ConsumerState<YearRecapEntry> createState() => _YearRecapEntryState();
}

class _YearRecapEntryState extends ConsumerState<YearRecapEntry> {
  bool _opening = false;

  @override
  Widget build(BuildContext context) {
    final recapState = ref.watch(yearRecapProvider);
    final hidesAt = ref.watch(yearRecapHidesAtProvider);
    if (!yearRecapCampaignOpen(hidesAt)) return const SizedBox.shrink();
    final loading = recapState.isLoading && !recapState.hasValue;
    final recap = recapState.valueOrNull;
    if (loading) return _EntrySkeleton(compact: widget.compact);
    if (recap == null) return const SizedBox.shrink();

    final user = ref.watch(anonymousUserIdProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    final seenKey = 'yearRecap2026Seen:$user';
    final dismissedKey = 'yearRecap2026Dismissed:$user';
    // Me stays until the campaign ends. Path hides for this account after ×.
    if (!widget.compact && (prefs.getBool(dismissedKey) ?? false)) {
      return const SizedBox.shrink();
    }
    final compact = widget.compact || (prefs.getBool(seenKey) ?? false);
    final onMe = widget.compact;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: onMe ? AppColors.white : _dark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(onMe ? 16 : 14),
          side: onMe
              ? const BorderSide(color: AppColors.cardBorder)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _opening
              ? null
              : () async {
                  setState(() => _opening = true);
                  try {
                    await showModalBottomSheet<void>(
                      context: context,
                      useRootNavigator: true,
                      isScrollControlled: true,
                      useSafeArea: false,
                      backgroundColor: _paper,
                      shape: const RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      builder: (_) => _RecapDialog(
                        recap: recap,
                        onViewed: () => prefs.setBool(seenKey, true),
                      ),
                    );
                  } finally {
                    if (mounted) setState(() => _opening = false);
                  }
                },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 52 : 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  Image.asset(
                    '$_assets/banana-trophy.png',
                    width: compact ? 30 : 46,
                    height: compact ? 30 : 46,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.compact ? 'สรุปการเรียนปี 2026' : _title,
                          style: TextStyle(
                            color: onMe ? AppColors.landingBrown : _paper,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!compact)
                          const Text('ดูสรุปของฉัน',
                              style: TextStyle(color: _paper, fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: onMe ? AppColors.mutedGray : _paper,
                  ),
                  if (!widget.compact)
                    IconButton(
                      tooltip: 'ซ่อน',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      onPressed: () async {
                        await prefs.setBool(dismissedKey, true);
                        if (mounted) setState(() {});
                      },
                      icon: const Icon(Icons.close, color: _paper, size: 18),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EntrySkeleton extends StatelessWidget {
  const _EntrySkeleton({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: _SoftPulse(
        child: Material(
          color: compact ? AppColors.white : _dark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 16 : 14),
            side: compact
                ? const BorderSide(color: AppColors.cardBorder)
                : BorderSide.none,
          ),
          child: SizedBox(
            height: compact ? 52 : 72,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _Bone(
                    width: compact ? 30 : 46,
                    height: compact ? 30 : 46,
                    radius: 12,
                    color: compact ? _lightBone : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Bone(
                          width: compact ? 120 : 148,
                          height: 14,
                          color: compact ? _lightBone : null,
                        ),
                        if (!compact) ...const [
                          SizedBox(height: 8),
                          _Bone(width: 88, height: 10),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Format {
  post(450, 'โพสต์', 'banana-english-2026.png'),
  story(640, 'สตอรี่', 'banana-english-2026-story.png');

  const _Format(this.height, this.label, this.filename);

  final double height;
  final String label;
  final String filename;
}

class _RecapDialog extends ConsumerStatefulWidget {
  const _RecapDialog({required this.recap, required this.onViewed});

  final YearRecap recap;
  final Future<bool> Function() onViewed;

  @override
  ConsumerState<_RecapDialog> createState() => _RecapDialogState();
}

class _RecapDialogState extends ConsumerState<_RecapDialog> {
  final _images = <_Format, Uint8List>{};
  _Format _format = _Format.post;
  bool _loading = false;
  bool _sharing = false;
  bool _imageFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load(_Format.post);
    });
  }

  Future<void> _load(_Format format) async {
    setState(() {
      _format = format;
      _imageFailed = false;
    });
    if (_images.containsKey(format)) return;
    setState(() => _loading = true);
    final granted = ref.read(eventAvatarsProvider)[widget.recap.avatarId ?? ''];
    try {
      final providers = <ImageProvider>[
        for (final asset in _icons) AssetImage('$_assets/$asset'),
        AssetImage(DefaultAvatars.byId(widget.recap.avatarId).assetPath),
        if (granted != null && granted.imageUrl.isNotEmpty)
          CachedNetworkImageProvider(granted.imageUrl),
      ];
      await Future.wait(providers.map((provider) => precacheImage(
            provider,
            context,
            onError: (_, __) {},
          ))).timeout(const Duration(seconds: 5), onTimeout: () => []);
      if (!mounted) return;
      final bytes = await _captureCard(context, widget.recap, format);
      if (!mounted) return;
      setState(() => _images[format] = bytes);
      if (format == _Format.post) await widget.onViewed();
    } catch (_) {
      if (mounted) setState(() => _imageFailed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _share(BuildContext buttonContext, Uint8List bytes) async {
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() => _sharing = true);
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes, mimeType: 'image/png', name: _format.filename)
          ],
          fileNameOverrides: [_format.filename],
          title: 'Banana English',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('แชร์การ์ดไม่ได้ ลองอีกครั้งนะ')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _images[_format];
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.92,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(children: [
            const SizedBox(width: 48),
            const Expanded(
                child: Text(
              _title,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700, color: _dark),
            )),
            IconButton(
              tooltip: 'ปิด',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: _dark),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: SegmentedButton<_Format>(
                segments: [
                  for (final format in _Format.values)
                    ButtonSegment(value: format, label: Text(format.label)),
                ],
                selected: {_format},
                onSelectionChanged: _loading || _sharing
                    ? null
                    : (value) => _load(value.single),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (image != null)
            Expanded(
              child: _PopupCardFrame(
                aspect: 360 / _format.height,
                child: Image.memory(
                  image,
                  fit: BoxFit.fill,
                  semanticLabel: widget.recap.headline,
                ),
              ),
            )
          else if (_imageFailed)
            TextButton(
                onPressed: () => _load(_format),
                child: const Text('สร้างรูปอีกครั้ง'))
          else
            Expanded(
              child: _PopupCardFrame(
                aspect: 360 / _format.height,
                child: const _RecapImageSkeleton(),
              ),
            ),
          if (image != null)
            Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottom),
              child: Builder(
                  builder: (buttonContext) => FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _yellow,
                          foregroundColor: _dark,
                          elevation: 0,
                          minimumSize: const Size(double.infinity, 56),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                        onPressed:
                            _sharing ? null : () => _share(buttonContext, image),
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('แชร์เลย'),
                      )),
            ),
        ],
      ),
    );
  }
}

Future<Uint8List> _captureCard(
    BuildContext context, YearRecap recap, _Format format) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  final theme = Theme.of(context);
  final boundaryKey = GlobalKey();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -400,
      top: 0,
      width: 360,
      height: format.height,
      child: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.noScaling),
        child: Theme(
          data: theme,
          child: Material(
            color: Colors.transparent,
            child: RepaintBoundary(
              key: boundaryKey,
              child:
                  _RecapArtwork(recap: recap, story: format == _Format.story),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) throw StateError('Recap card did not paint');
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Recap card PNG encoding failed');
      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    entry.remove();
    entry.dispose();
  }
}

class _RecapArtwork extends StatelessWidget {
  const _RecapArtwork({required this.recap, required this.story});

  final YearRecap recap;
  final bool story;

  @override
  Widget build(BuildContext context) {
    final defaultText = Theme.of(context).textTheme.bodyMedium!;
    final rank = RegExp(r'Top \d+%').firstMatch(recap.headline);
    final gold = recap.award == 'gold';
    const labels = ['ประโยคที่ฝึกพูด', 'วันต่อเนื่องสูงสุด', 'วันที่เข้ามาฝึก'];
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -.38),
          radius: .85,
          colors: [Color(0xFF624822), Color(0xFF30251B), Color(0xFF171513)],
          stops: [0, .52, 1],
        ),
      ),
      padding: EdgeInsets.fromLTRB(19, story ? 68 : 17, 19, story ? 56 : 15),
      child: DefaultTextStyle(
        style: defaultText.copyWith(color: _paper),
        child: Column(children: [
          const Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Banana English',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(_title, style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: gold
                        ? Border.all(color: _gold, width: 3)
                        : null,
                  ),
                  padding: const EdgeInsets.all(3),
                  child: CatalogAvatar(
                      avatarId: recap.avatarId, size: story ? 174 : 146),
                ),
                if (recap.award != 'none')
                  const Positioned(
                    top: 12,
                    right: -4,
                    child: Icon(Icons.auto_awesome_rounded,
                        color: _gold, size: 24),
                  ),
              ]),
            ),
          ),
          Text.rich(
            TextSpan(children: [
              if (rank == null)
                TextSpan(text: recap.headline)
              else ...[
                TextSpan(text: recap.headline.substring(0, rank.start)),
                TextSpan(
                    text: rank.group(0), style: const TextStyle(color: _gold)),
                TextSpan(text: recap.headline.substring(rank.end)),
              ],
            ]),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 23, height: 1.2, fontWeight: FontWeight.w700),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(recap.footer,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13)),
          SizedBox(height: story ? 24 : 15),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                    child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF30271E),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                    child: Column(children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Image.asset('$_assets/${_icons[i]}',
                              width: 19, height: 19),
                          const SizedBox(width: 3),
                          Text(_formattedCount(recap.stats[i]),
                              style: const TextStyle(
                                color: _gold,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              )),
                        ]),
                      ),
                      const SizedBox(height: 3),
                      Text(labels[i],
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11)),
                    ]),
                  ),
                )),
              ],
            ],
          ),
          const SizedBox(height: 9),
          const Divider(color: Color(0xFF3A322C), height: 10),
          Row(children: [
            Expanded(
                child: Text(
              recap.displayName ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            )),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(recap.title,
                    style: const TextStyle(color: _gold, fontSize: 12)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _PopupCardFrame extends StatelessWidget {
  const _PopupCardFrame({required this.aspect, required this.child});

  final double aspect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          var width = constraints.maxWidth;
          var height = width / aspect;
          if (height > constraints.maxHeight) {
            height = constraints.maxHeight;
            width = height * aspect;
          }
          return Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(width: width, height: height, child: child),
            ),
          );
        },
      ),
    );
  }
}

class _RecapImageSkeleton extends StatelessWidget {
  const _RecapImageSkeleton();

  @override
  Widget build(BuildContext context) {
    return const _SoftPulse(
      child: ColoredBox(
        color: _dark,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 280,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Bone(width: 132, height: 132, radius: 66),
                    SizedBox(height: 22),
                    _Bone(width: 220, height: 18),
                    SizedBox(height: 8),
                    _Bone(width: 160, height: 12),
                    SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Bone(width: 84, height: 58, radius: 11),
                        SizedBox(width: 8),
                        _Bone(width: 84, height: 58, radius: 11),
                        SizedBox(width: 8),
                        _Bone(width: 84, height: 58, radius: 11),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftPulse extends StatefulWidget {
  const _SoftPulse({required this.child});

  final Widget child;

  @override
  State<_SoftPulse> createState() => _SoftPulseState();
}

class _SoftPulseState extends State<_SoftPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final paused = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (paused) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'กำลังโหลดการ์ด',
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.55, end: 1).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({
    this.width,
    required this.height,
    this.radius = 8,
    this.color,
  });

  final double? width;
  final double height;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? const Color(0xFF3C332B),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
