import 'package:intl/intl.dart';

final _weight = NumberFormat('0.##', 'es');

/// Such as "42,5".
String weightText(double kg) => _weight.format(kg);

/// Accepts a comma or a point. Null when it is not a number.
double? parseWeight(String text) {
  final kg = double.tryParse(text.trim().replaceAll(',', '.'));
  // The server keeps two decimals.
  return kg == null ? null : (kg * 100).roundToDouble() / 100;
}
