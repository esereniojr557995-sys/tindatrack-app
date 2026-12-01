import 'package:flutter/material.dart';
import 'package:tindatrack/services/settings.dart';

/// Accent used for the big sales number. Change it to restyle the app.
const marigold = Color(0xFFF2B600);

/// Background of the sales hero card (same in light and dark mode).
const heroGreen = Color(0xFF0B4F3A);

/// Lighter green used as the second color of the brand gradient.
const brandTeal = Color(0xFF14906E);

/// Accent colors used for icon tiles and section highlights.
const accentGold = Color(0xFFD99A00);
const accentBlue = Color(0xFF3F7CAC);
const accentCoral = Color(0xFFE5645B);
const accentPurple = Color(0xFF7E5BA6);

/// Signature gradient used on headers, cards and the sign-in screen.
const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [heroGreen, brandTeal],
);

/// Formats money using the currency chosen in Profile, e.g. ₱1,250.00
String peso(num v) {
  final parts = v.toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${settings.currency}$whole.${parts[1]}';
}

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String longDate(DateTime d) => '${_days[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';
String shortDay(DateTime d) => _days[d.weekday - 1].substring(0, 3);

const _monthsFull = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

String monthYear(DateTime d) => '${_monthsFull[d.month - 1]} ${d.year}';

/// "Today", "Yesterday", or e.g. "Wed, Oct 21".
String dayLabel(DateTime d) {
  final n = DateTime.now();
  final diff = DateTime(n.year, n.month, n.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${_days[d.weekday - 1].substring(0, 3)}, ${_months[d.month - 1]} ${d.day}';
}

/// e.g. "Oct 23, 2026"
String shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

/// e.g. "3:07 PM"
String timeText(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}