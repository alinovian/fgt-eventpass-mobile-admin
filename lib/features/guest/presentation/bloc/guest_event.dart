import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Base class for all guest-related events
abstract class GuestEvent extends Equatable {
  const GuestEvent();

  @override
  List<Object> get props => [];
}

/// Event to load all guests from repository
class LoadGuests extends GuestEvent {}

/// Event to load guests filtered by user ID
class LoadGuestsByUserId extends GuestEvent {
  final int userId;

  const LoadGuestsByUserId({required this.userId});

  @override
  List<Object> get props => [userId];
}

/// Event to load event participants with optional cache refresh
class LoadEventParticipants extends GuestEvent {
  final int eventId;
  final bool forceRefresh;

  const LoadEventParticipants({
    required this.eventId,
    this.forceRefresh = false,
  });

  @override
  List<Object> get props => [eventId, forceRefresh];
}

/// Event to search guests by query string
class SearchGuests extends GuestEvent {
  final String query;

  const SearchGuests({required this.query});

  @override
  List<Object> get props => [query];
}

class LoadGuestById extends GuestEvent {
  final int id;

  const LoadGuestById({required this.id});

  @override
  List<Object> get props => [id];
}

class CreateGuestRequested extends GuestEvent {
  final int userID;
  final String fullName;
  final String affiliation;
  final String email;
  final String phone;
  final String? faceEmbedding;
  final String? photoUrl;
  final File? photo;

  const CreateGuestRequested({
    required this.userID,
    required this.fullName,
    required this.affiliation,
    required this.email,
    required this.phone,
    this.faceEmbedding,
    this.photoUrl,
    this.photo,
  });

  @override
  List<Object> get props => [userID, fullName, affiliation, email, phone];
}

class UpdateGuestRequested extends GuestEvent {
  final int id;
  final int userID;
  final String fullName;
  final String affiliation;
  final String email;
  final String phone;
  final String? faceEmbedding;
  final String? photoUrl;
  final File? photo;

  const UpdateGuestRequested({
    required this.id,
    required this.userID,
    required this.fullName,
    required this.affiliation,
    required this.email,
    required this.phone,
    this.faceEmbedding,
    this.photoUrl,
    this.photo,
  });

  @override
  List<Object> get props => [id, userID, fullName, affiliation, email, phone];
}

class DeleteGuestRequested extends GuestEvent {
  final int id;

  const DeleteGuestRequested({required this.id});

  @override
  List<Object> get props => [id];
}

class RefreshGuests extends GuestEvent {}

class GenerateIndividualQr extends GuestEvent {
  final BuildContext context;
  final int guestId;
  final String guestName;
  final int? activeEventId;
  final String? eventName;
  final bool showShareDialog;

  const GenerateIndividualQr({
    required this.context,
    required this.guestId,
    required this.guestName,
    this.activeEventId,
    this.eventName,
    this.showShareDialog = true,
  });

  @override
  List<Object> get props => [guestId, guestName];
}

class GenerateAllEventQrs extends GuestEvent {
  final BuildContext context;
  final int eventId;
  final String eventName;

  const GenerateAllEventQrs({
    required this.context,
    required this.eventId,
    required this.eventName,
  });

  @override
  List<Object> get props => [eventId, eventName];
}

class ClearGuests extends GuestEvent {}

// New events for face recognition
class ProcessFaceImage extends GuestEvent {
  final File imageFile;

  const ProcessFaceImage({required this.imageFile});

  @override
  List<Object> get props => [imageFile];
}

class CreateGuestWithFaceRequested extends GuestEvent {
  final int userID;
  final String fullName;
  final String affiliation;
  final String email;
  final String phone;
  final File? photo;

  const CreateGuestWithFaceRequested({
    required this.userID,
    required this.fullName,
    required this.affiliation,
    required this.email,
    required this.phone,
    this.photo,
  });

  @override
  List<Object> get props => [userID, fullName, affiliation, email, phone];
}

class CreateEventGuestRequested extends GuestEvent {
  final int eventId;
  final int guestId;
  final int categoryId;

  const CreateEventGuestRequested({
    required this.eventId,
    required this.guestId,
    required this.categoryId,
  });

  @override
  List<Object> get props => [eventId, guestId, categoryId];
}
