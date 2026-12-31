import 'package:markdown/markdown.dart' as md;

// A report as a printable page: a title, a subtitle and a body. Knows nothing
// about which report. The desk's `core/documentPdf.ts` — the same styles, so a
// PDF made on the phone and one made on the desk are the same document.

String escapeHtml(String s) =>
    s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

/// Markdown as the desk renders it for print: tables and strikethrough, and
/// raw HTML left as text — the words are a model's and a manuscript's.
String markdownBody(String markdown) => md.renderToHtml(
  md.Document(
    blockSyntaxes: _blocks,
    inlineSyntaxes: [md.StrikethroughSyntax(), md.AutolinkExtensionSyntax()],
    extensionSet: md.ExtensionSet.none,
    withDefaultBlockSyntaxes: false,
  ).parse(markdown),
);

/// The package's own blocks but for `HtmlBlockSyntax`.
const List<md.BlockSyntax> _blocks = [
  md.FencedCodeBlockSyntax(),
  md.TableSyntax(),
  md.EmptyBlockSyntax(),
  md.SetextHeaderSyntax(),
  md.HeaderSyntax(),
  md.CodeBlockSyntax(),
  md.BlockquoteSyntax(),
  md.HorizontalRuleSyntax(),
  md.UnorderedListSyntax(),
  md.OrderedListSyntax(),
  md.LinkReferenceDefinitionSyntax(),
  md.ParagraphSyntax(),
];

/// [figure] is markup set above the text — a chart drawn for print.
/// [chapterPages] starts every heading after the first on a page of its own.
String printPage({
  required String title,
  required String subtitle,
  required String markdown,
  String? figure,
  bool chapterPages = false,
}) {
  final t = escapeHtml(title);
  final sub = escapeHtml(subtitle);
  return """<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<title>$t — $sub</title>
<style>
  :root { color-scheme: light; }
  html, body { background: #fff; }
  body { font-family: Georgia, 'Times New Roman', serif; line-height: 1.7; max-width: 700px; margin: 0 auto; padding: 3em; color: #222; font-size: 1.05em; }
  h1 { font-size: 2em; margin-bottom: 0; }
  .subtitle { color: #777; margin-top: 0.2em; margin-bottom: 1.5em; font-style: italic; }
  h2 { font-size: 1.4em; margin-top: 1.6em; border-bottom: 1px solid #ccc; padding-bottom: 0.3em; }
  h3 { font-size: 1.1em; margin: 1.4em 0 0.2em; page-break-after: avoid; }
  p, li { font-size: 0.95em; }
  em { color: #555; }
  blockquote { margin: 0.6em 0 0.6em 1em; padding-left: 1em; border-left: 3px solid #ddd; color: #444; }
  table { border-collapse: collapse; width: 100%; font-size: 0.85em; margin: 1em 0; }
  th, td { border-bottom: 1px solid #ddd; padding: 0.35em 0.5em; text-align: left; vertical-align: top; }
  figure { margin: 1.5em 0; page-break-inside: avoid; }
  figure svg { width: 100%; height: auto; }
  ${chapterPages ? 'h2 ~ h2 { page-break-before: always; }' : ''}
</style>
</head>
<body>
<h1>$t</h1>
<p class="subtitle">$sub</p>
${figure == null ? '' : '<figure>$figure</figure>'}
${markdownBody(markdown)}
</body>
</html>""";
}
