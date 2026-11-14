import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../learn/data/foundation_path_providers.dart';

/// Reusable See & Say information-task mini-game (calendar / ticket / class card).
class InfoTaskScreen extends ConsumerStatefulWidget {
  const InfoTaskScreen({super.key, required this.poolId});

  final String poolId;

  @override
  ConsumerState<InfoTaskScreen> createState() => _InfoTaskScreenState();
}

class _InfoTaskScreenState extends ConsumerState<InfoTaskScreen> {
  bool _loading = true;
  String? _error;
  String? _title;
  String? _introTh;
  List<_InfoTaskItem> _items = const [];
  int _index = 0;
  int _correct = 0;
  int _firstAttemptCorrect = 0;
  int _assisted = 0;
  bool _showTranscript = false;
  bool _usedAssistThisItem = false;
  String? _selectedId;
  bool _answered = false;
  bool _finishing = false;
  bool _speaking = false;
  int _speakGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      try {
        await dio.post<void>('/mini-games/info-task/${widget.poolId}/start');
        await ref.refresh(userProfileProvider.future);
      } on DioException catch (e) {
        if (!mounted) return;
        setState(() => _loading = false);
        if (e.response?.statusCode == 400) {
          unawaited(showOutOfBananasSheet(context, cost: 1));
          if (context.canPop()) context.pop();
          return;
        }
        rethrow;
      }
      final res = await dio.get<Map<String, dynamic>>(
        '/mini-games/info-task/${widget.poolId}/deal',
      );
      final data = res.data ?? {};
      final items = (data['items'] as List<dynamic>? ?? [])
          .map((e) => _InfoTaskItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _title = data['title'] as String? ?? widget.poolId;
        _introTh = data['introTh'] as String?;
        _items = items;
        _loading = false;
      });
      if (items.isNotEmpty && items.first.sourceMode == 'audio') {
        // ignore: unawaited_futures
        _playSource(items.first.sourceContent);
      }
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message ?? e.toString();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  _InfoTaskItem get _current => _items[_index];

  Future<void> _playSource(String text) async {
    if (text.trim().isEmpty) return;
    _speakGeneration++;
    await ref.read(ttsServiceProvider).stop();
    await ref.read(audioPlaybackServiceProvider).stop();
    final generation = _speakGeneration;
    if (!mounted) return;
    setState(() => _speaking = true);
    try {
      final ttsMode = ref.read(ttsModeProvider);
      await ref.read(ttsServiceProvider).speakHybrid(
        text,
        switchLanguages: ttsMode == TtsMode.deviceAuto,
        onComplete: () {
          if (generation != _speakGeneration || !mounted) return;
          setState(() => _speaking = false);
        },
      );
    } catch (e) {
      debugPrint('Info task TTS failed: $e');
      if (mounted && generation == _speakGeneration) {
        setState(() => _speaking = false);
      }
    }
  }

  void _revealTranscript() {
    if (_showTranscript) return;
    setState(() {
      _showTranscript = true;
      _usedAssistThisItem = true;
    });
  }

  void _pick(String optionId) {
    if (_answered) return;
    final ok = optionId == _current.correctOptionId;
    setState(() {
      _selectedId = optionId;
      _answered = true;
      if (ok) {
        _correct += 1;
        if (!_usedAssistThisItem) {
          _firstAttemptCorrect += 1;
        } else {
          _assisted += 1;
        }
      }
    });
  }

  Future<void> _next() async {
    if (_index + 1 >= _items.length) {
      await _finish();
      return;
    }
    setState(() {
      _index += 1;
      _selectedId = null;
      _answered = false;
      _showTranscript = false;
      _usedAssistThisItem = false;
    });
    if (_current.sourceMode == 'audio') {
      // ignore: unawaited_futures
      _playSource(_current.sourceContent);
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    try {
      await ref.read(miniGameRepositoryProvider).complete(
            widget.poolId,
            correctCount: _correct,
            totalCount: _items.length,
          );
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      debugPrint('Info task complete failed: $e');
    }
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        title: Text(_title ?? 'See & Say', style: AppTheme.thai(fontSize: 18)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: AppTheme.thai()))
              : _items.isEmpty
                  ? Center(child: Text('No items', style: AppTheme.thai()))
                  : Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_index == 0 && (_introTh ?? '').isNotEmpty) ...[
                            Text(_introTh!, style: AppTheme.thai(fontSize: 14)),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          Text(
                            '${_index + 1}/${_items.length}'
                            '${_firstAttemptCorrect + _assisted > 0 ? ' · $_correct correct' : ''}',
                            style: AppTheme.thai(color: AppColors.mutedGray),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: _current.sourceMode == 'audio'
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        '🔊 Listen',
                                        style: AppTheme.thai(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _playSource(_current.sourceContent),
                                        icon: Icon(
                                          _speaking
                                              ? Icons.stop_circle_outlined
                                              : Icons.volume_up,
                                        ),
                                        label: Text(
                                          _speaking ? 'Playing…' : 'Play again',
                                          style: AppTheme.thai(),
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    _current.sourceContent,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(_current.taskTh,
                              style: AppTheme.thai(fontSize: 16)),
                          if (_current.sourceMode == 'audio') ...[
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                              onPressed: _revealTranscript,
                              child: Text(
                                _showTranscript
                                    ? 'Transcript shown'
                                    : 'Show transcript',
                                style: AppTheme.thai(),
                              ),
                            ),
                            if (_showTranscript &&
                                (_current.transcriptEn ?? '').isNotEmpty)
                              Text(
                                _current.transcriptEn!,
                                style: AppTheme.latin(fontSize: 15),
                              ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          for (final opt in _current.options)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: OutlinedButton(
                                onPressed:
                                    _answered ? null : () => _pick(opt.id),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: _answered &&
                                          opt.id == _current.correctOptionId
                                      ? Colors.green.shade50
                                      : _answered && opt.id == _selectedId
                                          ? Colors.red.shade50
                                          : Colors.white,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(opt.label),
                                ),
                              ),
                            ),
                          if (_answered) ...[
                            Text(
                              _current.explanationTh,
                              style: AppTheme.thai(fontSize: 14),
                            ),
                            const Spacer(),
                            FilledButton(
                              onPressed: _finishing ? null : _next,
                              child: Text(
                                _index + 1 >= _items.length ? 'Done' : 'Next',
                                style: AppTheme.thai(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
    );
  }
}

class _InfoTaskItem {
  _InfoTaskItem({
    required this.id,
    required this.sourceMode,
    required this.sourceContent,
    required this.taskTh,
    required this.options,
    required this.correctOptionId,
    required this.explanationTh,
    this.transcriptEn,
  });

  final String id;
  final String sourceMode;
  final String sourceContent;
  final String taskTh;
  final List<_InfoTaskOption> options;
  final String correctOptionId;
  final String explanationTh;
  final String? transcriptEn;

  factory _InfoTaskItem.fromJson(Map<String, dynamic> json) {
    return _InfoTaskItem(
      id: json['id'] as String? ?? '',
      sourceMode: json['sourceMode'] as String? ?? 'text',
      sourceContent: json['sourceContent'] as String? ?? '',
      taskTh: json['taskTh'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? [])
          .map((e) => _InfoTaskOption.fromJson(e as Map<String, dynamic>))
          .toList(),
      correctOptionId: json['correctOptionId'] as String? ?? '',
      explanationTh: json['explanationTh'] as String? ?? '',
      transcriptEn: json['transcriptEn'] as String?,
    );
  }
}

class _InfoTaskOption {
  _InfoTaskOption({required this.id, required this.label});

  final String id;
  final String label;

  factory _InfoTaskOption.fromJson(Map<String, dynamic> json) =>
      _InfoTaskOption(
        id: json['id'] as String? ?? '',
        label: json['label'] as String? ?? '',
      );
}
