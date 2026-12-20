import 'package:flutter/foundation.dart';
import '../data/repositories/structure_repository.dart';
import '../data/models/subject.dart';
import '../core/constants/academic_structure.dart';
import '../core/errors/app_failure.dart';

part 'structure_provider_selected_track.dart';

/// Subjects plus the selected track, year and semester, shared by pickers.
class StructureProvider extends ChangeNotifier {
  final StructureRepository _repository;

  StructureProvider({StructureRepository? repository})
      : _repository = repository ?? StructureRepository();

  ProgramType? _selectedTrack;
  int? _selectedYear;
  int? _selectedSemester;
  AppFailure? _lastError;
  bool _isSubmitting = false;
}
