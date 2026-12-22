/// Roles for custom-position staff. Add new ids here AND in isRoleList in the
/// rules.
enum StaffRole {
  registrarAssistant(
    'registrarAssistant',
    'Registrar assistant',
    'Day-to-day Registrar work: attendance, coursework, discipline, '
        'placements and UHPAB results.',
  ),
  bursarAssistant(
    'bursarAssistant',
    'Bursar assistant',
    'Day-to-day Bursar work: fee records and payments. Not the fee '
        'structure or result clearance.',
  ),
  nurse(
    'nurse',
    'Nurse',
    'Keeps the drug stock, notifies the Principal, Deputy and Bursar of '
        'stock-outs, and posts health notices.',
  ),
  publisher(
    'publisher',
    'Publish announcements',
    'No longer needed: all staff can post to the Public Space.',
  );

  final String id;
  final String label;
  final String description;

  const StaffRole(this.id, this.label, this.description);

  /// The most roles one person can hold (the rules agree).
  static const int maxPerPerson = 3;

  static StaffRole? fromId(String id) {
    for (final role in StaffRole.values) {
      if (role.id == id) return role;
    }
    return null;
  }
}
