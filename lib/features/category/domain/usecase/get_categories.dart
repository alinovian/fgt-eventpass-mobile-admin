import 'package:dartz/dartz.dart';
import '../entities/category.dart';
import '../repositories/category_repository.dart';

class GetCategories {
  final CategoryRepository repository;

  GetCategories(this.repository);

  Future<Either<Exception, List<Category>>> call() async {
    return await repository.getCategories();
  }
}
