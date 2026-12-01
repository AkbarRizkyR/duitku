import 'package:drift/drift.dart';

class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  IntColumn get targetAmount => integer()();
  DateTimeColumn get deadline => dateTime().nullable()();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
}
