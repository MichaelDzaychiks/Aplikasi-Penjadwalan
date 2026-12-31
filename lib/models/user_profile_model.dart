import '../core/constants/db_constants.dart';

class UserProfileModel {
  final int? id;
  final int? userId;
  final String name;
  final String tagline;
  final String? avatarPath;
  final DateTime updatedAt;

  const UserProfileModel({
    this.id,
    this.userId,
    required this.name,
    required this.tagline,
    this.avatarPath,
    required this.updatedAt,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> map) {
    return UserProfileModel(
      id: map[DbConstants.colId] as int?,
      userId: map[DbConstants.colUserId] as int?,
      name: map[DbConstants.colName] as String? ?? 'Pengguna',
      tagline: map[DbConstants.colTagline] as String? ??
          'Fokus dan produktif setiap hari',
      avatarPath: map[DbConstants.colAvatarPath] as String?,
      updatedAt: DateTime.parse(
        (map[DbConstants.colUpdatedAt] as String?) ??
            DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colUserId: userId,
      DbConstants.colName: name,
      DbConstants.colTagline: tagline,
      DbConstants.colAvatarPath: avatarPath,
      DbConstants.colUpdatedAt: updatedAt.toIso8601String(),
    };
  }

  UserProfileModel copyWith({
    int? id,
    int? userId,
    String? name,
    String? tagline,
    String? avatarPath,
    bool clearAvatarPath = false,
    DateTime? updatedAt,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}