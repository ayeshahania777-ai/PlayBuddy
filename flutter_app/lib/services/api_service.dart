import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/models.dart';
import '../utils/constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final _storage = const FlutterSecureStorage();
  static const _tokenKey = 'auth_token';
  String? _token;

  Future<void> init() async {
    _token = await _storage.read(key: _tokenKey);
  }

  Future<String?> getToken() async {
    if (_token != null) return _token;
    _token = await _storage.read(key: _tokenKey);
    return _token;
  }

  Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  void _logRequest(String method, String path, {dynamic body}) {
    developer.log('--> $method $path', name: 'API');
    if (body != null) developer.log('Body: $body', name: 'API');
  }

  void _logResponse(http.Response res) {
    developer.log('<-- ${res.statusCode} ${res.request?.url.path}',
        name: 'API');
    developer.log('Response: ${res.body}', name: 'API');
  }

  Future<dynamic> _get(String path) async {
    _logRequest('GET', path);
    try {
      final res = await http
          .get(
            Uri.parse('${AppConstants.baseUrl}$path'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 30));
      _logResponse(res);
      _checkStatus(res);
      return jsonDecode(res.body);
    } catch (e) {
      developer.log('Error GET $path: $e', name: 'API', error: e);
      if (e is ApiException) rethrow;
      throw ApiException('Network error: Timeout or connection failed.', 500);
    }
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    _logRequest('POST', path, body: body);
    try {
      final res = await http
          .post(
            Uri.parse('${AppConstants.baseUrl}$path'),
            headers: await _headers(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      _logResponse(res);
      _checkStatus(res);
      return jsonDecode(res.body);
    } catch (e) {
      developer.log('Error POST $path: $e', name: 'API', error: e);
      if (e is ApiException) rethrow;
      throw ApiException('Network error: Timeout or connection failed.', 500);
    }
  }

  Future<dynamic> _put(String path, Map<String, dynamic> body) async {
    _logRequest('PUT', path, body: body);
    try {
      final res = await http
          .put(
            Uri.parse('${AppConstants.baseUrl}$path'),
            headers: await _headers(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      _logResponse(res);
      _checkStatus(res);
      if (res.statusCode == 204) return null;
      return jsonDecode(res.body);
    } catch (e) {
      developer.log('Error PUT $path: $e', name: 'API', error: e);
      if (e is ApiException) rethrow;
      throw ApiException('Network error: Timeout or connection failed.', 500);
    }
  }

  Future<void> _delete(String path) async {
    _logRequest('DELETE', path);
    try {
      final res = await http
          .delete(
            Uri.parse('${AppConstants.baseUrl}$path'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 30));
      _logResponse(res);
      _checkStatus(res);
    } catch (e) {
      developer.log('Error DELETE $path: $e', name: 'API', error: e);
      if (e is ApiException) rethrow;
      throw ApiException('Network error: Timeout or connection failed.', 500);
    }
  }

  void _checkStatus(http.Response res) {
    if (res.statusCode >= 400) {
      final body = jsonDecode(res.body);
      throw ApiException(
          body['detail'] ?? 'Something went wrong', res.statusCode);
    }
  }

  // ── AUTH ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> register({
    required String name,
    String? lastName,
    required String email,
    required String password,
    String? phone,
    int? age,
    String? gender,
    String? city,
    String? addressArea,
    String? addressStreet,
    String? addressState,
    String? addressCountry,
    String? availability,
    String? preferredSports,
    String skillLevel = 'beginner',
  }) async {
    final data = await _post('/auth/register', {
      'name': name,
      'email': email,
      'password': password,
      if (lastName != null) 'last_name': lastName,
      if (phone != null) 'phone': phone,
      if (age != null) 'age': age,
      if (gender != null) 'gender': gender,
      if (city != null) 'city': city,
      if (addressArea != null) 'address_area': addressArea,
      if (addressStreet != null) 'address_street': addressStreet,
      if (addressState != null) 'address_state': addressState,
      if (addressCountry != null) 'address_country': addressCountry,
      if (availability != null) 'availability': availability,
      if (preferredSports != null) 'preferred_sports': preferredSports,
      'skill_level': skillLevel,
    });
    await saveToken(data['token']);
    return data;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data =
        await _post('/auth/login', {'email': email, 'password': password});
    await saveToken(data['token']);
    return data;
  }

  Future<void> logout() => clearToken();

  // ── USERS ─────────────────────────────────────────────────────────────────

  Future<UserModel> getMe() async {
    final data = await _get('/users/me');
    return UserModel.fromJson(data);
  }

  Future<UserModel> getUser(int userId) async {
    final data = await _get('/users/$userId');
    return UserModel.fromJson(data);
  }

  Future<UserModel> updateProfile(Map<String, dynamic> updates) async {
    final data = await _put('/users/me', updates);
    return UserModel.fromJson(data);
  }

  Future<String> uploadAvatar(String filePath) async {
    _logRequest('POST', '/users/me/avatar (Multipart)');
    try {
      var request = http.MultipartRequest(
          'POST', Uri.parse('${AppConstants.baseUrl}/users/me/avatar'));
      request.headers.addAll(await _headers());
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      var res = await request.send().timeout(const Duration(seconds: 30));
      var responseBody = await res.stream.bytesToString();
      if (res.statusCode >= 400) {
        throw ApiException('Failed to upload image', res.statusCode);
      }
      final data = jsonDecode(responseBody);
      return data['avatar_url'];
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: Timeout or connection failed.', 500);
    }
  }

  Future<List<UserModel>> getMatchSuggestions() async {
    final data = await _get('/users/match/suggestions') as List;
    return data.map((e) => UserModel.fromJson(e)).toList();
  }

  Future<List<UserModel>> searchUsers(String query) async {
    final data = await _get('/users/search?q=$query') as List;
    return data.map((e) => UserModel.fromJson(e)).toList();
  }

  Future<List<UserModel>> getBuddies([String? query]) async {
    final data =
        await _get('/users/me/buddies${query != null ? '?q=$query' : ''}');
    return (data as List).map((x) => UserModel.fromJson(x)).toList();
  }

  Future<void> sendBuddyRequest(int userId) async {
    await _post('/buddy/request/$userId', {});
  }

  Future<void> acceptBuddyRequest(int requestId) async {
    await _post('/buddy/accept/$requestId', {});
  }

  Future<void> rejectBuddyRequest(int requestId) async {
    await _post('/buddy/reject/$requestId', {});
  }

  Future<List<dynamic>> getBuddyRequests() async {
    final data = await _get('/buddy/requests');
    return data as List<dynamic>;
  }

  Future<String> getBuddyStatus(int userId) async {
    final data = await _get('/buddy/status/$userId');
    return (data as Map<String, dynamic>)['status'] as String;
  }

  // ── SESSIONS ──────────────────────────────────────────────────────────────

  Future<List<SessionModel>> getSessions(
      {String? sport, String? city, String? skillLevel}) async {
    final params = <String, String>{};
    if (sport != null) params['sport'] = sport;
    if (city != null) params['city'] = city;
    if (skillLevel != null) params['skill_level'] = skillLevel;
    final query = params.isNotEmpty
        ? '?' + params.entries.map((e) => '${e.key}=${e.value}').join('&')
        : '';
    final data = await _get('/sessions$query') as List;
    return data.map((e) => SessionModel.fromJson(e)).toList();
  }

  Future<List<SessionModel>> getMyChats() async {
    final data = await _get('/users/me/chats') as List;
    return data.map((e) => SessionModel.fromJson(e)).toList();
  }

  Future<SessionModel> startDirectChat(int buddyId) async {
    final data = await _post('/sessions/direct/$buddyId', {});
    return SessionModel.fromJson(data);
  }

  Future<SessionModel> createSession({
    required String title,
    required String sport,
    String? description,
    String? city,
    String? location,
    required String dateTime,
    int maxPlayers = 10,
    String skillLevel = 'beginner',
  }) async {
    final data = await _post('/sessions', {
      'title': title,
      'sport': sport,
      if (description != null) 'description': description,
      if (city != null) 'city': city,
      if (location != null) 'location': location,
      'date_time': dateTime,
      'max_players': maxPlayers,
      'skill_level': skillLevel,
    });
    return SessionModel.fromJson(data);
  }

  Future<SessionModel> getSession(int id) async {
    final data = await _get('/sessions/$id');
    return SessionModel.fromJson(data);
  }

  Future<SessionModel> completeSession(int id) async {
    final data = await _post('/sessions/$id/complete', {});
    return SessionModel.fromJson(data);
  }

  // ── PARTICIPANTS ──────────────────────────────────────────────────────────

  Future<ParticipantModel> joinSession(int sessionId) async {
    final data = await _post('/sessions/$sessionId/join', {});
    return ParticipantModel.fromJson(data);
  }

  Future<void> leaveSession(int sessionId) =>
      _post('/sessions/$sessionId/leave', {});

  Future<List<ParticipantModel>> getParticipants(int sessionId) async {
    final data = await _get('/sessions/$sessionId/participants') as List;
    return data.map((e) => ParticipantModel.fromJson(e)).toList();
  }

  Future<ParticipantModel> updateParticipantStatus(
      int sessionId, int userId, String status) async {
    final data = await _put(
        '/sessions/$sessionId/participants/$userId', {'status': status});
    return ParticipantModel.fromJson(data);
  }

  // ── CHAT ──────────────────────────────────────────────────────────────────

  Future<List<MessageModel>> getMessages(int sessionId) async {
    final data = await _get('/sessions/$sessionId/messages') as List;
    return data.map((e) => MessageModel.fromJson(e)).toList();
  }

  Future<MessageModel> sendMessage(int sessionId, String content) async {
    final data =
        await _post('/sessions/$sessionId/messages', {'content': content});
    return MessageModel.fromJson(data);
  }

  // ── RATINGS ───────────────────────────────────────────────────────────────

  Future<RatingModel> submitRating({
    required int ratedUserId,
    int? sessionId,
    required int score,
    String? comment,
  }) async {
    final data = await _post('/ratings', {
      'rated_user_id': ratedUserId,
      if (sessionId != null) 'session_id': sessionId,
      'score': score,
      if (comment != null) 'comment': comment,
    });
    return RatingModel.fromJson(data);
  }

  Future<List<RatingModel>> getUserRatings(int userId) async {
    final data = await _get('/users/$userId/ratings') as List;
    return data.map((e) => RatingModel.fromJson(e)).toList();
  }

  // ── NOTIFICATIONS ─────────────────────────────────────────────────────────

  Future<List<NotificationModel>> getNotifications() async {
    final data = await _get('/notifications') as List;
    return data.map((e) => NotificationModel.fromJson(e)).toList();
  }

  Future<void> markNotificationRead(int id) =>
      _put('/notifications/$id/read', {});
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);
  @override
  String toString() => message;
}
