import '../server/dto/maps.dart';

// A trip as people say it — the desk's `mapWords.ts`: how long, how far, and
// the ground each stretch crosses.

/// "No time at all" for a crossing the book makes instant, minutes under an
/// hour (by fives past ten), hours under a day, half days up to twenty ("16½
/// days", so a trip adds up to its parts), whole days after.
String durationWords(double days, double hours) {
  if (days <= 0) return 'No time at all';
  if (days < 1 && hours < 0.95) {
    final exact = (hours * 60).round() < 1 ? 1 : (hours * 60).round();
    final minutes = exact > 10 ? (exact / 5).round() * 5 : exact;
    return minutes == 1 ? '1 minute' : '$minutes minutes';
  }
  if (days < 1) {
    final whole = hours.round() < 1 ? 1 : hours.round();
    return whole == 1 ? '1 hour' : '$whole hours';
  }
  final rounded = days < 20 ? (days * 2).round() / 2 : days.roundToDouble();
  final text = '${rounded.floor()}${rounded == rounded.floorToDouble() ? '' : '½'}';
  return rounded == 1 ? '1 day' : '$text days';
}

/// The hours a fragment takes: a traveller's days are as long as they travel
/// in one, a jump's are whole.
double fragmentHours(MapTripFragment fragment) => fragment.days * fragment.hoursPerDay;

/// Whole units from ten up — a wide map is not good to a decimal — then to the
/// tenth, and metres under a kilometre, as a town's streets are walked.
String distanceWords(double value, MapUnit unit) {
  if (unit == MapUnit.km && value > 0 && value < 0.95) {
    final metres = (value * 100).round() * 10;
    return '${metres < 10 ? 10 : metres} m';
  }
  final tenths = (value * 10).round() < 1 && value > 0 ? 0.1 : (value * 10).round() / 10;
  final num whole = value >= 10 || tenths == tenths.roundToDouble() ? value.round() : tenths;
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

/// One part of a trip in a few words: "14 days, aurochs chariot".
String partWords(MapTripFragment f) => '${durationWords(f.days, fragmentHours(f))}, ${f.way}';

/// What the way is made of: "310 km on the road, one waveportal".
String wayWords(MapTripResult r) {
  final jumps = r.fragments.where((f) => f.jump).toList();
  final afloat = r.fragments.expand((f) => f.legs).every((l) => l.ground == 'sea');
  return [
    if (r.distance > 0) '${distanceWords(r.distance, r.unit)} ${afloat ? 'by sea' : 'on the road'}',
    if (jumps.length == 1) 'one ${jumps.first.way}',
    if (jumps.length > 1) '${jumps.length} jumps',
  ].join(', ');
}
