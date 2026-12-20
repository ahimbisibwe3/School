import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/post_version.dart';
import 'package:configsch_mobile_app/data/models/public_post.dart';

void main() {
  test('reads a saved version', () {
    final saved = DateTime(2026, 12, 1, 8);
    final v = PostVersion.fromMap({
      'version': 2,
      'title': 'Open day',
      'body': 'Everyone is welcome.',
      'category': 'event',
      'eventDate': Timestamp.fromDate(DateTime(2027, 3, 1)),
      'mediaUrl': 'https://example.com/a.mp4',
      'savedAt': Timestamp.fromDate(saved),
    });
    expect(v.version, 2);
    expect(v.category, 'event');
    expect(v.eventDate, DateTime(2027, 3, 1));
    expect(v.mediaUrl, 'https://example.com/a.mp4');
    expect(v.savedAt, saved);
  });

  test('a sparse version still reads', () {
    final v = PostVersion.fromMap({'title': 'T', 'body': 'B'});
    expect(v.version, 1);
    expect(v.category, 'info');
    expect(v.eventDate, isNull);
    expect(v.mediaUrl, isNull);
  });

  test('every post status has a stored name the rules know', () {
    expect(
      PostStatus.values.map((s) => s.name),
      ['published', 'pending', 'archived', 'deleted', 'removed'],
    );
  });
}
