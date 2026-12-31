# Ghostkey (Flutter)

**This repo is the Ghostkey mobile app.** It was ported in September 2026
from `ghostkey-mobile` (Expo / React Native), which has since been deleted:
the RN editor and recorder could not be made to feel right on a mid-range
phone, so that app never shipped and the Flutter decision is final. Don't
propose going back, and don't treat the old repo as a source you can still
read — it is gone, and what survived of it is
[docs/orientation-from-react-native.md](docs/orientation-from-react-native.md),
the concept map plus the places React intuition is wrong here.

Cloud-only: sign-in required, every project lives on `../ghostkey-server`.
**The editor, dictation and scan are the selling point; quality is
load-bearing, feature count is not.**

The rooms this app carries: **Apparition** (the editor; its home, the
Streaks tab, is the desk's landing in one column since 2026-12-30: the book's
name under a moon, the chapter last edited as one big card, the word columns
with their target line and range switch, the latest cat over the week's
figures and the daily target, the snippets kept on the desk, and the
manuscript band. The card says what changed in the chapter last: the server's
change note, `changeNoteProvider`. A chapter with a critique has its margin
notes in the "Notes & characters" sheet, read-only, each a tap from its passage:
`chapter_comments_pane.dart`), **Veil** (the world
bible; a character's page reads their arc in each book and asks Mara for one,
`lib/veil/arcs.dart`, `arc_run.dart`;
a magic system's page shows its mind map, `lib/veil/card_map.dart`), **Ectoplasm** (the series' maps, out of Veil on 2026-12-30: drawn from the
book or a sketch, who is where, trips; Veil leads to it), **PhantomMemory** (chat), **Mara** (plot: since 2026-12-07 the desk's landing — Find plot
(`plots_from_book`: the lines the book runs, then the pick made as an outline
or a board, or talked through), start one by hand, and the book's plots, each
opening on its page, a held one renamed or deleted (`plots/plot_menu.dart`); `lib/mara/plots.dart`, `screens/mara/plots/`;
since 2026-12-31 each a card drawn as its beats on its structure's curve, whose
heights are the server's `TemplateBeat.rise` (`lib/mara/plot_shape.dart`; the
card, `ui/strip_card.dart`, is Revenant's timelines' too); since
2026-12-30 also Plot your series, on a shape or read from the books in the
order set there (`series_plot`; `lib/mara/series_plot.dart`), whose Generate
chapters opens a `series` conversation). Under it: the Outline, Cards — a board as a list, its order and
labels drawn as the desk's chains — and Chapters: the proposal or changeset
the chat wrote, reviewed and committed, then the book's chapters with their
notes and targets; since 2026-09-24, spec `../ghost-key/docs/mara-phone-plan.md`),
**Wisp** (editing: a critique's margin notes read on the book's pages,
the note under the page and its passage lit, `screens/wisp/critique/margin/`;
line edits per chapter, continuity, the theme /
pacing / genre analyses, the reverse outline — its chapter review is
PhantomMemory's; a whole report is kept as a note or shared as a PDF the
server draws, `screens/wisp/report_tools.dart`; a line edit from the chat over several chapters is a batch,
`screens/phantom/review/batch_review.dart`, `../ghostkey-server/docs/batch-jobs-plan.md`),
**Ouija Board** (corkboards: a board drawn as the desk's mind map, read
again as an outline; ideas grow from the picked one with the plus and are
wired by picking, never dragged; and research — a question, the sources to
keep, a board drawn from them; since 2026-12-07. With no boards the room is
`board_landing.dart`, whose question opens a research chat, `ask_board.dart`), **Revenant** (the series'
timelines: since 2026-12-31 a list of cards, each a strip on one shared
calendar, `lib/timelines/timeline_strip.dart`, that opens as an upright board;
a timeline and its events can be started here by hand, a held card renamed or
deleted (`timeline_menu.dart`), plus Find timelines:
`lib/timelines/find.dart`; since 2026-12-30 an event is dated, edited and
deleted in the sheet a tap opens — `lib/timelines/point_draft.dart`,
`point_writes.dart` — or held and dragged to another date on the board,
`event_carry.dart`; a typed date is read by the
server's `…/when`, not here; eras stay on the desk), plus dictation and scan
landing in the editor. Glamour is a desk room and never comes here. The chat's review views mount
Mara's own components (the card list, the outline editor, the Chapters view);
a Mara board's writes are the server's one-card routes, never a whole-map PUT
(an Ouija board is one block list, saved whole — that is its contract).

## Stack

- **Flutter 3.47 / Dart 3.13**, Android first (`applicationId
  app.ghostkey`, the id the Play Console listing was made with; debug builds
  get a `.dev` suffix so a debug and a release build coexist on the same
  phone. The Kotlin `namespace` stays `com.ghostkey.ghostkey` — it names code,
  not the app, and nothing outside the APK ever sees it). iOS is in the tree but not built.
- **State**: `flutter_riverpod` 3. Two `Notifier`s hold app state —
  [lib/auth/session.dart](lib/auth/session.dart) (the session, hydrate,
  refresh) and [lib/store/active_project.dart](lib/store/active_project.dart)
  (the open project + active chapter). Every server read is a `FutureProvider`
  in [lib/server/providers.dart](lib/server/providers.dart); a mutation is a
  plain call to an `api.dart` function followed by `ref.invalidate(...)`.
- **Server**: [lib/server/client.dart](lib/server/client.dart) —
  `apiFetch` (buffered) and `apiStream` (the raw response). Mints a request id per
  call, sends `x-request-id`, logs one line per request in debug builds,
  retries once after a refresh on 401. `ServerError` carries the wire code;
  `messageFor(e)` words it. DTOs are hand-written in `lib/server/dto/` with
  `fromJson` readers — diff them against `../ghostkey-server/openapi.yaml`
  when the contract moves.
- **Design system**: [lib/ds/tokens.dart](lib/ds/tokens.dart) mirrors the
  suite's token files by name (`Ds.*` colours, `DsText` ramp, `DsGeom`,
  `DsMotion`, `DsStyle.ui/prose/eyebrow`). Night only — the account holds a
  theme since 2026-09-22 (`/api/me/preferences`) and this app does not read
  it yet; [docs/themes-plan.md](docs/themes-plan.md) is the plan, and the
  file's colours have drifted from the desktop's (see there). Fonts are bundled
  TTFs (Manrope = the app's words, Newsreader = titles, Spectral = the
  manuscript page only). Icons are Lucide via `lucide_icons_flutter`; the
  room marks are inline SVG in `lib/rooms/icons.dart`. The app's own mark
  is not ours: `../ghost-key/public/icon.svg` draws it for the whole suite,
  and `tool/build_icons.mjs` renders it from there into the launcher icons
  and the splash — run by hand, never at build time.
