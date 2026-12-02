import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:image/image.dart' as img;

/// Service for image compression with quality optimization
/// Reduces image size while maintaining acceptable visual quality
class ImageCompressionService {
  // Singleton pattern
  static final ImageCompressionService _instance =
      ImageCompressionService._internal();
  factory ImageCompressionService() => _instance;
  ImageCompressionService._internal();

  /// Compress image to target size (default 100KB) with adaptive quality
  Future<File> compressImage(File imageFile, {int maxSizeKB = 100}) async {
    try {
      final fileSize = await imageFile.length();
      final maxSizeBytes = maxSizeKB * 1024;

      // Return original if already below target size
      if (fileSize <= maxSizeBytes) {
        return imageFile;
      }

      // Create temporary file for compressed output
      final tempDir = await getTemporaryDirectory();
      final fileName = path.basenameWithoutExtension(imageFile.path);
      final extension = path.extension(imageFile.path);
      final targetPath = path.join(
        tempDir.path,
        '${fileName}_compressed$extension',
      );

      // Load dan decode image
      final originalBytes = await imageFile.readAsBytes();
      final originalImage = img.decodeImage(originalBytes);

      if (originalImage == null) {
        return imageFile; // Return original if decode fails
      }

      // Start with high quality, reduce iteratively
      int targetWidth = originalImage.width;
      int targetHeight = originalImage.height;
      int quality = 85;
      File? compressedFile;

      // Resize if image is too large (max 1024px)
      if (targetWidth > 1024 || targetHeight > 1024) {
        final aspectRatio = targetWidth / targetHeight;
        if (targetWidth > targetHeight) {
          targetWidth = 1024;
          targetHeight = (1024 / aspectRatio).round();
        } else {
          targetHeight = 1024;
          targetWidth = (1024 * aspectRatio).round();
        }
      }

      // Iteratively compress until target size is reached
      while (quality >= 20) {
        // Resize image
        final resized = img.copyResize(
          originalImage,
          width: targetWidth,
          height: targetHeight,
        );

        // Encode with JPEG quality
        final compressedBytes = img.encodeJpg(resized, quality: quality);

        // Save to temporary file
        compressedFile = File(targetPath);
        await compressedFile.writeAsBytes(compressedBytes);

        final compressedSize = compressedBytes.length;

        // Exit loop if target size is reached
        if (compressedSize <= maxSizeBytes) {
          break;
        }

        // Reduce quality and size for next iteration
        quality -= 15;
        targetWidth = (targetWidth * 0.8).round();
        targetHeight = (targetHeight * 0.8).round();

        // Ensure minimum size
        if (targetWidth < 200 || targetHeight < 200) {
          break;
        }
      }

      return compressedFile ?? imageFile;
    } catch (e) {
      // Return original file on error
      return imageFile;
    }
  }

  /// Get file size in kilobytes
  Future<double> getFileSizeKB(File file) async {
    final bytes = await file.length();
    return bytes / 1024;
  }

  /// Format file size for display (B, KB, MB)
  String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }
}
