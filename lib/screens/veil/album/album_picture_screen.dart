import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/bible.dart';
import '../../../ui/button.dart';
import '../../../ui/press.dart';
import '../../../ui/text.dart';
import '../../../veil/album.dart';
import '../../../veil/album_pages.dart';

/// One picture out of the album, whole, with what can be done to it: its
/// caption (the picture's title in the library, saved as the screen
/// closes), made the portrait, taken out of the album, or its chapter
/// opened. The desk's `AlbumPictureModal`.
class AlbumPictureScreen extends StatefulWidget {
  const AlbumPictureScreen({
    super.key,
    required this.image,
    required this.url,
    required this.chapter,
    required this.isPortrait,
    required this.onRename,
    required this.onMakePortrait,
    required this.onTakeOut,
    this.onOpenChapter,
  });
  final EntityImage image;

  /// The picture at full size.
  final String? url;

  /// The chapter it was drawn from, by name, when this book has it.
  final String? chapter;
  final bool isPortrait;
  final Future<void> Function(String caption) onRename;
  final Future<void> Function() onMakePortrait;
  final Future<void> Function() onTakeOut;
  final VoidCallback? onOpenChapter;

  @override
  State<AlbumPictureScreen> createState() => _AlbumPictureScreenState();
}

class _AlbumPictureScreenState extends State<AlbumPictureScreen> {
  late final String _saved = captionOf(widget.image.title);
  late final _caption = TextEditingController(text: _saved);
  bool _busy = false;
  bool _closed = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  /// The caption is saved on the way out, however the screen is left.
  void _keepCaption() {
    if (_closed) return;
    _closed = true;
    final next = _caption.text.trim();
    if (next != _saved) unawaited(widget.onRename(next).catchError((Object e) => debugPrint('[album] caption: $e')));
  }

  void _close() {
    _keepCaption();
    Navigator.of(context).pop();
  }

  Future<void> _act(Future<void> Function() action) async {
    setState(() => _busy = true);
    await action();
    if (mounted) _close();
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.url;
    final chapter = widget.chapter;
    final onOpenChapter = widget.onOpenChapter;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _keepCaption();
      },
      child: Scaffold(
        backgroundColor: Ds.void_,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
            children: [
              Row(
                children: [
                  Expanded(child: Eyebrow(widget.image.chapterId != null ? 'Drawn from the book' : 'From the library')),
                  Press(
                    onPressed: _close,
                    semanticLabel: 'Close',
                    builder: (context, pressed) => Container(
                      width: DsGeom.row,
                      height: DsGeom.row,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pressed ? Ds.veil : const Color(0x00000000),
                        borderRadius: BorderRadius.circular(DsGeom.radius),
                      ),
                      child: Icon(LucideIcons.x, size: 22, color: Ds.hi),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (url != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
                  child: InteractiveViewer(
                    maxScale: 5,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        semanticLabel: _saved,
                        errorBuilder: (context, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              UiText('Caption', step: DsText.ui, color: Ds.mid),
              const SizedBox(height: 8),
              TextField(
                controller: _caption,
                minLines: 1,
                maxLines: 3,
                maxLength: albumCaptionMax,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: Ds.accent,
                style: DsStyle.prose(const DsStep(20, 28), color: Ds.hi).copyWith(fontStyle: FontStyle.italic),
                decoration: InputDecoration(
                  hintText: "What's in the picture?",
                  hintStyle: DsStyle.prose(const DsStep(20, 28), color: Ds.low).copyWith(fontStyle: FontStyle.italic),
                  counterText: '',
                  filled: true,
                  fillColor: Ds.panel,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(DsGeom.radius),
                    borderSide: BorderSide(color: Ds.edgeHi),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(DsGeom.radius),
                    borderSide: BorderSide(color: Ds.edgeHi),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(DsGeom.radius),
                    borderSide: BorderSide(color: Ds.accentMix(60)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (chapter != null && onOpenChapter != null)
                    GkButton(
                      label: 'Open $chapter',
                      variant: ButtonVariant.outline,
                      onPressed: () {
                        _close();
                        onOpenChapter();
                      },
                    ),
                  if (!widget.isPortrait)
                    GkButton(
                      label: 'Make this the portrait',
                      variant: ButtonVariant.outline,
                      disabled: _busy,
                      onPressed: () => _act(widget.onMakePortrait),
                    ),
                  GkButton(
                    label: 'Take out of the album',
                    variant: ButtonVariant.outline,
                    disabled: _busy,
                    onPressed: () => _act(widget.onTakeOut),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              UiText('It stays in the library.', step: DsText.ui, color: Ds.low),
            ],
          ),
        ),
      ),
    );
  }
}
