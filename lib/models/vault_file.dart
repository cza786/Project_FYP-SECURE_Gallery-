class VaultFile {
  final String id;
  final String fileName;
  final String storagePath;
  final String downloadUrl;
  final DateTime uploadedAt;
  final int fileSize;
  final String mimeType;

  VaultFile({
    required this.id,
    required this.fileName,
    required this.storagePath,
    required this.downloadUrl,
    required this.uploadedAt,
    required this.fileSize,
    required this.mimeType,
  });

  factory VaultFile.fromMap(Map<String, dynamic> map) {
    return VaultFile(
      id: map['id'] as String,
      fileName: map['fileName'] as String,
      storagePath: map['storagePath'] as String,
      downloadUrl: map['downloadUrl'] as String,
      uploadedAt: (map['uploadedAt'] as Timestamp).toDate(),
      fileSize: map['fileSize'] as int,
      mimeType: map['mimeType'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'storagePath': storagePath,
      'downloadUrl': downloadUrl,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'fileSize': fileSize,
      'mimeType': mimeType,
    };
  }

  /// Format file size to human readable string
  String get fileSizeFormatted {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Check if file is an image
  bool get isImage => mimeType.startsWith('image/');

  /// Check if file is a video
  bool get isVideo => mimeType.startsWith('video/');
}
