import 'secure_secret.dart';

/// In-memory API keys fetched from backend on app launch (closed MVP only).
class RuntimeKeys {
  const RuntimeKeys({
    this.groqApiKey,
    this.groqKeyId,
    this.sttFallback,
    this.defaultTtsMode,
    this.geminiTtsKey,
    this.geminiTtsModel,
    this.geminiTtsFallbackModels,
    this.geminiTtsVoice,
    this.cloudTtsKey,
    this.cloudTtsModel,
    this.cloudTtsVoice,
    this.cloudTtsProjectId,
    this.cloudTtsTokenEnabled = false,
  });

  /// Single Groq key assigned by the server (one per config fetch).
  final String? groqApiKey;

  /// Opaque id (`k1`) for the assigned Groq key — never the secret.
  final String? groqKeyId;

  /// When Groq cannot be issued (`gcp`), the app should use Banana STT proxy.
  final String? sttFallback;
  final String? defaultTtsMode;

  /// Gemini API key kept encrypted in memory for client-direct TTS.
  final SecureSecret? geminiTtsKey;

  /// Primary TTS model (single id — older clients use this as-is).
  final String? geminiTtsModel;

  /// Optional comma/semicolon-separated fallback TTS models (newer clients).
  final String? geminiTtsFallbackModels;

  final String? geminiTtsVoice;

  /// Google Cloud API key for client-direct Cloud Text-to-Speech (legacy).
  final SecureSecret? cloudTtsKey;

  /// Cloud TTS model id, e.g. `gemini-2.5-flash-tts`.
  final String? cloudTtsModel;

  /// Cloud Gemini TTS speaker name, e.g. `Sadachbia`.
  final String? cloudTtsVoice;

  /// Optional GCP project id (`x-goog-user-project`) for Bearer token calls.
  final String? cloudTtsProjectId;

  /// When true, client mints short-lived OAuth via `GET /api/tts/cloud-token`.
  final bool cloudTtsTokenEnabled;

  bool get isSttConfigured =>
      (groqApiKey != null && groqApiKey!.trim().isNotEmpty) ||
      sttFallback == 'gcp';

  bool get isGeminiTtsConfigured =>
      geminiTtsKey != null && !geminiTtsKey!.isEmpty;

  bool get isCloudTtsConfigured =>
      cloudTtsTokenEnabled || (cloudTtsKey != null && !cloudTtsKey!.isEmpty);

  static const empty = RuntimeKeys();
}
