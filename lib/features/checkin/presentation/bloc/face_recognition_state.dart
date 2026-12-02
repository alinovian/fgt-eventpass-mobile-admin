import 'package:camera/camera.dart';
import 'dart:io';
import 'package:equatable/equatable.dart';

abstract class FaceRecognitionState extends Equatable {
  const FaceRecognitionState();

  @override
  List<Object?> get props => [];
}

class CameraInitial extends FaceRecognitionState {
  const CameraInitial();
}

class CameraInitializing extends FaceRecognitionState {
  const CameraInitializing();
}

class CameraInitialized extends FaceRecognitionState {
  final CameraController controller;
  final CameraLensDirection lensDirection;
  final bool isFlashOn;
  final int rebuildKey; // Add rebuild key to force widget recreation

  const CameraInitialized(
    this.controller, {
    this.lensDirection = CameraLensDirection.back,
    this.isFlashOn = false,
    this.rebuildKey = 0,
  });

  @override
  List<Object?> get props => [controller, lensDirection, isFlashOn, rebuildKey];
}

class CameraError extends FaceRecognitionState {
  final String message;

  const CameraError(this.message);

  @override
  List<Object?> get props => [message];
}

class FaceProcessingSuccess extends FaceRecognitionState {
  final String faceEmbedding;
  final File capturedImage;
  final CameraLensDirection lensDirection;

  const FaceProcessingSuccess(
    this.faceEmbedding,
    this.capturedImage, {
    this.lensDirection = CameraLensDirection.back,
  });

  @override
  List<Object?> get props => [faceEmbedding, capturedImage, lensDirection];
}

class FaceProcessingError extends FaceRecognitionState {
  final String message;

  const FaceProcessingError(this.message);

  @override
  List<Object?> get props => [message];
}
