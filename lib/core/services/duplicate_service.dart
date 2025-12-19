import 'dart:typed_data';
import 'package:photo_manager/photo_manager.dart';
import 'package:secure_gallery/core/utils/perceptual_hash.dart';
import 'package:secure_gallery/models/duplicate_group.dart';

class DuplicateService {
  /// Scan photos and find duplicates
  static Future<List<DuplicateGroup>> findDuplicates(
    List<AssetEntity> photos, {
    double similarityThreshold = 95.0, // Increased from 90% to reduce false positives
    Function(int current, int total)? onProgress,
  }) async {
    Map<String, List<String>> hashGroups = {};
    int processed = 0;

    // Generate hashes for all photos
    for (final photo in photos) {
      try {
        // Get image data
        final Uint8List? imageData = await photo.thumbnailDataWithSize(
          const ThumbnailSize(256, 256),
        );

        if (imageData != null) {
          // Generate perceptual hash
          String hash = PerceptualHash.generateHash(imageData);

          if (hash.isNotEmpty) {
            // Find similar existing hash
            String? matchingHash;
            for (String existingHash in hashGroups.keys) {
              if (PerceptualHash.areSimilar(
                hash,
                existingHash,
                threshold: similarityThreshold,
              )) {
                matchingHash = existingHash;
                break;
              }
            }

            // Add to group
            if (matchingHash != null) {
              hashGroups[matchingHash]!.add(photo.id);
            } else {
              hashGroups[hash] = [photo.id];
            }
          }
        }

        processed++;
        onProgress?.call(processed, photos.length);
      } catch (e) {
        // Skip this photo
        processed++;
        onProgress?.call(processed, photos.length);
      }
    }

    // Filter groups with duplicates (2+ photos)
    List<DuplicateGroup> duplicateGroups = [];
    hashGroups.forEach((hash, photoIds) {
      if (photoIds.length > 1) {
        duplicateGroups.add(
          DuplicateGroup(
            hash: hash,
            photoIds: photoIds,
            similarity: 100.0, // Photos in same group are considered 100% similar
          ),
        );
      }
    });

    // Sort by group size (largest first)
    duplicateGroups.sort((a, b) => b.count.compareTo(a.count));

    return duplicateGroups;
  }

  /// Get AssetEntity from ID
  static Future<AssetEntity?> getPhotoById(
    String id,
    List<AssetEntity> allPhotos,
  ) async {
    try {
      return allPhotos.firstWhere((photo) => photo.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Delete photos
  static Future<bool> deletePhotos(List<AssetEntity> photos) async {
    try {
      final List<String> ids = photos.map((p) => p.id).toList();
      final result = await PhotoManager.editor.deleteWithIds(ids);
      return result.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}
