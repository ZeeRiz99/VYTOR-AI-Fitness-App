/// Unit conversion. Storage is always metric (kg, cm); the UI converts at
/// the edges according to the user's `weight_unit` / `length_unit`.
library;

enum WeightUnit { kg, lb }

enum LengthUnit {
  cm,
  ftIn;

  /// Value stored in `user_settings.length_unit`.
  String get dbValue => this == cm ? 'cm' : 'ft_in';

  static LengthUnit fromDb(String v) => v == 'ft_in' ? ftIn : cm;
}

abstract final class Units {
  static const double lbPerKg = 2.2046226218;
  static const double cmPerInch = 2.54;

  static double kgToLb(double kg) => kg * lbPerKg;
  static double lbToKg(double lb) => lb / lbPerKg;

  /// Whole feet and inches (inches rounded; 5' 11.6" becomes 6' 0").
  static (int feet, int inches) cmToFtIn(double cm) {
    final totalInches = (cm / cmPerInch).round();
    return (totalInches ~/ 12, totalInches % 12);
  }

  static double ftInToCm(int feet, double inches) =>
      (feet * 12 + inches) * cmPerInch;

  /// Display weight in [unit], 1 decimal place, trailing ".0" dropped.
  static String formatWeight(double kg, WeightUnit unit) {
    final v = unit == WeightUnit.kg ? kg : kgToLb(kg);
    return '${_trim(v)} ${unit.name}';
  }

  static String formatHeight(double cm, LengthUnit unit) {
    if (unit == LengthUnit.cm) return '${cm.round()} cm';
    final (ft, inch) = cmToFtIn(cm);
    return "$ft' $inch\"";
  }

  static String _trim(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }
}
