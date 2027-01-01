part of 'bursar_add_fee_screen.dart';

/// New tuition record; "Find student" fills by admission number. Never writes `students`.
class BursarAddFeeScreen extends StatefulWidget {
  /// Set when adding another semester for a student already listed.
  final StudentFee? from;

  /// Set when a student without a fee record is tapped in the list: the form
  /// opens already filled with who they are.
  final StudentEntry? entry;

  const BursarAddFeeScreen({super.key, this.from, this.entry});

  @override
  State<BursarAddFeeScreen> createState() => _BursarAddFeeScreenState();
}
