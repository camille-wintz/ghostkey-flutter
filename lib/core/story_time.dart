// A story's calendar: whole minutes since 1 January of year 1, 00:00, on
// one calendar (twelve months, the Gregorian leap rule). Never a DateTime —
// a story's year 9 or year -120 is a real date here.
//
// A mirror of the server's `src/lib/timelines/storyTime.ts` (and the desk's
// copy): the parts the phone draws with — the calendar arithmetic, the
// English date, and the ruler's ticks. One text in three repos; a change to
// how a date reads changes all of them together.

const int minutesPerDay = 1440;

enum Precision { year, month, day, hour, minute }

Precision precisionNamed(String name) =>
    Precision.values.firstWhere((p) => p.name == name, orElse: () => Precision.day);

typedef DateParts = ({int year, int month, int day, int hour, int minute});

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const List<String> _monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

int _floorDiv(int a, int b) => (a / b).floor();
int _mod(int a, int b) => a - b * _floorDiv(a, b);

// Days since 1 January year 1 for a civil date — Hinnant's days_from_civil,
// shifted to our epoch.
int _dayNumber(int year, int month, int day) {
  final y = month <= 2 ? year - 1 : year;
  final era = _floorDiv(y, 400);
  final yoe = y - era * 400;
  final mp = _mod(month + 9, 12);
  final doy = _floorDiv(153 * mp + 2, 5) + day - 1;
  final doe = yoe * 365 + _floorDiv(yoe, 4) - _floorDiv(yoe, 100) + doy;
  return era * 146097 + doe - 306;
}

({int year, int month, int day}) _civil(int days) {
  final z = days + 306;
  final era = _floorDiv(z, 146097);
  final doe = z - era * 146097;
  final yoe = _floorDiv(doe - _floorDiv(doe, 1460) + _floorDiv(doe, 36524) - _floorDiv(doe, 146096), 365);
  final doy = doe - (365 * yoe + _floorDiv(yoe, 4) - _floorDiv(yoe, 100));
  final mp = _floorDiv(5 * doy + 2, 153);
  final day = doy - _floorDiv(153 * mp + 2, 5) + 1;
  final month = mp < 10 ? mp + 3 : mp - 9;
  final year = yoe + era * 400 + (month <= 2 ? 1 : 0);
  return (year: year, month: month, day: day);
}

bool isLeapYear(int year) => _mod(year, 4) == 0 && (_mod(year, 100) != 0 || _mod(year, 400) == 0);

int daysInMonth(int year, int month) {
  if (month == 2) return isLeapYear(year) ? 29 : 28;
  return const [4, 6, 9, 11].contains(month) ? 30 : 31;
}

DateParts toParts(int at) {
  final days = _floorDiv(at, minutesPerDay);
  final inDay = at - days * minutesPerDay;
  final c = _civil(days);
  return (year: c.year, month: c.month, day: c.day, hour: inDay ~/ 60, minute: inDay % 60);
}

/// Out-of-range parts are clamped, never rolled over.
int fromParts({required int year, int month = 1, int day = 1, int hour = 0, int minute = 0}) {
  final m = month.clamp(1, 12);
  final d = day.clamp(1, daysInMonth(year, m));
  return _dayNumber(year, m, d) * minutesPerDay + hour.clamp(0, 23) * 60 + minute.clamp(0, 59);
}

String _pad2(int n) => n.toString().padLeft(2, '0');

/// "1998" · "March 1998" · "14 March 1998" · "14 March 1998, 09:00" — and a
/// year under 1000 named as one, so "September 9" never reads as a day.
String formatDate(int at, Precision precision) {
  final p = toParts(at);
  final short = p.year.abs() < 1000;
  final month = _months[p.month - 1];
  final year = short ? 'year ${p.year}' : '${p.year}';
  final sep = short ? ', ' : ' ';
  return switch (precision) {
    Precision.year => year,
    Precision.month => '$month$sep$year',
    Precision.day => '${p.day} $month$sep$year',
    Precision.hour || Precision.minute => '${p.day} $month$sep$year, ${_pad2(p.hour)}:${_pad2(p.minute)}',
  };
}

