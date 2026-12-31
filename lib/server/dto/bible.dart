import 'json.dart';

// The world bible and its dossiers. Mirrors the `Bible*` / `Dossier*` families
// in openapi.yaml; diff against it when the contract moves.

enum BibleEntityType {
  character,
  place,
  magic,
  creature,
  organization,
  language,
  term;

  /// A type this build does not know reads as a term: the neutral card, with
  /// none of a character's interview, GMC or portrait. Reading it as a
  /// character (as builds before 2026-12 did) dressed a magic system as a
  /// person.
  static BibleEntityType fromWire(String? value) => switch (value) {
    'character' => BibleEntityType.character,
    'place' => BibleEntityType.place,
    'magic' => BibleEntityType.magic,
    'creature' => BibleEntityType.creature,
    'organization' => BibleEntityType.organization,
    'language' => BibleEntityType.language,
    _ => BibleEntityType.term,
  };

  String get label => switch (this) {
    BibleEntityType.character => 'Character',
    BibleEntityType.place => 'Place',
    BibleEntityType.magic => 'Magic system',
    BibleEntityType.creature => 'Creature or people',
    BibleEntityType.organization => 'Organization',
    BibleEntityType.language => 'Language',
    BibleEntityType.term => 'Term',
  };

  /// The kind in a word, where a picker has room for no more.
  String get short => switch (this) {
    BibleEntityType.creature => 'Creature',
    BibleEntityType.magic => 'Magic',
    _ => label,
  };

  String get plural => switch (this) {
    BibleEntityType.character => 'Characters',
    BibleEntityType.place => 'Places',
    BibleEntityType.magic => 'Magic systems',
    BibleEntityType.creature => 'Creatures and peoples',
    BibleEntityType.organization => 'Organizations',
    BibleEntityType.language => 'Languages',
    BibleEntityType.term => 'Terms',
  };
}

/// Who put an entity in the bible: some book's model run, or the author by
/// hand. Only `user` cards are deletable; a hand-added name the extraction
/// later finds becomes `extracted` with the author's fields folded in.
enum BibleEntityOrigin {
  extracted,
  user;

  static BibleEntityOrigin fromWire(String? value) =>
      value == 'user' ? BibleEntityOrigin.user : BibleEntityOrigin.extracted;
}

/// One name a chapter sweep proposes. Nothing is stored until the author
/// answers: accepting writes an entity, declining writes a hidden one.
class NameCandidate {
  const NameCandidate({required this.name, required this.type, required this.note});
  final String name;
  final BibleEntityType type;
  final String note;

  static NameCandidate fromJson(Json json) => NameCandidate(
    name: asString(json['name']),
    type: BibleEntityType.fromWire(json['type'] as String?),
    note: asString(json['note']),
  );
}

class NameScanResponse {
  const NameScanResponse({required this.candidates, required this.scannedVersion});
  final List<NameCandidate> candidates;
  final int scannedVersion;

  static NameScanResponse fromJson(Json json) => NameScanResponse(
    candidates: asJsonList(json['candidates']).map(NameCandidate.fromJson).toList(),
    scannedVersion: asInt(json['scanned_version']),
  );
}

/// One book of a series-wide entity: whether it appears there and how.
/// Mirrors `BibleEntityBookRef`; every book of the series gets an entry,
/// including ones the entity never appears in.
class BibleEntityBook {
  const BibleEntityBook({
    required this.projectId,
    required this.title,
    required this.mentionCount,
    required this.chapters,
    this.notedChapters = const [],
    this.firstAppearance,
  });
  final String projectId;

  /// The book's name — the wire's `project_name`.
  final String title;
  final int mentionCount;

  /// Chapter FILENAMES mentioning the entity in this book.
  final List<String> chapters;

  /// Chapter filenames whose note names the entity in this book.
  final List<String> notedChapters;

  /// Filename of the earliest mention in this book; null when none.
  final String? firstAppearance;

