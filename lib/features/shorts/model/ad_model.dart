class AdResponse {
  final bool success;
  final String message;
  final int statusCode;
  final AdData? data;

  AdResponse({
    required this.success,
    required this.message,
    required this.statusCode,
    this.data,
  });

  factory AdResponse.fromJson(Map<String, dynamic> json) {
    AdData? data;
    if (json['data'] is Map<String, dynamic>) {
      data = AdData.fromJson(json['data'] as Map<String, dynamic>);
    } else if (json['data'] is Map) {
      data = AdData.fromJson(
        Map<String, dynamic>.from(json['data'] as Map),
      );
    }

    return AdResponse(
      success: json['success'] == true,
      message: json['message'] is String ? json['message'] as String : '',
      statusCode: json['statusCode'] is int
          ? json['statusCode'] as int
          : (json['statusCode'] is num
                ? (json['statusCode'] as num).toInt()
                : 0),
      data: data,
    );
  }
}

class AdMetadata {
  final String title;
  final String description;
  final String link;

  AdMetadata({
    required this.title,
    required this.description,
    required this.link,
  });

  factory AdMetadata.fromJson(Map<String, dynamic> json) {
    return AdMetadata(
      title: json['title'] is String ? json['title'] as String : '',
      description: json['description'] is String
          ? json['description'] as String
          : '',
      link: json['link'] is String ? json['link'] as String : '',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'link': link,
  };

  bool get hasLink => link.trim().isNotEmpty;
}

class AdData {
  final String id;
  final String name;
  final String videoUrl;
  final String videoId;
  final String libraryId;
  final int views;
  final String downloadUrls;
  final String uploadedBy;
  final String createdAt;
  final String updatedAt;
  final AdMetadata? metadata;

  AdData({
    required this.id,
    required this.name,
    required this.videoUrl,
    required this.videoId,
    required this.libraryId,
    required this.views,
    required this.downloadUrls,
    required this.uploadedBy,
    required this.createdAt,
    required this.updatedAt,
    this.metadata,
  });

  factory AdData.fromJson(Map<String, dynamic> json) {
    AdMetadata? metadata;
    if (json['metadata'] is Map<String, dynamic>) {
      metadata = AdMetadata.fromJson(json['metadata'] as Map<String, dynamic>);
    } else if (json['metadata'] is Map) {
      metadata = AdMetadata.fromJson(
        Map<String, dynamic>.from(json['metadata'] as Map),
      );
    }

    final rawId = json['_id'] ?? json['id'];

    return AdData(
      id: rawId != null ? rawId.toString() : '',
      name: json['name'] is String ? json['name'] as String : '',
      videoUrl: json['videoUrl'] is String ? json['videoUrl'] as String : '',
      videoId: json['videoId'] is String ? json['videoId'] as String : '',
      libraryId: json['libraryId'] is String
          ? json['libraryId'] as String
          : (json['libraryId'] != null ? json['libraryId'].toString() : ''),
      views: json['views'] is int
          ? json['views'] as int
          : (json['views'] is num ? (json['views'] as num).toInt() : 0),
      downloadUrls: json['downloadUrls'] is String
          ? json['downloadUrls'] as String
          : '',
      uploadedBy: json['uploadedBy'] is String
          ? json['uploadedBy'] as String
          : (json['uploadedBy'] != null
                ? json['uploadedBy'].toString()
                : ''),
      createdAt: json['createdAt'] is String
          ? json['createdAt'] as String
          : '',
      updatedAt: json['updatedAt'] is String
          ? json['updatedAt'] as String
          : '',
      metadata: metadata,
    );
  }

  Map<String, dynamic> toJson() => {
    '_id': id,
    'id': id,
    'name': name,
    'videoUrl': videoUrl,
    'videoId': videoId,
    'libraryId': libraryId,
    'views': views,
    'downloadUrls': downloadUrls,
    'uploadedBy': uploadedBy,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    if (metadata != null) 'metadata': metadata!.toJson(),
  };
}
