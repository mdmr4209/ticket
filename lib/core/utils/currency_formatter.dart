/// Fast, allocation-light BDT currency formatting.
abstract final class CurrencyFormatter {
  static String formatBdt(int amount, {bool showSign = false}) {
    final isNegative = amount < 0;
    final absVal = amount.abs();
    final digits = absVal.toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }

    final prefix = isNegative
        ? '-৳'
        : showSign && amount > 0
            ? '+৳'
            : '৳';
    return '$prefix$buffer';
  }

  static String formatDelta(int delta) {
    if (delta == 0) return 'Same price';
    return '${formatBdt(delta, showSign: true)} diff';
  }
}
