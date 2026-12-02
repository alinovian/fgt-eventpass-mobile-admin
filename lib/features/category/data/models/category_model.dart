import '../../domain/entities/category.dart';

class CategoryModel extends Category {
  const CategoryModel({
    required super.id,
    required super.name,
    required super.priority,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    // Safely convert id to int (handle both String and int from API)
    final dynamic idValue = json['id'];
    final int id = idValue is int ? idValue : int.tryParse(idValue.toString()) ?? 0;

    // Safely convert priority to int (handle both String and int from API)
    final dynamic priorityValue = json['priority'];
    final int priority = priorityValue is int 
        ? priorityValue 
        : (priorityValue != null ? (int.tryParse(priorityValue.toString()) ?? 0) : 0);

    return CategoryModel(
      id: id,
      name: json['name'] as String? ?? '',
      priority: priority,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'priority': priority};
  }
}
