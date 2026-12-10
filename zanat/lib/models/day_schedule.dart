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

  /// Pon-Pet 09-17, Sub 10-14, Ned zatvoreno.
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
}
