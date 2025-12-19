import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// Perceptual Hash (pHash) Implementation
/// Detects similar images regardless of filename, resolution, or compression
class PerceptualHash {
  /// Generate a perceptual hash for an image
  /// Returns a 64-bit hash as a String
  static String generateHash(Uint8List imageBytes) {
    try {
      // Decode image
      img.Image? image = img.decodeImage(imageBytes);
      if (image == null) return '';

      // Step 1: Resize to 32x32 (standardize size)
      img.Image resized = img.copyResize(image, width: 32, height: 32);

      // Step 2: Convert to grayscale
      img.Image grayscale = img.grayscale(resized);

      // Step 3: Reduce to 8x8 for DCT
      img.Image reduced = img.copyResize(grayscale, width: 8, height: 8);

      // Step 4: Calculate average pixel value
      double average = _calculateAverage(reduced);

      // Step 5: Generate hash based on pixel values vs average
      String hash = _generateBitString(reduced, average);

      return hash;
    } catch (e) {
      return '';
    }
  }

  /// Calculate average pixel value
  static double _calculateAverage(img.Image image) {
    int sum = 0;
    int count = 0;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        sum += pixel.r.toInt(); // Grayscale, so R=G=B
        count++;
      }
    }

    return count > 0 ? sum / count : 0;
  }

  /// Generate bit string from pixels compared to average
  static String _generateBitString(img.Image image, double average) {
    StringBuffer hash = StringBuffer();

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        hash.write(pixel.r > average ? '1' : '0');
      }
    }

    return hash.toString();
  }

  /// Calculate Hamming distance between two hashes
  /// Returns number of different bits (0-64)
  /// Lower distance = more similar images
  static int hammingDistance(String hash1, String hash2) {
    if (hash1.length != hash2.length) return 64;

    int distance = 0;
    for (int i = 0; i < hash1.length; i++) {
      if (hash1[i] != hash2[i]) {
        distance++;
      }
    }

    return distance;
  }

  /// Calculate similarity percentage between two hashes
  /// Returns 0-100 (100 = identical)
  static double similarity(String hash1, String hash2) {
    if (hash1.isEmpty || hash2.isEmpty) return 0;

    int distance = hammingDistance(hash1, hash2);
    return ((64 - distance) / 64) * 100;
  }

  /// Check if two hashes represent similar images
  /// Default threshold: 95% similarity (increased to reduce false positives)
  static bool areSimilar(String hash1, String hash2, {double threshold = 95.0}) {
    return similarity(hash1, hash2) >= threshold;
  }
}
