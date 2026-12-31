import '../core/dates.dart';
import '../core/words.dart';

/// When a version was saved, to the minute: "Today, 14:05", "Yesterday, 9:12",
/// "Dec 3, 14:05", and the year once it isn't this one.
String savedMoment(String iso, {DateTime? now}) {
  final at = DateTime.tryParse(iso)?.toLocal();
  if (at == null) return '';
  final today = now ?? DateTime.now();
  final clock = '${at.hour}:${at.minute.toString().padLeft(2, '0')}';
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
  if (days == 0) return 'Today, $clock';
  if (days == 1) return 'Yesterday, $clock';
  final day = '${monthLabel(at.month)} ${at.day}';
  return at.year == today.year ? '$day, $clock' : '$day ${at.year}, $clock';
}

String wordsLabel(int count) => '${formatWords(count)} ${count == 1 ? 'word' : 'words'}';

String chaptersLabel(int count) => '$count ${count == 1 ? 'chapter' : 'chapters'}';

/// How a version's length compares with the page: "310 fewer than now".
String againstNow(int version, int now) => switch (version - now) {
  0 => 'as long as now',
  > 0 && final more => '${formatWords(more)} more than now',
  final fewer => '${formatWords(-fewer)} fewer than now',
};

/// A document's name without its extension.
String titleOf(String filename) => filename.replaceAll(RegExp(r'\.md$', caseSensitive: false), '');

/// The first words of a chapter, to know a version by: its marks and line
/// breaks taken out.
String openingWords(String content) =>
    content.substring(0, content.length.clamp(0, 400)).replaceAll(RegExp(r'[#*_>\s]+'), ' ').trim();
