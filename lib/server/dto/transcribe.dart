import 'json.dart';

/// POST /api/transcribe response. `quotaRemaining` is the
/// seconds of dictation left after this chunk was charged — null
/// when the plan does not count dictation. `quotaRead` is false when the
/// field is absent (a server older than it), which is no reading at all
/// rather than a null one.
class TranscribeResponse {
  const TranscribeResponse({required this.text, this.quotaRemaining, this.quotaRead = false});
  final String text;
  final int? quotaRemaining;
  final bool quotaRead;

  static TranscribeResponse fromJson(Json json) => TranscribeResponse(
    text: asString(json['text']),
    quotaRemaining: (json['quota_remaining'] as num?)?.toInt(),
    quotaRead: json.containsKey('quota_remaining'),
  );
}

/// POST /api/transcribe/paragraph response: the paragraph to write back,
/// unchanged when nothing needed repair (or the model failed).
class ParagraphResponse {
  const ParagraphResponse({required this.paragraph});
  final String paragraph;

  static ParagraphResponse fromJson(Json json) => ParagraphResponse(paragraph: asString(json['paragraph']));
}
