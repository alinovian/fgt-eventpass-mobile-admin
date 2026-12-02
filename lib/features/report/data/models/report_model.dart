import '../../domain/entities/report.dart';

class ReportModel extends Report {
  const ReportModel({
    required super.id,
    required super.name,
    required super.date,
    required super.time,
    required super.totalGuests,
    required super.totalPresent,
    required super.percentage,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: int.parse(json['id'].toString()),
      name: json['name'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      totalGuests: int.parse(json['total_guests'].toString()),
      totalPresent: int.parse(json['total_present'].toString()),
      percentage: int.parse(json['percentage'].toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'date': date,
      'time': time,
      'total_guests': totalGuests,
      'total_present': totalPresent,
      'percentage': percentage,
    };
  }
}
