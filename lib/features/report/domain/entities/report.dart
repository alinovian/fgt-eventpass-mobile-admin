class Report {
  final int id;
  final String name;
  final String date;
  final String time;
  final int totalGuests;
  final int totalPresent;
  final int percentage;

  const Report({
    required this.id,
    required this.name,
    required this.date,
    required this.time,
    required this.totalGuests,
    required this.totalPresent,
    required this.percentage,
  });
}
