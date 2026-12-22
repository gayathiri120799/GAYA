import 'package:intl/intl.dart';

class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _inrWhole = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrExact = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final DateFormat _dateDisplay = DateFormat('dd MMM yyyy');
  static final DateFormat _dateLong = DateFormat('dd MMMM yyyy');
  static final DateFormat _dateTimeDisplay = DateFormat('dd MMM yyyy, hh:mm a');

  static String inr(num amount, {bool decimals = false}) {
    if (!amount.isFinite) return '₹0';
    return decimals ? _inrExact.format(amount) : _inrWhole.format(amount.round());
  }

  static String compactInr(num amount) {
    if (amount >= 10000000) {
      return '₹${(amount / 10000000).toStringAsFixed(2)} Cr';
    }
    if (amount >= 100000) {
      return '₹${(amount / 100000).toStringAsFixed(2)} L';
    }
    if (amount >= 1000) {
      return '₹${(amount / 1000).toStringAsFixed(1)} K';
    }
    return inr(amount);
  }

  static String percent(num value, {int decimals = 2}) =>
      '${value.toStringAsFixed(decimals)}%';

  static String date(DateTime date) => _dateDisplay.format(date);
  static String longDate(DateTime date) => _dateLong.format(date);
  static String dateTime(DateTime date) => _dateTimeDisplay.format(date);
}
