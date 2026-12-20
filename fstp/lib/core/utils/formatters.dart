import 'dart:math';

/// Money / time / id helpers.
///
/// Timestamps are always stored in UTC and shown in Asia/Kolkata (IST, +05:30),
/// exactly as the project summary requires - independent of the phone's own
/// time-zone setting.
class Fmt {
  Fmt._();

  static const Duration _ist = Duration(hours: 5, minutes: 30);

  // ---------------------------------------------------------------- money
  /// 30000 paise -> "Rs 300" ; 12550 -> "Rs 125.50" (shown with the rupee sign).
  static String rupees(int paise) {
    final whole = paise ~/ 100;
    final frac = paise % 100;
    final w = _indianGroup(whole);
    return frac == 0
        ? '₹$w'
        : '₹$w.${frac.toString().padLeft(2, '0')}';
  }

  static String _indianGroup(int n) {
    final s = n.abs().toString();
    final sign = n < 0 ? '-' : '';
    if (s.length <= 3) return '$sign$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '$sign${parts.join(',')},$last3';
  }

  // ----------------------------------------------------------------- time
  /// Shifts a UTC instant to IST wall-clock. Use only the fields of the result.
  static DateTime ist(DateTime dt) => dt.toUtc().add(_ist);

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String time(DateTime? dt) {
    if (dt == null) return '-';
    final i = ist(dt);
    final h12 = i.hour % 12 == 0 ? 12 : i.hour % 12;
    final ampm = i.hour >= 12 ? 'PM' : 'AM';
    return '${_two(h12)}:${_two(i.minute)} $ampm';
  }

  static String date(DateTime? dt) {
    if (dt == null) return '-';
    final i = ist(dt);
    return '${_two(i.day)} ${_months[i.month - 1]} ${i.year}';
  }

  static String dateTime(DateTime? dt) {
    if (dt == null) return '-';
    return '${date(dt)}, ${time(dt)}';
  }

  /// The UTC instant of today's 00:00 in IST.
  static DateTime startOfIstDay(DateTime now) {
    final i = ist(now);
    return DateTime.utc(i.year, i.month, i.day).subtract(_ist);
  }

  static bool isSameIstDay(DateTime a, DateTime b) {
    final x = ist(a);
    final y = ist(b);
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  static String duration(Duration d) {
    if (d.inMinutes < 1) return '${d.inSeconds}s';
    if (d.inHours < 1) return '${d.inMinutes} min';
    return '${d.inHours} h ${d.inMinutes % 60} min';
  }

  // ------------------------------------------------------------------ ids
  static final Random _rng = Random.secure();

  static String _hex(int len) {
    const chars = '0123456789ABCDEF';
    return List.generate(len, (_) => chars[_rng.nextInt(16)]).join();
  }

  /// Visit ID, e.g. VST-20261215-A3F9C2. Created on the device so that a visit
  /// saved offline keeps the same ID when it is synced later (no duplicates).
  static String newVisitId([DateTime? now]) {
    final i = ist(now ?? DateTime.now());
    return 'VST-${i.year}${_two(i.month)}${_two(i.day)}-${_hex(6)}';
  }

  /// Payment order ID for a visit attempt, e.g. ORD-VST-20261215-A3F9C2-1.
  static String orderId(String visitId, int attempt) =>
      'ORD-$visitId-$attempt';

  static String testTxnRef() =>
      'TEST-TXN-${DateTime.now().millisecondsSinceEpoch}-${_hex(3)}';

  static String logId() => '${DateTime.now().microsecondsSinceEpoch}${_hex(4)}';
}
