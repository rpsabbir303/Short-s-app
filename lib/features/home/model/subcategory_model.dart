class SubCategoryResponse {
  final bool success;
  final String message;
  final int statusCode;
  final List<SubCategory> data;

  SubCategoryResponse({
    required this.success,
    required this.message,
    required this.statusCode,
    required this.data,
  });

  factory SubCategoryResponse.fromJson(Map<String, dynamic> json) {
    return SubCategoryResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      statusCode: json['statusCode'] ?? 0,
      data: (json['data'] as List<dynamic>? ?? [])
          .map((e) => SubCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SubCategory {
  final String id;
  final String name;
  final String categoryId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version;

  SubCategory({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.createdAt,
    required this.updatedAt,
    required this.version,
  });

  factory SubCategory.fromJson(Map<String, dynamic> json) {
    return SubCategory(
      id: json['_id']?.toString() ?? '',
      name: (json['name'] ?? '').toString().trim(),
      categoryId: _parseId(json['categoryId']) ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
      version: json['__v'] ?? 0,
    );
  }
}

String? _parseId(dynamic value) {
  if (value == null) return null;
  if (value is Map && value[r'$oid'] != null) {
    return value[r'$oid'].toString();
  }
  return value.toString();
}
