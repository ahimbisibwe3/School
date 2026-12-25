import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';
import 'package:intl/intl.dart';

/// A date chosen from a calendar, held in [controller] as YYYY-MM-DD.
class DateField extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  /// Date range; defaults suit birth dates.
  final DateTime? initialDate;
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// The earliest day that can be chosen right now, when it depends on
  /// another field (an end date cannot come before its start date).
  final DateTime? Function()? notBefore;

  /// Another check on the chosen day; the message shows under the field.
  final String? Function(String value)? checker;

  /// Called after a day is chosen, so the form can react.
  final VoidCallback? onPicked;

  const DateField({
    super.key,
    required this.controller,
    required this.label,
    this.initialDate,
    this.firstDate,
    this.lastDate,
    this.notBefore,
    this.checker,
    this.onPicked,
  });

  Future<void> _pick(BuildContext context) async {
    var first = firstDate ?? DateTime(1940);
    final floor = notBefore?.call();
    if (floor != null && floor.isAfter(first)) first = floor;
    final last = lastDate ?? DateTime.now();
    var initial = DateTime.tryParse(controller.text) ??
        initialDate ??
        DateTime(2005);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      // Typing is quicker than scrolling back many years.
      initialEntryMode: DatePickerEntryMode.input,
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
      onPicked?.call();
    }
  }

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        readOnly: true,
        onTap: () => _pick(context),
        validator: (v) =>
            (v ?? '').isEmpty ? 'Choose the date' : checker?.call(v!),
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const AppIcon(AppIcons.spiralCalendar),
        ),
      );
}
