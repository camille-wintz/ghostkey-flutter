final RegExp _refused = RegExp(r'[\\/:*?"<>|\x00-\x1f]+');

/// A file name every phone accepts: a book's title may carry a slash or a
/// colon.
String safeFileName(String name) => name.replaceAll(_refused, '-').trim();
