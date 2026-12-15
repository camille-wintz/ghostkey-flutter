import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../ds/tokens.dart';
import '../../../veil/album_pages.dart';
import 'album_ink.dart';

/// A taped paper mount at [width]: [picture] in its window, the frame's
/// drawing over it (running past the paper, as the tape does), the sheen of
/// a glossy print, and [strip] written on a polaroid's white strip. What
/// is behind the window is [ground].
class AlbumMount extends StatelessWidget {
  const AlbumMount({
    super.key,
    required this.frame,
    required this.width,
    this.picture,
    this.strip,
    this.ground = AlbumInk.paper,
    this.glossy = true,
  });
  final AlbumFrame frame;
  final double width;
  final Widget? picture;
  final String? strip;
  final Color ground;
  final bool glossy;

  @override
  Widget build(BuildContext context) {
    final height = width / frame.ratio;
    Positioned place(AlbumBox box, Widget child) => Positioned(
      left: width * box.left / 100,
      top: height * box.top / 100,
      width: width * box.width / 100,
      height: height * box.height / 100,
      child: child,
    );
    final strip = this.strip;
    final stripHeight = frame.strip;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: ColoredBox(color: ground)),
          if (picture != null) place(frame.window, picture!),
          place(
            frame.cover,
            ColorFiltered(
              colorFilter: AlbumInk.warm,
              child: SvgPicture.asset(frame.asset, fit: BoxFit.fill),
            ),
          ),
          if (glossy)
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-0.88, -0.47),
                      end: Alignment(0.88, 0.47),
                      colors: [
                        Color(0x21FFFFFF),
                        Color(0x08FFFFFF),
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0x24000000),
                      ],
                      stops: [0, 0.34, 0.35, 0.7, 1],
                    ),
                  ),
                ),
              ),
            ),
          if (strip != null && strip.isNotEmpty && stripHeight != null)
            Positioned(
              left: width * 0.04,
              right: width * 0.04,
              bottom: 0,
              height: height * stripHeight / 100,
              child: Center(
                child: Text(
                  strip,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.prose(
                    const DsStep(14, 20),
                    color: AlbumInk.strip,
                  ).copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
