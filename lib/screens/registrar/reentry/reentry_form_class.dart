part of 'reentry_form.dart';

extension _ReentryClassFields on ReentryForm {
  List<Widget> _classFields(
    BuildContext context,
    Map<int, int> perYear,
    int semesters,
  ) {
    return [
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: year,
              decoration: const InputDecoration(labelText: 'Year'),
              items: [
                for (final y in perYear.keys)
                  DropdownMenuItem(value: y, child: Text('Year $y')),
              ],
              onChanged: onYearChanged,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<int>(
              key: ValueKey(year),
              initialValue: semester,
              decoration: const InputDecoration(labelText: 'Semester'),
              items: [
                for (var n = 1; n <= semesters; n++)
                  DropdownMenuItem(value: n, child: Text('Semester $n')),
              ],
              onChanged: onSemesterChanged,
            ),
          ),
        ],
      ),
      if (classNote != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            classNote!,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
    ];
  }
}
