import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/providers.dart';
import '../server/dto/plots.dart';
import '../server/plots/api.dart';
import 'open_board.dart';
import 'plots.dart';
import 'providers.dart';

/// What an author does to a plot as a whole, whichever way it is worked: name
/// it, throw it away. The server carries both to the board or the conversation
/// behind it, so each write re-reads that too.
class PlotWrites {
  PlotWrites(this._ref, this.projectId);
  final Ref _ref;
  final String projectId;

  Future<void> rename(Plot plot, String name) async {
    await renamePlot(projectId, plot.id, name);
    _ref.invalidate(plotsProvider(projectId));
    if (plot.mode == PlotMode.cards) _ref.invalidate(storyMapsProvider(projectId));
  }

  Future<void> delete(Plot plot) async {
    await deletePlot(projectId, plot.id);
    _ref.invalidate(plotsProvider(projectId));
    if (plot.mode == PlotMode.chat) return _leaveConversation(plot.sessionId);
    // A chapter proposal made from it went with it.
    _ref.invalidate(authoredOutlineProvider(projectId));
    if (plot.mode == PlotMode.cards) await _leaveBoard(plot.storyMapId);
  }

  /// Cards opens on the board last open, which must not be the one just gone.
  Future<void> _leaveBoard(String? mapId) async {
    _ref.invalidate(storyMapsProvider(projectId));
    final open = await _ref.read(openBoardProvider(projectId).future);
    if (open == mapId) _ref.read(openBoardProvider(projectId).notifier).close();
  }

  void _leaveConversation(String? sessionId) {
    _ref.invalidate(chatSessionsProvider(projectId));
    _ref.invalidate(deletedChatsProvider(projectId));
    if (_ref.read(conversationProvider(projectId)).sessionId != sessionId) return;
    _ref.read(conversationProvider(projectId).notifier).newChat();
  }
}

final plotWritesProvider = Provider.family<PlotWrites, String>(PlotWrites.new);
