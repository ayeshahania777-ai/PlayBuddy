import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import 'notification_provider.dart';

class SessionProvider extends ChangeNotifier {
  final _api = ApiService();
  List<SessionModel> _sessions = [];
  List<SessionModel> _myChats = [];
  List<ParticipantModel> _participants = [];
  List<MessageModel> _messages = [];
  bool _loading = false;
  String? _error;
  String? _sportFilter;
  String? _cityFilter;
  String? _skillFilter;

  List<SessionModel> get sessions => _sessions;
  List<SessionModel> get myChats => _myChats;
  List<ParticipantModel> get participants => _participants;
  List<MessageModel> get messages => _messages;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchSessions(
      {String? sport, String? city, String? skill}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _sessions = await _api.getSessions(
        sport: sport ?? _sportFilter,
        city: city ?? _cityFilter,
        skillLevel: skill ?? _skillFilter,
      );
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> fetchMyChats() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _myChats = await _api.getMyChats();
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setFilter({String? sport, String? city, String? skill}) {
    _sportFilter = sport;
    _cityFilter = city;
    _skillFilter = skill;
    fetchSessions();
  }

  void clearFilters() {
    _sportFilter = null;
    _cityFilter = null;
    _skillFilter = null;
    fetchSessions();
  }

  Future<SessionModel?> createSession({
    required String title,
    required String sport,
    String? description,
    String? city,
    String? location,
    required DateTime dateTime,
    int maxPlayers = 10,
    String skillLevel = 'beginner',
  }) async {
    _error = null;
    try {
      final s = await _api.createSession(
        title: title,
        sport: sport,
        description: description,
        city: city,
        location: location,
        dateTime: dateTime.toIso8601String(),
        maxPlayers: maxPlayers,
        skillLevel: skillLevel,
      );
      _sessions.insert(0, s);
      notifyListeners();
      return s;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return null;
    }
  }

  Future<void> fetchParticipants(int sessionId) async {
    try {
      _participants = await _api.getParticipants(sessionId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> joinSession(int sessionId) async {
    try {
      await _api.joinSession(sessionId);
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> updateParticipantStatus(
      int sessionId, int userId, String status) async {
    try {
      await _api.updateParticipantStatus(sessionId, userId, status);
      await fetchParticipants(sessionId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> fetchMessages(int sessionId) async {
    try {
      _messages = await _api.getMessages(sessionId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> sendMessage(int sessionId, String content) async {
    try {
      final msg = await _api.sendMessage(sessionId, content);
      _messages.add(msg);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> completeSession(int sessionId) async {
    try {
      await _api.completeSession(sessionId);
      await fetchSessions();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }
}
