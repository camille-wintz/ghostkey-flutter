import 'json.dart';

/// `Snippet` in openapi.yaml: a passage the author kept from a chapter — the
/// words and the document they came from, never a position.
class Snippet {
  const Snippet({required this.id, required this.documentId, required this.quote, required this.createdAt});

  final String id;
  final String documentId;
  final String quote;
  final String createdAt;

  static Snippet fromJson(Json json) => Snippet(
    id: asString(json['id']),
    documentId: asString(json['document_id']),
    quote: asString(json['quote']),
    createdAt: asString(json['created_at']),
  );
}
