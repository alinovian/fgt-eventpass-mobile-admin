import 'package:equatable/equatable.dart';

/// Event entity representing an event in the application
/// Contains all essential event information and attributes
class Event extends Equatable {
  final int id;
  final int userID;
  final String name;
  final String description;
  final String location;
  final String date;
  final String time;
  final String token;

  const Event({
    required this.id,
    required this.userID,
    required this.name,
    required this.description,
    required this.location,
    required this.date,
    required this.time,
    required this.token,
  });

  @override
  List<Object?> get props => [id, userID, name, date, time, location, token];
}
