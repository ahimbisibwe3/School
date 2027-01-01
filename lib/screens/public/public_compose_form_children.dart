// ignore_for_file: invalid_use_of_protected_member

part of 'public_compose_screen.dart';

extension _PublicComposeFormChildren on _PublicComposeScreenState {
  List<Widget> _introChildren() {
    return [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.amber.withAlpha(40),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'This will be visible to anyone who downloads the app. '
          'Do not include private information.',
        ),
      ),
      const SizedBox(height: 20),
      const Text('Type', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final c in PublicCategory.values)
            ChoiceChip(
              avatar: Icon(c.icon, size: 18),
              label: Text(c.label),
              selected: _category == c,
              onSelected: _submitting
                  ? null
                  : (_) => setState(() => _category = c),
            ),
        ],
      ),
      const SizedBox(height: 20),
    ];
  }

  List<Widget> _detailChildren(BuildContext context) {
    return [
      TextFormField(
        controller: _titleController,
        maxLength: 120,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Title',
          border: OutlineInputBorder(),
        ),
        validator: (v) => (v == null || v.trim().length < 3)
            ? 'Enter a title (at least 3 characters)'
            : null,
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _bodyController,
        minLines: 4,
        maxLines: 10,
        maxLength: 5000,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Details',
          alignLabelWithHint: true,
          border: OutlineInputBorder(),
        ),
        validator: (v) => (v == null || v.trim().isEmpty)
            ? 'Enter some details'
            : null,
      ),
      if (_category == PublicCategory.event) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _submitting ? null : _pickDate,
          icon: const AppIcon(AppIcons.spiralCalendar),
          label: Text(_eventDate == null
              ? 'Pick the event date'
              : 'Event date: ${formatPostDate(_eventDate)}'),
        ),
        if (_dateError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              _dateError!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ),
      ],
    ];
  }
}
