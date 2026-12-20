// ignore_for_file: invalid_use_of_protected_member
part of 'uhpab_publish_screen.dart';

extension _UhpabPublishScreenStateContent on _UhpabPublishScreenState {
  List<Widget> _content(BuildContext context) {
    final plan = _plan;
    switch (_stage) {
      case _Stage.pick:
        return _pickStage();
      case _Stage.loading:
        return const [SizedBox(height: 120, child: AppLoadingIndicator())];
      case _Stage.summary:
        return _summaryStage(plan);
      case _Stage.confirm:
        return _confirmStage(context, plan);
      case _Stage.publishing:
        return _publishingStage();
      case _Stage.done:
        return _doneStage(context, plan);
    }
  }
}
