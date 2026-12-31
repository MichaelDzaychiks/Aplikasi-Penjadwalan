import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStorageService {
  SessionStorageService._internal();

  static final SessionStorageService instance =
      SessionStorageService._internal();

  static const String _keySessionToken = 'priorix_active_session_token';
  static const String _keyLastIdentifier = 'priorix_last_login_identifier';
  static const String _keyRecentIdentifiers = 'priorix_recent_identifiers';
  static const int _maxRecentIdentifiers = 5;

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveSessionToken(String token) async {
    await _storage.write(key: _keySessionToken, value: token);
  }

  Future<String?> readSessionToken() async {
    try {
      final token = await _storage.read(key: _keySessionToken);
      if (token == null || token.trim().isEmpty) return null;
      return token;
    } catch (_) {
      await clearSessionToken();
      return null;
    }
  }

  Future<void> clearSessionToken() async {
    try {
      await _storage.delete(key: _keySessionToken);
    } catch (_) {}
  }

  Future<void> rememberLoginIdentifier(String identifier) async {
    final cleaned = identifier.trim();
    if (cleaned.isEmpty) return;
    try {
      await _storage.write(key: _keyLastIdentifier, value: cleaned);
      final existing = await getRecentIdentifiers();
      final updated = [
        cleaned,
        ...existing.where(
          (item) => item.toLowerCase() != cleaned.toLowerCase(),
        ),
      ].take(_maxRecentIdentifiers).toList();
      await _storage.write(
        key: _keyRecentIdentifiers,
        value: jsonEncode(updated),
      );
    } catch (_) {}
  }

  Future<String?> getLastIdentifier() async {
    try {
      return await _storage.read(key: _keyLastIdentifier);
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> getRecentIdentifiers() async {
    try {
      final raw = await _storage.read(key: _keyRecentIdentifiers);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }
}