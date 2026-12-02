import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecase/get_categories.dart';
import 'category_event.dart';
import 'category_state.dart';

class CategoryBloc extends Bloc<CategoryEvent, CategoryState> {
  final GetCategories getCategories;

  CategoryBloc({required this.getCategories}) : super(const CategoryInitial()) {
    on<LoadCategories>(_onLoadCategories);
  }

  Future<void> _onLoadCategories(
    LoadCategories event,
    Emitter<CategoryState> emit,
  ) async {
    emit(const CategoryLoading());

    try {
      final result = await getCategories();

      result.fold(
        (exception) {
          print('CategoryBloc error: $exception');
          emit(CategoryError(message: exception.toString()));
        },
        (categories) {
          print('CategoryBloc success: Loaded ${categories.length} categories');
          emit(CategoryLoaded(categories: categories));
        },
      );
    } catch (e) {
      print('CategoryBloc unexpected error: $e');
      emit(CategoryError(message: 'Unexpected error: $e'));
    }
  }
}
