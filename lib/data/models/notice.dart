import 'package:cloud_firestore/cloud_firestore.dart';

part 'notice_notice_kind.dart';

/// Message to one person, who can only read and mark it read.
class Notice {
  final String id;
  final String toUid;

  /// A [NoticeKind.wire] value.
  final String kind;
  final String title;
  final String body;
  final String fromName;

  /// The sender, empty for notices the system wrote.
  final String fromUid;
  final DateTime createdAt;

  /// Push previews hide content when true; the recipient can still read it in-app.
  final bool sensitive;

  /// Null until the recipient has read it.
  final DateTime? readAt;

  /// Null unless the recipient filed it away; archived notices leave the inbox.
  final DateTime? archivedAt;

  /// What the notice is about, so a screen can link to it later.
  final ({String type, String id})? ref;

  const Notice({
    required this.id,
    required this.toUid,
    required this.kind,
    required this.title,
    required this.body,
    required this.fromName,
    this.fromUid = '',
    required this.createdAt,
    this.sensitive = false,
    this.readAt,
    this.archivedAt,
    this.ref,
  });

  bool get isRead => readAt != null;

  bool get isArchived => archivedAt != null;

  String get kindLabel => NoticeKind.labelFor(kind);

  factory Notice.fromMap(String id, Map<String, dynamic> data) {
    final ref = data['ref'];
    return Notice(
      id: id,
      toUid: data['toUid'] as String? ?? '',
      kind: data['kind'] as String? ?? '',
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      fromName: data['fromName'] as String? ?? '',
      fromUid: data['fromUid'] as String? ?? '',
      // A notice just written on this device has no server time yet.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      sensitive: data['sensitive'] == true,
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
      archivedAt: (data['archivedAt'] as Timestamp?)?.toDate(),
      ref: ref is Map && ref['type'] is String && ref['id'] is String
          ? (type: ref['type'] as String, id: ref['id'] as String)
          : null,
    );
  }
}
