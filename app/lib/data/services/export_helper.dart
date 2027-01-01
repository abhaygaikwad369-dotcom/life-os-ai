import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/enums_and_themes.dart';

/// Displays an export preview dialog with one-tap copy to clipboard.
/// Works consistently on Android, iOS, and Web without fragile native plugins.
Future<void> showExportPreviewDialog(
  BuildContext context, {
  required String title,
  required String content,
  String? extraNote,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final c = ctx.lifeColors;
      return AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (extraNote != null) ...[
                Text(extraNote, style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 10),
              ],
              Container(
                constraints: const BoxConstraints(maxHeight: 320),
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    content,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: content));
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$title copied to clipboard.')),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy'),
          ),
        ],
      );
    },
  );
}
