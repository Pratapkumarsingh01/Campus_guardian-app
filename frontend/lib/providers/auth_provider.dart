import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';
import '../core/config/app_config.dart';
import 'dart:convert';

class AuthState {
  final bool isAuthenticated;
  final User? user;
  final bool isLoading;

  AuthState({
    this.isAuthenticated = false,
    this.user,
    this.isLoading = false,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    User? user,
    bool? isLoading,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  AuthNotifier() : super(AuthState()) {
    _loadUser();
  }

  // Restore user from storage on app launch
  Future<void> _loadUser() async {
    final token = await _storage.read(key: AppConfig.tokenKey);
    final jsonData = await _storage.read(key: AppConfig.userKey);

    if (token != null && jsonData != null) {
      try {
        final user = User.fromJson(jsonDecode(jsonData));
        state = state.copyWith(isAuthenticated: true, user: user);
      } catch (e) {
        // Data corrupted → reset
        await _storage.delete(key: AppConfig.tokenKey);
        await _storage.delete(key: AppConfig.userKey);
      }
    }
  }

  // ⭐ FULL OFFLINE MODE LOGIN ⭐
  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true);

    // Hardcoded dummy accounts
    const offlineUsers = {
      'superadmin': {'password': '123456', 'role': 'superadmin'},
      'admin': {'password': '123456', 'role': 'admin'},
      'warden': {'password': '123456', 'role': 'warden'},
      'student': {'password': '123456', 'role': 'student'},
    };

    if (offlineUsers.containsKey(username) &&
        offlineUsers[username]!['password'] == password) {
      
      final role = offlineUsers[username]!['role']!;
      final now = DateTime.now();

      // Construct safe user object
      final fakeUser = User(
        id: "offline_$username",
        name: username.toUpperCase(),
        username: username,
        email: "$username@example.com",
        phone: "0000000000",
        role: role,
        collegeId: null,
        hostel: null,
        status: "approved",
        createdAt: now,
        updatedAt: now,
      );

      // Save to storage
      await _storage.write(key: AppConfig.tokenKey, value: "offline_token_$username");
      await _storage.write(key: AppConfig.userKey, value: jsonEncode(fakeUser.toJson()));

      state = state.copyWith(
        isAuthenticated: true,
        user: fakeUser,
        isLoading: false,
      );

      return true;
    }

    state = state.copyWith(isLoading: false);
    return false;
  }

  // Disabled in offline mode
  Future<bool> register(Map<String, dynamic> data) async => false;

  Future<void> logout() async {
    await _storage.delete(key: AppConfig.tokenKey);
    await _storage.delete(key: AppConfig.userKey);
    state = AuthState();
  }
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());
