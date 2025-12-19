import 'dart:io';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:secure_gallery/core/services/encryption_service.dart';
import 'package:secure_gallery/features/cloud_vault/services/cloud_auth_service.dart';
import 'package:secure_gallery/supabase_config.dart';

/// Cloud Vault Service
/// Handles encrypted file upload/download to/from Supabase Storage
class CloudVaultService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final CloudAuthService _authService = CloudAuthService();

  /// Upload file to cloud with password encryption
  Future<String> uploadFile({
    required File file,
    required String masterPassword,
    Function(double)? onProgress,
  }) async {
    try {
      final userId = _authService.currentUser?.id;
      if (userId == null) throw Exception('User not signed in');

      // Get user's encryption salt
      final salt = await _authService.getUserSalt();

      // Read file bytes
      final fileBytes = await file.readAsBytes();

      // Encrypt file with password
      final encryptedBytes = EncryptionService.encryptWithPassword(
        fileBytes,
        masterPassword,
        salt,
      );

      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final originalName = file.path.split('/').last;
      final fileName = '${timestamp}_$originalName';
      final storagePath = '$userId/$fileName';

      // Upload to Supabase Storage
      await _supabase.storage
          .from(SupabaseConfig.vaultBucketName)
          .uploadBinary(
            storagePath,
            encryptedBytes,
            fileOptions: FileOptions(
              contentType: _getMimeType(originalName),
            ),
          );

      // Get public URL (file is still encrypted)
      final publicUrl = _supabase.storage
          .from(SupabaseConfig.vaultBucketName)
          .getPublicUrl(storagePath);

      // Save metadata to database
      final response = await _supabase
          .from(SupabaseConfig.vaultFilesTable)
          .insert({
            'user_id': userId,
            'file_name': originalName,
            'storage_path': storagePath,
            'download_url': publicUrl,
            'uploaded_at': DateTime.now().toIso8601String(),
            'file_size': encryptedBytes.length,
            'mime_type': _getMimeType(originalName),
          })
          .select()
          .single();

      // Simulate progress (Supabase doesn't provide upload progress yet)
      onProgress?.call(1.0);

      return response['id'] as String;
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  // Download and decrypt file from cloud
  Future<File> downloadFile({
    required String fileId,
    required String masterPassword,
    Function(double)? onProgress,
  }) async {
    try {
      final userId = _authService.currentUser?.id;
      if (userId == null) throw Exception('User not signed in');

      // Get file metadata from database
      final fileData = await _supabase
          .from(SupabaseConfig.vaultFilesTable)
          .select()
          .eq('id', fileId)
          .single();

      if (fileData == null) throw Exception('File not found');

      final storagePath = fileData['storage_path'] as String;
      final fileName = fileData['file_name'] as String;

      // Download encrypted file from Supabase Storage
      final encryptedBytes = await _supabase.storage
          .from(SupabaseConfig.vaultBucketName)
          .download(storagePath);

      if (encryptedBytes.isEmpty) throw Exception('Failed to download file');

      // Get user's salt
      final salt = await _authService.getUserSalt();

      // Decrypt file
      final decryptedBytes = EncryptionService.decryptWithPassword(
        Uint8List.fromList(encryptedBytes),
        masterPassword,
        salt,
      );

      // Save to "Cloud Secure Gallery" folder
      Directory? directory;
      if (Platform.isAndroid) {
        // Use the public Download folder for visibility
        directory = Directory('/storage/emulated/0/Download/Cloud Secure Gallery');
      } else {
        // Fallback for iOS/Web
        directory = await getApplicationDocumentsDirectory();
      }

      // Create directory if it doesn't exist
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final localFile = File('${directory.path}/$fileName');
      await localFile.writeAsBytes(decryptedBytes);

      onProgress?.call(1.0);

      return localFile;
    } catch (e) {
      throw Exception('Download failed: $e');
    }
  }

  /// Delete file from cloud
  Future<void> deleteFile(String fileId) async {
    try {
      final userId = _authService.currentUser?.id;
      if (userId == null) throw Exception('User not signed in');

      // Get file metadata
      final fileData = await _supabase
          .from(SupabaseConfig.vaultFilesTable)
          .select()
          .eq('id', fileId)
          .single();

      if (fileData == null) return;

      final storagePath = fileData['storage_path'] as String;

      // Delete from Supabase Storage
      await _supabase.storage
          .from(SupabaseConfig.vaultBucketName)
          .remove([storagePath]);

      // Delete metadata from database
      await _supabase
          .from(SupabaseConfig.vaultFilesTable)
          .delete()
          .eq('id', fileId);
    } catch (e) {
      throw Exception('Delete failed: $e');
    }
  }

  /// Get list of user's uploaded files (real-time stream)
  Stream<List<Map<String, dynamic>>> getUserFiles() {
    final userId = _authService.currentUser?.id;
    if (userId == null) throw Exception('User not signed in');

    return _supabase
        .from(SupabaseConfig.vaultFilesTable)
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('uploaded_at', ascending: false);
  }

  /// Get list of user's files (one-time fetch)
  Future<List<Map<String, dynamic>>> getUserFilesOnce() async {
    final userId = _authService.currentUser?.id;
    if (userId == null) throw Exception('User not signed in');

    final response = await _supabase
        .from(SupabaseConfig.vaultFilesTable)
        .select()
        .eq('user_id', userId)
        .order('uploaded_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Get MIME type from filename
  String _getMimeType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      default:
        return 'application/octet-stream';
    }
  }

  /// Get storage usage for user
  Future<int> getStorageUsage() async {
    final userId = _authService.currentUser?.id;
    if (userId == null) throw Exception('User not signed in');

    final files = await _supabase
        .from(SupabaseConfig.vaultFilesTable)
        .select('file_size')
        .eq('user_id', userId);

    int totalSize = 0;
    for (final file in files) {
      totalSize += (file['file_size'] as int?) ?? 0;
    }

    return totalSize;
  }
}
