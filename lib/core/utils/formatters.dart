import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final _currency =
      NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
  static final _date = DateFormat('dd/MM/yyyy');
  static final _time = DateFormat('HH:mm');
  static final _dateTime = DateFormat('dd/MM/yyyy HH:mm');
  static final _monthYear = DateFormat('MMMM yyyy');
  static final _dayMonth = DateFormat('dd MMM');

  static String currency(num value) => _currency.format(value);
  static String date(DateTime d) => _date.format(d);
  static String time(DateTime d) => _time.format(d);
  static String dateTime(DateTime d) => _dateTime.format(d);
  static String monthYear(DateTime d) => _monthYear.format(d);
  static String dayMonth(DateTime d) => _dayMonth.format(d);

  static String minutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h <= 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  static String hm(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String monthYearFormatter(DateTime date, String locale) {
    return DateFormat('MMMM yyyy', locale).format(date);
  }
}
