import 'package:equatable/equatable.dart';

class Category extends Equatable {
  final int id;
  final String name;
  final int priority;

  const Category({
    required this.id,
    required this.name,
    required this.priority,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int,
      name: json['name'] as String,
      priority: json['priority'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'priority': priority};
  }

  @override
  List<Object> get props => [id, name, priority];
}
