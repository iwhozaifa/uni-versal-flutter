import 'package:material_ui/material_ui.dart';

/// Runs [load] once and shows the app's one loading state and one error state.
/// A failed load can be retried; give it a new key to load again.
class AsyncView<T> extends StatefulWidget {
  const AsyncView(this.load, this.builder, {super.key});

  final Future<T> Function() load;
  final Widget Function(T data) builder;

  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<T> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snap.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Couldn't load. Check your internet connection."),
              TextButton(
                onPressed: () => setState(() {
                  _future = widget.load();
                }),
                child: const Text('Try again'),
              ),
            ],
          ),
        );
      }
      return widget.builder(snap.data as T);
    },
  );
}
