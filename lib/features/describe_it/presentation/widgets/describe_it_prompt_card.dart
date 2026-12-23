import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Maps a Firebase Describe It object path to the bundled app asset when present.
String? describeItLocalAssetForUrl(String imageUrl) {
  final decoded = Uri.decodeComponent(imageUrl);
  final marker = 'describe-it/';
  final idx = decoded.indexOf(marker);
  if (idx < 0) return null;
  var relative = decoded.substring(idx + marker.length);
  final query = relative.indexOf('?');
  if (query >= 0) relative = relative.substring(0, query);
  if (relative.isEmpty) return null;
  return 'assets/images/describe_it/$relative';
}

/// Cream 4:3 stand-in while a Describe It scene loads (or fails).
class DescribeItImagePlaceholder extends StatelessWidget {
  const DescribeItImagePlaceholder({super.key});

  static const asset = 'assets/images/describe_it/game_icon.webp';

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF4EFE6),
      child: Center(
        child: Image.asset(
          asset,
          width: 72,
          height: 72,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.image_outlined,
            size: 48,
            color: AppColors.mutedGray,
          ),
        ),
      ),
    );
  }
}

/// Loads scene art from Firebase Storage (bytes → [MemoryImage]).
///
/// Fetches with a bare [Dio] client (no API auth headers) so mobile/desktop
/// do not depend on browser CORS, and debug builds can surface failures.
class DescribeItSceneImage extends StatefulWidget {
  const DescribeItSceneImage({
    super.key,
    required this.imageUrl,
    this.debugLabel,
  });

  final String imageUrl;
  final String? debugLabel;

  /// Fills the shared scene cache so cards render without a loading flash.
  static Future<bool> prefetch(String imageUrl) async {
    final url = imageUrl.trim();
    if (url.isEmpty) return false;
    final cache = _DescribeItSceneImageState._cache;
    if (cache.containsKey(url)) return true;

    final localAsset = describeItLocalAssetForUrl(url);
    if (localAsset != null) {
      try {
        final bytes = (await rootBundle.load(localAsset)).buffer.asUint8List();
        if (bytes.isNotEmpty) {
          cache[url] = bytes;
          return true;
        }
      } catch (_) {
        // Fall through to network.
      }
    }

    try {
      final response =
          await _DescribeItSceneImageState._dio.get<List<int>>(url);
      final code = response.statusCode ?? 0;
      final raw = response.data;
      if (code < 200 || code >= 300 || raw == null || raw.isEmpty) return false;
      cache[url] = Uint8List.fromList(raw);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  State<DescribeItSceneImage> createState() => _DescribeItSceneImageState();
}

class _DescribeItSceneImageState extends State<DescribeItSceneImage> {
  static final Map<String, Uint8List> _cache = {};
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      responseType: ResponseType.bytes,
      validateStatus: (_) => true,
    ),
  );