  static BibleEntityBook fromJson(Json json) => BibleEntityBook(
    projectId: asString(json['project_id']),
    title: asString(json['project_name'] ?? json['title']),
    mentionCount: asInt(json['mention_count']),
    chapters: asStringList(json['chapters']),
    notedChapters: asStringList(json['noted_chapters']),
    firstAppearance: _nonEmpty(json['first_appearance']),
  );
}

/// The wire sends an empty string for "none"; null is the honest reading.
String? _nonEmpty(dynamic value) => value is String && value.isNotEmpty ? value : null;

/// One picture in a card's gallery — a library picture, by reference. Bytes
/// render from the bible's `series_id`: [thumbAssetId] for a strip, [assetId]
/// at full size. Mirrors `EntityImage`.
class EntityImage {
  const EntityImage({
    required this.id,
    required this.itemId,
    required this.assetId,
    this.previewAssetId,
    this.width,
    this.height,
    this.title = '',
    this.caption = '',
    this.chapterId,
  });
  final String id;
  final String itemId;
  final String assetId;

  /// A bounded webp copy; null when the original is small enough to show.
  final String? previewAssetId;
  final int? width;
  final int? height;
  final String title;
  final String caption;

  /// The chapter it was drawn from (a draw with `chapter_id`); it may be in
  /// another book of the series, or deleted since.
  final String? chapterId;

  String get thumbAssetId => previewAssetId ?? assetId;

  /// Width over height, or null when the server does not know the size.
  double? get aspectRatio => switch ((width, height)) {
    (final w?, final h?) when w > 0 && h > 0 => w / h,
    _ => null,
  };

  static EntityImage fromJson(Json json) => EntityImage(
    id: asString(json['id']),
    itemId: asString(json['item_id']),
    assetId: asString(json['asset_id']),
    previewAssetId: _nonEmpty(json['preview_asset_id']),
    width: json['width'] is num ? (json['width'] as num).toInt() : null,
    height: json['height'] is num ? (json['height'] as num).toInt() : null,
    title: asString(json['title']),
    caption: asString(json['caption']),
    chapterId: _nonEmpty(json['chapter_id']),
  );
}

/// The shape a chapter moment would be drawn in — `/media/draw`'s `size`.
enum MomentShape {
  square,
  portrait,
  landscape;

  static MomentShape fromWire(String? value) => switch (value) {
    'portrait' => MomentShape.portrait,
    'landscape' => MomentShape.landscape,
    _ => MomentShape.square,
  };
}

/// One moment in a chapter worth a picture, for a card's photo album
/// (`POST …/bible/entities/{entityId}/moments`). [caption] goes under the
/// picture, in the chapter's language; [scene] is the draw's prompt.
class ChapterMoment {
  const ChapterMoment({required this.caption, required this.scene, required this.shape});
  final String caption;
  final String scene;
  final MomentShape shape;

  static ChapterMoment fromJson(Json json) => ChapterMoment(
    caption: asString(json['caption']),
    scene: asString(json['scene']),
    shape: MomentShape.fromWire(json['shape'] as String?),
  );
}

/// One card of the roster. The extraction and author layers are merged
/// server-side; every field here is what the read model returns.
class BibleEntity {
  const BibleEntity({
    required this.id,
    required this.key,
    required this.type,
    required this.name,
    required this.hidden,
    required this.chapters,
    required this.mentionCount,
    required this.firstAppearance,
    required this.aliases,
    required this.facts,
    required this.notes,
    required this.description,
    this.gmc = const {},
    required this.plannedChapters,
    required this.books,
    required this.raw,
    this.extractedName = '',
    this.notedChapters = const [],
    this.origin = BibleEntityOrigin.extracted,
    this.imageAssetId,
    this.imageItemId,
    this.images = const [],
    this.ties,
  });

  final String id;
  final String key;
  final BibleEntityType type;

  /// Canonical display form, post-override.
  final String name;
  final bool hidden;

  /// Chapter FILENAMES this entity is mentioned in, in this book.
  final List<String> chapters;
  final int mentionCount;
  final String? firstAppearance;
  final List<String> aliases;
  final List<String> facts;

  /// The card's dossier: one markdown text (`## ` headings for sections) the
  /// author and the `entity_dossier` job both write, series-wide. At most
  /// [maxEntityNotes] characters.
  final String notes;
  final String description;

