import 'package:flutter/material.dart';

import '../../../veil/album_pages.dart';
import 'album_ink.dart';

enum AlbumSide { left, right }

/// The open album as a phone holds it: the leather, and the two pages it is
/// open on one under the other, each drawn on its own leaf. A blank page is
/// left out, and nothing turns — the desk's stacked album. What a page
/// holds is the caller's ([page], called with the width it has), so the
/// empty album and the full one are the same object.
class AlbumBook extends StatelessWidget {
  const AlbumBook({super.key, required this.pages, required this.spread, required this.page, this.keepBlank = false});
  final List<AlbumPage> pages;
  final int spread;
  final List<Widget> Function(AlbumPage page, AlbumSide side, double width) page;

  /// Draw a blank page too: the empty album's facing page carries its
  /// invitation.
  final bool keepBlank;

  static const _pad = EdgeInsets.symmetric(horizontal: 20, vertical: 36);

  @override
  Widget build(BuildContext context) {
    final open = [
      for (final side in AlbumSide.values)
        if (spread * 2 + side.index < pages.length) (pages[spread * 2 + side.index], side),
    ].where((e) => keepBlank || !e.$1.blank);
    return DecoratedBox(
      decoration: BoxDecoration(color: AlbumInk.leather, borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (page, side) in open)
              DecoratedBox(
                decoration: BoxDecoration(
                  image: DecorationImage(image: AssetImage('assets/album/${side.name}-blue.webp'), fit: BoxFit.fill),
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 260),
                  padding: _pad,
                  alignment: Alignment.center,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final children = this.page(page, side, box.maxWidth);
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (i, child) in children.indexed) ...[if (i > 0) const SizedBox(height: 22), child],
                        ],
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
