import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'tts_text_tokenizer.dart';

class OpenAiTtsService {
  OpenAiTtsService(this._dio);

  final Dio _dio;

  Future<List<Uint8List>> synthesizeText(String text) async {
    if (text.trim().isEmpty) return [];

    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v2/tts/synthesize',
      data: {
        'segments': [
          {'text': text},
        ],
      },
    );

    return _decodeClips(response.data?['clips'] as List<dynamic>? ?? []);
  }

  Stream<Uint8List> synthesizeTextStream(String text) async* {
    if (text.trim().isEmpty) return;

    final response = await _dio.post<ResponseBody>(
      '/api/v2/tts/synthesize-stream',
      data: {
        'segments': [
          {'text': text},
        ],
      },
      options: Options(
        responseType: ResponseType.stream,
        receiveTimeout: const Duration(seconds: 120),
      ),
    );

    final stream = response.data?.stream;
    if (stream == null) return;

    var buffer = '';
    await for (final chunk in utf8.decoder.bind(stream)) {
      buffer += chunk;
      final lines = buffer.split('\n');
      buffer = lines.removeLast();

      for (final line in lines) {
        final clip = _decodeStreamLine(line);
        if (clip != null) {
          yield clip;
        }
      }
    }

    if (buffer.trim().isNotEmpty) {
      final clip = _decodeStreamLine(buffer);
      if (clip != null) {
        yield clip;
      }
    }
  }

  Future<List<Uint8List>> synthesizeSegments(List<TtsSegment> segments) async {
    if (segments.isEmpty) return [];
    return synthesizeText(segments.map((segment) => segment.text).join(' '));
  }

  Uint8List? _decodeStreamLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;

    final json = jsonDecode(trimmed) as Map<String, dynamic>;
    if (json.containsKey('error')) {
      throw DioException(
        requestOptions: RequestOptions(path: '/api/v2/tts/synthesize-stream'),
        message: json['error']?.toString(),
      );
    }

    final base64 = json['audioBase64'] as String?;
    if (base64 == null || base64.isEmpty) return null;
    return base64Decode(base64);
  }

  List<Uint8List> _decodeClips(List<dynamic> clips) {
    return clips.map((clip) {
      final base64 = (clip as Map<String, dynamic>)['audioBase64'] as String;
      return base64Decode(base64);
    }).toList(growable: false);
  }
}
