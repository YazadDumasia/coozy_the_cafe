import 'package:material_ui/material_ui.dart';

import '../../pages/loading_page/loading_page.dart';

/// Asynchronously resolves a route entity by ID (e.g. on Web refresh) before building [builder].
class RouteEntityLoader<T> extends StatefulWidget {
  final Future<T?> Function() loader;
  final Widget Function(BuildContext context, T? entity) builder;

  const RouteEntityLoader({
    super.key,
    required this.loader,
    required this.builder,
  });

  @override
  State<RouteEntityLoader<T>> createState() => _RouteEntityLoaderState<T>();
}

class _RouteEntityLoaderState<T> extends State<RouteEntityLoader<T>> {
  late final Future<T?> _future = widget.loader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingPage();
        }
        return widget.builder(context, snapshot.data);
      },
    );
  }
}
