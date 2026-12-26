import '../core/constants/db_constants.dart';

class UserProfileModel {
  final int id;
  final String name;
  final String tagline;
  final String? avatarPath;
  final DateTime updatedAt;

  const UserProfileModel({
    this.id = 1,
    required this.name,
    required this.tagline,
    this.avatarPath,
    required this.updatedAt,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> map) {
    return UserProfileModel(
      id: map[DbConstants.colId] as int? ?? 1,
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
      DbConstants.colId: id,
      DbConstants.colName: name,
      DbConstants.colTagline: tagline,
      DbConstants.colAvatarPath: avatarPath,
      DbConstants.colUpdatedAt: updatedAt.toIso8601String(),
    };
  }

  UserProfileModel copyWith({
    String? name,
    String? tagline,
    String? avatarPath,
    bool clearAvatarPath = false,
    DateTime? updatedAt,
  }) {
    return UserProfileModel(
      id: id,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}