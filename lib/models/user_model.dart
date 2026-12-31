import '../core/constants/db_constants.dart';

class UserModel {
  final int? id;
  final String username;
  final String email;
  final String passwordHash;
  final String passwordSalt;
  final String recoveryCodeHash;
  final String recoveryCodeSalt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    this.id,
    required this.username,
    required this.email,
    required this.passwordHash,
    required this.passwordSalt,
    required this.recoveryCodeHash,
    required this.recoveryCodeSalt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map[DbConstants.colId] as int?,
      username: map[DbConstants.colUsername] as String,
      email: map[DbConstants.colEmail] as String,
      passwordHash: map[DbConstants.colPasswordHash] as String,
      passwordSalt: map[DbConstants.colPasswordSalt] as String,
      recoveryCodeHash: map[DbConstants.colRecoveryCodeHash] as String,
      recoveryCodeSalt: map[DbConstants.colRecoveryCodeSalt] as String,
      createdAt: DateTime.parse(map[DbConstants.colCreatedAt] as String),
      updatedAt: DateTime.parse(map[DbConstants.colUpdatedAt] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colUsername: username,
      DbConstants.colEmail: email,
      DbConstants.colPasswordHash: passwordHash,
      DbConstants.colPasswordSalt: passwordSalt,
      DbConstants.colRecoveryCodeHash: recoveryCodeHash,
      DbConstants.colRecoveryCodeSalt: recoveryCodeSalt,
      DbConstants.colCreatedAt: createdAt.toIso8601String(),
      DbConstants.colUpdatedAt: updatedAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    int? id,
    String? username,
    String? email,
    String? passwordHash,
    String? passwordSalt,
    String? recoveryCodeHash,
    String? recoveryCodeSalt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      recoveryCodeHash: recoveryCodeHash ?? this.recoveryCodeHash,
      recoveryCodeSalt: recoveryCodeSalt ?? this.recoveryCodeSalt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}