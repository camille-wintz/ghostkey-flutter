import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/button.dart';
import '../../ui/text.dart';
import 'veil_kind_face.dart';

/// The longest name that keeps to one line at the full title size.
const _heroLetters = 16;

/// A kind's page before it holds a card: its name, its picture from the front
/// page, and two ways to the first card, by hand or read from the book.
class VeilKindEmpty extends StatelessWidget {
  const VeilKindEmpty({
    super.key,
    required this.type,
    required this.hasChapters,
    required this.running,
    required this.onGenerate,
    required this.onAdd,
  });

  final BibleEntityType type;

  /// False when the book has no chapters yet — there is nothing to read.
  final bool hasChapters;
  final bool running;
  final VoidCallback onGenerate;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final face = VeilKindFace.of(type);
    final padding = EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.paddingOf(context).bottom);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - padding.vertical),
          // The space left over goes evenly around the picture, so the buttons
          // stand at the foot of the page.
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  BrandTitle(
                    face.name,
                    size: face.name.length > _heroLetters ? BrandTitleSize.page : BrandTitleSize.hero,
                  ),
                  UiText(face.line, color: Ds.mid),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: _Picture(face: face),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  GkButton(label: face.add, onPressed: onAdd, wide: true),
                  GkButton(
                    label: face.find,
                    onPressed: onGenerate,
                    variant: ButtonVariant.outline,
                    wide: true,
                    disabled: !hasChapters,
                    busy: running,
                  ),
                  if (!hasChapters)
                    UiText(
                      'Analyzing needs a chapter first — the bible is read from what you have written.',
                      step: DsText.ui,
                      color: Ds.low,
                      align: TextAlign.center,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The kind's picture over the line that says nothing is here.
class _Picture extends StatelessWidget {
  const _Picture({required this.face});
  final VeilKindFace face;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(DsGeom.radius),
        child: AspectRatio(
          aspectRatio: 169 / 112,
          child: SvgPicture.asset(face.art, fit: BoxFit.cover, excludeFromSemantics: true),
        ),
      ),
      const SizedBox(height: 20),
      Text(face.emptyTitle, textAlign: TextAlign.center, style: DsStyle.prose(DsText.title)),
      const SizedBox(height: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: UiText(face.emptyLine, color: Ds.mid, align: TextAlign.center),
      ),
    ],
  );
}