  /// A character's GMC in the author's words, keyed by glance label
  /// ("External goal" … "Internal arc") — only the cells they filled. The
  /// dossier's own GMC is a separate suggestion and never lands here.
  final Map<String, String> gmc;

  /// Chapter DOCUMENT IDS the author plans this entity for, in this book.
  final List<String> plannedChapters;
  final List<BibleEntityBook> books;
  final Json raw;

  /// What the extraction chose before overrides — "renamed from …".
  final String extractedName;

  /// Chapter filenames whose NOTE names the entity, in this book. The third
  /// set beside `chapters` (what the prose does) and `plannedChapters` (what
  /// the author ticked): what their plan says.
  final List<String> notedChapters;
  final BibleEntityOrigin origin;

  /// SERIES asset id of the portrait, rendered through
  /// `/api/series/{series_id}/assets/{id}`. Null when none.
  final String? imageAssetId;

  /// The media-library item the portrait is. Null when none.
  final String? imageItemId;

  /// The card's gallery, in the author's order; shown above the dossier.
  final List<EntityImage> images;

  /// Who this card is bound to, as the author set it, in order. Null while
  /// the author has never edited the list — the page then shows the
  /// dossier's [Dossier.ties], which the next dossier run rewrites.
  final List<BibleEntityTie>? ties;

  bool get isUser => origin == BibleEntityOrigin.user;

  /// Chapters mentioning this entity in `projectId` — the flat count for the
  /// book asked about when null.
  int mentionsIn(String? projectId) {
    if (projectId == null) return mentionCount;
    return books.where((b) => b.projectId == projectId).firstOrNull?.mentionCount ?? 0;
  }

  static BibleEntity fromJson(Json json) => BibleEntity(
    id: asString(json['id']),
    key: asString(json['key']),
    type: BibleEntityType.fromWire(json['type'] as String?),
    name: asString(json['name']),
    hidden: asBool(json['hidden']),
    chapters: asStringList(json['chapters']),
    mentionCount: asInt(json['mention_count']),
    firstAppearance: _nonEmpty(json['first_appearance']),
    aliases: asStringList(json['aliases']),
    facts: asStringList(json['facts']),
    notes: asString(json['notes'] ?? json['author_notes']),
    description: asString(json['description'] ?? json['physical_description']),
    gmc: asStringMap(json['gmc']),
    plannedChapters: asStringList(json['planned_chapters']),
    books: asJsonList(json['books']).map(BibleEntityBook.fromJson).toList(),
    raw: json,
    extractedName: asString(json['extracted_name']),
    notedChapters: asStringList(json['noted_chapters']),
    origin: BibleEntityOrigin.fromWire(json['origin'] as String?),
    imageAssetId: _nonEmpty(json['image_asset_id']),
    imageItemId: _nonEmpty(json['image_item_id']),
    images: asJsonList(json['images']).map(EntityImage.fromJson).where((i) => i.assetId.isNotEmpty).toList(),
    ties: json['ties'] is List ? asJsonList(json['ties']).map(BibleEntityTie.fromJson).toList() : null,
  );
}

/// One tie the author set on a card: the tied card, and what it is to this
/// one ("Bonded witch"). The relation may be empty — the tie is the point.
class BibleEntityTie {
  const BibleEntityTie({required this.entityId, required this.relation});
  final String entityId;
  final String relation;

  static BibleEntityTie fromJson(Json json) =>
      BibleEntityTie(entityId: asString(json['entity_id']), relation: asString(json['relation']));

  Json toJson() => {'entity_id': entityId, 'relation': relation};
}

/// The deck a series' cards are dealt from — which backs a face-down card
/// shows. The server's `CardSet` (lib/projects/cardSet.ts); picked once from
/// the book, and `mystic` until it has been.
enum CardSet {
  mystic,
  dark,
  cozy;

  static CardSet parse(Object? raw) => values.firstWhere((s) => s.name == raw, orElse: () => mystic);
}

