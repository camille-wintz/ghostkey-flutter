/// What the signed-out opening screen says, one entry a page. The drawings are
/// the design's own files (`assets/landing/`), dark in every theme; `base` is
/// how far down its file each one ends, under which there is only halo.
typedef LandingSlide = ({String art, double base, String title, String line, String alt});

const List<LandingSlide> landingSlides = [
  (
    art: 'hero',
    base: 286,
    title: 'Your writing studio',
    line: 'The novel writing app that does your chores for you',
    alt: 'A glowing key standing in an open book, a thread of light running from each of its teeth',
  ),
  (
    art: 'polish',
    base: 250,
    title: 'Polish every line',
    line: 'Ghostkey analyzes your writing and identifies your crutches. Your voice still sounds like yours, but elevated.',
    alt: 'A quill polishing one line of a manuscript page while crutch words drift off its edge',
  ),
  (
    art: 'plotting',
    base: 248,
    title: 'Interactive plotting',
    line: 'Find your story beats in a single click.',
    alt: 'Story beats strung together on a board, one card being moved to its new slot',
  ),
  (
    art: 'world',
    base: 250,
    title: 'Build your world',
    line: 'Characters and places are collected while you write.',
    alt: 'A castle, a character portrait and a magic sigil rising out of an open book, each tied back to its page',
  ),
  (
    art: 'foundations',
    base: 254,
    title: 'Build strong foundations',
    line: 'A complete developmental edit, tailored for your story. Find plot holes before your readers do.',
    alt: 'A house built on a stack of books, a magnifying glass over the hole in one of them and a pacing curve rising behind',
  ),
  (
    art: 'timelines',
    base: 247,
    title: 'Visualize your novel’s timelines',
    line: 'Timelines align so you can see at a glance how parallel plots land.',
    alt: 'Three timelines under the phases of the moon, a lock, a dagger and a boat lining up on the night of the full moon',
  ),
  (
    art: 'map',
    base: 244,
    title: 'See your world on a map',
    line: 'Get a map drawn from your book. Find out where everyone is, chapter by chapter.',
    alt: 'A folded map with three characters pinned on it, dotted trails between them and a dragon flying over',
  ),
];
