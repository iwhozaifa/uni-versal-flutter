import 'package:material_ui/material_ui.dart';

import '../../../app.dart';

/// Shared confirm dialog for destructive admin actions.
Future<bool> confirmRemove(BuildContext context, {required String what, required String name}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Remove this $what?'),
      content: Text(
        '“$name” will disappear for every student. The crawler will also skip it on future runs, so it won\'t come back.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Runs an admin action with SnackBar feedback. Returns true on success.
Future<bool> runAdminAction(BuildContext context, Future<void> Function() action, {required String success}) async {
  final app = AppScope.read(context);
  try {
    await action();
    app.toast(success);
    return true;
  } catch (e) {
    app.toast('Couldn\'t save: ${_short(e)}');
    return false;
  }
}

String _short(Object e) {
  final s = e.toString();
  return s.length > 90 ? '${s.substring(0, 90)}…' : s;
}