class BibleResponse {
  const BibleResponse({
    required this.seriesId,
    this.cardSet = CardSet.mystic,
    required this.entities,
    required this.spellings,
    this.formatVersion = 0,
    this.generatedAt = '',
  });

  /// Null when no bible has been generated for this series yet.
  final String? seriesId;
  final CardSet cardSet;
  final List<BibleEntity> entities;
  final List<String> spellings;
  final int formatVersion;

  /// The newest extraction time across the series' books; empty when none
  /// has run.
  final String generatedAt;

  bool get exists => seriesId != null;

  /// Some book's model run has found something — as opposed to a bible the
  /// author has only ever filled by hand.
  bool get hasExtraction => entities.any((e) => e.origin == BibleEntityOrigin.extracted);

  static BibleResponse fromJson(Json json) {
    final bible = json['bible'];
    final body = bible is Map ? asJson(bible) : null;
    return BibleResponse(
      seriesId: body != null ? asString(body['series_id']) : null,
      cardSet: CardSet.parse(body?['card_set']),
      entities: body != null ? asJsonList(body['entities']).map(BibleEntity.fromJson).toList() : const [],
      spellings: asStringList(json['spellings']),
      formatVersion: body != null ? asInt(body['format_version']) : 0,
      generatedAt: body != null ? asString(body['generated_at']) : '',
    );
  }
}

/// What a single-entity write answers: the refreshed bible, plus the id the
/// write landed on.
class BibleEntityWriteResponse {
  const BibleEntityWriteResponse({
    required this.id,
    required this.bible,
    this.rejected = const [],
    this.refusedImages = const [],
  });
  final String id;
  final BibleResponse bible;

  /// On an edit: added spellings another card already answers to, left with
  /// that card. Always empty on an add.
  final List<String> rejected;

  /// Pictures that could not go on the card; the rest of the edit landed.
  final List<RefusedImage> refusedImages;

  static BibleEntityWriteResponse fromJson(Json json) => BibleEntityWriteResponse(
    id: asString(json['id']),
    bible: BibleResponse.fromJson(json),
    rejected: asStringList(json['rejected']),
    refusedImages: asJsonList(json['refused_images']).map(RefusedImage.fromJson).toList(),
  );
}

/// Why a picture did not go on a card.
enum RefusedImageReason {
  itemNotFound,
  notAnImage,
  galleryFull,

  /// A reason this client has never heard of.
  other;

  static RefusedImageReason fromWire(String wire) => switch (wire) {
    'item_not_found' => itemNotFound,
    'not_an_image' => notAnImage,
    'gallery_full' => galleryFull,
    _ => other,
  };
}

class RefusedImage {
  const RefusedImage({required this.itemId, required this.reason});
  final String itemId;
  final RefusedImageReason reason;

  static RefusedImage fromJson(Json json) =>
      RefusedImage(itemId: asString(json['item_id']), reason: RefusedImageReason.fromWire(asString(json['reason'])));
}

// ── Dossiers ─────────────────────────────────────────────────────────────

class DossierTimelineEntry {
  const DossierTimelineEntry({required this.chapter, required this.events});
  final String chapter;
  final List<String> events;

  static DossierTimelineEntry fromJson(Json json) =>
      DossierTimelineEntry(chapter: asString(json['chapter']), events: asStringList(json['events']));
}

class DossierGlanceItem {
  const DossierGlanceItem({required this.label, required this.value});
  final String label;
  final String value;

  static DossierGlanceItem fromJson(Json json) =>
      DossierGlanceItem(label: asString(json['label']), value: asString(json['value']));
}

/// A CHARACTER's glance questions, in the order the server sends them: the
/// story's GMC, the wound under it and the arc the conflict demands, each
/// answered externally and internally. A cell's label is `"<Side> <question>"` ("External goal",
/// "Internal arc"). Fixed and server-enforced, so these are the one dossier
/// labels a client may switch on. Places and terms have no GMC and keep
/// model-chosen labels.
const glanceGmcQuestions = ['Goal', 'Motivation', 'Conflict', 'Wound', 'Arc'];
const glanceGmcSides = ['External', 'Internal'];

String gmcLabel(String side, String question) => '$side ${question.toLowerCase()}';

