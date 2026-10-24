import 'package:flutter/material.dart';

/// Shared confirmation form; the action validates against current provider state.
class ReasonDialog extends StatefulWidget {
  final String title, explanation, fieldLabel, confirmLabel;
  final String? Function(String reason) onConfirm;
  const ReasonDialog({
    super.key,
    required this.title,
    required this.explanation,
    required this.fieldLabel,
    required this.confirmLabel,
    required this.onConfirm,
  });

  @override
  State<ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<ReasonDialog> {
  final _controller = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.explanation),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: widget.fieldLabel,
            alignLabelWithHint: true,
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      ElevatedButton(
        onPressed: () {
          final error = widget.onConfirm(_controller.text);
          if (error != null) {
            setState(() => _error = error);
            return;
          }
          Navigator.pop(context);
        },
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}
