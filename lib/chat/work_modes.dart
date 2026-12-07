import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../server/dto/chat.dart';

// What a conversation is for, as the author picks it: the names, the doors
// and the starter prompts. A copy of the web's table, ghost-key
// src/shared/data/chatStarters.ts (the desk and /m/ both read that one) —
// change the two together.

class WorkModeChoice {
  const WorkModeChoice(this.mode, this.label, this.short, this.hint, this.icon);
  final ChatWorkMode mode;

  /// The mode's name.
  final String label;

  /// One word for it, where three names must fit a phone's width.
  final String short;

  /// What it does, and what it leaves alone.
  final String hint;
  final IconData icon;
}

const _plot = WorkModeChoice(
  ChatWorkMode.plot,
  'Plot the story',
  'Plot',
  'Answer a few questions, and your plot goes on the board.',
  LucideIcons.milestone,
);
const _world = WorkModeChoice(
  ChatWorkMode.world,
  'Build the world',
  'World',
  'Refine your characters and build your world bible.',
  LucideIcons.globe2,
);
const _manuscript = WorkModeChoice(
  ChatWorkMode.manuscript,
  'Work on the manuscript',
  'Manuscript',
  'Plot, edit, plan your chapters, or talk the story through.',
  LucideIcons.bookOpenText,
);
const _research = WorkModeChoice(
  ChatWorkMode.research,
  'Research',
  'Research',
  'Questions about your research, answered from its sources and the web.',
  LucideIcons.scanSearch,
);

/// Work across several chapters: the chat moves a manuscript conversation
/// here itself and back once the work is handed over, so nothing offers it —
/// it shows in the manuscript's place.
const _severalChapters = WorkModeChoice(
  ChatWorkMode.chapters,
  'Work on several chapters',
  'Chapters',
  'Changes across chapters, made as a list you press.',
  LucideIcons.bookCopy,
);

/// The modes a picker offers for a conversation in [mode] (null: none yet):
/// the world, the manuscript and research. A mode the chat moved the
/// conversation to shows while it is there: `plot` ahead of them, several
/// chapters in the manuscript's place.
List<WorkModeChoice> workModeChoices(ChatWorkMode? mode) => [
  if (mode == ChatWorkMode.plot) _plot,
  _world,
  mode == ChatWorkMode.chapters ? _severalChapters : _manuscript,
  _research,
];

WorkModeChoice workModeChoice(ChatWorkMode mode) => switch (mode) {
  ChatWorkMode.plot => _plot,
  ChatWorkMode.world => _world,
  ChatWorkMode.manuscript => _manuscript,
  ChatWorkMode.chapters => _severalChapters,
  ChatWorkMode.research => _research,
};

/// The door most conversations go through (two thirds on prod, 2026-10-29):
/// first and lit on the intro.
const leadWorkMode = ChatWorkMode.manuscript;

/// The intro's doors for a conversation with no mode yet, the lead first.
List<WorkModeChoice> workModeDoors() {
  final doors = workModeChoices(null);
  return [...doors.where((d) => d.mode == leadWorkMode), ...doors.where((d) => d.mode != leadWorkMode)];
}

/// How the open conversation stands on its mode, for the screen to draw.
typedef WorkModeState = ({ChatWorkMode? mode, bool locked, bool unsure, bool needed});

/// [emptyBook] is null while the list that says so is loading.
WorkModeState workModeState({
  required ChatWorkMode? kept,
  required ChatWorkMode? picked,
  required bool? emptyBook,
  required bool loading,
}) {
  // An empty book's conversations are the server's `plot`: nothing to pick.
  final locked = emptyBook == true;
  return (
    mode: locked ? (kept ?? ChatWorkMode.plot) : (kept ?? picked),
    locked: locked,
    // Until the list says whether the book is empty, offer no modes, or an
    // empty book flashes them.
    unsure: emptyBook == null,
    // Nothing is sent until the author picks: a read conversation with no
    // mode, and no pick yet.
    needed: !locked && emptyBook != null && !loading && kept == null && picked == null,
  );
}

const _researchStarters = ['Research something for my book', 'Does my book fit my research?'];

/// A mode's starters for a book with chapters, and for one still a plan, the
/// wide one first.
List<String> startersFor(ChatWorkMode mode, {required bool planning}) => switch (mode) {
  // The interview. An empty book's conversation opens on the server's own
  // question instead, and is shown none of these.
  ChatWorkMode.plot =>
    planning
        ? const [
            'I have an idea. Help me find the story.',
            'Ask me about my outline before we plan the chapters',
            'Fill the empty beats on my board with me',
          ]
        : const ['Ask me what happens next in my story', 'Ask me about my ending'],
  ChatWorkMode.world =>
    planning
        ? const [
            "Help me build my main character's profile",
            "I'll give you my notes and character sheets to file as cards",
            'Interview me about my main character, one question at a time',
            'Draw a portrait of my main character',
            'Sketch the history of my world',
          ]
        : const [
            "Build my main character's profile from my chapters",
            "I'll give you my notes and character sheets to file as cards",
            'Interview me about a character, one question at a time',
            'Check my world bible against my chapters',
            'Draw a portrait of my main character',
            "Put the story's events on a timeline",
          ],
  ChatWorkMode.manuscript || ChatWorkMode.chapters =>
    planning
        ? const [
            'Help me plot my novel.',
            'What do you think of my outline?',
            'Plan the chapters from my outline.',
            'Fill the empty beats on my board',
          ]
        : const [
            'Help me plot the rest of the book',
            'Where does the pacing sag?',
            "I'm stuck, please help.",
            'Help me move a scene',
            'Plan the chapters from my outline.',
          ],
  ChatWorkMode.research => _researchStarters,
};
