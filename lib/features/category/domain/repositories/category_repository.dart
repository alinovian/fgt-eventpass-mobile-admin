import 'package:dartz/dartz.dart';
import '../entities/category.dart';

abstract class CategoryRepository {
  Future<Either<Exception, List<Category>>> getCategories();
}
