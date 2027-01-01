import 'circular_requirement.dart';
import 'class_setup.dart';

/// One save of a class's setup: what it was and what it became, who saved it
/// and when. Kept so the Bursar and the Registrar can see what changed.
class ClassTuitionChange {
  final ClassSetup? before;
  final ClassSetup after;
  final String changedBy;

  /// Who saved it; empty on entries made before names were kept.
  final String changedByName;
  final DateTime? changedAt;

  const ClassTuitionChange({
    required this.before,
    required this.after,
    required this.changedBy,
    this.changedByName = '',
    required this.changedAt,
  });

  /// How a setup is stored in a change entry.
  static Map<String, dynamic> snapshot(ClassSetup s) => {
        'tuition': s.tuition,
        'lines': [for (final l in s.lines) l.toMap()],
        'requirements': [for (final r in s.requirements) r.toMap()],
        'autoConfirm': s.autoConfirm,
        'newStudentItems': [for (final r in s.newStudentItems) r.toMap()],
      };

  factory ClassTuitionChange.fromMap(Map<String, dynamic> map) {
    final before = map['before'];
    final at = map['changedAt'];
    return ClassTuitionChange(
      before: before is Map
          ? ClassSetup.fromMap(Map<String, dynamic>.from(before))
          : null,
      after: ClassSetup.fromMap(Map<String, dynamic>.from(map['after'] as Map)),
      changedBy: map['changedBy'] as String? ?? '',
      changedByName: map['changedByName'] as String? ?? '',
      changedAt: at == null ? null : (at as dynamic).toDate() as DateTime?,
    );
  }

  /// What changed, in plain words, one line each. A first save says so.
  List<String> get summary => describe(before, after);

  static List<String> describe(ClassSetup? before, ClassSetup after) {
    if (before == null) return ['Class set up for the first time.'];
    final out = <String>[];
    if (before.tuition != after.tuition) {
      out.add('Tuition changed from ${before.tuition} to ${after.tuition} UGX.');
    }
    final was = {for (final l in before.shownLines) l.name: l.amount};
    final now = {for (final l in after.shownLines) l.name: l.amount};
    for (final name in now.keys) {
      if (!was.containsKey(name)) {
        out.add('Fee line added: $name, ${now[name]} UGX.');
      } else if (was[name] != now[name]) {
        out.add('Fee line $name changed from ${was[name]} to ${now[name]} UGX.');
      }
    }
    for (final name in was.keys) {
      if (!now.containsKey(name)) out.add('Fee line removed: $name.');
    }
    final oldItems = {for (final r in before.requirements) r.id: r};
    final newItems = {for (final r in after.requirements) r.id: r};
    for (final item in newItems.values) {
      final old = oldItems[item.id];
      if (old == null) {
        out.add('Item added: ${_item(item)}.');
      } else if (old.name != item.name || old.quantity != item.quantity) {
        out.add('Item changed from ${_item(old)} to ${_item(item)}.');
      }
    }
    for (final old in oldItems.values) {
      if (!newItems.containsKey(old.id)) out.add('Item removed: ${_item(old)}.');
    }
    String extra(ClassSetup s) =>
        s.newStudentItems.map(_item).join('; ');
    if (extra(before) != extra(after)) {
      out.add('New-student items are now: '
          '${after.newStudentItems.isEmpty ? 'none' : extra(after)}.');
    }
    if (before.autoConfirm != after.autoConfirm) {
      out.add(after.autoConfirm
          ? 'Auto-confirm turned on.'
          : 'Auto-confirm turned off.');
    }
    return out;
  }

  static String _item(CircularRequirement r) => '${r.name}, ${r.quantity}';
}
