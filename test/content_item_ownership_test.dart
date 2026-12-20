import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/content_item.dart';

ContentItem _file({String owner = 'tutor1', bool held = false}) => ContentItem(
      id: 'c1',
      subjectId: 's1',
      category: 'Notes',
      uploadedByTutorId: owner,
      fileName: 'a.pdf',
      fileUrl: 'https://example.com/a.pdf',
      storagePath: 'subjects/s1/content/a.pdf',
      fileExtension: 'pdf',
      fileSizeBytes: 10,
      isArchived: false,
      uploadedAt: DateTime(2026),
      heldBySchool: held,
    );

void main() {
  group('who may archive or delete a file', () {
    test('the tutor who uploaded it', () {
      expect(_file().isOwnedBy('tutor1'), isTrue);
    });

    test('not another tutor', () {
      expect(_file().isOwnedBy('tutor2'), isFalse);
    });

    test('not when nobody is signed in', () {
      expect(_file().isOwnedBy(null), isFalse);
    });

    test('not while the school holds the file, even for its former owner', () {
      expect(_file(held: true).isOwnedBy('tutor1'), isFalse);
    });
  });
}
