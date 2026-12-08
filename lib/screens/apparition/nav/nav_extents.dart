// The chapter list's row heights. Each is fixed, so a reorderable list knows
// every slot without measuring and a hundred-chapter book mounts a screenful.

/// A chapter: its title over its word count.
const double chapterRowHeight = 56;

/// The open chapter, drawn as a card: title, when it was last touched, and
/// its plan line, with 4 of air above and below.
const double openChapterHeight = 104;

/// A folder's heading.
const double folderRowHeight = 52;

/// A note: one line, no count.
const double noteRowHeight = 48;

/// A section's pinned heading.
const double sectionHeaderHeight = 52;

/// The width the chapter numbers right-align in.
const double chapterNumberWidth = 34;