  bool _loading = false;
  String? _error;
  int? _bytes;
  int? _statusCode;
  Uint8List? _data;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant DescribeItSceneImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl.trim() != widget.imageUrl.trim()) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final url = widget.imageUrl.trim();
    if (url.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'empty imageUrl';
        _bytes = null;
        _statusCode = null;
        _data = null;
      });
      return;
    }

    final cached = _cache[url];
    if (cached != null) {
      setState(() {
        _loading = false;
        _error = null;
        _bytes = cached.length;
        _statusCode = 200;
        _data = cached;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _bytes = null;
      _statusCode = null;
      _data = null;
    });

    final localAsset = describeItLocalAssetForUrl(url);
    if (localAsset != null) {
      try {
        final data = await rootBundle.load(localAsset);
        final bytes = data.buffer.asUint8List();
        if (!mounted) return;
        if (bytes.isNotEmpty) {
          _cache[url] = bytes;
          setState(() {
            _loading = false;
            _statusCode = 200;
            _bytes = bytes.length;
            _error = null;
            _data = bytes;
          });
          return;
        }
      } catch (_) {
        // Fall through to network.
      }
    }

    try {
      final response = await _dio.get<List<int>>(url);
      if (!mounted) return;
      final code = response.statusCode ?? 0;
      final raw = response.data;
      final bytes = raw == null ? null : Uint8List.fromList(raw);
      if (code < 200 || code >= 300) {
        setState(() {
          _loading = false;
          _statusCode = code;
          _bytes = bytes?.length;
          _error = 'HTTP $code';
          _data = null;
        });
        return;
      }
      if (bytes == null || bytes.isEmpty) {
        setState(() {
          _loading = false;
          _statusCode = code;
          _bytes = bytes?.length ?? 0;
          _error = 'empty body';
          _data = null;
        });
        return;
      }
      _cache[url] = bytes;
      setState(() {
        _loading = false;
        _statusCode = code;
        _bytes = bytes.length;
        _error = null;
        _data = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _statusCode = null;
        _bytes = null;
        _error = e.toString();
        _data = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl.trim();
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_data != null)
              Image.memory(
                _data!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) {
                  return const DescribeItImagePlaceholder();
                },
              )
            else
              const DescribeItImagePlaceholder(),
            if (_loading)
              const ColoredBox(
                color: Color(0x66F4EFE6),
                child: Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              ),
            if (kDebugMode)
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: _DescribeItImageDebugBadge(
                  label: widget.debugLabel,
                  url: url,
                  loading: _loading,
                  error: _error,
                  statusCode: _statusCode,
                  bytes: _bytes,
                  onRetry: _load,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DescribeItImageDebugBadge extends StatelessWidget {
  const _DescribeItImageDebugBadge({
    required this.label,
    required this.url,
    required this.loading,
    required this.error,
    required this.statusCode,
    required this.bytes,
    required this.onRetry,
  });

  final String? label;
  final String url;
  final bool loading;
  final String? error;
  final int? statusCode;
  final int? bytes;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ok = error == null && !loading && bytes != null && bytes! > 0;
    final status = loading
        ? 'loading…'
        : ok
            ? 'ok ${statusCode ?? 200} · ${bytes}B'
            : 'fail ${error ?? 'unknown'}';
    final shortUrl = url.length <= 64 ? url : '${url.substring(0, 61)}…';

    return Material(
      color: Colors.black.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () async {
          final text = [
            if ((label ?? '').isNotEmpty) 'item: $label',
            'url: $url',
            'status: $status',
          ].join('\n');
          await Clipboard.setData(ClipboardData(text: text));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Copied Describe It image debug'),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 1),
            ),
          );
        },
        onLongPress: onRetry,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: DefaultTextStyle(
            style: AppTheme.latin(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.25,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'DBG image${(label ?? '').isEmpty ? '' : ' · $label'}',
                  style: AppTheme.latin(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: ok
                        ? const Color(0xFF9BE7A0)
                        : loading
                            ? AppColors.bananaYellow
                            : const Color(0xFFFF8A80),
                  ),
                ),
                Text(status),
                if (url.isNotEmpty) Text(shortUrl),
                const Text('tap copy · long-press retry'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DescribeItPromptCard extends StatelessWidget {
  const DescribeItPromptCard({
    super.key,
    required this.imageUrl,
    required this.promptTh,
    required this.answerEn,
    required this.isCorrect,
    required this.isWrong,
    this.debugLabel,
    this.answerTh,
    this.hintEn,
    this.questionEn,
    this.onReplayQuestion,
    this.softError,
    this.helperChoices = const [],
    this.onHelperTap,
  });

  final String imageUrl;
  final String? debugLabel;
  final String promptTh;
  final String answerEn;
  final String? answerTh;
  final bool isCorrect;
  final bool isWrong;
  final String? hintEn;
  final String? questionEn;
  final VoidCallback? onReplayQuestion;
  final String? softError;
  final List<String> helperChoices;
  final ValueChanged<String>? onHelperTap;

  static const _navy = Color(0xFF1E3A5F);
  static const _wrongRed = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    final showAnswer = isCorrect || isWrong;
    final hint = hintEn?.trim() ?? '';
    final question = questionEn?.trim() ?? '';
    final idleCue =
        question.isNotEmpty ? 'Answer the question' : 'Describe the picture';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DescribeItSceneImage(
            imageUrl: imageUrl,
            debugLabel: debugLabel,
          ),
          const SizedBox(height: 14),
          Text(
            promptTh,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _navy,
              height: 1.3,
            ),
          ),
          if (question.isNotEmpty && onReplayQuestion != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onReplayQuestion,
              icon: const Icon(Icons.volume_up, size: 18),
              label: Text('Play question', style: AppTheme.thai()),
            ),
          ],
          if (!showAnswer && hint.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              hint,
              key: const Key('describe-it-hint'),
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _navy,
                height: 1.2,
              ),
            ),
          ],
          if (!showAnswer && helperChoices.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final choice in helperChoices)
                  _HelperChip(
                    label: choice,
                    onTap:
                        onHelperTap == null ? null : () => onHelperTap!(choice),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Container(
            width: 48,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.bananaYellow,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            showAnswer ? answerEn : idleCue,
            key: showAnswer ? const Key('describe-it-answer-en') : null,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: showAnswer ? 18 : 14,
              fontWeight: FontWeight.w800,
              color: isCorrect
                  ? AppColors.accentGreen
                  : isWrong
                      ? _wrongRed
                      : AppColors.mutedGray,
            ),
          ),
          if (showAnswer && (answerTh ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              answerTh!.trim(),
              key: const Key('describe-it-answer-th'),
              textAlign: TextAlign.center,
              style: AppTheme.thai(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
                height: 1.25,
              ),
            ),
          ],
          if (softError != null && softError!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              softError!,
              textAlign: TextAlign.center,
              style: AppTheme.thai(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HelperChip extends StatelessWidget {
  const _HelperChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  static const _navy = Color(0xFF1E3A5F);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF1F5F9),
      shape: StadiumBorder(
        side: BorderSide(color: _navy.withValues(alpha: 0.18)),
      ),
      child: InkWell(
        key: Key('describe-it-helper-$label'),
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.volume_up_rounded,
                  size: 15, color: _navy.withValues(alpha: 0.7)),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTheme.latin(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
