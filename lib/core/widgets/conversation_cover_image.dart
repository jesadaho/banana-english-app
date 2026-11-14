import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../domain/simulation_display.dart';

const _conversationCoverBucket = 'banana-english-ecf11.firebasestorage.app';

/// Public URL for `conversation-covers/{simulationId}.webp`.
String conversationCoverUrl(String simulationId) {
  final id = SimulationBriefings.bannerCoverIdFor(simulationId);
  final encoded = Uri.encodeComponent('conversation-covers/$id.webp');
  return 'https://firebasestorage.googleapis.com/v0/b/$_conversationCoverBucket/o/$encoded?alt=media';
}

/// Mission cover: Firebase Storage first, bundled asset if the object is missing.
class ConversationCoverImage extends StatefulWidget {
  const ConversationCoverImage({
    super.key,
    required this.simulationId,
    this.localAsset,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.cacheWidth,
    this.filterQuality = FilterQuality.medium,
    this.width,
    this.height,
  });

  final String simulationId;
  final String? localAsset;
  final Widget fallback;
  final BoxFit fit;
  final Alignment alignment;
  final int? cacheWidth;
  final FilterQuality filterQuality;
  final double? width;
  final double? height;

  @override
  State<ConversationCoverImage> createState() => _ConversationCoverImageState();
}

class _ConversationCoverImageState extends State<ConversationCoverImage> {
  static final Map<String, Uint8List> _hits = {};
  static final Set<String> _misses = {};
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      responseType: ResponseType.bytes,
      validateStatus: (_) => true,
    ),
  );

  Uint8List? _bytes;
  bool _useLocal = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant ConversationCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.simulationId != widget.simulationId) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final id = SimulationBriefings.bannerCoverIdFor(widget.simulationId);
    final cached = _hits[id];
    if (cached != null) {
      if (!mounted) return;
      setState(() {
        _bytes = cached;
        _useLocal = false;
      });
      return;
    }
    if (_misses.contains(id)) {
      if (!mounted) return;
      setState(() {
        _bytes = null;
        _useLocal = true;
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _bytes = null;
      _useLocal = false;
    });

    try {
      final response = await _dio.get<List<int>>(conversationCoverUrl(id));
      if (!mounted) return;
      final code = response.statusCode ?? 0;
      final raw = response.data;
      if (code >= 200 && code < 300 && raw != null && raw.isNotEmpty) {
        final bytes = Uint8List.fromList(raw);
        _hits[id] = bytes;
        setState(() {
          _bytes = bytes;
          _useLocal = false;
        });
        return;
      }
    } catch (_) {
      // Fall through to the bundled asset.
    }

    _misses.add(id);
    if (!mounted) return;
    setState(() {
      _bytes = null;
      _useLocal = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: widget.fit,
        alignment: widget.alignment,
        width: widget.width,
        height: widget.height,
        cacheWidth: widget.cacheWidth,
        filterQuality: widget.filterQuality,
        gaplessPlayback: true,
      );
    }

    final local = widget.localAsset;
    // Bundled art stays visible while Storage is checked, and remains if the
    // object is missing. A Storage hit replaces it.
    if (local != null && local.isNotEmpty && (_useLocal || bytes == null)) {
      return Image.asset(
        local,
        fit: widget.fit,
        alignment: widget.alignment,
        width: widget.width,
        height: widget.height,
        cacheWidth: widget.cacheWidth,
        filterQuality: widget.filterQuality,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => widget.fallback,
      );
    }

    return widget.fallback;
  }
}
