part of 'bursar_add_fee_screen.dart';

extension _BursarAddFeeScreenStateKnown on _BursarAddFeeScreenState {
  bool get _known => _records?.isNotEmpty ?? false;
}
