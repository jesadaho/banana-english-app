import 'secure_secret.dart';

/// In-memory API keys fetched from backend on app launch (closed MVP only).
class RuntimeKeys {
  const RuntimeKeys({
    this.groqApiKey,
    this.groqKeyId,
    this.sttFallback,
    this.sttProvider,
    this.deepinfraApiKey,
    this.deepinfraModel,
    this.openrouterApiKey,
    this.openrouterModel,
    this.togetherApiKey,
    this.togetherModel,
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

  /// `together`, `deepinfra`, or `openrouter` when this build should call that host directly.
  final String? sttProvider;

  /// DeepInfra key for this launch. Also sent as the OpenRouter fallback.
  final String? deepinfraApiKey;

  /// DeepInfra Whisper model id, e.g. `openai/whisper-large-v3-turbo`.
  final String? deepinfraModel;

  /// OpenRouter key for this launch. The app pins Groq on each request.
  final String? openrouterApiKey;

  /// OpenRouter Whisper model id, e.g. `openai/whisper-large-v3-turbo`.
  final String? openrouterModel;

  /// Together key for this launch. The app calls Together before OpenRouter.
  final String? togetherApiKey;

  /// Together Whisper model id, e.g. `openai/whisper-large-v3`.
  final String? togetherModel;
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
      (deepinfraApiKey != null && deepinfraApiKey!.trim().isNotEmpty) ||
      (openrouterApiKey != null && openrouterApiKey!.trim().isNotEmpty) ||
      (togetherApiKey != null && togetherApiKey!.trim().isNotEmpty) ||
      sttFallback == 'gcp';

  bool get isGeminiTtsConfigured =>
      geminiTtsKey != null && !geminiTtsKey!.isEmpty;

  bool get isCloudTtsConfigured =>
      cloudTtsTokenEnabled || (cloudTtsKey != null && !cloudTtsKey!.isEmpty);

  static const empty = RuntimeKeys();
}
