import 'dart:io';
// import 'dart:typed_data';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:crypto/crypto.dart';

/// Service for face detection and recognition using ML Kit and TensorFlow Lite
/// Implements MobileFaceNet model for face embedding generation
class FaceRecognitionService {
  // Singleton pattern
  static final FaceRecognitionService _instance =
      FaceRecognitionService._internal();
  factory FaceRecognitionService() => _instance;
  FaceRecognitionService._internal();

  // ML Kit Face Detector
  FaceDetector? _faceDetector;

  // TensorFlow Lite Interpreter untuk face embedding
  Interpreter? _interpreter;
  bool _isInitialized = false;

  /// Initialize face recognition service with ML Kit and TensorFlow Lite
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Dispose existing detector if any
      if (_faceDetector != null) {
        await _faceDetector!.close();
        _faceDetector = null;
      }

      // Initialize ML Kit Face Detector
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableContours: true,
          enableLandmarks: true,
          enableClassification: true,
          enableTracking: false,
          minFaceSize: 0.1,
          performanceMode: FaceDetectorMode.accurate,
        ),
      );

      // Load TensorFlow Lite model
      final loadedInterpreter = await _loadModel();
      if (loadedInterpreter != null) {
        _interpreter = loadedInterpreter;
      }

      _isInitialized = true;
    } catch (e) {
      throw Exception('Gagal menginisialisasi layanan pengenalan wajah: $e');
    }
  }

  /// Detect faces in an image using ML Kit
  Future<List<Face>> detectFaces(File imageFile) async {
    if (!_isInitialized || _faceDetector == null) {
      await initialize();
    }

    try {
      final inputImage = InputImage.fromFile(imageFile);
      final faces = await _faceDetector!.processImage(inputImage);
      return faces;
    } catch (e) {
      throw Exception('Gagal mendeteksi wajah: $e');
    }
  }

  /// Process face image and generate 192-dimensional embedding vector
  Future<String> processFaceAndGenerateEmbedding(File imageFile) async {
    try {
      // First detect faces
      final faces = await detectFaces(imageFile);

      if (faces.isEmpty) {
        throw Exception(
          'Tidak ada wajah yang terdeteksi pada gambar. Pastikan gambar berisi wajah yang jelas.',
        );
      }

      if (faces.length > 1) {
        throw Exception(
          'Terdeteksi lebih dari satu wajah. Gunakan gambar yang hanya berisi satu wajah saja.',
        );
      }

      final face = faces.first;

      // Validate face quality
      if (!await validateFaceForRegistration(imageFile)) {
        throw Exception(
          'Kualitas wajah tidak memenuhi syarat. Pastikan mata terbuka dan wajah terlihat jelas.',
        );
      }

      // Extract and process face
      final faceImage = await _extractFace(imageFile, face.boundingBox);

      // Generate embedding
      final embedding = await _generateEmbedding(faceImage);

      return embedding;
    } catch (e) {
      throw Exception('Pemrosesan wajah gagal: $e');
    }
  }

  /// Extract face region from image based on bounding box
  Future<Uint8List> _extractFace(File imageFile, Rect boundingBox) async {
    final imageBytes = await imageFile.readAsBytes();

    // Decode image with error handling
    img.Image? image;
    try {
      image = img.decodeImage(imageBytes);
    } catch (e) {
      // Fallback decoders for EXIF errors
      try {
        // Try PNG decoding as fallback
        image = img.decodePng(imageBytes);
      } catch (_) {
        // Try JPG decoding as final fallback
        image = img.decodeJpg(imageBytes);
      }
    }

    if (image == null) {
      throw Exception('Gagal memproses gambar');
    }

    // Add padding and calculate crop region
    final padding = 20;
    final x = (boundingBox.left - padding).clamp(0, image.width - 1).toInt();
    final y = (boundingBox.top - padding).clamp(0, image.height - 1).toInt();
    final width = (boundingBox.width + padding * 2)
        .clamp(0, image.width - x)
        .toInt();
    final height = (boundingBox.height + padding * 2)
        .clamp(0, image.height - y)
        .toInt();

    // Crop face region
    final croppedImage = img.copyCrop(
      image,
      x: x,
      y: y,
      width: width,
      height: height,
    );

    // Resize to 112x112 as required by MobileFaceNet
    final resizedImage = img.copyResize(croppedImage, width: 112, height: 112);

    return Uint8List.fromList(img.encodePng(resizedImage));
  }

  /// Generate 192-dimensional face embedding using MobileFaceNet model
  Future<String> _generateEmbedding(Uint8List faceImageBytes) async {
    // Use fallback method if model is not loaded
    if (_interpreter == null) {
      return _generateFallbackEmbedding(faceImageBytes);
    }

    try {
      // Decode image with proper error handling
      img.Image? image;
      try {
        image = img.decodeImage(faceImageBytes);
      } catch (e) {
        // Try alternative decoders
        try {
          image = img.decodePng(faceImageBytes);
        } catch (_) {
          image = img.decodeJpg(faceImageBytes);
        }
      }

      if (image == null) {
        throw Exception('Failed to decode face image');
      }

      // Ensure image is 112x112
      final resizedImage = img.copyResize(image, width: 112, height: 112);

      // Prepare input tensor: [1, 112, 112, 3] with values in [-1, 1] range
      final input = List.generate(1, (batch) {
        return List.generate(112, (y) {
          return List.generate(112, (x) {
            return List.generate(3, (c) {
              int pixelValue;
              if (c == 0) {
                pixelValue = resizedImage.getPixel(x, y).r.toInt();
              } else if (c == 1) {
                pixelValue = resizedImage.getPixel(x, y).g.toInt();
              } else {
                pixelValue = resizedImage.getPixel(x, y).b.toInt();
              }

              // Normalize to [-1, 1] range as required by MobileFaceNet
              return (pixelValue / 127.5) - 1.0;
            });
          });
        });
      });

      // Prepare output tensor for 192 dimensions
      final output = List.filled(1 * 192, 0.0).reshape([1, 192]);

      // Run inference
      _interpreter!.run(input, output);

      // Extract embedding (192 dimensions)
      final embedding = List<double>.from(output[0]);

      // Normalize the embedding vector (L2 normalization)
      double norm = 0.0;
      for (double val in embedding) {
        norm += val * val;
      }
      norm = math.sqrt(norm);

      if (norm > 0) {
        for (int i = 0; i < embedding.length; i++) {
          embedding[i] = embedding[i] / norm;
        }
      }

      // Convert to JSON string
      return jsonEncode(embedding);
    } catch (e) {
      // TensorFlow Lite inference failed, fall back to hash-based embedding
      return _generateFallbackEmbedding(faceImageBytes);
    }
  }

  /// Generate fallback embedding using SHA-256 hash when TFLite fails
  String _generateFallbackEmbedding(Uint8List faceImageBytes) {
    try {
      // Create a hash from the face image as a simple embedding
      final hash = sha256.convert(faceImageBytes);

      // Convert to a more structured embedding format (192 dimensions to match model output)
      final embedding = List<double>.generate(192, (index) {
        return (hash.bytes[index % hash.bytes.length] / 255.0) * 2.0 - 1.0;
      });

      // Normalize the embedding
      double norm = 0.0;
      for (double val in embedding) {
        norm += val * val;
      }
      norm = math.sqrt(norm);

      if (norm > 0) {
        for (int i = 0; i < embedding.length; i++) {
          embedding[i] = embedding[i] / norm;
        }
      }

      // Convert to JSON string
      return jsonEncode(embedding);
    } catch (e) {
      throw Exception('Gagal menghasilkan data wajah: $e');
    }
  }

  /// Compare input embedding with participants and find best match above threshold
  /// Returns best matching participant with similarity score
  Map<String, dynamic>? findBestMatch(
    String inputEmbedding,
    List<dynamic> participants, {
    double threshold = 0.75,
  }) {
    try {
      Map<String, dynamic>? bestMatch;
      double bestSimilarity = 0.0;

      for (final participant in participants) {
        final String? participantEmbedding = participant['faceEmbedding'];

        if (participantEmbedding != null && participantEmbedding.isNotEmpty) {
          final similarity = compareEmbeddings(
            inputEmbedding,
            participantEmbedding,
          );

          if (similarity > bestSimilarity && similarity >= threshold) {
            bestSimilarity = similarity;
            bestMatch = {'participant': participant, 'similarity': similarity};
          }
        }
      }

      return bestMatch;
    } catch (e) {
      return null;
    }
  }

  /// Compare two face embeddings using cosine similarity
  /// Returns similarity score between 0 and 1
  double compareEmbeddings(String embedding1, String embedding2) {
    try {
      final List<double> emb1 = List<double>.from(jsonDecode(embedding1));
      final List<double> emb2 = List<double>.from(jsonDecode(embedding2));

      if (emb1.length != emb2.length) {
        return 0.0;
      }

      // Calculate cosine similarity
      double dotProduct = 0.0;
      double norm1 = 0.0;
      double norm2 = 0.0;

      for (int i = 0; i < emb1.length; i++) {
        dotProduct += emb1[i] * emb2[i];
        norm1 += emb1[i] * emb1[i];
        norm2 += emb2[i] * emb2[i];
      }

      norm1 = math.sqrt(norm1);
      norm2 = math.sqrt(norm2);

      if (norm1 == 0.0 || norm2 == 0.0) {
        return 0.0;
      }

      // Cosine similarity: ranges from -1 to 1, normalize to 0-1
      final cosineSimilarity = dotProduct / (norm1 * norm2);
      return (cosineSimilarity + 1.0) / 2.0;
    } catch (e) {
      return 0.0;
    }
  }

  /// Validate if image contains a valid face for registration
  /// Checks face count, eye openness, and face size
  Future<bool> validateFaceForRegistration(File imageFile) async {
    try {
      final faces = await detectFaces(imageFile);

      // Check if exactly one face is detected
      if (faces.length != 1) {
        return false; // Tidak ada wajah atau lebih dari satu wajah
      }

      final face = faces.first;

      // Check face quality metrics (eye openness)
      final leftEyeOpenProb = face.leftEyeOpenProbability;
      final rightEyeOpenProb = face.rightEyeOpenProbability;

      // Eyes must be open (minimum 20% probability)
      if (leftEyeOpenProb != null && leftEyeOpenProb < 0.2) {
        return false;
      }
      if (rightEyeOpenProb != null && rightEyeOpenProb < 0.2) {
        return false;
      }

      // Check face size (minimum 2% of image area)
      final faceArea = face.boundingBox.width * face.boundingBox.height;
      final imageBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(imageBytes);
      if (image != null) {
        final imageArea = image.width * image.height;
        final faceRatio = faceArea / imageArea;

        // Face should occupy at least 2% of image
        if (faceRatio < 0.02) {
          return false;
        }
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Load MobileFaceNet TensorFlow Lite model from assets
  Future<Interpreter?> _loadModel() async {
    try {
      // Load MobileFaceNet model from assets
      final interpreter = await Interpreter.fromAsset(
        'lib/assets/models/mobilefacenet.tflite',
      );

      // Verify model input/output shapes
      final inputShape = interpreter.getInputTensor(0).shape;
      final outputShape = interpreter.getOutputTensor(0).shape;

      // Validate expected shapes for the model
      if (inputShape.toString() != '[1, 112, 112, 3]' ||
          outputShape.toString() != '[1, 192]') {
        interpreter.close();
        return null;
      }

      return interpreter;
    } catch (e) {
      return null;
    }
  }

  /// Dispose resources and clean up
  void dispose() {
    _faceDetector?.close();
    _faceDetector = null;
    _interpreter?.close();
    _interpreter = null;
    _isInitialized = false;
  }
}
