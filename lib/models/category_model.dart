import '../core/constants/db_constants.dart';

class CategoryModel {
  final int? id;
  final String name;
  final String colorHex;
  final int iconCode;
  final String type;
  final bool isDefault;

  const CategoryModel({
    this.id,
    required this.name,
    required this.colorHex,
    required this.iconCode,
    this.type = 'both',
    this.isDefault = false,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map[DbConstants.colId] as int?,
      name: map[DbConstants.colName] as String,
      colorHex: map[DbConstants.colColorHex] as String,
      iconCode: map[DbConstants.colIconCode] as int,
      type: (map[DbConstants.colType] as String?) ?? 'both',
      isDefault: (map[DbConstants.colIsDefault] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colName: name,
      DbConstants.colColorHex: colorHex,
      DbConstants.colIconCode: iconCode,
      DbConstants.colType: type,
      DbConstants.colIsDefault: isDefault ? 1 : 0,
    };
  }

  CategoryModel copyWith({
    int? id,
    String? name,
    String? colorHex,
    int? iconCode,
    String? type,
    bool? isDefault,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      iconCode: iconCode ?? this.iconCode,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}