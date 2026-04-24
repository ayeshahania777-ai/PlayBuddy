import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final _api = ApiService();
  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  String? _error;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get error => _error;
  bool get isLoggedIn => _status == AuthStatus.authenticated;

  Future<void> checkAuth() async {
    final token = await _api.getToken();
    if (token == null) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    try {
      _user = await _api.getMe();
      _status = AuthStatus.authenticated;
    } catch (e) {
      _error = e.toString();
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _error = null;
    try {
      final data = await _api.login(email, password);
      _user = UserModel.fromJson(data['user']);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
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
    String? sports,
    String skillLevel = 'beginner',
  }) async {
    _error = null;
    try {
      final data = await _api.register(
        name: name, lastName: lastName, email: email, password: password,
        phone: phone, age: age, gender: gender, city: city,
        addressArea: addressArea, addressStreet: addressStreet,
        addressState: addressState, addressCountry: addressCountry,
        availability: availability,
        preferredSports: sports,
        skillLevel: skillLevel,
      );
      _user = UserModel.fromJson(data['user']);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _api.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> refreshUser() async {
    _error = null;
    try {
      _user = await _api.getMe();
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    _error = null;
    try {
      _user = await _api.updateProfile(updates);
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }
}
