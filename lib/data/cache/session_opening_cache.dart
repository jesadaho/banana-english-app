import '../../domain/entities/entities.dart';

class SessionOpeningCache {
  final Map<String, ChatTurn> _openings = {};
  final Map<String, TurnExchangeResponse> _simulationOpenings = {};

  void set(String sessionId, ChatTurn opening) {
    _openings[sessionId] = opening;
  }

  ChatTurn? get(String sessionId) => _openings[sessionId];

  void setSimulationOpening(String sessionId, TurnExchangeResponse opening) {
    _simulationOpenings[sessionId] = opening;
  }

  TurnExchangeResponse? getSimulationOpening(String sessionId) =>
      _simulationOpenings[sessionId];

  void remove(String sessionId) {
    _openings.remove(sessionId);
    _simulationOpenings.remove(sessionId);
  }
}
