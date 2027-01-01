part of 'pending_action_executor.dart';

extension PendingActionExecutorTutorFee on PendingActionExecutor {
  Future<void>? _applyTutorFee(
    PendingType type,
    Map<String, dynamic> p,
    String actionId,
  ) {
    String text(String key) => p[key] as String;
    int number(String key) => (p[key] as num).toInt();

    switch (type) {
      case PendingType.tutorAssign:
        return TutorRepository().assignTutorToSubject(
          tutorId: text('tutorId'),
          subjectId: text('subjectId'),
          topics: List<String>.from(p['topics'] as List? ?? const []),
        );
      case PendingType.tutorSuspend:
        return _suspendTutor(text('tutorId'), text('status'));
      case PendingType.tutorAudit:
        return AccountExitRepository()
            .markAuditReviewed(text('tutorId'), p['note'] as String? ?? '');
      case PendingType.heldHandOver:
        return AccountExitRepository()
            .handOver(text('contentId'), text('tutorId'));
      case PendingType.feeCreate:
        return _createFee(
          paymentNumber: text('paymentNumber'),
          admissionNumber: text('admissionNumber'),
          name: text('name'),
          programType: ProgramType.values.byName(text('programType')),
          year: number('year'),
          semester: number('semester'),
          tuition: number('tuition'),
          broughtForward:
              p['broughtForward'] == null ? 0 : number('broughtForward'),
        );
      case PendingType.feeTuition:
        return FeeRepository().setTuition(
          text('feeId'),
          number('tuition'),
          reason: p['reason'] as String? ?? '',
        );
      case PendingType.feePayment:
        return FeeRepository().recordPayment(
          text('feeId'),
          FeePayment(
            amount: number('amount'),
            method: PaymentMethod.values.byName(text('method')),
            reference: text('reference'),
            paidAt: p['paidAt'] == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(number('paidAt')),
          ),
          paymentId: actionId,
          preparedBy: p['preparedBy'] as String?,
        );
      case PendingType.studentContactRegistrar:
      case PendingType.studentContactBursar:
        return StudentContactRepository().save(
          text('key'),
          StudentContact.fromMap(Map<String, dynamic>.from(p['values'] as Map)),
          office: Office.values.byName(text('office')),
        );
      case PendingType.classSetupSave:
        return FeeRepository().saveClassSetup(
          ProgramType.values.byName(text('programType')),
          number('year'),
          number('semester'),
          ClassSetup.fromMap({
            'tuition': 0,
            'lines': p['lines'],
            'requirements': p['requirements'],
            'autoConfirm': p['autoConfirm'],
            'newStudentItems': p['newStudentItems'],
          }),
        );
      case PendingType.classTuitionSave:
        return FeeRepository().saveClassTuition(
          ProgramType.values.byName(text('programType')),
          number('year'),
          number('semester'),
          number('tuition'),
          lines: p['lines'] == null
              ? null
              : ClassSetup.fromMap({'lines': p['lines']}).lines,
          requirements: p['requirements'] == null
              ? null
              : ClassSetup.fromMap({'requirements': p['requirements']})
                  .requirements,
        );
      case PendingType.feeAttachAdmissionNumber:
        return FeeRepository().attachAdmissionNumber(text('paymentNumber'), text('admissionNumber'));
      default:
        return null;
    }
  }
}
