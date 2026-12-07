import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../mara/book.dart';

/// The one big thing over the book's chapters: how many there are, as a
/// figure in the display face, with the soft line beside it in italic.
class BookFigureHead extends StatelessWidget {
  const BookFigureHead({super.key, required this.figure});
  final BookFigure figure;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('${figure.chapters}', style: DsStyle.prose(DsText.display, color: Ds.accent200)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                bookFigureLine(figure),
                style: DsStyle.prose(const DsStep(17, 22), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ),
      );
}
