/// Radno vreme jednog dana (minuti od ponoći).
class DaySchedule {
  static const List<String> dayNames = [
    'Ponedeljak',
    'Utorak',
    'Sreda',
    'Četvrtak',
    'Petak',
    'Subota',
    'Nedelja',
  ];
  static const List<String> _short = [
    'Pon',
    'Uto',
    'Sre',
    'Čet',
    'Pet',
    'Sub',
    'Ned',
  ];

  final String name;
  bool open;
  int openMin;
  int closeMin;

  DaySchedule(this.name, this.open, this.openMin, this.closeMin);

  Map<String, dynamic> toMap() => {
    'name': name,
    'open': open,
    'openMin': openMin,
    'closeMin': closeMin,
  };

  factory DaySchedule.fromMap(Map<String, dynamic> map) => DaySchedule(
    (map['name'] ?? '') as String,
    (map['open'] ?? false) as bool,
    ((map['openMin'] ?? 540) as num).toInt(),
    ((map['closeMin'] ?? 1020) as num).toInt(),
  );

  /// Pon-Sub 09-17 (Sub 10-14), Ned zatvoreno.
  static List<DaySchedule> defaults() => [
    for (var i = 0; i < 7; i++)
      DaySchedule(
        dayNames[i],
        i < 6,
        i == 5 ? 10 * 60 : 9 * 60,
        i == 5 ? 14 * 60 : 17 * 60,
      ),
  ];

  static List<DaySchedule> fromList(dynamic raw) {
    if (raw is List && raw.length == 7) {
      return raw
          .map((e) => DaySchedule.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return defaults();
  }

  static String _fmt(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  String get hoursLabel => '${_fmt(openMin)}–${_fmt(closeMin)}';

  /// Npr. "Pon–Pet 09:00–19:00 · Sub 10:00–15:00".
  static String summary(List<DaySchedule> days) {
    final parts = <String>[];
    var i = 0;
    while (i < days.length) {
      if (!days[i].open) {
        i++;
        continue;
      }
      var j = i;
      while (j + 1 < days.length &&
          days[j + 1].open &&
          days[j + 1].openMin == days[i].openMin &&
          days[j + 1].closeMin == days[i].closeMin) {
        j++;
      }
      final range = i == j ? _short[i] : '${_short[i]}–${_short[j]}';
      parts.add('$range ${days[i].hoursLabel}');
      i = j + 1;
    }
    return parts.isEmpty ? 'Trenutno ne radi' : parts.join(' · ');
  }

  static bool isOpenNow(List<DaySchedule> days, DateTime now) {
    final today = days[now.weekday - 1];
    final m = now.hour * 60 + now.minute;
    return today.open && m >= today.openMin && m < today.closeMin;
  }

  /// Npr. "Otvoreno do 19:00", "Otvara se u 09:00", "Zatvoreno, sutra od 09:00".
  static String openStatus(List<DaySchedule> days, DateTime now) {
    final idx = now.weekday - 1;
    final today = days[idx];
    final m = now.hour * 60 + now.minute;
    if (today.open && m >= today.openMin && m < today.closeMin) {
      return 'Otvoreno do ${_fmt(today.closeMin)}';
    }
    if (today.open && m < today.openMin) {
      return 'Otvara se u ${_fmt(today.openMin)}';
    }
    for (var k = 1; k <= 7; k++) {
      final d = days[(idx + k) % 7];
      if (d.open) {
        return k == 1
            ? 'Zatvoreno, sutra od ${_fmt(d.openMin)}'
            : 'Zatvoreno, otvara se ${_short[(idx + k) % 7]} u ${_fmt(d.openMin)}';
      }
    }
    return 'Zatvoreno';
  }
}
