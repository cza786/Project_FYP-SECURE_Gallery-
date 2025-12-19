import 'dart:ui';

class FaceData {
  final String id;
  final String photoId;
  final Rect boundingBox;
  final List<double> embedding;
  String? groupId;
  String? personName;
  final DateTime detectedAt;
  String? perceptualHash; // NEW: Hash of face crop for comparison

  FaceData({
    required this.id,
    required this.photoId,
    required this.boundingBox,
    required this.embedding,
    this.groupId,
    this.personName,
    DateTime? detectedAt,
    this.perceptualHash,
  }) : detectedAt = detectedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'photoId': photoId,
        'boundingBox': {
          'left': boundingBox.left,
          'top': boundingBox.top,
          'right': boundingBox.right,
          'bottom': boundingBox.bottom,
        },
        'embedding': embedding,
        'groupId': groupId,
        'personName': personName,
        'detectedAt': detectedAt.toIso8601String(),
        'perceptualHash': perceptualHash,
      };

  factory FaceData.fromJson(Map<String, dynamic> json) {
    final bbox = json['boundingBox'];
    return FaceData(
      id: json['id'],
      photoId: json['photoId'],
      boundingBox: Rect.fromLTRB(
        bbox['left'].toDouble(),
        bbox['top'].toDouble(),
        bbox['right'].toDouble(),
        bbox['bottom'].toDouble(),
      ),
      embedding: List<double>.from(json['embedding']),
      groupId: json['groupId'],
      personName: json['personName'],
      detectedAt: DateTime.parse(json['detectedAt']),
      perceptualHash: json['perceptualHash'],
    );
  }
}
