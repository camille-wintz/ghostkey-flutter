/// The marks a dock's pages carry: Lucide's own nodes as markup rather than
/// its icon font, because the current page's shape is filled softly and a font
/// glyph can't be. `%` is where that fill goes; a list has no shape to fill.
enum DockMark {
  flame(
    '<path % d="M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 '
    '2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z"/>',
  ),
  list('<path d="M10 12h11M10 18h11M10 6h11M4 10h2M4 6h1v4"/><path d="M6 18H4c0-1 2-2 2-3s-1-1.5-2-1"/>'),
  note('<path % d="M16 3H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V8Z"/><path d="M15 3v4a2 2 0 0 0 2 2h4"/>'),
  search('<circle % cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>'),
  report(
    '<path % d="M6 22a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h8a2.4 2.4 0 0 1 1.704.706l3.588 3.588A2.4 2.4 0 0 1 20 8v12a2 2 0 0 1-2 2z"/>'
    '<path d="M14 2v5a1 1 0 0 0 1 1h5"/>'
    '<path d="M8 18v-1"/>'
    '<path d="M12 18v-6"/>'
    '<path d="M16 18v-3"/>',
  ),
  tree('<path d="M8 5h13M13 12h8M13 19h8M3 10a2 2 0 0 0 2 2h3M3 5v12a2 2 0 0 0 2 2h3"/>'),
  book(
    '<path d="M12 7v14"/>'
    '<path % d="M3 18a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h5a4 4 0 0 1 4 4 4 4 0 0 1 4-4h5a1 1 0 0 1 1 1v13a1 1 0 0 1-1 1h-6a3 3 0 0 0-3 3 3 3 0 0 0-3-3z"/>',
  );

  const DockMark(this.nodes);
  final String nodes;
}
