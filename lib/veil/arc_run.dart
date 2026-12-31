import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../mara/plots.dart';
import '../mara/providers.dart';
import '../server/dto/jobs.dart';
import '../server/dto/plots.dart';
import '../server/errors.dart';
import '../server/jobs/api.dart';
import '../server/jobs/job_run.dart';
import '../server/providers.dart';

/// One card's arc, read from one book.
typedef ArcRunKey = ({String projectId, String entityId});

/// Which run is reading which card's arc, on this phone. A `make` run's row
/// does not say what it was asked for, so the page that comes back to one has
/// only this to know it by. A file, because a run outlives the app.
class ArcMemory {
  static Future<File> _file() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/veil-arc-runs.json');

  static String _slot(ArcRunKey key) => '${key.projectId}/${key.entityId}';

  static Future<Map<String, dynamic>> _read() async {
    final file = await _file();
    if (!await file.exists()) return {};
    final parsed = jsonDecode(await file.readAsString());
    return parsed is Map<String, dynamic> ? parsed : {};
  }

  Future<String?> jobOf(ArcRunKey key) async {
    try {
      return (await _read())[_slot(key)] as String?;
    } catch (e) {
      debugPrint('[veil:arcs] could not read the runs: $e');
      return null;
    }
  }

  /// Null forgets it.
  Future<void> remember(ArcRunKey key, String? jobId) async {
    try {
      final all = await _read().catchError((_) => <String, dynamic>{});
      if (jobId == null) {
        all.remove(_slot(key));
      } else {
        all[_slot(key)] = jobId;
      }
      await (await _file()).writeAsString(jsonEncode(all));
    } catch (e) {
      debugPrint('[veil:arcs] could not remember the run: $e');
    }
  }
}

final arcMemoryProvider = Provider((ref) => ArcMemory());

/// Mara tracing a card's arc from one book: Find plot's `make` with a pick that
/// names the card. The book has one `make` slot for every plot, so a start
/// never joins the run underway, and coming back finds this card's own run
/// rather than whichever is going. A run that ended while the page was away
/// settles the same way, its failure said.
class ArcRun extends JobRun {
  ArcRun(this.card) : super((projectId: card.projectId, kind: findPlotKind, subject: 'make'));
  final ArcRunKey card;

  // Held rather than read: a start may be answered after the page has gone.
  late ArcMemory _memory;

  @override
  Duration get patience => const Duration(minutes: 30);

  @override
  bool get joins => false;

  @override
  JobRunState build() {
    _memory = ref.read(arcMemoryProvider);
    return super.build();
  }

  /// [name] is the card's; the server names the arc in the book's language.
  Future<void> trace(String name, PlotMode mode) => start({
    'step': 'make',
    'plot': {
      'key': '',
      'name': name,
      'line': 'character',
      'about': '',
      'chapters': <int>[],
      'entity': card.entityId,
    },
    'mode': mode.name,
  });

  @override
  void onStarted(JobSnapshot job) => _memory.remember(card, job.id);

  @override
  Future<JobSnapshot?> findRun() async {
    final jobId = await _memory.jobOf(card);
    if (jobId == null) return null;
    try {
      return await getJob(card.projectId, jobId);
    } on ServerError catch (e) {
      // Its row was cleared, on the desk say: it is over.
      if (e.status == 404) await _memory.remember(card, null);
      return null;
    }
  }

  @override
  void onLanded() {
    _memory.remember(card, null);
    ref.invalidate(plotsProvider(card.projectId));
    ref.invalidate(storyMapsProvider(card.projectId));
    ref.invalidate(quotaProvider);
  }
}

final arcRunProvider = NotifierProvider.autoDispose.family<ArcRun, JobRunState, ArcRunKey>(ArcRun.new);
