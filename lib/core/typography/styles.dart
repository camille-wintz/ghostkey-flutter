// The typography styles as Dart sees them. The table is `styles.json`, ONE
// text in three repos: the server owns it
// (`ghostkey-server/src/lib/typography/`), and `dart run
// tool/typography_sync.dart` copies it here with the shared case list and
// writes `styles.g.dart` from it. Nothing in this folder names a style: the
// engine, the type-time edit and the fold read a row's fields.
//
// A style is a QUOTE STYLE the project chooses, not a language. `none` has no
// row: the text stays as typed.

import '../../server/dto/projects.dart';
import 'styles.g.dart';

export '../../server/dto/projects.dart' show TypographyMode;

class QuoteStyle {
  const QuoteStyle({
    required this.open,
    required this.close,
    required this.inside,
    required this.singleOpen,
    required this.singleClose,
    required this.openers,
    required this.closers,
    required this.singleOpeners,
    required this.singleClosers,
    required this.spaceBefore,
    required this.setsOwnMarks,
    required this.dash,
    required this.ellipsis,
  });

  /// The double quotation's marks, and the space set inside them ('' for
  /// none): the opening mark is written `open + inside`, the closing one
  /// `inside + close`.
  final String open;
  final String close;
  final String inside;
  final String singleOpen;
  final String singleClose;

  /// Characters that read back as an opened / closed double quotation when
  /// the preceding text is scanned for parity. The same glyph may open in one
  /// style and close in another.
  final String openers;
  final String closers;
  final String singleOpeners;
  final String singleClosers;

  /// The no-break space to put before each of these marks.
  final Map<String, String> spaceBefore;

  /// Whether a double mark typed or pasted as itself is given the style's
  /// spacing and counted for parity, as a straight `"` would be.
  final bool setsOwnMarks;

  /// What `--` and `...` become.
  final String dash;
  final String ellipsis;
}

final TypographyMode defaultTypography = TypographyMode.values.byName(defaultStyleName);

/// The row a mode runs on — null for `none`, which touches nothing.
QuoteStyle? styleFor(TypographyMode mode) => styleRows[mode.name];
