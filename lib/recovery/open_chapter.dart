/// The chapter open in the editor, as the pages above it may touch it.
///
/// An open chapter's text belongs to its editor: a write from anywhere else
/// would be overwritten by the next autosave. So a page that wants to put an
/// older version back asks the editor to.
abstract interface class OpenChapter {
  /// The words on the page now, saved or not.
  String get text;

  /// A dictation or a scan is still writing into the page.
  bool get capturing;

  /// Resolves once every word typed is on the server; throws the server's
  /// refusal when they could not be sent.
  Future<void> settle();

  /// Put [content] in place of the page's text. What it replaces is saved and
  /// kept among the chapter's versions first; if that fails this throws and
  /// the page is untouched.
  Future<void> restore(String content);
}
