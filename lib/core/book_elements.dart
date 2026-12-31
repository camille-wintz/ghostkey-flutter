/// What a page of the book is when it isn't a numbered chapter, by the names
/// the server sends (`BookElement` in the contract). The desk's
/// `shared/bookElements.ts`.
const _names = {
  'praise': 'Praise',
  'dedication': 'Dedication',
  'epigraph': 'Epigraph',
  'foreword': 'Foreword',
  'introduction': 'Introduction',
  'preface': 'Preface',
  'prologue': 'Prologue',
  'part_title': 'Part title',
  'epilogue': 'Epilogue',
  'conclusion': 'Conclusion',
  'endnotes': 'Endnotes',
  'bibliography': 'Bibliography',
  'acknowledgments': 'Acknowledgments',
  'about_author': 'About the author',
};

String bookElementName(String element) => _names[element] ?? 'Other';
