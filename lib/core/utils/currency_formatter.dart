import 'package:flutter/services.dart';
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

  /// Mengubah string nominal berformat (mis. "500.000") menjadi integer.
  static int parse(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    return int.tryParse(digits) ?? 0;
  }
}

/// Formatter input angka Rupiah: menghapus nol di depan dan menambahkan titik ribuan.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final value = int.tryParse(digits);
    if (value == null) return oldValue;
    if (value == 0) {
      return const TextEditingValue(
        text: '0',
        selection: TextSelection.collapsed(offset: 1),
      );
    }
    final formatted = CurrencyFormatter.formatPlainNumber(value);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