/// What each GMC question asks, shown under it — "Motivation" alone reads as
/// "how motivated they are" rather than as why they want it.
const glanceGmcMeaning = {
  'Goal': 'What they want',
  'Motivation': 'Why they want it',
  'Conflict': 'What stands in their way',
  'Wound': 'The old hurt they still carry',
  'Arc': 'How they have to change to overcome it',
};

/// One question of the GMC grid: its two answers, either possibly "".
typedef GmcRow = ({String question, String meaning, String external, String internal});

/// A glance laid out as the GMC grid — one row per question with at least one
/// side filled — or null when it is not a GMC. The cells are sentences then,
/// not the eight-word phrases the two-column grid was drawn for. Read off the
/// labels rather than the entity type: the cells are all these widgets are
/// handed, and a character with none of them correctly reads as not-GMC.
List<GmcRow>? gmcRows(List<DossierGlanceItem> glance) {
  final known = {
    for (final q in glanceGmcQuestions)
      for (final s in glanceGmcSides) gmcLabel(s, q),
  };
  if (glance.isEmpty || !glance.every((c) => known.contains(c.label))) return null;
  final byLabel = {for (final c in glance) c.label: c.value};
  return [
    for (final q in glanceGmcQuestions)
      (
        question: q,
        meaning: glanceGmcMeaning[q]!,
        external: byLabel[gmcLabel('External', q)] ?? '',
        internal: byLabel[gmcLabel('Internal', q)] ?? '',
      ),
  ].where((r) => r.external.isNotEmpty || r.internal.isNotEmpty).toList();
}

class DossierTie {
  const DossierTie({required this.key, required this.name, required this.relation});
  final String key;
  final String name;
  final String relation;

  static DossierTie fromJson(Json json) =>
      DossierTie(key: asString(json['key']), name: asString(json['name']), relation: asString(json['relation']));
}

/// The server's cap on [BibleEntity.notes], the dossier text.
const int maxEntityNotes = 20000;

/// The generated side of a dossier: the glance, appearance, timeline and ties.
/// Its prose lives on the card as [BibleEntity.notes] — the wire object's
/// `overview` and `sections` are always empty and are not read.
class Dossier {
  const Dossier({
    required this.key,
    required this.name,
    required this.type,
    required this.generatedAt,
    required this.chaptersUsed,
    required this.truncated,
    required this.appearance,
    required this.glance,
    required this.timeline,
    required this.ties,
    required this.stale,
  });

  final String key;
  final String name;
  final BibleEntityType type;
  final String generatedAt;
  final List<String> chaptersUsed;
  final bool truncated;
  final String appearance;
  final List<DossierGlanceItem> glance;
  final List<DossierTimelineEntry> timeline;
  final List<DossierTie> ties;
  final bool stale;

  static Dossier fromJson(Json json) => Dossier(
    key: asString(json['key']),
    name: asString(json['name']),
    type: BibleEntityType.fromWire(json['type'] as String?),
    generatedAt: asString(json['generated_at']),
    chaptersUsed: asStringList(json['chapters_used']),
    truncated: asBool(json['truncated']),
    appearance: asString(json['appearance']),
    glance: asJsonList(json['glance']).map(DossierGlanceItem.fromJson).toList(),
    timeline: asJsonList(json['timeline']).map(DossierTimelineEntry.fromJson).toList(),
    ties: asJsonList(json['ties']).map(DossierTie.fromJson).toList(),
    stale: asBool(json['stale']),
  );
}

/// The last chapter before the open one with the card in it.
class EntityLastSeen {
  const EntityLastSeen({required this.chapter, this.book, this.doing = '', this.wanted = ''});

  /// The chapter's name.
  final String chapter;

  /// The book it is in, when that is an earlier one of the series.
  final String? book;

  /// What a character was doing, what was going on in a place, or what came of
  /// a term.
  final String doing;

  /// What a character wanted; empty for anything else.
  final String wanted;

  static EntityLastSeen fromJson(Json json) => EntityLastSeen(
    chapter: asString(json['chapter']),
    book: _nonEmpty(json['book']),
    doing: asString(json['doing']),
    wanted: asString(json['wanted']),
  );
}

