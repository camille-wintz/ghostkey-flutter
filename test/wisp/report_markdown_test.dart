import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/note_names.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/wisp.dart';
import 'package:ghostkey/share/file_name.dart';
import 'package:ghostkey/share/print_page.dart';
import 'package:ghostkey/wisp/access.dart';
import 'package:ghostkey/wisp/chapter_span.dart';
import 'package:ghostkey/wisp/pacing_svg.dart';
import 'package:ghostkey/wisp/report_markdown.dart';
import 'package:ghostkey/wisp/report_names.dart';

void main() {
  group('a report as markdown', () {
    test('theme', () {
      final r = AnalysisReport.fromJson({
        'analysis': 'theme',
        'overview': 'Two themes.',
        'themes': [
          {
            'name': 'Debt',
            'statement': 'Nobody is even.',
            'how_it_works': 'Favours.',
            'development': 'They grow.',
            'further': ['Let one go unpaid'],
            'chapters': ['01 Shore.md', '02 Coat.md'],
          },
        ],
      });
      expect(themeMarkdown(r), '''
Two themes.

## Debt

*Nobody is even.*

**How it works.** Favours.

**How it develops.** They grow.

**Taking it further.**
- Let one go unpaid

Most visible in: 01 Shore, 02 Coat''');
    });

    test('pacing: the book, then its acts one step down', () {
      final reading = {
        'hook': {'chapter': 'One.md', 'words_in': 8400, 'share': 0.12, 'pace': 'slow', 'reading': 'Late.'},
        'resolution': {
          'connection': 'loose',
          'reading': 'Untied.',
          'loose_ends': ['The coat'],
        },
        'tips': ['Start sooner'],
      };
      final r = AnalysisReport.fromJson({
        'analysis': 'pacing',
        'overview': 'It climbs.',
        ...reading,
        'acts': [
          {'name': 'Setup', 'from': 'One.md', 'to': 'Two.md', 'summary': 'Slow.', ...reading},
        ],
      });
      final text = pacingMarkdown(r);
      expect(
        text,
        startsWith(
          '## The book\n\nIt climbs.\n\n### Engaging the reader — Slow\n\n*One · 8 400 words in (12%)*\n\nLate.',
        ),
      );
      expect(text, contains('### The resolution — Loose\n\nUntied.\n\n**Left hanging.**\n- The coat'));
      expect(text, contains('## The acts\n\n### 1. Setup — One to Two\n\nSlow.\n\n#### Engaging the reader — Slow'));
      expect(text, endsWith('#### Keeping the reader engaged\n\n- Start sooner'));
    });

    test('genre', () {
      final r = AnalysisReport.fromJson({
        'genres': [
          {
            'name': 'Gothic',
            'role': 'secondary',
            'why': 'The house.',
            'expectations': [
              {'expectation': 'A secret', 'status': 'not_addressed', 'how': 'None yet.'},
            ],
          },
        ],
      });
      expect(genreMarkdown(r), '## Gothic (secondary)\n\nThe house.\n\n- **Not addressed: A secret.** None yet.');
    });

    test('a critique keeps every section and margin note', () {
      final r = AnalysisReport.fromJson({
        'overview': 'Strong.',
        'sections': [
          {
            'focus': 'pov',
            'reading': 'It slips.',
            'works': ['The voice'],
            'checks': [
              {'label': 'Head-hop', 'finding': 'On the ferry', 'status': 'consider'},
            ],
            'suggestions': ['Stay with Wren'],
          },
        ],
        'margin_notes': [
          {'chapter': '07 The ferry.md', 'focus': 'pov', 'note': 'Whose thought?', 'quote': 'He knew.'},
          {'chapter': '07 The ferry.md', 'focus': 'ending', 'note': 'Cut here.'},
        ],
      });
      expect(critiqueMarkdown(r), '''
Strong.

## Point of view

It slips.

**What works**

- The voice

- **Head-hop** (worth a thought) — On the ferry

**What to try**

- Stay with Wren

## In the margins

- **07 The ferry — POV.** *“He knew.”* Whose thought?
- **07 The ferry — Last lines.** Cut here.''');
    });

    test('plot holes, with none and with one', () {
      final r = ContinuityReport.fromJson({
        'chapters_analyzed': 12,
        'hard_errors': [
          {
            'category': 'object_possession',
            'entity': 'Ines',
            'chapter': 'Four.md',
            'prior_chapter': 'One.md',
            'quote': 'She wore it.',
            'prior_quote': 'It burned.',
            'claim': 'The coat burned',
            'explanation': 'It cannot be both.',
            'verified': false,
          },
        ],
        'stats': {'claims_extracted': 1200, 'candidates': 9, 'dismissed': 8},
      });
      expect(continuityMarkdown(r), '''
*12 chapters analyzed · 1 200 claims checked · 9 candidates, 8 dismissed on verification*

## Plot holes (1)

### The coat burned *(unverified — treat with caution)*

**object possession** · Ines · Four ↔ One

> “She wore it.” — Four

> “It burned.” — One

It cannot be both.

## Arc-drift notes (0)

None found.''');
    });

    test('the outline: elements take no number, and a run keeps the numbers of the book', () {
      final chapters = [
        for (final (name, element) in [
          ('Dedication', 'dedication'),
          ('01 Shore', null),
          ('Coat', null),
          ('Chapter 3', null),
        ])
          ChapterOutline.fromJson({
            'chapter': '$name.md',
            'summary': 'In $name.',
            'word_count': 1500,
            'element': ?element,
          }),
      ];
      expect(
        outlineMarkdown(chapters),
        '## Dedication\n\nIn Dedication.\n\n## Chapter 1 — Shore\n\nIn 01 Shore.\n\n'
        '## Chapter 2 — Coat\n\nIn Coat.\n\n## Chapter 3\n\nIn Chapter 3.',
      );
      expect(
        outlineMarkdown(chapters, words: true, span: (from: 2, to: 2)),
        '## Chapter 2 — Coat\n\n*1 500 words*\n\nIn Coat.',
      );
    });
  });

  group('the print page', () {
    test('escapes the title and every tag in the words', () {
      final page = printPage(
        title: 'A & B',
        subtitle: '<Pacing>',
        markdown: 'Hi <script>x()</script>\n\n<div>raw</div>',
      );
      expect(page, contains('<h1>A &amp; B</h1>'));
      expect(page, contains('&lt;Pacing&gt;'));
      expect(page, isNot(contains('<script>')));
      expect(page, isNot(contains('<div>')));
      expect(page, isNot(contains('page-break-before')));
    });

    test('sets headings, lists and emphasis, with the picture above', () {
      final page = printPage(
        title: 'T',
        subtitle: 'S',
        markdown: '## One\n\n- **a** b\n- *c*',
        figure: waveSvg([1, 9, 4]),
        chapterPages: true,
      );
      expect(page, contains('<h2>One</h2>'));
      expect(page, contains('<strong>a</strong> b'));
      expect(page, contains('page-break-before'));
      expect(page.indexOf('<svg'), lessThan(page.indexOf('<h2>')));
      expect('<circle'.allMatches(page).length, 3);
    });

    test('a wave of one chapter, or none', () {
      expect(waveSvg([]), '');
      expect('<circle'.allMatches(waveSvg([5])).length, 1);
    });
  });

  test('a note takes the next free name', () {
    expect(uniqueNoteName(['Pacing.md'], 'Theme'), 'Theme');
    expect(uniqueNoteName(['pacing.md', 'Pacing 2.md'], 'Pacing'), 'Pacing 3');
    expect(uniqueNoteName([], 'Chapter critique — Chapter 1, And/or…'), 'Chapter critique — Chapter 1, And-or…');
    expect(uniqueNoteName([], ' .md'), 'Note');
  });

  test('a file name drops what a phone refuses', () {
    expect(safeFileName('The Lamp: a/b? — Pacing.pdf'), 'The Lamp- a-b- — Pacing.pdf');
  });

  test('a critique is named after its chapter', () {
    final chapters = [
      for (final (id, name) in [('a', '01 Shore.md'), ('b', 'Chapter 2.md')])
        DocumentSummary.fromJson({'id': id, 'kind': 'chapter', 'filename': name}),
    ];
    expect(critiqueName(devEditAnalysis, chapters, null), 'Developmental edit');
    expect(critiqueName(chapterCritiqueAnalysis, chapters, 'a'), 'Chapter critique — Chapter 1, Shore');
    expect(critiqueName(chapterCritiqueAnalysis, chapters, 'b'), 'Chapter critique — Chapter 2');
    expect(critiqueName(chapterCritiqueAnalysis, chapters, 'gone'), 'Chapter critique');
  });

  test('tapping chapters: one, a run either way, let go, start over', () {
    expect(tapChapter(null, 3), (from: 3, to: 3));
    expect(tapChapter((from: 3, to: 3), 5), (from: 3, to: 5));
    expect(tapChapter((from: 3, to: 3), 1), (from: 1, to: 3));
    expect(tapChapter((from: 3, to: 3), 3), null);
    expect(tapChapter((from: 1, to: 3), 2), (from: 2, to: 2));
  });
}
