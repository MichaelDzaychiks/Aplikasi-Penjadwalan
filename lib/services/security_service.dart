import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class HashedSecret {
  final String hash;
  final String salt;

  const HashedSecret({
    required this.hash,
    required this.salt,
  });
}

class SecurityService {
  SecurityService._();

  static const String _algorithmPrefix = 'pbkdf2_sha256';
  static const int defaultIterations = 50000;
  static const int _saltLengthBytes = 16;
  static const int _derivedKeyBits = 256;
  static const String _recoveryAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static final Random _secureRandom = Random.secure();

  static Uint8List _randomBytes(int length) {
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = _secureRandom.nextInt(256);
    }
    return bytes;
  }

  static Future<HashedSecret> hashPassword(String password) async {
    return _hashWithPbkdf2(password, iterations: defaultIterations);
  }

  static Future<bool> verifyPassword({
    required String password,
    required String storedHash,
    required String storedSalt,
  }) async {
    return _verifyWithPbkdf2(
      plainText: password,
      storedHash: storedHash,
      storedSalt: storedSalt,
    );
  }

  static String generateRecoveryCode() {
    String chunk(int length) {
      final buffer = StringBuffer();
      for (int i = 0; i < length; i++) {
        final index = _secureRandom.nextInt(_recoveryAlphabet.length);
        buffer.write(_recoveryAlphabet[index]);
      }
      return buffer.toString();
    }

    return 'PRX-${chunk(4)}-${chunk(4)}-${chunk(4)}';
  }

  static String normalizeRecoveryCode(String input) {
    return input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  }

  static Future<HashedSecret> hashRecoveryCode(String rawCode) async {
    final normalized = normalizeRecoveryCode(rawCode);
    return _hashWithPbkdf2(normalized, iterations: defaultIterations);
  }

  static Future<bool> verifyRecoveryCode({
    required String inputCode,
    required String storedHash,
    required String storedSalt,
  }) async {
    final normalized = normalizeRecoveryCode(inputCode);
    if (normalized.isEmpty) return false;
    return _verifyWithPbkdf2(
      plainText: normalized,
      storedHash: storedHash,
      storedSalt: storedSalt,
    );
  }

  static String generateSessionToken() {
    final bytes = _randomBytes(32);
    return base64UrlEncode(bytes);
  }

  static Future<String> hashSessionToken(String token) async {
    final digest = await Sha256().hash(utf8.encode(token));
    return base64UrlEncode(digest.bytes);
  }

  static String? validatePasswordStrength(String password) {
    if (password.length < 8) {
      return 'Password minimal 8 karakter.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password)) {
      return 'Password harus mengandung minimal 1 huruf.';
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Password harus mengandung minimal 1 angka.';
    }
    if (password.contains(' ')) {
      return 'Password tidak boleh mengandung spasi.';
    }
    return null;
  }

  static String? validateUsername(String username) {
    final trimmed = username.trim();
    if (trimmed.isEmpty) {
      return 'Username wajib diisi.';
    }
    if (trimmed.length < 3 || trimmed.length > 24) {
      return 'Username harus terdiri dari 3–24 karakter.';
    }
    if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(trimmed)) {
      return 'Username hanya boleh berisi huruf, angka, titik, garis bawah, atau tanda hubung.';
    }
    return null;
  }

  static String? validateEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static Future<HashedSecret> _hashWithPbkdf2(
    String plainText, {
    required int iterations,
  }) async {
    final saltBytes = _randomBytes(_saltLengthBytes);
    final derivedBytes = await _deriveKeyInIsolate(
      plainText: plainText,
      saltBytes: saltBytes,
      iterations: iterations,
    );

    final encodedSalt = base64Encode(saltBytes);
    final encodedHash = '$_algorithmPrefix\$$iterations\$${base64Encode(derivedBytes)}';
    return HashedSecret(hash: encodedHash, salt: encodedSalt);
  }

  static Future<bool> _verifyWithPbkdf2({
    required String plainText,
    required String storedHash,
    required String storedSalt,
  }) async {
    final parts = storedHash.split(r'$');
    if (parts.length != 3 || parts[0] != _algorithmPrefix) {
      return false;
    }

    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < 1000) {
      return false;
    }

    late final Uint8List saltBytes;
    late final Uint8List expectedBytes;
    try {
      saltBytes = base64Decode(storedSalt);
      expectedBytes = base64Decode(parts[2]);
    } catch (_) {
      return false;
    }

    final computedBytes = await _deriveKeyInIsolate(
      plainText: plainText,
      saltBytes: saltBytes,
      iterations: iterations,
    );

    return _constantTimeEquals(computedBytes, expectedBytes);
  }

  static Future<Uint8List> _deriveKeyInIsolate({
    required String plainText,
    required Uint8List saltBytes,
    required int iterations,
  }) async {
    return Isolate.run(() async {
      final algorithm = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: _derivedKeyBits,
      );
      final secretKey = await algorithm.deriveKey(
        secretKey: SecretKey(utf8.encode(plainText)),
        nonce: saltBytes,
      );
      final bytes = await secretKey.extractBytes();
      return Uint8List.fromList(bytes);
    });
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}