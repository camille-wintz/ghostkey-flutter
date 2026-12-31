import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/plan.dart';
import '../server/dto/plots.dart';
import '../server/dto/projects.dart';
import '../server/jobs/job_run.dart';
import '../server/plots/api.dart';
import '../server/providers.dart';
import '../server/series/api.dart';
import 'plots.dart';
import 'providers.dart';

// Plot your series, as the desk's `useSeriesPlot` / `PlotSeriesModal`: a
// book's two ways in, one level up. A SHAPE is a POST /plots/series, at once
// and with no model; FROM THE BOOKS is the `series_plot` job, the main plot of
// each book, then the series they make (Opus, paid as Find plot).

/// The most books the server lays out.
const int mostSeriesBooks = 12;

/// What the book's series gives a plot to start from.
final seriesPlotStartProvider = FutureProvider.autoDispose.family<SeriesPlotStart, String>(
  (ref, projectId) => getSeriesPlotStart(projectId),
);

/// The books of a series, first book first.
final seriesBooksProvider = FutureProvider.autoDispose.family<List<SeriesBook>, String>(
  (ref, seriesId) => listSeriesBooks(seriesId),
);

/// The write behind the books' order, a provider so a test can stand in for it.
final orderSeriesBooksProvider = Provider((ref) => orderSeriesBooks);

/// The series read off its books. [landedOn] is the plot it made, for the
/// room to open once the run is done.
class SeriesPlotRun extends JobRun {
  SeriesPlotRun(String projectId) : super((projectId: projectId, kind: 'series_plot', subject: null));

  String? landedOn;

  Future<void> fromBooks(PlotMode mode) {
    landedOn = null;
    return start({'mode': mode.name});
  }

  @override
  void onFinished(Object? result) {
    final plotId = result is Map ? result['plot_id'] : null;
    landedOn = plotId is String ? plotId : null;
  }

  @override
  void onLanded() {
    ref.invalidate(plotsProvider(key.projectId));
    ref.invalidate(storyMapsProvider(key.projectId));
    ref.invalidate(quotaProvider);
  }
}

final seriesPlotRunProvider = NotifierProvider.autoDispose.family<SeriesPlotRun, JobRunState, String>(
  SeriesPlotRun.new,
);

/// What the author settled on: the books read as they stand, or a shape
/// ([templateId], null for freeform) laid out for [books] of them.
@immutable
class SeriesPlotChoice {
  const SeriesPlotChoice.fromBooks(this.mode) : fromBooks = true, templateId = null, books = null;
  const SeriesPlotChoice.shape(this.mode, {this.templateId, this.books}) : fromBooks = false;
  final PlotMode mode;
  final bool fromBooks;
  final String? templateId;
  final int? books;
}

enum SeriesPlotStep { source, order, shape, count, mode }

/// The questions Plot your series asks, one a step, in the desk's order. Each
/// answer makes the next state; [back] undoes the last one.
@immutable
class SeriesPlotSteps {
  const SeriesPlotSteps({
    required this.held,
    required this.readable,
    this.fromBooks,
    this.ordered = false,
    this.shaped = false,
    this.template,
    this.count,
    this.counted = false,
  });

  /// The first question for a series as [start] counts it.
  factory SeriesPlotSteps.of(SeriesPlotStart start) =>
      SeriesPlotSteps(held: start.books < 1 ? 1 : start.books, readable: start.readable);

  /// Books in the series.
  final int held;

  /// Books with something to read.
  final int readable;

  /// The first answer; null before it.
  final bool? fromBooks;
  final bool ordered;

  /// A shape was picked — [template], or null for freeform.
  final bool shaped;
  final StoryTemplate? template;
  final int? count;
  final bool counted;

  /// Nothing to read anywhere in the series: there is no first question.
  bool? get _source => readable == 0 ? false : fromBooks;

  /// The book has no others beside it yet.
  bool get alone => held == 1;

  int get fewest => held < 2 ? 2 : held;

  int get planned {
    final asked = count ?? (held < 3 ? 3 : held);
    return asked < fewest ? fewest : asked;
  }

  /// A trilogy is three books; a shape that repeats a book, and freeform, ask.
  bool get _openEnded => shaped && (template?.repeats ?? true);

  SeriesPlotStep get step => switch (_source) {
    null => SeriesPlotStep.source,
    true => held > 1 && !ordered ? SeriesPlotStep.order : SeriesPlotStep.mode,
    false when !shaped => SeriesPlotStep.shape,
    false => _openEnded && !counted ? SeriesPlotStep.count : SeriesPlotStep.mode,
  };

  SeriesPlotSteps _with({bool? fromBooks, bool? ordered, int? count, bool? counted}) => SeriesPlotSteps(
    held: held,
    readable: readable,
    fromBooks: fromBooks ?? this.fromBooks,
    ordered: ordered ?? this.ordered,
    shaped: shaped,
    template: template,
    count: count ?? this.count,
    counted: counted ?? this.counted,
  );

  SeriesPlotSteps pickSource({required bool books}) => _with(fromBooks: books);
  SeriesPlotSteps confirmOrder() => _with(ordered: true);
  SeriesPlotSteps pickShape(StoryTemplate? template) => SeriesPlotSteps(
    held: held,
    readable: readable,
    fromBooks: fromBooks,
    shaped: true,
    template: template,
    count: count,
  );
  SeriesPlotSteps pickCount(int count) => _with(count: count);
  SeriesPlotSteps confirmCount() => _with(counted: true);

  SeriesPlotSteps get _first => SeriesPlotSteps(held: held, readable: readable);

  /// The question before this one; null at the first.
  SeriesPlotSteps? get back => switch (step) {
    SeriesPlotStep.source => null,
    SeriesPlotStep.order => _first,
    SeriesPlotStep.shape => readable == 0 ? null : _first,
    SeriesPlotStep.count => _first._with(fromBooks: fromBooks),
    SeriesPlotStep.mode when _source == true => ordered ? _with(ordered: false) : _first,
    SeriesPlotStep.mode => counted ? _with(counted: false) : _first._with(fromBooks: fromBooks),
  };

  /// The whole answer, once [mode] is picked.
  SeriesPlotChoice choose(PlotMode mode) => _source == true
      ? SeriesPlotChoice.fromBooks(mode)
      : SeriesPlotChoice.shape(mode, templateId: template?.id, books: _openEnded ? planned : null);
}
