import 'json.dart';

// Ouija Board's boards and research runs, as the server sends them (openapi
// `SeanceBoardSummary`, `SeanceBoard`, `SeancePlacement`, `ResearchRun`,
// `ResearchSource`). The wire still says `seance` for boards: the room was
// renamed, the routes were not.

class BoardSummary {
  const BoardSummary({
    required this.id,
    required this.name,
    required this.sortIndex,
    required this.updatedAt,
    this.entityId,
  });
  final String id;
  final String name;
  final int sortIndex;
  final String updatedAt;

  /// The world-bible card this board is the mind map of; null for every other.
  final String? entityId;

  factory BoardSummary.fromJson(Json json) => BoardSummary(
    id: asString(json['id']),
    name: asString(json['name']),
    sortIndex: asInt(json['sort_index']),
    updatedAt: asString(json['updated_at']),
    entityId: json['entity_id'] as String?,
  );
}

class Board {
  const Board({
    required this.id,
    required this.seriesId,
    required this.name,
    required this.blocks,
    required this.version,
  });
  final String id;
  final String seriesId;
  final String name;
  final List<BoardBlock> blocks;
  final int version;

  factory Board.fromJson(Json json) => Board(
    id: asString(json['id']),
    seriesId: asString(json['series_id']),
    name: asString(json['name']),
    blocks: asJsonList(json['blocks']).map(BoardBlock.fromJson).toList(),
    version: asInt(json['version']),
  );
}

/// Which side of a block a wire leaves from.
enum Slot { bottom, right, top, left }

/// A wire: this block hangs from [into]'s [slot].
class Plug {
  const Plug(this.into, this.slot);
  final String into;
  final Slot slot;

  Json toJson() => {'into': into, 'slot': slot.name};
}

/// One block on a board: a library item ([itemId]) or words the board keeps
/// itself ([note]). Height is never stored — it follows the words or the
/// picture. Fields this app does not know ride along in [rest], so a save
/// from the phone never drops what the desk wrote.
class BoardBlock {
  const BoardBlock({
    required this.id,
    required this.x,
    required this.y,
    required this.width,
    required this.z,
    this.itemId,
    this.note,
    this.tint,
    this.plugged,
    this.rest = const {},
  });

  final String id;
  final double x;
  final double y;
  final double width;
  final int z;
  final String? itemId;
  final String? note;

  /// A slot (1…6) of the theme's ramp, never a hue.
  final int? tint;
  final Plug? plugged;
  final Json rest;

  bool get isNote => note != null;

  static const _known = {'id', 'x', 'y', 'width', 'z', 'itemId', 'note', 'tint', 'plugged'};

  factory BoardBlock.fromJson(Json json) {
    final plug = json['plugged'];
    Plug? plugged;
    if (plug is Map) {
      final slot = Slot.values.where((s) => s.name == plug['slot']).firstOrNull;
      final into = plug['into'];
      if (slot != null && into is String) plugged = Plug(into, slot);
    }
    return BoardBlock(
      id: asString(json['id']),
      x: asDouble(json['x']),
      y: asDouble(json['y']),
      width: asDouble(json['width'], 220),
      z: asInt(json['z']),
      itemId: json['itemId'] as String?,
      note: json['note'] as String?,
      tint: json['tint'] is int ? json['tint'] as int : null,
      plugged: plugged,
      rest: {
        for (final e in json.entries)
          if (!_known.contains(e.key)) e.key: e.value,
      },
    );
  }

  Json toJson() => {
    ...rest,
    'id': id,
    'x': x.round(),
    'y': y.round(),
    'width': width.round(),
    'z': z,
    'itemId': ?itemId,
    'note': ?note,
    'tint': ?tint,
    'plugged': ?plugged?.toJson(),
  };

  BoardBlock copyWith({double? x, double? y, String? note, Plug? plugged, bool unplug = false}) => BoardBlock(
    id: id,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width,
    z: z,
    itemId: itemId,
    note: note ?? this.note,
    tint: tint,
    plugged: unplug ? null : (plugged ?? this.plugged),
    rest: rest,
  );
}

/// A research run: the question, the sources found and checked, and the
/// board drawn from the ones kept.
class ResearchRun {
  const ResearchRun({
    required this.id,
    required this.prompt,
    required this.sources,
    required this.attachedItemIds,
    required this.boardId,
    required this.createdAt,
  });
  final String id;
  final String prompt;
  final List<ResearchSource> sources;
  final List<String> attachedItemIds;
  final String? boardId;
  final String createdAt;

  int get keptCount => sources.where((s) => s.kept).length;

  factory ResearchRun.fromJson(Json json) => ResearchRun(
    id: asString(json['id']),
    prompt: asString(json['prompt']),
    sources: asJsonList(json['sources']).map(ResearchSource.fromJson).toList(),
    attachedItemIds: asStringList(json['attached_item_ids']),
    boardId: json['board_id'] as String?,
    createdAt: asString(json['created_at']),
  );
}

class ResearchSource {
  const ResearchSource({
    required this.id,
    required this.url,
    required this.title,
    required this.site,
    required this.host,
    required this.kind,
    required this.verdict,
    required this.flags,
    required this.whyRelevant,
    required this.whyTrusted,
    required this.kept,
  });
  final String id;
  final String url;
  final String title;
  final String site;
  final String host;

  /// museum, archive, university, reference, government, journalism,
  /// specialist, blog, forum, shop, social, content_farm, unknown.
  final String kind;

  /// keep | weak | drop — the researcher's read.
  final String verdict;

  /// no_author, no_date, no_citations, ai_written, commercial, opinion,
  /// outdated, thin, off_topic, fiction.
  final List<String> flags;
  final String whyRelevant;
  final String whyTrusted;

  /// The author's call, which starts as the researcher's.
  final bool kept;

  factory ResearchSource.fromJson(Json json) => ResearchSource(
    id: asString(json['id']),
    url: asString(json['url']),
    title: asString(json['title']),
    site: asString(json['site']),
    host: asString(json['host']),
    kind: asString(json['kind'], 'unknown'),
    verdict: asString(json['verdict'], 'keep'),
    flags: asStringList(json['flags']),
    whyRelevant: asString(json['why_relevant']),
    whyTrusted: asString(json['why_trusted']),
    kept: asBool(json['kept'], true),
  );
}
