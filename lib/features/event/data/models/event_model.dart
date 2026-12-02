import '../../domain/entities/event.dart';

/// Data model for Event entity
/// Handles JSON serialization and database mapping
class EventModel extends Event {
  const EventModel({
    required super.id,
    required super.userID,
    required super.name,
    required super.description,
    required super.location,
    required super.date,
    required super.time,
    required super.token,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: int.parse(json['id'].toString()),
      userID: int.parse(json['userID'].toString()),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      location: json['location'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      token: json['token'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userID': userID,
      'name': name,
      'description': description,
      'location': location,
      'date': date,
      'time': time,
      'token': token,
    };
  }
}
