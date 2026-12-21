import 'package:dio/dio.dart';

import '../../core/config/runtime_keys.dart';
import '../../core/config/secure_secret.dart';

class ApiConfigRepository {
  ApiConfigRepository(this._dio);

  final Dio _dio;

  Future<RuntimeKeys> fetchKeys() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v2/config/app');
      final data = response.data!;
      return RuntimeKeys(
        groqApiKey: data['groqApiKey'] as String?,
        groqKeyId: data['groqKeyId'] as String?,
        sttFallback: data['sttFallback'] as String?,
        sttProvider: data['sttProvider'] as String?,
        deepinfraApiKey: data['deepinfraApiKey'] as String?,
        deepinfraModel: data['deepinfraModel'] as String?,
        openrouterApiKey: data['openrouterApiKey'] as String?,
        openrouterModel: data['openrouterModel'] as String?,
        togetherApiKey: data['togetherApiKey'] as String?,
        togetherModel: data['togetherModel'] as String?,
        defaultTtsMode: data['defaultTtsMode'] as String?,
        geminiTtsKey: _secretOrNull(data['geminiApiKey'] as String?),
        geminiTtsModel: data['geminiTtsModel'] as String?,
        geminiTtsFallbackModels: data['geminiTtsFallbackModels'] as String?,
        geminiTtsVoice: data['geminiTtsVoice'] as String?,
        cloudTtsKey: _secretOrNull(data['cloudTtsApiKey'] as String?),
        cloudTtsModel: data['cloudTtsModel'] as String?,
        cloudTtsVoice: data['cloudTtsVoice'] as String?,
        cloudTtsProjectId: data['cloudTtsProjectId'] as String?,
        cloudTtsTokenEnabled: data['cloudTtsTokenEnabled'] == true,
      );
    } catch (_) {
      final response = await _dio.get<Map<String, dynamic>>('/api/v2/config/keys');
      final data = response.data!;
      return RuntimeKeys(
        groqApiKey: data['groqApiKey'] as String?,
        groqKeyId: data['groqKeyId'] as String?,
        sttFallback: data['sttFallback'] as String?,
        sttProvider: data['sttProvider'] as String?,
        deepinfraApiKey: data['deepinfraApiKey'] as String?,
        deepinfraModel: data['deepinfraModel'] as String?,
        openrouterApiKey: data['openrouterApiKey'] as String?,
        openrouterModel: data['openrouterModel'] as String?,
        togetherApiKey: data['togetherApiKey'] as String?,
        togetherModel: data['togetherModel'] as String?,
      );
    }
  }

  SecureSecret? _secretOrNull(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return SecureSecret.fromString(value);
  }
}
