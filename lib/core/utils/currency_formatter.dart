import 'package:intl/intl.dart';

class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  /// Format nominal Rupiah bulat, contoh: Rp 1.250.000.
  /// Jika [signed] true, pemasukan memakai '+' dan pengeluaran memakai '−'.
  static String format(int amount, {bool signed = false}) {
    final absFormatted = _rupiahFormat.format(amount.abs()).trim();
    if (!signed) {
      return amount < 0 ? '−$absFormatted' : absFormatted;
    }
    if (amount > 0) return '+$absFormatted';
    if (amount < 0) return '−$absFormatted';
    return absFormatted;
  }

  static String formatPlainNumber(int amount) {
    return NumberFormat.decimalPattern('id_ID').format(amount);
  }
}
