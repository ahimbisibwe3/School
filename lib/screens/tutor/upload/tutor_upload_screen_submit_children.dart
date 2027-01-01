part of 'tutor_upload_screen.dart';

extension _TutorUploadSubmitChildren on _TutorUploadScreenState {
  List<Widget> _submitChildren() {
    return [
      const SizedBox(height: 24),

      // --- Description ---
      SectionLabel(text: 'Description (optional)'),
      const SizedBox(height: 8),
      AppTextField(
        controller: _descriptionController,
        label: 'E.g. "Week 3 lecture slides"',
      ),

      const SizedBox(height: 32),

      // --- Upload button and error ---
      FilledButton.icon(
        onPressed: _canUpload ? _upload : null,
        icon: _isSubmitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.cloud_upload_outlined),
        label: const Text('Upload'),
      ),
      if (_uploadError != null) ...[
        const SizedBox(height: 12),
        AppInlineError(failure: _uploadError!),
      ],
    ];
  }
}
