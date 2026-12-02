// ──────────────────────────────────────────────────────────────────────────────
// Formatters — Human‑readable formatting for running metrics.
// ──────────────────────────────────────────────────────────────────────────────

class Formatters {
  Formatters._();

  /// 1234.5 m → "1.23 km" or "234 m" (if < 1000).
  static String distance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  /// Short distance: "1.2 km" (one decimal).
  static String distanceShort(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// 5.383333 min/km → "5'23\"/km"
  static String pace(double minPerKm) {
    if (minPerKm <= 0 || minPerKm.isInfinite || minPerKm.isNaN) return '--';
    final mins = minPerKm.floor();
    final secs = ((minPerKm - mins) * 60).round();
    return "$mins'${secs.toString().padLeft(2, '0')}\"/km";
  }

  /// Duration → "32:15" or "1:02:15"
  static String duration(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    final secs = d.inSeconds.remainder(60);
    if (hours > 0) {
      return '$hours:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// Duration with just minutes and seconds for live display: "32:15"
  static String durationLive(Duration d) {
    final totalMins = d.inMinutes;
    final secs = d.inSeconds.remainder(60);
    return '${totalMins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// 287.4 → "287 kcal"
  static String calories(double cal) {
    return '${cal.round()} kcal';
  }

  /// 1500.0 m² → "1,500 m²" or "1.5 km²" if large enough.
  static String area(double sqMeters) {
    if (sqMeters < 1e6) {
      return '${sqMeters.round().toString().replaceAllMapped(
            RegExp(r'(\d)(?=(\d{3})+$)'),
            (m) => '${m[1]},',
          )} m²';
    }
    return '${(sqMeters / 1e6).toStringAsFixed(2)} km²';
  }

  /// Greeting based on time of day, localized.
  static String greeting({String lang = 'es'}) {
    final hour = DateTime.now().hour;
    if (lang == 'es') {
      if (hour < 6) return 'Buenas noches';
      if (hour < 12) return 'Buenos días';
      if (hour < 18) return 'Buenas tardes';
      return 'Buenas noches';
    }
    if (hour < 6) return 'Good night';
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  /// Relative date, localized: "Hoy", "Ayer", "Hace 3 días", "14 Jun"
  static String relativeDate(DateTime date, {String lang = 'es'}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (lang == 'es') {
      if (diff == 0) return 'Hoy';
      if (diff == 1) return 'Ayer';
      if (diff < 7) return 'Hace $diff días';

      const months = [
        'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
        'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
      ];
      return '${date.day} ${months[date.month - 1]}';
    }

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  static String formatDistance(double meters) => distance(meters);
  static String formatDuration(Duration d) => duration(d);
  static String formatPace(double paceMinKm) => pace(paceMinKm);
  static String formatCalories(double c) => calories(c);
  static String formatArea(double squareMeters) => area(squareMeters);
  static String formatRelativeDate(DateTime date, {String lang = 'es'}) => relativeDate(date, lang: lang);
}
