/// Formats a rupee amount in the Indian grouping style: ₹6,02,500.
String formatInr(num amount) {
  final negative = amount < 0;
  final whole = amount.abs().round().toString();
  String grouped;
  if (whole.length <= 3) {
    grouped = whole;
  } else {
    final last3 = whole.substring(whole.length - 3);
    var rest = whole.substring(0, whole.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    grouped = '${parts.join(',')},$last3';
  }
  return '${negative ? '-' : ''}₹$grouped';
}

/// Parses user input such as "2,410" or " 250.5 ". Returns null if invalid.
double? parseNumber(String s) => double.tryParse(s.replaceAll(',', '').trim());
