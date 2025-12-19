import 'dart:io';
import 'dart:typed_data';
import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:secure_gallery/core/services/encryption_service.dart';

class VaultService {
  // Stream controller for notifying vault updates
  static final _updateController = StreamController<void>.broadcast();
  static Stream<void> get updateStream => _updateController.stream;
  
  static void notifyPhotosLocked() {
    _updateController.add(null);
  }

  /// Get vault directory
  static Future<Directory> getVaultDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final vaultDir = Directory('${appDir.path}/vault');
    
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    
    return vaultDir;
  }

  /// Lock photo (move to vault with encryption)
  static Future<bool> lockPhoto(AssetEntity photo, {bool deleteAfter = true}) async {
    try {
      // Get original file
      final file = await photo.file;
      if (file == null) return false;

      // Get original album path
      final albums = await PhotoManager.getAssetPathList(type: RequestType.image);
      String? originalAlbumPath;
      for (final album in albums) {
        final photos = await album.getAssetListRange(start: 0, end: await album.assetCountAsync);
        if (photos.any((p) => p.id == photo.id)) {
          originalAlbumPath = album.name;
          break;
        }
      }

      // Read file data
      final fileData = await file.readAsBytes();

      // Encrypt (fast XOR encryption)
      final encryptedData = await EncryptionService.encryptFile(fileData);

      // Save to vault
      final vaultDir = await getVaultDirectory();
      final encryptedFile = File('${vaultDir.path}/${photo.id}.enc');
      await encryptedFile.writeAsBytes(encryptedData);

      // Save metadata with original album path
      final metadataFile = File('${vaultDir.path}/${photo.id}.meta');
      await metadataFile.writeAsString(
        '${photo.title}\n'
        '${photo.width}x${photo.height}\n'
        '${photo.createDateTime}\n'
        '${originalAlbumPath ?? 'All Photos'}',
      );

      // Delete original if requested
      if (deleteAfter) {
        try {
          await PhotoManager.editor.deleteWithIds([photo.id]);
        } catch (e) {
          print('Delete error (permission may be needed): $e');
        }
      }

      return true;
    } catch (e) {
      print('Lock photo error: $e');
      return false;
    }
  }

  /// Batch delete photos (to avoid multiple permission prompts)
  static Future<int> batchDeletePhotos(List<String> photoIds) async {
    try {
      final result = await PhotoManager.editor.deleteWithIds(photoIds);
      return result.length;
    } catch (e) {
      print('Batch delete error: $e');
      return 0;
    }
  }

  /// Unlock photo (decrypt and restore to gallery)
  static Future<String?> unlockPhoto(String photoId) async {
    try {
      final vaultDir = await getVaultDirectory();
      final encryptedFile = File('${vaultDir.path}/$photoId.enc');

      if (!await encryptedFile.exists()) return null;

      // Read encrypted data
      final encryptedData = await encryptedFile.readAsBytes();

      // Decrypt (fast XOR decryption)
      final decryptedData = await EncryptionService.decryptFile(encryptedData);

      // Create "Unlocked Photos" folder in Pictures or DCIM
      Directory? picturesDir;
      
      if (Platform.isAndroid) {
        // Try to get DCIM or Pictures directory
        final externalDir = Directory('/storage/emulated/0/DCIM');
        if (await externalDir.exists()) {
          picturesDir = Directory('${externalDir.path}/Unlocked Photos');
        } else {
          // Fallback to Pictures
          final altDir = Directory('/storage/emulated/0/Pictures');
          if (await altDir.exists()) {
            picturesDir = Directory('${altDir.path}/Unlocked Photos');
          }
        }
      }
      
      // Fallback to app directory if above fails
      if (picturesDir == null || !await picturesDir.parent.exists()) {
        final appDir = await getApplicationDocumentsDirectory();
        picturesDir = Directory('${appDir.path}/unlocked_photos');
      }
      
      // Create the folder if it doesn't exist
      if (!await picturesDir.exists()) {
        await picturesDir.create(recursive: true);
      }

      // Save photo to the folder
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final savedFile = File('${picturesDir.path}/unlocked_$timestamp.jpg');
      await savedFile.writeAsBytes(decryptedData);

      // Trigger media scan so gallery apps can see it
      try {
        await PhotoManager.editor.saveImage(
          decryptedData,
          filename: 'unlocked_$timestamp.jpg',
        );
        
        // Request media scan to refresh gallery
        final albums = await PhotoManager.getAssetPathList(
          type: RequestType.image,
          hasAll: true,
        );
        print('Media refreshed. Total albums: ${albums.length}');
      } catch (e) {
        print('PhotoManager save error (photo saved to folder anyway): $e');
      }

      // Delete from vault
      await encryptedFile.delete();
      
      // Read original album from metadata
      final metadataFile = File('${vaultDir.path}/$photoId.meta');
      if (await metadataFile.exists()) {
        await metadataFile.delete();
      }
      
      // Return success message with folder path
      return 'Photo unlocked!\n\nFolder: DCIM/Unlocked Photos\n\nNote: May take a few seconds to appear in gallery';
    } catch (e) {
      print('Unlock photo error: $e');
      return null;
    }
  }

  /// Get all locked photos
  static Future<List<VaultPhoto>> getLockedPhotos() async {
    try {
      final vaultDir = await getVaultDirectory();
      final files = await vaultDir.list().toList();

      final photos = <VaultPhoto>[];
      for (final file in files) {
        if (file.path.endsWith('.enc')) {
          final photoId = file.path.split(Platform.pathSeparator).last.replaceAll('.enc', '');
          final metadataFile = File('${vaultDir.path}/$photoId.meta');

          String title = 'Locked Photo';
          String originalAlbum = 'All Photos';
          
          if (await metadataFile.exists()) {
            final metadata = await metadataFile.readAsString();
            final lines = metadata.split('\n');
            if (lines.isNotEmpty) title = lines[0];
            if (lines.length > 3) originalAlbum = lines[3]; // Get original album
          }

          photos.add(VaultPhoto(
            id: photoId,
            title: title,
            encryptedPath: file.path,
            originalAlbum: originalAlbum,
          ));
        }
      }

      return photos;
    } catch (e) {
      print('Get locked photos error: $e');
      return [];
    }
  }

  /// Get decrypted thumbnail for preview (with caching)
  static final Map<String, Uint8List> _thumbnailCache = {};
  
  static Future<Uint8List?> getDecryptedThumbnail(String photoId) async {
    // Check cache first
    if (_thumbnailCache.containsKey(photoId)) {
      return _thumbnailCache[photoId];
    }

    try {
      final vaultDir = await getVaultDirectory();
      final encryptedFile = File('${vaultDir.path}/$photoId.enc');

      if (!await encryptedFile.exists()) {
        return null;
      }

      final encryptedData = await encryptedFile.readAsBytes();
      
      if (!await EncryptionService.isSetup()) {
        return null;
      }
      
      final decryptedData = await EncryptionService.decryptFile(encryptedData);
      
      // Cache it
      _thumbnailCache[photoId] = decryptedData;
      
      return decryptedData;
    } catch (e) {
      print('Decrypt thumbnail error: $e');
      return null;
    }
  }
  
  /// Clear thumbnail cache
  static void clearCache() {
    _thumbnailCache.clear();
  }
}

class VaultPhoto {
  final String id;
  final String title;
  final String encryptedPath;
  final String originalAlbum;

  VaultPhoto({
    required this.id,
    required this.title,
    required this.encryptedPath,
    this.originalAlbum = 'All Photos',
  });
}
