import 'package:intl/intl.dart';

/// Helper pemformatan angka, mata uang Rupiah, persentase, dan waktu Indonesia.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _rupiahFull = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String rupiah(int amount) {
    return _rupiahFull.format(amount);
  }

  static String rupiahShort(int amount) {
    final jt = amount / 1000000.0;
    if (jt >= 1) {
      final formatted = jt.toStringAsFixed(jt == jt.roundToDouble() ? 0 : 1);
      return 'Rp ${formatted.replaceAll('.', ',')} jt';
    }
    return rupiah(amount);
  }

  static String percent(double ratio, {int decimals = 1}) {
    final value = (ratio * 100).toStringAsFixed(decimals);
    return '${value.replaceAll('.', ',')}%';
  }

  static String percentValue(double percentVal, {int decimals = 1}) {
    final value = percentVal.toStringAsFixed(decimals);
    return '${value.replaceAll('.', ',')}%';
  }

  static String dateTimeShort(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} $hour:$min';
  }
}
