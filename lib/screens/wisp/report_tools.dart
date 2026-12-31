import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../ui/anchored_panel.dart';
import '../../ui/button.dart';
import '../../ui/menu_sheet.dart';
import '../../ui/text.dart';
import '../../wisp/report_pdf.dart';
import '../../wisp/save_note.dart';

enum _Note { idle, saving, saved }

enum _Way { note, pdf, word }

/// Export over a finished report: one button that unfolds the ways to keep it —
/// a note in the book, a PDF, and the Word file where it has one. On a preview
/// the first two are padlocked and say which plan opens the whole report.
class ReportTools extends ConsumerStatefulWidget {
  const ReportTools({
    super.key,
    required this.projectId,
    required this.noteName,
    required this.noteText,
    required this.pdf,
    this.onLocked,
    this.word,
    this.save = saveNote,
    this.share = shareReportPdf,
  });
  final String projectId;
  final String noteName;
  final String noteText;

  /// What to print, asked when its row is picked; null when the author
  /// closed the question instead.
  final FutureOr<ReportPdf?> Function() pdf;

  /// Raise the wall; null when the report is whole.
  final VoidCallback? onLocked;

  /// Share the report's Word file, where it has one. Open on every plan: the
  /// server cuts the notes to the preview's below whole reports.
  final Future<void> Function()? word;
  final Future<void> Function(String projectId, {required String name, required String text}) save;
  final Future<void> Function(ReportPdf report) share;

  @override
  ConsumerState<ReportTools> createState() => _ReportToolsState();
}

class _ReportToolsState extends ConsumerState<ReportTools> {
  final _button = GlobalKey();
  _Note _note = _Note.idle;
  bool _exporting = false;
  bool _wording = false;
  String? _error;
  Timer? _settle;

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  String _why(Object e) => e is ServerError ? messageFor(e) : 'That did not work just now. Try again in a moment.';

  Future<void> _save() async {
    // Outlives this page: the note is made even if the author has left.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _note = _Note.saving;
      _error = null;
    });
    try {
      await widget.save(widget.projectId, name: widget.noteName, text: widget.noteText);
      container.invalidate(projectProvider(widget.projectId));
      if (!mounted) return;
      setState(() => _note = _Note.saved);
      _settle = Timer(const Duration(milliseconds: 1800), () => setState(() => _note = _Note.idle));
    } catch (e) {
      debugPrint('[wisp:saveNote] failed: $e');
      if (!mounted) return;
      setState(() {
        _note = _Note.idle;
        _error = _why(e);
      });
    }
  }

  Future<void> _export() async {
    final report = await widget.pdf();
    if (report == null || !mounted) return;
    setState(() {
      _exporting = true;
      _error = null;
    });
    try {
      await widget.share(report);
    } catch (e) {
      debugPrint('[wisp:exportPdf] failed: $e');
      if (mounted) setState(() => _error = _why(e));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _word() async {
    setState(() {
      _wording = true;
      _error = null;
    });
    try {
      await widget.word!();
    } catch (e) {
      debugPrint('[wisp:commentsDocx] failed: $e');
      if (mounted) setState(() => _error = _why(e));
    } finally {
      if (mounted) setState(() => _wording = false);
    }
  }

  Future<void> _open() async {
    final locked = widget.onLocked;
    IconData icon(IconData open) => locked == null ? open : LucideIcons.lock;
    final way = await showAnchoredPanel<_Way>(
      context,
      anchor: anchorRectOf(_button),
      label: 'Export',
      fit: true,
      builder: (panel) {
        void pick(_Way way) => Navigator.of(panel).pop(way);
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MenuRow(icon: icon(LucideIcons.filePlus2), label: 'Save as note', onPressed: () => pick(_Way.note)),
              MenuRow(icon: icon(LucideIcons.fileText), label: 'Save as PDF', onPressed: () => pick(_Way.pdf)),
              if (widget.word != null)
                MenuRow(
                  icon: LucideIcons.fileDown,
                  label: 'Download DOCX with comments',
                  onPressed: () => pick(_Way.word),
                ),
            ],
          ),
        );
      },
    );
    if (way == null || !mounted) return;
    switch (way) {
      case _Way.note:
        locked == null ? await _save() : locked();
      case _Way.pdf:
        locked == null ? await _export() : locked();
      case _Way.word:
        await _word();
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = _note == _Note.saved;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GkButton(
            key: _button,
            label: saved ? 'Saved to notes' : 'Export',
            variant: ButtonVariant.outline,
            wide: true,
            busy: _note == _Note.saving || _exporting || _wording,
            onPressed: _open,
            leading: saved
                ? Icon(LucideIcons.check, size: 14, color: Ds.done)
                : const Icon(LucideIcons.share, size: 14),
            trailing: const Icon(LucideIcons.chevronDown, size: 14),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: 10),
            UiText(error, step: DsText.ui, color: Ds.destructive, align: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
