/// Suggested file categories a tutor can tap when uploading. A tutor may also
/// type any category of their own; the category is stored on each file.
const List<String> kSuggestedCategories = [
  'Handouts',
  'Past Papers',
  'Question Bank',
  'Assignments',
  'Revision Notes',
  'Lecture Slides',
  'Practical Guides',
  'Marking Guides',
  'Timetable',
  'Announcements',
];

/// Shown for files uploaded before categories became free text, until the
/// migration (tool/migrate_content_categories.js) has filled theirs in.
const String kUncategorised = 'Uncategorised';

const int kCategoryMinLength = 2;
const int kCategoryMaxLength = 60;

/// Trimmed category, or null when it is not 2 to 60 characters.
String? cleanCategory(String? raw) {
  final c = (raw ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  if (c.length < kCategoryMinLength || c.length > kCategoryMaxLength) {
    return null;
  }
  return c;
}
