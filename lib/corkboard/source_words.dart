// The research audit's closed sets in the reader's words — the desk's
// `useSourceWords`. The server's codes stay codes on the wire.

String sourceKindLabel(String kind) => switch (kind) {
  'museum' => 'Museum',
  'archive' => 'Archive',
  'university' => 'University',
  'reference' => 'Reference',
  'government' => 'Public body',
  'journalism' => 'Press',
  'specialist' => 'Specialist',
  'blog' => 'Blog',
  'forum' => 'Forum',
  'shop' => 'Shop',
  'social' => 'Social media',
  'content_farm' => 'Content farm',
  _ => 'Website',
};

String? sourceFlagLabel(String flag) => switch (flag) {
  'no_author' => 'no author named',
  'no_date' => 'no date',
  'no_citations' => 'no sources cited',
  'ai_written' => 'reads as machine-written',
  'commercial' => 'selling something',
  'opinion' => 'opinion',
  'outdated' => 'out of date',
  'thin' => 'thin',
  'off_topic' => 'off the question',
  'fiction' => 'about fiction',
  _ => null,
};

/// A source's flags as one line: "selling something · out of date".
String sourceFlagsLine(List<String> flags) => flags.map(sourceFlagLabel).nonNulls.join(' · ');
