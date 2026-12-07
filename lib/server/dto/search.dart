import 'json.dart';

/// One passage from POST /api/projects/{id}/semantic-search
/// (`SemanticSearchResponse.hits[]`). The index answers in chapter filenames.
class SemanticHit {
  const SemanticHit({required this.filename, required this.chunkIndex, required this.text, required this.score});

  final String filename;
  final int chunkIndex;
  final String text;

  /// Cosine similarity in [-1, 1]; higher is closer.
  final double score;

  static SemanticHit fromJson(Json json) => SemanticHit(
    filename: asString(json['filename']),
    chunkIndex: asInt(json['chunk_index']),
    text: asString(json['text']),
    score: asDouble(json['score']),
  );
}
