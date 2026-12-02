import 'package:flutter/material.dart';
import '../../../../core/services/qr_code_service.dart';

/// Use case for generating and downloading individual guest QR code
class GenerateIndividualQrUseCase {
  final QrCodeService _qrCodeService;

  GenerateIndividualQrUseCase(this._qrCodeService);

  Future<void> call(GenerateIndividualQrParams params) async {
    return await _qrCodeService.downloadIndividualQr(
      context: params.context,
      guestId: params.guestId,
      guestName: params.guestName,
      activeEventId: params.activeEventId,
      eventName: params.eventName,
      showShareDialog: params.showShareDialog,
    );
  }
}

/// Use case for generating and downloading all QR codes for an event
class GenerateAllEventQrsUseCase {
  final QrCodeService _qrCodeService;

  GenerateAllEventQrsUseCase(this._qrCodeService);

  Future<void> call(GenerateAllEventQrsParams params) async {
    return await _qrCodeService.downloadAllEventQrs(
      context: params.context,
      eventId: params.eventId,
      eventName: params.eventName,
    );
  }
}

class GenerateIndividualQrParams {
  final BuildContext context;
  final int guestId;
  final String guestName;
  final int? activeEventId;
  final String? eventName;
  final bool showShareDialog;

  GenerateIndividualQrParams({
    required this.context,
    required this.guestId,
    required this.guestName,
    this.activeEventId,
    this.eventName,
    this.showShareDialog = true,
  });
}

class GenerateAllEventQrsParams {
  final BuildContext context;
  final int eventId;
  final String eventName;

  GenerateAllEventQrsParams({
    required this.context,
    required this.eventId,
    required this.eventName,
  });
}
