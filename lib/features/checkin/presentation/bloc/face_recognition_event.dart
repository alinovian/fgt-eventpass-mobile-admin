import 'package:equatable/equatable.dart';

abstract class FaceRecognitionEvent extends Equatable {
  const FaceRecognitionEvent();

  @override
  List<Object?> get props => [];
}

class InitializeCameraEvent extends FaceRecognitionEvent {
  const InitializeCameraEvent();
}

class CaptureAndProcessFaceEvent extends FaceRecognitionEvent {
  const CaptureAndProcessFaceEvent();
}

class ToggleCameraFacingEvent extends FaceRecognitionEvent {
  const ToggleCameraFacingEvent();
}

class ToggleCameraFlashEvent extends FaceRecognitionEvent {
  const ToggleCameraFlashEvent();
}

class DisposeCameraEvent extends FaceRecognitionEvent {
  const DisposeCameraEvent();
}

class ResetCameraStateEvent extends FaceRecognitionEvent {
  const ResetCameraStateEvent();
}

class ReinitializeCameraEvent extends FaceRecognitionEvent {
  const ReinitializeCameraEvent();
}
