import '../server/dto/maps.dart';

// A trip as people say it — the desk's `mapWords.ts`: how long, how far, and
// the ground each stretch crosses.

/// "No time at all" for a crossing the book makes instant, hours under a
/// day, half days up to ten, whole days after.
String durationWords(double days, double hours) {
  if (days <= 0) return 'No time at all';
  if (days < 1) {
    final whole = hours.round() < 1 ? 1 : hours.round();
    return whole == 1 ? '1 hour' : '$whole hours';
  }
  final rounded = days < 10 ? (days * 2).round() / 2 : days.roundToDouble();
  final text = rounded == rounded.roundToDouble() ? rounded.toInt().toString() : rounded.toString();
  return rounded == 1 ? '1 day' : '$text days';
}

/// The hours a fragment takes: a traveller's days are as long as they travel
/// in one, a jump's are whole.
double fragmentHours(MapTripFragment fragment) => fragment.days * fragment.hoursPerDay;

/// Whole units — a map read off a sketch is not good to a decimal.
String distanceWords(double value, MapUnit unit) {
  final whole = value.round();
  final digits = whole.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return switch (unit) {
    MapUnit.km => '$digits km',
    MapUnit.mi => whole == 1 ? '1 mile' : '$digits miles',
    MapUnit.league => whole == 1 ? '1 league' : '$digits leagues',
  };
}

String unitWords(MapUnit unit) => switch (unit) {
  MapUnit.km => 'km',
  MapUnit.mi => 'miles',
  MapUnit.league => 'leagues',
};

/// One stretch as a line: "340 km through forest".
String legWords(String ground, String distance) => switch (ground) {
  'road' => '$distance by road',
  'forest' => '$distance through forest',
  'hills' => '$distance over hills',
  'mountains' => '$distance over mountains',
  'marsh' => '$distance through marsh',
  'desert' => '$distance across desert',
  'sea' => '$distance by sea',
  'lake' => '$distance across a lake',
  'air' => '$distance by air',
  _ => '$distance over open country',
};

/// The whole trip's time, from its parts.
String tripDuration(MapTripResult result) =>
    durationWords(result.days, result.fragments.fold(0.0, (sum, f) => sum + fragmentHours(f)));
