import 'package:intl/intl.dart';

extension MatchDateFormatting on DateTime {
  String get matchTime => DateFormat('HH:mm').format(toLocal());
  String get shortMatchDate =>
      DateFormat('dd MMM, EEE', 'tr').format(toLocal());
}
