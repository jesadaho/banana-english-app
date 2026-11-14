enum ChatCharacterState {
  idle,

  /// Mic pressed — stopping audio / opening recorder (orange).
  preparingMic,
  listening,
  thinking,
  preparingSpeech,
  speaking,
}
