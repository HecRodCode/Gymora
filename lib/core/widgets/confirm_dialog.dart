import 'package:material_ui/material_ui.dart';

/// Asks before doing something that cannot be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  required String cancel,
}) async =>
    await ask(
      context,
      title: title,
      message: message,
      yes: action,
      no: cancel,
    ) ??
    false;

/// Null when it is closed without answering.
Future<bool?> ask(
  BuildContext context, {
  required String title,
  String? message,
  Widget? content,
  required String yes,
  required String no,
}) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: content ?? (message == null ? null : Text(message)),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(no),
      ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: Text(yes),
      ),
    ],
  ),
);
