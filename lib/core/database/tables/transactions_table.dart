import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'wallets_table.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Nilai: 'income', 'expense', 'transfer'
  TextColumn get type => text()();
  // Nominal dalam Rupiah penuh (int) untuk menghindari galat pembulatan
  IntColumn get amount => integer()();
  @ReferenceName('walletTransactions')
  IntColumn get walletId => integer().references(Wallets, #id)();
  @ReferenceName('incomingTransferTransactions')
  IntColumn get toWalletId => integer().nullable().references(Wallets, #id)();
  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
