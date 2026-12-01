/// Today -> "14:05", otherwise -> "19/11".
String formatChatTime(DateTime time) {
  final local = time.toLocal();
  final now = DateTime.now();
  final sameDay =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  if (sameDay) return formatClock(local);
  return '${local.day}/${local.month}';
}

String formatClock(DateTime time) {
  final local = time.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

bool isSameDay(DateTime a, DateTime b) {
  final x = a.toLocal();
  final y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// "Today" for the current day, otherwise "20 Nov 2026".
String formatDayLabel(DateTime time) {
  final local = time.toLocal();
  if (isSameDay(local, DateTime.now())) return 'Today';
  return '${local.day} ${_months[local.month - 1]} ${local.year}';
}