/// A card in a glance beside a chapter (`…/entities/{id}/brief`).
class EntityBrief {
  const EntityBrief({required this.who, required this.lastSeen, required this.unread});

  /// Who or what the card is, in a line; empty when it says nothing.
  final String who;

  /// Null when no chapter before this one has the card in it.
  final EntityLastSeen? lastSeen;

  /// Something here has never been read, or the card changed since.
  final bool unread;

  static EntityBrief fromJson(Json json) => EntityBrief(
    who: asString(json['who']),
    lastSeen: json['last_seen'] is Map ? EntityLastSeen.fromJson(asJson(json['last_seen'])) : null,
    unread: asBool(json['unread']),
  );
}

/// One question of the dossier interview (`POST …/interview`). [label] names
/// the topic and heads the answer in the dossier; [heading] is the `## `
/// section it is filed under, and what the author is told. [target] is where
/// the server files the answer (the dossier, the description, a GMC cell, a
/// tie) — its own token, echoed back with the answer and never read here.
class InterviewQuestion {
  const InterviewQuestion({
    required this.question,
    required this.label,
    required this.heading,
    this.target = '',
    this.kind = InterviewKind.text,
    this.light = false,
    this.picks = const [],
  });

  final String question;
  final String label;
  final String heading;
  final String target;

  /// How the step is answered: in words, or through a control the client
  /// draws and words itself (`question` is then an English fallback).
  final InterviewKind kind;

  /// On a course, a light question — one line is plenty.
  final bool light;

  /// Quick answers a sitting's topic offers (a place's era, food, formality…),
  /// in the question's language; a pick fills the answer box. Empty otherwise.
  final List<String> picks;

  static InterviewQuestion fromJson(Json json) => InterviewQuestion(
    question: asString(json['question']),
    label: asString(json['label']),
    heading: asString(json['heading']),
    target: asString(json['target']),
    kind: switch (json['kind']) {
      'appearance' => InterviewKind.appearance,
      'chapters' => InterviewKind.chapters,
      'ties' => InterviewKind.ties,
      _ => InterviewKind.text,
    },
    light: json['light'] == true,
    picks: switch (json['picks']) {
      final List<dynamic> list => list.whereType<String>().toList(),
      _ => const [],
    },
  );
}

enum InterviewKind { text, appearance, chapters, ties }

/// What the questions cover when the server decides it: the guided first
/// sitting, or a round with one focus. Its wire name is [name].
enum InterviewCourse { sitting, backstory, gmc, light }

/// Where the guided sitting stands, as the server last said.
class InterviewPlace {
  const InterviewPlace({
    required this.cursor,
    required this.beat,
    required this.lightBeats,
    required this.part,
    required this.parts,
    required this.ended,
  });

  /// Echoed back, unread, to be asked the step after this one.
  final String cursor;

  /// The beat this step belongs to, from 0; their count once ended.
  final int beat;

  /// Every beat of the sitting in order: true for a light one.
  final List<bool> lightBeats;
  final int part;
  final int parts;
  final bool ended;

  static InterviewPlace fromJson(Json json) => InterviewPlace(
    cursor: asString(json['cursor']),
    beat: asInt(json['beat']),
    lightBeats: [for (final b in (json['beats'] as List?) ?? const []) b == 'light'],
    part: asInt(json['part']),
    parts: asInt(json['parts']),
    ended: json['ended'] == true,
  );
}

/// One answer of the interview route: the next question, where a guided
/// sitting stands, and whether the answer just filed described the card.
class InterviewStep {
  const InterviewStep({this.question, this.place, this.described = false});
  final InterviewQuestion? question;
  final InterviewPlace? place;
  final bool described;

  static InterviewStep fromJson(Json json) => InterviewStep(
    question: json['question'] is Map<String, dynamic> ? InterviewQuestion.fromJson(json['question'] as Json) : null,
    place: json['sitting'] is Map<String, dynamic> ? InterviewPlace.fromJson(json['sitting'] as Json) : null,
    described: json['described'] == true,
  );
}
