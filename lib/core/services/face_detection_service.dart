import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:image/image.dart' as img;
import 'package:secure_gallery/models/face_data.dart';
import 'package:secure_gallery/core/utils/perceptual_hash.dart';

class FaceDetectionService {
  static final _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: true,
      enableTracking: true,
      minFaceSize: 0.15, // Detect faces at least 15% of image
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  /// Detect faces in a photo with improved embeddings
  static Future<List<FaceData>> detectFaces(AssetEntity photo) async {
    try {
      // Get image file
      final file = await photo.file;
      if (file == null) return [];

      // Read image bytes
      final bytes = await file.readAsBytes();
      
      // Create InputImage for ML Kit
      final inputImage = InputImage.fromFilePath(file.path);

      // Detect faces
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) return [];

      // Decode image for processing
      final image = img.decodeImage(bytes);
      if (image == null) return [];

      // Extract face data with perceptual hash
      final faceDataList = <FaceData>[];
      
      for (int i = 0; i < faces.length; i++) {
        final face = faces[i];
        final boundingBox = face.boundingBox;

        // Generate improved embedding
        final embedding = await _generateImprovedEmbedding(face, image, bytes);
        
        // Extract face crop and generate perceptual hash
        String? faceHash;
        try {
          final faceCrop = await _extractFaceCropBytes(image, boundingBox);
          if (faceCrop != null) {
            faceHash = PerceptualHash.generateHash(faceCrop);
            if (i == 0) {
              print('Generated hash for face 0: ${faceHash.substring(0, 10)}... (${faceHash.length} chars)');
            }
          } else {
            print('WARNING: Failed to extract face crop for face $i');
          }
        } catch (e) {
          print('Hash generation error for face $i: $e');
        }

        faceDataList.add(FaceData(
          id: '${photo.id}_face_$i',
          photoId: photo.id,
          boundingBox: boundingBox,
          embedding: embedding,
          perceptualHash: faceHash,
        ));
      }

      return faceDataList;
    } catch (e) {
      print('Face detection error: $e');
      return [];
    }
  }

  /// Generate improved face embedding with more features
  static Future<List<double>> _generateImprovedEmbedding(
    Face face,
    img.Image image,
    Uint8List imageBytes,
  ) async {
    final embedding = List<double>.filled(128, 0.0);
    
    try {
      final bbox = face.boundingBox;
      
      // 1. Geometric features (more detailed)
      embedding[0] = bbox.width / image.width;
      embedding[1] = bbox.height / image.height;
      embedding[2] = (bbox.left + bbox.width / 2) / image.width; // Center X
      embedding[3] = (bbox.top + bbox.height / 2) / image.height; // Center Y
      embedding[4] = bbox.width / bbox.height; // Aspect ratio
      
      // 2. Landmark features (all available landmarks)
      int idx = 5;
      final landmarkTypes = [
        FaceLandmarkType.leftEye,
        FaceLandmarkType.rightEye,
        FaceLandmarkType.noseBase,
        FaceLandmarkType.leftCheek,
        FaceLandmarkType.rightCheek,
        FaceLandmarkType.leftEar,
        FaceLandmarkType.rightEar,
        FaceLandmarkType.leftMouth,
        FaceLandmarkType.rightMouth,
        FaceLandmarkType.bottomMouth,
      ];
      
      for (final type in landmarkTypes) {
        if (idx >= 108) break;
        final landmark = face.landmarks[type];
        if (landmark != null) {
          embedding[idx++] = landmark.position.x / image.width;
          embedding[idx++] = landmark.position.y / image.height;
        } else {
          idx += 2; // Skip if landmark not found
        }
      }
      
      // 3. Head pose features
      if (face.headEulerAngleY != null) {
        embedding[108] = (face.headEulerAngleY! + 90) / 180; // -90 to 90 → 0 to 1
      }
      if (face.headEulerAngleZ != null) {
        embedding[109] = (face.headEulerAngleZ! + 90) / 180;
      }
      if (face.headEulerAngleX != null) {
        embedding[110] = (face.headEulerAngleX! + 90) / 180;
      }
      
      // 4. Expression features
      if (face.smilingProbability != null) {
        embedding[111] = face.smilingProbability!;
      }
      if (face.leftEyeOpenProbability != null) {
        embedding[112] = face.leftEyeOpenProbability!;
      }
      if (face.rightEyeOpenProbability != null) {
        embedding[113] = face.rightEyeOpenProbability!;
      }
      
      // 5. Derive eye distance ratio (important for face recognition)
      final leftEye = face.landmarks[FaceLandmarkType.leftEye];
      final rightEye = face.landmarks[FaceLandmarkType.rightEye];
      if (leftEye != null && rightEye != null) {
        final eyeDistance = (rightEye.position.x - leftEye.position.x).abs();
        embedding[114] = eyeDistance / bbox.width; // Eye distance ratio
      }
      
      // 6. Nose-mouth distance
      final nose = face.landmarks[FaceLandmarkType.noseBase];
      final mouth = face.landmarks[FaceLandmarkType.bottomMouth];
      if (nose != null && mouth != null) {
        final noseMouthDist = (mouth.position.y - nose.position.y).abs();
        embedding[115] = noseMouthDist / bbox.height;
      }
      
      // 7. Face symmetry (left/right cheek distance)
      final leftCheek = face.landmarks[FaceLandmarkType.leftCheek];
      final rightCheek = face.landmarks[FaceLandmarkType.rightCheek];
      if (leftCheek != null && rightCheek != null && nose != null) {
        final leftDist = (nose.position.x - leftCheek.position.x).abs();
        final rightDist = (rightCheek.position.x - nose.position.x).abs();
        embedding[116] = leftDist / (leftDist + rightDist); // Symmetry ratio
      }
      
      // Normalize embedding to unit vector
      double norm = 0.0;
      for (final val in embedding) {
        norm += val * val;
      }
      if (norm > 0) {
        norm = 1.0 / (norm + 0.0001); // Avoid division by zero
        for (int i = 0; i < embedding.length; i++) {
          embedding[i] *= norm;
        }
      }
      
    } catch (e) {
      print('Embedding error: $e');
    }
    
    return embedding;
  }

  /// Extract face crop as bytes for perceptual hashing
  static Future<Uint8List?> _extractFaceCropBytes(
    img.Image image,
    ui.Rect boundingBox,
  ) async {
    try {
      // Crop face with small padding
      const padding = 0.1;
      final width = boundingBox.width;
      final height = boundingBox.height;
      
      final left = (boundingBox.left - width * padding).clamp(0, image.width - 1).toInt();
      final top = (boundingBox.top - height * padding).clamp(0, image.height - 1).toInt();
      final right = (boundingBox.right + width * padding).clamp(0, image.width).toInt();
      final bottom = (boundingBox.bottom + height * padding).clamp(0, image.height).toInt();

      final cropped = img.copyCrop(
        image,
        x: left,
        y: top,
        width: right - left,
        height: bottom - top,
      );

      return Uint8List.fromList(img.encodeJpg(cropped, quality: 90));
    } catch (e) {
      return null;
    }
  }

  /// Extract face crop for thumbnail
  static Future<Uint8List?> extractFaceCrop(
    AssetEntity photo,
    ui.Rect boundingBox,
  ) async {
    try {
      final file = await photo.file;
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);
      if (image == null) return null;

      // Crop face with padding
      const padding = 0.3; // More padding for better thumbnails
      final width = boundingBox.width;
      final height = boundingBox.height;
      
      final left = (boundingBox.left - width * padding).clamp(0, image.width - 1).toInt();
      final top = (boundingBox.top - height * padding).clamp(0, image.height - 1).toInt();
      final right = (boundingBox.right + width * padding).clamp(0, image.width).toInt();
      final bottom = (boundingBox.bottom + height * padding).clamp(0, image.height).toInt();

      final cropped = img.copyCrop(
        image,
        x: left,
        y: top,
        width: right - left,
        height: bottom - top,
      );

      // Resize to thumbnail size
      final thumbnail = img.copyResize(cropped, width: 150, height: 150);

      return Uint8List.fromList(img.encodeJpg(thumbnail, quality: 85));
    } catch (e) {
      print('Face crop error: $e');
      return null;
    }
  }

  static void dispose() {
    _faceDetector.close();
  }
}
