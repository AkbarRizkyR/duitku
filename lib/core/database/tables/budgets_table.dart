import 'package:drift/drift.dart';

import 'categories_table.dart';

class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  // Format 'YYYY-MM'
  TextColumn get month => text().withLength(min: 7, max: 7)();
  IntColumn get limitAmount => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {categoryId, month},
      ];
}
