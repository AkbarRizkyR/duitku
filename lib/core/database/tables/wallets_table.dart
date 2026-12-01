import 'package:drift/drift.dart';

class Wallets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  // Nilai: 'cash', 'bank', 'ewallet'
  TextColumn get type => text()();
  IntColumn get initialBalance => integer().withDefault(const Constant(0))();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
