import 'dart:typed_data';

import '../client.dart';
import '../dto/bible.dart';
import '../dto/json.dart';
import '../errors.dart';
import '../render/api.dart';

Future<BibleResponse> getBible(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/bible');
  return BibleResponse.fromJson(res.jsonObject());
}

/// The story-specific names in one chapter that the bible does not already
/// hold. A POST because it may run a model — but it is cached server-side
/// against the chapter's own `version`, so an unedited chapter costs nothing.
Future<NameScanResponse> scanChapterNames(String projectId, String documentId) async {
  final res = await apiFetch('/api/projects/$projectId/documents/$documentId/name-scan', method: 'POST');
  return NameScanResponse.fromJson(res.jsonObject());
}

/// The moments in one chapter worth a picture, for one card's album: up to
/// four, in the order they happen; empty for a chapter with nothing written.
/// One model call, nothing drawn and nothing counted.
Future<List<ChapterMoment>> chapterMoments(String projectId, String entityId, String chapterId) async {
  final res = await apiFetch(
    '/api/projects/$projectId/bible/entities/$entityId/moments',
    method: 'POST',
    body: {'chapter_id': chapterId},
  );
  return asJsonList(res.jsonObject()['moments']).map(ChapterMoment.fromJson).toList();
}

/// File one name in the world bible. Accepting and declining are the same
/// call — a decline is `hidden: true` — and both make the name stop coming
/// back, because the sweep filters against the live bible.
///
/// A name the bible already answers to comes back as that card's id, not a
/// second card.
Future<BibleEntityWriteResponse> createBibleEntity(
  String projectId, {
  required BibleEntityType type,
  required String name,
  bool hidden = false,
}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/bible/entities',
    method: 'POST',
    body: {'type': type.name, 'name': name, if (hidden) 'hidden': true},
  );
  return BibleEntityWriteResponse.fromJson(res.jsonObject());
}

/// Edit the author's fields on one card. Only what is passed is written, so
/// an edit here cannot undo one made on the desk in between. `gmc` merges
/// per cell — an empty answer clears that cell. `ties` replaces the card's
/// whole list, in order. A name another card owns is `name_taken`.
///
/// The pictures are library items, by id: [imageItemId] makes one the
/// portrait and [clearImage] takes the portrait off (the wire's
/// `image_item_id: null`); [addImages] / [removeImages] put pictures on or off
/// the gallery, and [imageOrder] orders it. A picture that cannot go on comes
/// back in `refusedImages`, and the rest of the edit lands.
/// Delete a card in every book of its series — its dossier goes with it.
/// The answer is the refreshed bible, which the caller re-reads instead.
Future<void> deleteBibleEntity(String projectId, String entityId) async {
  await apiFetch('/api/projects/$projectId/bible/entities/$entityId', method: 'DELETE');
}

Future<BibleEntityWriteResponse> patchBibleEntity(
  String projectId,
  String entityId, {
  String? name,
  String? notes,
  String? description,
  Map<String, String>? gmc,
  List<BibleEntityTie>? ties,
  bool? hidden,
  String? imageItemId,
  bool clearImage = false,
  List<String>? addImages,
  List<String>? removeImages,
  List<String>? imageOrder,
  List<String>? plannedChapters,
}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/bible/entities/$entityId',
    method: 'PATCH',
    body: {
      'name': ?name,
      'notes': ?notes,
      'physical_description': ?description,
      'gmc': ?gmc,
      'ties': ?ties?.map((t) => t.toJson()).toList(),
      'hidden': ?hidden,
      if (imageItemId != null) 'image_item_id': imageItemId else if (clearImage) 'image_item_id': null,
      'add_images': ?addImages,
      'remove_images': ?removeImages,
      'image_order': ?imageOrder,
      'planned_chapters': ?plannedChapters,
    },
  );
  return BibleEntityWriteResponse.fromJson(res.jsonObject());
}

/// A card in a glance beside the chapter [documentId], as stored: no model
/// call. `unread` says [writeEntityBrief] would add to it. `not_found` when
/// the document is not a chapter of the story.
Future<EntityBrief> readEntityBrief(String projectId, String entityId, String documentId) async {
  final res = await apiFetch('/api/projects/$projectId/bible/entities/$entityId/brief?document_id=$documentId');
  return EntityBrief.fromJson(asJson(res.jsonObject()['brief']));
}

/// The same, with what is unread read by the model first and stored;
/// [refresh] reads all of it again.
Future<EntityBrief> writeEntityBrief(
  String projectId,
  String entityId,
  String documentId, {
  required bool refresh,
}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/bible/entities/$entityId/brief',
    method: 'POST',
    body: {'document_id': documentId, 'refresh': refresh},
  );
  return EntityBrief.fromJson(asJson(res.jsonObject()['brief']));
}

