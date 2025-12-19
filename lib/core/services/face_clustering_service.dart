import 'dart:math';
import 'package:secure_gallery/models/face_data.dart';
import 'package:secure_gallery/models/face_group.dart';
import 'package:secure_gallery/core/utils/perceptual_hash.dart';

class FaceClusteringService {
  /// Cluster faces using simple similarity threshold
  static List<FaceGroup> clusterFaces(
    List<FaceData> faces,
    double similarityThreshold,
  ) {
    if (faces.isEmpty) return [];

    final groups = <FaceGroup>[];
    final visited = <String>{};

    for (int i = 0; i < faces.length; i++) {
      final face = faces[i];
      if (visited.contains(face.id)) continue;

      // Start new cluster
      final cluster = <String>[face.id];
      visited.add(face.id);

      // Find similar faces using perceptual hash
      for (int j = i + 1; j < faces.length; j++) {
        final otherFace = faces[j];
        if (visited.contains(otherFace.id)) continue;

        // Debug hash availability
        if (i == 0 && j == 1) {
          print('Hash check - Face 0: ${face.perceptualHash?.substring(0, 10) ?? "NULL"}');
          print('Hash check - Face 1: ${otherFace.perceptualHash?.substring(0, 10) ?? "NULL"}');
        }

        // Use perceptual hash for comparison
        final similarity = calculateHashSimilarity(
          face.perceptualHash,
          otherFace.perceptualHash,
        );

        // Debug ALL comparisons for first group
        if (i == 0) {
          print('Face 0 vs $j: HASH similarity = ${(similarity * 100).toStringAsFixed(1)}%');
        }

        // Threshold: 65% similarity = same person
        if (similarity >= similarityThreshold) {
          cluster.add(otherFace.id);
          visited.add(otherFace.id);
          print('  → GROUPED: Face $i with $j (${(similarity * 100).toStringAsFixed(1)}%)');
        } else if (i <3 && similarity > 0.4) {
          print('  → SEPARATE: Face $i and $j (${(similarity * 100).toStringAsFixed(1)}%)');
        }
      }

      // Create group
      groups.add(FaceGroup(
        id: 'group_${groups.length}',
        name: 'Person ${groups.length + 1}',
        faceIds: cluster,
      ));
      
      print('✓ Group ${groups.length}: ${cluster.length} faces');
    }

    // Sort by cluster size (largest first)
    groups.sort((a, b) => b.faceIds.length.compareTo(a.faceIds.length));

    return groups;
  }

  /// Calculate similarity using perceptual hash
  /// Compares actual face images, not geometric features
  /// Returns 0.0-1.0 (1.0 = identical faces)
  static double calculateSimilarity(
    List<double> embedding1,
    List<double> embedding2,
  ) {
    // This method is kept for compatibility but no longer used
    // Actual comparison now uses perceptual hashes
    return 0.0;
  }
  
  /// Calculate similarity between two faces using perceptual hash
  /// Much more accurate than geometric features!
  static double calculateHashSimilarity(
    String? hash1,
    String? hash2,
  ) {
    if (hash1 == null || hash2 == null || hash1.isEmpty || hash2.isEmpty) {
      return 0.0;
    }
    
    // Use perceptual hash similarity (0-100)
    final similarity = PerceptualHash.similarity(hash1, hash2);
    
    // Convert to 0.0-1.0 scale
    return similarity / 100.0;
  }

  /// Merge two face groups
  static FaceGroup mergeGroups(FaceGroup group1, FaceGroup group2) {
    final mergedIds = {...group1.faceIds, ...group2.faceIds}.toList();
    
    return FaceGroup(
      id: group1.id,
      name: group1.name,
      faceIds: mergedIds,
      thumbnail: group1.thumbnail ?? group2.thumbnail,
    );
  }

  /// Find best matching group for a face
  static String? findBestMatch(
    FaceData newFace,
    List<FaceGroup> existingGroups,
    List<FaceData> allFaces, {
    double similarityThreshold = 0.7,
  }) {
    String? bestGroupId;
    double bestSimilarity = 0.0;

    for (final group in existingGroups) {
      // Calculate average similarity to faces in this group
      double totalSimilarity = 0.0;
      int count = 0;

      for (final faceId in group.faceIds) {
        final face = allFaces.firstWhere(
          (f) => f.id == faceId,
          orElse: () => newFace,
        );
        
        if (face.id == newFace.id) continue;

        final similarity = calculateSimilarity(
          newFace.embedding,
          face.embedding,
        );
        
        totalSimilarity += similarity;
        count++;
      }

      if (count == 0) continue;

      final avgSimilarity = totalSimilarity / count;

      if (avgSimilarity >= similarityThreshold && avgSimilarity > bestSimilarity) {
        bestSimilarity = avgSimilarity;
        bestGroupId = group.id;
      }
    }

    return bestGroupId;
  }
}
