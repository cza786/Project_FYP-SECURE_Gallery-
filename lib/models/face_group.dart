import 'dart:typed_data';

class FaceGroup {
  final String id;
  String name;
  final List<String> faceIds;
  Uint8List? thumbnail;
  final DateTime createdAt;
  DateTime updatedAt;

  FaceGroup({
    required this.id,
    required this.name,
    required this.faceIds,
    this.thumbnail,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int get faceCount => faceIds.length;

  void addFace(String faceId) {
    if (!faceIds.contains(faceId)) {
      faceIds.add(faceId);
      updatedAt = DateTime.now();
    }
  }

  void removeFace(String faceId) {
    faceIds.remove(faceId);
    updatedAt = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'faceIds': faceIds,
        'thumbnail': thumbnail,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory FaceGroup.fromJson(Map<String, dynamic> json) {
    return FaceGroup(
      id: json['id'],
      name: json['name'],
      faceIds: List<String>.from(json['faceIds']),
      thumbnail: json['thumbnail'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}
