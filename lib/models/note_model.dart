import '../core/constants/db_constants.dart';

class NoteModel {
  final int? id;
  final int? userId;
  final String title;
  final String content;
  final int? categoryId;
  final String? colorHex;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  const NoteModel({
    this.id,
    this.userId,
    required this.title,
    required this.content,
    this.categoryId,
    this.colorHex,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map[DbConstants.colId] as int?,
      userId: map[DbConstants.colUserId] as int?,
      title: map[DbConstants.colTitle] as String,
      content: map[DbConstants.colContent] as String,
      categoryId: map[DbConstants.colCategoryId] as int?,
      colorHex: map[DbConstants.colColorHex] as String?,
      isPinned: (map[DbConstants.colIsPinned] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map[DbConstants.colCreatedAt] as String),
      updatedAt: DateTime.parse(map[DbConstants.colUpdatedAt] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colUserId: userId,
      DbConstants.colTitle: title,
      DbConstants.colContent: content,
      DbConstants.colCategoryId: categoryId,
      DbConstants.colColorHex: colorHex,
      DbConstants.colIsPinned: isPinned ? 1 : 0,
      DbConstants.colCreatedAt: createdAt.toIso8601String(),
      DbConstants.colUpdatedAt: updatedAt.toIso8601String(),
    };
  }

  NoteModel copyWith({
    int? id,
    int? userId,
    String? title,
    String? content,
    int? categoryId,
    bool clearCategoryId = false,
    String? colorHex,
    bool clearColorHex = false,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NoteModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      colorHex: clearColorHex ? null : (colorHex ?? this.colorHex),
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}