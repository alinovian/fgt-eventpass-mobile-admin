import 'package:dartz/dartz.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../data_source/category_remote_data_source.dart';
import '../models/category_model.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final CategoryRemoteDataSource remoteDataSource;

  CategoryRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Exception, List<Category>>> getCategories() async {
    try {
      final categoriesData = await remoteDataSource.getCategories();
      final categories = categoriesData
          .map((categoryData) => CategoryModel.fromJson(categoryData))
          .cast<Category>()
          .toList();

      // Sort by priority if available
      categories.sort((a, b) => a.priority.compareTo(b.priority));

      return Right(categories);
    } catch (e) {
      print('CategoryRepository error: $e');

      // Provide fallback default categories if API fails
      final fallbackCategories = <Category>[
        const Category(id: 1, name: 'VIP', priority: 1),
        const Category(id: 2, name: 'Reguler', priority: 2),
        const Category(id: 3, name: 'Media', priority: 3),
      ];

      print('Using fallback categories: ${fallbackCategories.length} items');

      // Return fallback data instead of error, but log the issue
      return Right(fallbackCategories);
    }
  }
}