/// "January", for a moment whose year goes without saying.
String formatMonth(int at) => _months[toParts(at).month - 1];

/// `at` moved by n whole units. Months and years are calendar steps.
int step(int at, Precision unit, int n) {
  switch (unit) {
    case Precision.minute:
      return at + n;
    case Precision.hour:
      return at + n * 60;
    case Precision.day:
      return at + n * minutesPerDay;
    case Precision.month:
    case Precision.year:
      final p = toParts(at);
      final months = unit == Precision.year ? n * 12 : n;
      final index = p.year * 12 + (p.month - 1) + months;
      return fromParts(
        year: _floorDiv(index, 12),
        month: _mod(index, 12) + 1,
        day: p.day,
        hour: p.hour,
        minute: p.minute,
      );
  }
}

int truncate(int at, Precision precision) {
  final p = toParts(at);
  return switch (precision) {
    Precision.year => fromParts(year: p.year),
    Precision.month => fromParts(year: p.year, month: p.month),
    Precision.day => fromParts(year: p.year, month: p.month, day: p.day),
    Precision.hour => fromParts(year: p.year, month: p.month, day: p.day, hour: p.hour),
    Precision.minute => at,
  };
}

class Tick {
  const Tick(this.at, this.label, this.unit);
  final int at;
  final String label;

  /// The precision the label is written at.
  final Precision unit;
}

typedef _Rung = ({Precision unit, int n, double approx});

final List<_Rung> _ladder = [
  for (final n in [1, 5, 15, 30]) (unit: Precision.minute, n: n, approx: n.toDouble()),
  for (final n in [1, 3, 6, 12]) (unit: Precision.hour, n: n, approx: n * 60.0),
  for (final n in [1, 2, 7, 14]) (unit: Precision.day, n: n, approx: n * minutesPerDay * 1.0),
  for (final n in [1, 3, 6]) (unit: Precision.month, n: n, approx: n * 30.44 * minutesPerDay),
  for (final n in [1, 2, 5, 10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000])
    (unit: Precision.year, n: n, approx: n * 365.2425 * minutesPerDay),
];

/// Ticks between `from` and `to`, no closer than `minStep` minutes apart,
/// aligned to the calendar. Capped at `max` so a bad span can't hang a frame.
List<Tick> ticks(int from, int to, double minStep, {int max = 200}) {
  final rung = _ladder.firstWhere((r) => r.approx >= minStep, orElse: () => _ladder.last);
  var at = _alignDown(from, rung.unit, rung.n);
  final out = <Tick>[];
  while (at <= to && out.length < max) {
    if (at >= from) out.add(Tick(at, _tickLabel(at, rung.unit), rung.unit));
    final next = step(at, rung.unit, rung.n);
    if (next <= at) break;
    at = next;
  }
  return out;
}

int _alignDown(int at, Precision unit, int n) {
  final t = truncate(at, unit);
  final p = toParts(t);
  return switch (unit) {
    Precision.year => fromParts(year: _floorDiv(p.year, n) * n),
    Precision.month => fromParts(year: p.year, month: _floorDiv(p.month - 1, n) * n + 1),
    Precision.day => t - _mod(_floorDiv(t, minutesPerDay), n) * minutesPerDay,
    Precision.hour => t - _mod(_floorDiv(t, 60), n) * 60,
    Precision.minute => t - _mod(t, n),
  };
}

/// "12 Nov", as the ruler writes a day that needs its month.
String formatDayMonth(int at) {
  final p = toParts(at);
  return '${p.day} ${_monthsShort[p.month - 1]}';
}

String _tickLabel(int at, Precision unit) {
  final p = toParts(at);
  final month = _monthsShort[p.month - 1];
  final dayMonth = formatDayMonth(at);
  return switch (unit) {
    Precision.year => '${p.year}',
    Precision.month => p.month == 1 ? '$month ${p.year}' : month,
    Precision.day => p.day == 1 ? dayMonth : '${p.day}',
    Precision.hour ||
    Precision.minute => p.hour == 0 && p.minute == 0 ? dayMonth : '${_pad2(p.hour)}:${_pad2(p.minute)}',
  };
}
