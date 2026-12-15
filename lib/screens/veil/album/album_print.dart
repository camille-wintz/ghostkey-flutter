import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import '../../../veil/album.dart';
import '../../../veil/album_pages.dart';
import 'album_ink.dart';
import 'album_mount.dart';

/// How wide a print lies on the page.
const Map<PrintShape, double> _width = {PrintShape.tall: 222, PrintShape.square: 172, PrintShape.wide: 234};

/// One picture taped into the album, with its line: on the white strip of a
/// polaroid, under the mount otherwise, and the chapter it was drawn from
/// under that. One still being drawn has its mount and no picture yet, and
/// breathes; one just drawn comes up once, like a print in the tray. Both
/// hold still where the platform asks for less motion.
class AlbumPrintFigure extends StatefulWidget {
  const AlbumPrintFigure({
    super.key,
    required this.print,
    required this.url,
    required this.fresh,
    required this.chapter,
    required this.maxWidth,
    required this.onOpen,
    this.onOpenChapter,
  });
  final AlbumPrint print;

  /// The picture's thumbnail; null while it is being drawn.
  final String? url;
  final bool fresh;

  /// The chapter it was drawn from, by name.
  final String? chapter;
  final double maxWidth;
  final VoidCallback onOpen;
  final VoidCallback? onOpenChapter;

  @override
  State<AlbumPrintFigure> createState() => _AlbumPrintFigureState();
}

class _AlbumPrintFigureState extends State<AlbumPrintFigure> with TickerProviderStateMixin {
  late final _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  late final _develop = AnimationController(vsync: this, duration: albumDevelop, value: widget.fresh ? 0 : 1);

  bool get _wet => widget.print.image == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (_wet && !still && !_breath.isAnimating) _breath.repeat(reverse: true);
    if (still) {
      _breath.stop();
      _develop.value = 1;
    } else if (_develop.value == 0) {
      _develop.forward();
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    _develop.dispose();
    super.dispose();
  }

  Widget? _picture() {
    final url = widget.url;
    if (url == null) return null;
    final image = Image.network(url, fit: BoxFit.cover, errorBuilder: (context, _, _) => const SizedBox.shrink());
    return AnimatedBuilder(
      animation: _develop,
      child: image,
      builder: (context, child) {
        final t = Curves.easeOut.transform(_develop.value);
        if (t >= 1) return child!;
        final light = 0.5 + 0.5 * t;
        return Opacity(
          opacity: 0.1 + 0.9 * t,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 14 * (1 - t) + 0.01, sigmaY: 14 * (1 - t) + 0.01),
            child: ColorFiltered(
              colorFilter: ColorFilter.matrix([
                light, 0, 0, 0, 0, //
                0, light, 0, 0, 0,
                0, 0, light, 0, 0,
                0, 0, 0, 1, 0,
              ]),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final print = widget.print;
    final wet = _wet;
    final width = math.min(_width[print.shape]!, widget.maxWidth);
    final onStrip = print.frame.strip != null && !wet && print.caption.isNotEmpty;
    final below = wet || onStrip || print.caption.isEmpty ? null : print.caption;
    final chapter = widget.chapter;
    final captionStyle = DsStyle.prose(
      const DsStep(16, 22),
      color: AlbumInk.soft,
    ).copyWith(fontStyle: FontStyle.italic);

    final mount = AlbumMount(
      frame: print.frame,
      width: width,
      picture: _picture(),
      strip: onStrip ? print.caption : null,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Press(
          onPressed: wet ? null : widget.onOpen,
          semanticLabel: print.caption.isEmpty ? 'Open picture' : 'Open picture: ${print.caption}',
          builder: (context, pressed) => AnimatedBuilder(
            animation: _breath,
            builder: (context, child) {
              final glow = wet
                  ? BoxShadow(
                      color: AlbumInk.accentGlow(0.45),
                      blurRadius: MediaQuery.disableAnimationsOf(context) ? 20 : 34 - 26 * _breath.value,
                    )
                  : pressed
                  ? BoxShadow(color: AlbumInk.accentGlow(0.4), blurRadius: 18)
                  : null;
              return AnimatedRotation(
                turns: (pressed ? 0 : print.tilt) / 360,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                child: DecoratedBox(
                  decoration: BoxDecoration(boxShadow: [...AlbumInk.lie, ?glow]),
                  child: child,
                ),
              );
            },
            child: mount,
          ),
        ),
        if (wet || below != null || chapter != null) SizedBox(height: print.shape == PrintShape.tall ? 32 : 10),
        if (wet)
          Semantics(
            liveRegion: true,
            child: Text('Drawing. A minute or so, keep reading.', textAlign: TextAlign.center, style: captionStyle),
          ),
        if (below != null)
          Text(below, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: captionStyle),
        if (chapter != null)
          Press(
            onPressed: widget.onOpenChapter,
            semanticLabel: 'Open $chapter in Apparition',
            builder: (context, pressed) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                chapter,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(
                  DsText.ui,
                  color: AlbumInk.accent,
                ).copyWith(decoration: pressed ? TextDecoration.underline : null, decorationColor: AlbumInk.accent),
              ),
            ),
          ),
      ],
    );
  }
}
