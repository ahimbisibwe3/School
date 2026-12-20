import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subject.dart';
import '../models/trash_item.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/constants/course_catalogue.dart';
import '../../core/errors/app_failure.dart';
import 'trash_repository.dart';
import '../services/connectivity_guard.dart';

part 'structure_repository_subjects.dart';
part 'structure_repository_get_subjects_by_ids.dart';
part 'structure_repository_set_topics.dart';

/// Subject reads and writes; validates year/semester. Permissions are in the
/// rules.
class StructureRepository {
  final FirebaseFirestore _firestore;

  StructureRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;
}
