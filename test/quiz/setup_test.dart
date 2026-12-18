import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/repositories/category_repository.dart';
import 'package:quiz_arena/features/quiz/quiz_config.dart';
import 'package:quiz_arena/features/quiz/setup_view_model.dart';

class TestCategories extends Mock implements CategoryRepository {}

void main() {
  const categories = [
    Category(id: '17', name: 'Science'),
    Category(id: '23', name: 'History'),
  ];
  test('setup rejects duplicate names and bad question counts', () async {
    final repository = TestCategories();
    when(repository.getCategories).thenAnswer((_) async => categories);
    final vm = SetupViewModel(
      mode: QuizMode.passPlay,
      categoryRepository: repository,
    );
    addTearDown(vm.dispose);
    await vm.loadCategories();
    vm.select(categories.first);
    vm.setName(0, 'Ada');
    vm.setName(1, ' ada ');
    expect(vm.canStart, false);
    vm.setName(1, 'Grace');
    expect(vm.canStart, true);
    vm.setAmount(51);
    expect(vm.buildConfig(), isNull);
    vm.setAmount(5);
    expect(vm.buildConfig()!.playerNames, ['Ada', 'Grace']);
  });
  test(
    'daily rotation does not depend on the API list order and cannot be edited',
    () async {
      final first = TestCategories();
      when(first.getCategories).thenAnswer((_) async => categories);
      final second = TestCategories();
      when(second.getCategories)
          .thenAnswer((_) async => categories.reversed.toList());
      final a = SetupViewModel(mode: QuizMode.daily, categoryRepository: first);
      final b = SetupViewModel(
        mode: QuizMode.daily,
        categoryRepository: second,
      );
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await a.loadCategories();
      await b.loadCategories();
      expect(a.selected!.id, b.selected!.id);
      final selected = a.selected;
      a.setAmount(50);
      a.setDifficulty('hard');
      a.select(categories.last);
      expect(a.amount, 10);
      expect(a.difficulty, 'medium');
      expect(a.selected, selected);
    },
  );
}
