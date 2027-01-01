import 'package:sqflite/sqflite.dart';
import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/user_model.dart';
import '../services/security_service.dart';

class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthRegisterResult {
  final UserModel user;
  final String plainRecoveryCode;
  final String sessionToken;
  final bool claimedLegacyData;

  const AuthRegisterResult({
    required this.user,
    required this.plainRecoveryCode,
    required this.sessionToken,
    required this.claimedLegacyData,
  });
}

class AuthLoginResult {
  final UserModel user;
  final String sessionToken;

  const AuthLoginResult({
    required this.user,
    required this.sessionToken,
  });
}

class AuthRepository {
  AuthRepository._internal();

  static final AuthRepository instance = AuthRepository._internal();

  Future<bool> isUsernameTaken(String username) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableUsers,
      columns: [DbConstants.colId],
      where: 'LOWER(${DbConstants.colUsername}) = LOWER(?)',
      whereArgs: [username.trim()],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> isEmailTaken(String email) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableUsers,
      columns: [DbConstants.colId],
      where: 'LOWER(${DbConstants.colEmail}) = LOWER(?)',
      whereArgs: [email.trim()],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> hasUsers() async {
    final db = await DatabaseHelper.instance.database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM ${DbConstants.tableUsers}'),
    );
    return (count ?? 0) > 0;
  }

  Future<bool> shouldOfferLegacyDataClaim() async {
    final usersExist = await hasUsers();
    if (usersExist) return false;
    return DatabaseHelper.instance.hasUnclaimedLegacyData();
  }

  Future<AuthRegisterResult> register({
    required String username,
    required String email,
    required String password,
    String? avatarPath,
  }) async {
    final cleanUsername = username.trim();
    final cleanEmail = email.trim().toLowerCase();

    final usernameErr = SecurityService.validateUsername(cleanUsername);
    if (usernameErr != null) throw AuthException(usernameErr);

    final emailErr = SecurityService.validateEmail(cleanEmail);
    if (emailErr != null) throw AuthException(emailErr);

    final passwordErr = SecurityService.validatePasswordStrength(password);
    if (passwordErr != null) throw AuthException(passwordErr);

    if (await isUsernameTaken(cleanUsername)) {
      throw const AuthException(
        'Username sudah digunakan. Silakan pilih username lain.',
      );
    }

    if (await isEmailTaken(cleanEmail)) {
      throw const AuthException(
        'Email sudah terdaftar pada akun lokal lain.',
      );
    }

    final hashedPassword = await SecurityService.hashPassword(password);
    final plainRecoveryCode = SecurityService.generateRecoveryCode();
    final hashedRecovery =
        await SecurityService.hashRecoveryCode(plainRecoveryCode);
    final sessionToken = SecurityService.generateSessionToken();
    final sessionTokenHash =
        await SecurityService.hashSessionToken(sessionToken);

    final db = await DatabaseHelper.instance.database;
    final now = DateTime.now();
    final nowIso = now.toIso8601String();

    try {
      final result = await db.transaction<AuthRegisterResult>((txn) async {
        final dupUsername = await txn.query(
          DbConstants.tableUsers,
          columns: [DbConstants.colId],
          where: 'LOWER(${DbConstants.colUsername}) = LOWER(?)',
          whereArgs: [cleanUsername],
          limit: 1,
        );
        if (dupUsername.isNotEmpty) {
          throw const AuthException(
            'Username sudah digunakan. Silakan pilih username lain.',
          );
        }

        final dupEmail = await txn.query(
          DbConstants.tableUsers,
          columns: [DbConstants.colId],
          where: 'LOWER(${DbConstants.colEmail}) = LOWER(?)',
          whereArgs: [cleanEmail],
          limit: 1,
        );
        if (dupEmail.isNotEmpty) {
          throw const AuthException(
            'Email sudah terdaftar pada akun lokal lain.',
          );
        }

        final userToInsert = UserModel(
          username: cleanUsername,
          email: cleanEmail,
          passwordHash: hashedPassword.hash,
          passwordSalt: hashedPassword.salt,
          recoveryCodeHash: hashedRecovery.hash,
          recoveryCodeSalt: hashedRecovery.salt,
          createdAt: now,
          updatedAt: now,
        );

        final newUserId = await txn.insert(
          DbConstants.tableUsers,
          userToInsert.toMap(),
        );

        final totalUsers = Sqflite.firstIntValue(
              await txn.rawQuery(
                'SELECT COUNT(*) FROM ${DbConstants.tableUsers}',
              ),
            ) ??
            0;

        bool claimedLegacy = false;
        if (totalUsers == 1 && await _hasUnclaimedLegacyDataTxn(txn)) {
          await _claimLegacyDataForFirstUser(
            txn,
            userId: newUserId,
            username: cleanUsername,
            newAvatarPath: avatarPath,
            nowIso: nowIso,
          );
          claimedLegacy = true;
        }

        await DatabaseHelper.instance.seedDefaultCategoriesForUser(
          txn,
          newUserId,
        );
        await DatabaseHelper.instance.seedDefaultProfileAndSettingsForUser(
          txn,
          userId: newUserId,
          displayName: cleanUsername,
          avatarPath: avatarPath,
        );

        await txn.insert(DbConstants.tableAuthSessions, {
          DbConstants.colUserId: newUserId,
          DbConstants.colTokenHash: sessionTokenHash,
          DbConstants.colCreatedAt: nowIso,
          DbConstants.colLastActiveAt: nowIso,
        });

        return AuthRegisterResult(
          user: userToInsert.copyWith(id: newUserId),
          plainRecoveryCode: plainRecoveryCode,
          sessionToken: sessionToken,
          claimedLegacyData: claimedLegacy,
        );
      });

      return result;
    } on AuthException {
      rethrow;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const AuthException(
          'Username atau email sudah terdaftar pada perangkat ini.',
        );
      }
      throw const AuthException('Gagal membuat akun lokal. Silakan coba lagi.');
    }
  }

  Future<AuthLoginResult> login({
    required String identifier,
    required String password,
  }) async {
    final cleanIdentifier = identifier.trim();
    if (cleanIdentifier.isEmpty) {
      throw const AuthException('Username atau email wajib diisi.');
    }
    if (password.isEmpty) {
      throw const AuthException('Password wajib diisi.');
    }

    final db = await DatabaseHelper.instance.database;
    final user = await _findUserByIdentifier(db, cleanIdentifier);

    if (user == null || user.id == null) {
      throw const AuthException('Username/email atau password salah.');
    }

    final passwordMatch = await SecurityService.verifyPassword(
      password: password,
      storedHash: user.passwordHash,
      storedSalt: user.passwordSalt,
    );

    if (!passwordMatch) {
      throw const AuthException('Username/email atau password salah.');
    }

    final sessionToken = SecurityService.generateSessionToken();
    final sessionTokenHash =
        await SecurityService.hashSessionToken(sessionToken);
    final nowIso = DateTime.now().toIso8601String();

    await db.insert(DbConstants.tableAuthSessions, {
      DbConstants.colUserId: user.id!,
      DbConstants.colTokenHash: sessionTokenHash,
      DbConstants.colCreatedAt: nowIso,
      DbConstants.colLastActiveAt: nowIso,
    });

    return AuthLoginResult(
      user: user,
      sessionToken: sessionToken,
    );
  }

  Future<UserModel?> findUserBySessionToken(String token) async {
    if (token.trim().isEmpty) return null;
    final tokenHash = await SecurityService.hashSessionToken(token);
    final db = await DatabaseHelper.instance.database;

    final rows = await db.rawQuery('''
      SELECT
        u.${DbConstants.colId},
        u.${DbConstants.colUsername},
        u.${DbConstants.colEmail},
        u.${DbConstants.colPasswordHash},
        u.${DbConstants.colPasswordSalt},
        u.${DbConstants.colRecoveryCodeHash},
        u.${DbConstants.colRecoveryCodeSalt},
        u.${DbConstants.colCreatedAt},
        u.${DbConstants.colUpdatedAt},
        s.${DbConstants.colId} AS session_id
      FROM ${DbConstants.tableAuthSessions} s
      INNER JOIN ${DbConstants.tableUsers} u
        ON u.${DbConstants.colId} = s.${DbConstants.colUserId}
      WHERE s.${DbConstants.colTokenHash} = ?
      LIMIT 1
    ''', [tokenHash]);

    if (rows.isEmpty) return null;

    final row = rows.first;
    final sessionId = row['session_id'] as int?;
    if (sessionId != null) {
      await db.update(
        DbConstants.tableAuthSessions,
        {DbConstants.colLastActiveAt: DateTime.now().toIso8601String()},
        where: '${DbConstants.colId} = ?',
        whereArgs: [sessionId],
      );
    }

    return UserModel.fromMap(row);
  }

  Future<void> revokeSessionByToken(String token) async {
    if (token.trim().isEmpty) return;
    final tokenHash = await SecurityService.hashSessionToken(token);
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      DbConstants.tableAuthSessions,
      where: '${DbConstants.colTokenHash} = ?',
      whereArgs: [tokenHash],
    );
  }

  Future<void> revokeAllSessionsForUser(int userId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      DbConstants.tableAuthSessions,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
    );
  }

  Future<String> resetPasswordWithRecoveryCode({
    required String identifier,
    required String recoveryCode,
    required String newPassword,
  }) async {
    final cleanIdentifier = identifier.trim();
    if (cleanIdentifier.isEmpty) {
      throw const AuthException('Username atau email wajib diisi.');
    }

    final normalizedCode = SecurityService.normalizeRecoveryCode(recoveryCode);
    if (normalizedCode.isEmpty) {
      throw const AuthException('Recovery code wajib diisi.');
    }

    final passwordErr = SecurityService.validatePasswordStrength(newPassword);
    if (passwordErr != null) throw AuthException(passwordErr);

    final db = await DatabaseHelper.instance.database;
    final user = await _findUserByIdentifier(db, cleanIdentifier);

    if (user == null || user.id == null) {
      throw const AuthException(
        'Username/email atau recovery code tidak valid.',
      );
    }

    final codeValid = await SecurityService.verifyRecoveryCode(
      inputCode: recoveryCode,
      storedHash: user.recoveryCodeHash,
      storedSalt: user.recoveryCodeSalt,
    );

    if (!codeValid) {
      throw const AuthException(
        'Username/email atau recovery code tidak valid.',
      );
    }

    final newHashedPassword = await SecurityService.hashPassword(newPassword);
    final newPlainRecoveryCode = SecurityService.generateRecoveryCode();
    final newHashedRecovery =
        await SecurityService.hashRecoveryCode(newPlainRecoveryCode);
    final nowIso = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        DbConstants.tableUsers,
        {
          DbConstants.colPasswordHash: newHashedPassword.hash,
          DbConstants.colPasswordSalt: newHashedPassword.salt,
          DbConstants.colRecoveryCodeHash: newHashedRecovery.hash,
          DbConstants.colRecoveryCodeSalt: newHashedRecovery.salt,
          DbConstants.colUpdatedAt: nowIso,
        },
        where: '${DbConstants.colId} = ?',
        whereArgs: [user.id!],
      );

      await txn.delete(
        DbConstants.tableAuthSessions,
        where: '${DbConstants.colUserId} = ?',
        whereArgs: [user.id!],
      );
    });

    return newPlainRecoveryCode;
  }

  Future<UserModel?> getUserById(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableUsers,
      where: '${DbConstants.colId} = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  Future<UserModel?> _findUserByIdentifier(
    DatabaseExecutor executor,
    String identifier,
  ) async {
    final isEmail = identifier.contains('@');
    final column =
        isEmail ? DbConstants.colEmail : DbConstants.colUsername;

    final rows = await executor.query(
      DbConstants.tableUsers,
      where: 'LOWER($column) = LOWER(?)',
      whereArgs: [identifier.trim()],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  Future<bool> _hasUnclaimedLegacyDataTxn(DatabaseExecutor txn) async {
    final tables = [
      DbConstants.tableCategories,
      DbConstants.tableTasks,
      DbConstants.tableTaskCompletionLogs,
      DbConstants.tableNotes,
      DbConstants.tablePomodoroSessions,
      DbConstants.tableUserProfile,
      DbConstants.tableAppSettings,
    ];

    for (final table in tables) {
      final count = Sqflite.firstIntValue(
        await txn.rawQuery(
          'SELECT COUNT(*) FROM $table WHERE ${DbConstants.colUserId} IS NULL',
        ),
      );
      if ((count ?? 0) > 0) return true;
    }
    return false;
  }

  Future<void> _claimLegacyDataForFirstUser(
    DatabaseExecutor txn, {
    required int userId,
    required String username,
    required String? newAvatarPath,
    required String nowIso,
  }) async {
    final relTables = [
      DbConstants.tableCategories,
      DbConstants.tableTasks,
      DbConstants.tableTaskCompletionLogs,
      DbConstants.tableNotes,
      DbConstants.tablePomodoroSessions,
    ];

    for (final table in relTables) {
      await txn.update(
        table,
        {DbConstants.colUserId: userId},
        where: '${DbConstants.colUserId} IS NULL',
      );
    }

    final legacyProfiles = await txn.query(
      DbConstants.tableUserProfile,
      where: '${DbConstants.colUserId} IS NULL',
      orderBy: '${DbConstants.colId} DESC',
      limit: 1,
    );
    if (legacyProfiles.isNotEmpty) {
      final legacy = legacyProfiles.first;
      final legacyId = legacy[DbConstants.colId] as int;
      final legacyName = (legacy[DbConstants.colName] as String?)?.trim() ?? '';
      final legacyAvatar = legacy[DbConstants.colAvatarPath] as String?;

      final effectiveName =
          (legacyName.isEmpty || legacyName.toLowerCase() == 'pengguna')
              ? username
              : legacyName;
      final effectiveAvatar =
          (newAvatarPath != null && newAvatarPath.isNotEmpty)
              ? newAvatarPath
              : legacyAvatar;

      await txn.update(
        DbConstants.tableUserProfile,
        {
          DbConstants.colUserId: userId,
          DbConstants.colName: effectiveName,
          DbConstants.colAvatarPath: effectiveAvatar,
          DbConstants.colUpdatedAt: nowIso,
        },
        where: '${DbConstants.colId} = ?',
        whereArgs: [legacyId],
      );
    }

    final legacySettings = await txn.query(
      DbConstants.tableAppSettings,
      where: '${DbConstants.colUserId} IS NULL',
      orderBy: '${DbConstants.colId} DESC',
      limit: 1,
    );
    if (legacySettings.isNotEmpty) {
      final legacyId = legacySettings.first[DbConstants.colId] as int;
      await txn.update(
        DbConstants.tableAppSettings,
        {DbConstants.colUserId: userId},
        where: '${DbConstants.colId} = ?',
        whereArgs: [legacyId],
      );
    }
  }
}