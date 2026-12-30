import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../ui/balanced_text.dart';
import '../../ui/button.dart';
import 'landing_art.dart';
import 'landing_slides.dart';

/// One page of the opening screen: a drawing up under the header, a title, a
/// line, and the sign-up button right under them, near the middle of the phone
/// rather than lost at its foot. The drawing gives up height first on a short
/// phone, by the same amount on every page; larger text scrolls.
class LandingSlidePage extends StatelessWidget {
  const LandingSlidePage({super.key, required this.slide, required this.onSignUp, this.hero = false});
  final LandingSlide slide;
  final VoidCallback onSignUp;

  /// The opening page, whose words are set a step larger.
  final bool hero;

  /// The space the eye sees between drawing, title, line and button. Each
  /// padding below is this less the blank the text's own line height adds.
  static const double _gap = 32;

  /// The longest page's words and the button, with the gaps around them.
  static const double _belowArt = 290;

  /// The title gives off a deep blue: a tight halo and a wide bloom.
  static final List<Shadow> _glow = [
    Shadow(color: Ds.accent600.withValues(alpha: 0.67), blurRadius: 14),
    Shadow(color: Ds.accent600.withValues(alpha: 0.42), blurRadius: 42),
  ];

  @override
  Widget build(BuildContext context) {
    final titleStyle = DsStyle.prose(hero ? DsText.display : const DsStep(34, 38)).copyWith(shadows: _glow);
    // The hero is one line on any phone; the others wrap.
    final title = hero
        ? FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(slide.title, style: titleStyle),
          )
        : BalancedText(slide.title, style: titleStyle);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: Column(
          children: [
            LandingArt(slide: slide, hero: hero, width: box.maxWidth, maxHeight: box.maxHeight - _belowArt),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, _gap - 3, 28, 0),
              child: Column(
                spacing: _gap - 18,
                children: [
                  Semantics(header: true, child: title),
                  BalancedText(
                    slide.line,
                    style: DsStyle.ui(hero ? const DsStep(19, 28) : const DsStep(17, 26), color: Ds.mid),
                  ),
                ],
              ),
            ),
            Padding(
              // Room under the button for its glow, which the scroll clips.
              padding: EdgeInsets.fromLTRB(24, _gap - (hero ? 8 : 5), 24, 16),
              child: GkButton(label: 'Create an account', wide: true, lit: true, onPressed: onSignUp),
            ),
          ],
        ),
      ),
    );
  }
}