- **Primitives** in `lib/ui/`: `Press` (the house press, no ripple),
  `GkButton`, `GkField`, `BrandTitle` / `Eyebrow` / `UiText`, `BalancedText`, `showGkSheet`
  + `SheetHeader`, `showMenuSheet`, `showConfirmSheet`, `showNameSheet`,
  `showNoticeModal`, `explainLock` (a padlock's notice), `StateScreen`,
  `PageRow` (a room's list of pages), `PageNotice`, `PageFooter`,
  `JobRunning` / `ProgressLine`, `SaveLine`, `HoldToDrag` (the 200ms lift every
  reorderable list uses). Use these; a size or a colour typed at a call site is
  the tell that something has left the system.
- **Owners worth knowing before adding a second**: `server/jobs/job_run.dart`
  (`JobRun` — start, attach to, settle and refresh after any server job; a
  room subclasses it with its patience and what a landing makes stale) and
  `autosave/field_autosave.dart` (`FieldAutosave` — a typed field that is not
  a manuscript document, debounced and flushed on dispose).
- **Pure logic** in `lib/core/`: `typography` (smart quotes; `typography/` holds the
  style table — the server's `styles.json`, copied with the shared
  `cases.json` by `dart run tool/typography_sync.dart`, which also writes
  `styles.g.dart` — and the Dart engine, type-time edit and fold that read
  it; no file there names a style), `chapter_search`, `chapter_reorder`,
  `plan_markers`, `dictation_join`, `words`, `dates`, `ids`. Testable without a
  device; put tests in `test/core/`.

## Navigation

The root ([lib/app.dart](lib/app.dart)) is exactly one of three subtrees:
the signed-out screens (the opening slides, then the sign-in form), the
shelf, or an open book. **The shelf and an open
book are alternative roots, not a stack**: `open(id)` / `close()` on the
active-project notifier IS the navigation. Each subtree has its own nested
`Navigator` and answers Android's back button itself (`HardwareBack`).
Inside a book, `ProjectRoot` loads the project and hosts the project home
plus the rooms; `ProjectScope.of(context)` gives any room the project id,
and `routeForRoom` is the one map from a room to its route. A room draws
`RoomEntering` until its push has landed (`Entered`), then builds itself.

**There is no first-run flow any more** (removed 2026-09-15, with the desk's;
`author_profiles` on the server keeps the answers already given). A new
account lands on the shelf.

## Layout

```
lib/
  main.dart · app.dart      ProviderScope, theme, the root switch, HardwareBack
  ds/tokens.dart            the design system
  server/                   client · config · errors · tokens · secure_storage · ws (the /ws
                            socket: subscribe, 75 s watchdog, 10 s redial, resync) ·
                            providers · dto/ · <family>/api.dart · jobs/run_job.dart (poller)
  auth/ store/              session · active project
  core/                     pure modules (see above)
  access/                   capability (optimistic until the snapshot lands) · plans
  purchases/                plans and credits sold through Google Play: till.dart (RevenueCat, and the
                            only file that knows it; the account id is all it is told) · shelf.dart
                            (what the server says may be sold, and buying it: the SERVER decides what a
                            purchase gives, POST /api/billing/store/sync) · plans_screen. No link in
                            the app may lead to another way to pay: Play rejects the build
  editor/ autosave/         editor_controller · inline_markdown | the autosave owner · draft journal
  inline_edit/              the selected-text tools (Rephrase, Thesaurus, Format dialogue): an answer
                            belongs to the exact selection in the exact text it was asked about, and
                            only EditorController.replaceIfUnchanged writes it, one edit, undone whole
  rewards/                  the writing rewards as the phone sees them: RewardClaimer (the
                            chapter editor calls it after a save lands; the SERVER decides
                            every reward — ghostkey-server lib/rewards) · the strike (strike.dart
                            words it, strikes.dart queues one card at a time, strike_card.dart
                            draws it above the editor's +; the desktop's RewardStrike is the
                            same card) · CatPicture (the server's SVG). The whole LEDGER — the daily series,
                            the ticks, the cat shelf — reads from rewards/providers.dart
                            (rewardsProvider by window: 30 days, 365 only while Apparition's home
                            shows the year), account-wide; ledger.dart cuts it into week / month /
                            year columns, week_stats.dart words the week.
  scenes/                   one scene of a chapter on its own: SceneView (the chapter's controller stays the
                            one text; a scene is a second controller over its slice, synced both ways),
                            the slicing (scene_slice), chapterScenesProvider
  snippets/                 a kept passage beside the chapter it came from (read-only here)
  drafts/                   the book's drafts: save everything first, ask, read the book again
                            (pages in screens/apparition/drafts/). A switch changes every
                            chapter id, and the server still takes a write to the old one
  recovery/                 what the book used to be: a chapter's versions, the book's, deleted
                            chapters (pages in screens/apparition/recovery/). An open chapter is
                            only ever restored through its editor (OpenChapter → Autosave.replace):
                            its words are saved and kept as a version before the older ones land
  dictation/ scan/          recorder channel · session (live first, chunks when it fails, with
                            the audio live never answered sent on) · live.dart (the
                            /ws/dictation socket) · policy + room meter · silence pass ·
                            seam ledger · anchors | camera · OCR · insert
  chat/ veil/ mara/ wisp/   the logic half of those rooms (see below); mara/ also owns the
                            plan board (plan_rules, plan_board, planBoardProvider)
  ectoplasm/                the maps' logic: the listing and runs (maps), making one (new_map), its
                            conversation (map_chat), trips, whereabouts, the lettering
  corkboard/                Ouija Board's logic: board_math (the desk's tidy, grow and fan
                            rules, pure, tested), board_editor (the open board, one debounced
                            whole-list save), block_face (what a block shows and how tall it
                            is — measured, never stored), the research job runs
  share/                    shareFile — the one way a file the app made leaves it (share_plus)
  media/                    the series' media library, reached only as a picker (no room): the
                            listing + writes + drawPicture (both gates), photo picks (always JPEG,
                            ≤3000px — the server refuses HEIC), the picker's selection and prefs
  rooms/                    the rooms table · marks · tile
  backdrop/                 glow · motes · ambient_motion
  ui/                       the primitives
  screens/
    auth/                   signed out: the opening slides (landing_*), then sign-in
    shelf/ account/         the shelf (home, cards, the new-novel sheet, notices) · account
    project/                project_root · project_home · cover · backdrop · room_row · room_entering
    apparition/ veil/ phantom/ mara/ wisp/ corkboard/ ectoplasm/   the rooms (apparition/home/: the home's sections
                            and the pushed cats screen; apparition/nav/: the
                            Chapters and Notes pages — nav_extents owns every row's height, so
                            the drag, the landing and the pinned folder heading agree)
    media/                  the library picker (openLibraryPicker): Veil's portrait and gallery
                            and the chat's picture door open it
```

**A room is two directories.** `screens/<room>/` draws it — widgets only —
and a sibling top-level `<room>/` holds its logic and providers. So Veil's
roster and dossier building live in `lib/veil/`, its screens in
`lib/screens/veil/`; the same split holds for Mara and for chat
(`lib/chat/` + `lib/screens/phantom/`). Apparition is the one that spreads
wider, because the editor, autosave, dictation and scan are each their own
top-level module feeding the same screen. New logic goes in the logic half:
a `screens/` file that grows a notifier is the tell that it belongs next
door.

## Running

There is no `.env`. The server URL is a compile-time define; a build with
none fails on the first read with a message that says so.

```bash
flutter run --dart-define=GHOSTKEY_SERVER_URL=https://ghostkey-server-staging.fly.dev
flutter build apk --debug --dart-define=GHOSTKEY_SERVER_URL=https://ghostkey-server-staging.fly.dev
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n app.ghostkey.dev/com.ghostkey.ghostkey.MainActivity
```

The last three lines in one: `dart tool/phone.dart [staging|prod|lan|<url>]`
(staging by default). Its server URLs mirror `.vscode/launch.json`, which
carries the same staging / prod / LAN configurations — change one, change both.
`flutter analyze` and `flutter test` are the gates; a debug APK on the phone
is the proof.

The Play Store bundle: `dart tool/release.dart [patch|minor|major|x.y.z]` runs
the gates, bumps `pubspec.yaml` (the build number on every run, since Play
refuses a versionCode it has seen), and builds the signed `.aab` against prod.
A failed run puts the version back.

## Git

**One branch. No topic branches, no pull requests.** Work is committed to
`main` and pushed to `main`, same as the two sibling repos. The workspace
skills `commit` (this session's own files, one commit, push) and `staging`
(a whole dirty tree cut into a readable series) are the two ways that
happens.

Unlike the siblings, **a push here is not a deploy** — there is no CI and no
staging app for this repo; the app reaches a phone only when someone builds
an APK. That makes pushing cheap, but it also means nothing downstream will
catch a mistake for you: `flutter analyze` and `flutter test` before the
commit are the whole safety net.

**Several agent sessions share this checkout**, so the index may already
hold someone else's staged work. Commit by path — `git add -N <new files>`
then `git commit --only <paths>` — which takes exactly what you name and
leaves the rest alone. Never `git add -A` / `git add .` / `git commit -a` /
`git clean`, never `--force`-push, and never `git stash` or switch branches
to tidy something: that rewrites a tree that is not only yours.

## The workspace

This repo sits beside `../ghost-key` (Electron desktop + the Astro marketing
site) and `../ghostkey-server` (the backend, and the source of truth) in one
directory that is **not** itself a git repo. `../CLAUDE.md` covers what is
shared; read it before a change that crosses a repo boundary.

The two rules that bite from here:

- **`../ghostkey-server/openapi.yaml` is the API contract**, and it is
  server-owned. The DTOs in `lib/server/dto/` are hand-written against it,
  so a server route change means editing them in the same breath — nothing
  regenerates them and nothing warns you when they drift.
- **Push the server first** when a change spans both. A client calling a
  route the deployed server lacks is a broken app; the reverse is harmless.

Also worth knowing: the typography's style table and case list
(`lib/core/typography/styles.json`, `cases.json`) are the server's, copied
here by `dart run tool/typography_sync.dart` — a new style is added there,
never here. The Dart engine beside them is a port of the server's
TypeScript, and `test/core/typography_test.dart` runs the shared cases
against it and fails when the copy has drifted.

## Code style

- One widget per file. Stateful logic longer than a few lines lives in a
  notifier or a plain class, not in a `build`.
- Terse, modern Dart: early returns, `switch` expressions, sealed classes
  for wire unions, records where a class would be ceremony.
- Descriptive names over comments. Comments are for *why* — non-obvious
  intent, gotchas, invariants — never to restate the next line.
- Rendering is a thin projection of state. A `build` never both computes
  and renders.
- Nothing is reported working from `flutter analyze` alone. Build it, put it
  on the phone, look.
