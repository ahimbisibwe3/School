// ignore_for_file: invalid_use_of_protected_member

part of 'tutor_upload_screen.dart';

extension _TutorUploadFormChildren on _TutorUploadScreenState {
  List<Widget> _categoryChildren(Subject subject) {
    return [
      // --- Category (the tutor's own label for the file) ---
      SectionLabel(text: 'Category'),
      const SizedBox(height: 8),
      CategoryPicker(
        controller: _categoryController,
        enabled: !_isSubmitting,
        onChanged: () => setState(() {}),
      ),

      if (subject.topics.isNotEmpty) ...[
        const SizedBox(height: 24),
        SectionLabel(
          text: _topicRequired(subject) ? 'Topic' : 'Topic (optional)',
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _topic,
          decoration: const InputDecoration(labelText: 'Topic'),
          items: [
            if (!_topicRequired(subject))
              const DropdownMenuItem<String>(
                value: null,
                child: Text('No specific topic'),
              ),
            for (final t in _topicChoices(subject))
              DropdownMenuItem<String>(value: t, child: Text(t)),
          ],
          onChanged: _isSubmitting
              ? null
              : (t) => setState(() => _topic = t),
        ),
      ],
    ];
  }

  List<Widget> _fileChildren() {
    return [
      const SizedBox(height: 24),

      // --- File ---
      SectionLabel(text: 'File'),
      const SizedBox(height: 8),
      if (_selectedFile != null)
        FilePreviewCard(
          fileName: _fileName!,
          fileExtension: _fileExtension!,
          fileSizeBytes: _fileSizeBytes!,
          onRemove: _clearFile,
        )
      else
        FilePickerButton(
          onTap: _pickFile,
          isDisabled: _isSubmitting,
        ),
      if (_localError != null) ...[
        const SizedBox(height: 8),
        AppInlineError(failure: _localError!),
      ],
    ];
  }
}
