import 'dart:math';

/// `[from, to)` of a text became [length] characters.
typedef Splice = ({int from, int to, int length});

/// The one contiguous stretch two texts differ in.
Splice spliceBetween(String before, String after) {
  final shorter = min(before.length, after.length);
  var prefix = 0;
  while (prefix < shorter && before.codeUnitAt(prefix) == after.codeUnitAt(prefix)) {
    prefix++;
  }
  var suffix = 0;
  while (suffix < shorter - prefix &&
      before.codeUnitAt(before.length - 1 - suffix) == after.codeUnitAt(after.length - 1 - suffix)) {
    suffix++;
  }
  return (from: prefix, to: before.length - suffix, length: after.length - suffix - prefix);
}