/// Write a card's physical description from its own portrait. Only text
/// comes back — nothing is stored; the caller saves it through
/// [patchBibleEntity] like anything typed. Empty when the model saw no one
/// in the picture; `no_portrait` when the card has none it can open.
Future<String> describeEntityPortrait(String projectId, String entityId) async {
  final res = await apiFetch('/api/projects/$projectId/bible/entities/$entityId/describe-portrait', method: 'POST');
  return (res.jsonObject()['description'] as String? ?? '').trim();
}

/// One funny line about one card, for the ID card an author shares. The
/// server reads the card itself, so it asks by id alone. Stateless: each
/// call is a fresh line, written away from the ones in [avoid] (the last 8
/// shown). Uncounted, paced by the `llm` bucket (`rate_limited`).
Future<String> entityTagline(String projectId, String entityId, {List<String> avoid = const []}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/bible/entities/$entityId/tagline',
    method: 'POST',
    body: {if (avoid.isNotEmpty) 'avoid': avoid},
  );
  return (res.jsonObject()['tagline'] as String? ?? '').trim();
}

/// A series asset's bytes — a portrait to draw into something, where
/// [seriesAssetUrl] is the same file for an `Image.network`.
Future<Uint8List> getSeriesAsset(String seriesId, String assetId) async {
  final res = await apiFetch('/api/series/$seriesId/assets/$assetId');
  return res.bodyBytes;
}

/// One step of the dossier interview. The server is stateless: [asked] is
/// every label this sitting has asked. An [answer] to [answering] is filed
/// onto the card verbatim, where the question's target says, before the next
/// question is asked; `next: false` files and stops, and answers null. `dossier_full`
/// when the answer would not fit — nothing is filed then.
/// [done] says the interview is over, which is when the server draws a magic
/// system's mind map.
Future<InterviewStep> interviewEntity(
  String projectId,
  String entityId, {
  InterviewQuestion? answering,
  String? answer,
  required List<String> asked,
  bool next = true,
  InterviewCourse? course,
  String? cursor,
  bool portrait = false,
  bool done = false,
}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/bible/entities/$entityId/interview',
    method: 'POST',
    body: {
      if (answering != null && answer != null)
        'answer': {
          'label': answering.label,
          'heading': answering.heading,
          if (answering.target.isNotEmpty) 'target': answering.target,
          'text': answer,
        },
      'asked': asked.length > 100 ? asked.sublist(asked.length - 100) : asked,
      'next': next,
      if (course != null) 'course': course.name,
      'cursor': ?cursor,
      if (portrait) 'portrait': true,
      if (done) 'done': true,
    },
  );
  return InterviewStep.fromJson(res.jsonObject());
}

/// The world bible's file formats, the desk's three.
enum BibleExportFormat {
  obsidian('zip', 'application/zip'),
  html('html', 'text/html'),
  pdf('pdf', 'application/pdf');

  const BibleExportFormat(this.extension, this.mimeType);
  final String extension;
  final String mimeType;
}

class BibleFile {
  const BibleFile({required this.name, required this.bytes, required this.format});

  /// With its extension, and safe to write to disk.
  final String name;
  final Uint8List bytes;
  final BibleExportFormat format;
}

/// The whole series' world bible as a file: an Obsidian vault, zipped, one
/// self-contained HTML page, or that page as a PDF. No model and no credits;
/// pictures make it take seconds. `empty_bible` when there is no card to put
/// in it, `too_big_for_pdf` when the page is past what the PDF route takes.
Future<BibleFile> exportBible(String projectId, BibleExportFormat format) async {
  final source = format == BibleExportFormat.pdf ? BibleExportFormat.html : format;
  final res = await apiFetch('/api/projects/$projectId/bible/export/${source.name}');
  final name = bibleFileName(res.headers['content-disposition'], format);
  if (format != BibleExportFormat.pdf) return BibleFile(name: name, bytes: res.bodyBytes, format: format);
  final html = res.text;
  if (html.length > renderPdfMaxChars) throw ServerError('too_big_for_pdf', 413);
  return BibleFile(name: name, bytes: await renderPdf(html), format: format);
}

/// Characters a file name cannot carry somewhere the file may be put.
final _unsafeInName = RegExp(r'[\\/:*?"<>|\x00-\x1f]');

/// The name the server gave the file, in the account's language, with this
/// format's extension.
String bibleFileName(String? disposition, BibleExportFormat format) {
  final encoded = RegExp(r"filename\*=UTF-8''([^;]+)", caseSensitive: false).firstMatch(disposition ?? '')?.group(1);
  if (encoded == null) return 'World bible.${format.extension}';
  final name = Uri.decodeComponent(encoded).replaceFirst(RegExp(r'\.[a-z]+$'), '');
  return '${name.replaceAll(_unsafeInName, '-').trim()}.${format.extension}';
}
