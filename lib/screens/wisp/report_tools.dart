import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../ui/button.dart';
import '../../ui/text.dart';
import '../../wisp/report_pdf.dart';
import '../../wisp/save_note.dart';

enum _Note { idle, saving, saved }

/// One row over a finished report: keep it as a note in the book, or take it
/// out of the app as a PDF. A preview has neither: both are padlocked and say
/// which plan opens the whole report.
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

  /// What to print, asked when the button is pressed; null when the author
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

  @override
  Widget build(BuildContext context) {
    final locked = widget.onLocked;
    final saved = _note == _Note.saved;
    Icon icon(IconData open) => Icon(locked == null ? open : LucideIcons.lock, size: 14, color: Ds.mid);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: GkButton(
                  label: saved ? 'Saved' : 'Note',
                  semanticLabel: saved ? 'Saved to notes' : 'Save as note',
                  variant: ButtonVariant.outline,
                  wide: true,
                  busy: _note == _Note.saving,
                  onPressed: locked ?? (saved ? () {} : _save),
                  leading: saved ? Icon(LucideIcons.check, size: 14, color: Ds.done) : icon(LucideIcons.filePlus2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GkButton(
                  label: 'PDF',
                  semanticLabel: 'Export PDF',
                  variant: ButtonVariant.outline,
                  wide: true,
                  busy: _exporting,
                  onPressed: locked ?? _export,
                  leading: icon(LucideIcons.share),
                ),
              ),
              if (widget.word != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: GkButton(
                    label: 'Word',
                    semanticLabel: 'Word file with comments',
                    variant: ButtonVariant.outline,
                    wide: true,
                    busy: _wording,
                    onPressed: _word,
                    leading: Icon(LucideIcons.fileDown, size: 14, color: Ds.mid),
                  ),
                ),
              ],
            ],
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
