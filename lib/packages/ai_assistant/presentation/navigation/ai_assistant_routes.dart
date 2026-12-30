import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/ai_assistant_bloc.dart';
import '../pages/ai_assistant/ai_assistant_page.dart';

class AiAssistantRoutes {
  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.aiAssistantScreenRoute,
      name: AppRouteName.aiAssistant,
      pageBuilder: (context, state) {
        final disableTransition = kIsWeb || !PlatformUtils.isMobileApp();
        final extraMap = state.extra is Map ? state.extra as Map : null;
        final rawPrompt =
            (extraMap?['initialPrompt'] as String?) ??
            state.uri.queryParameters['prompt'];
        final initialPrompt = rawPrompt != null && rawPrompt.trim().isNotEmpty
            ? rawPrompt.trim()
            : null;
        final child = BlocProvider<AiAssistantBloc>(
          create: (_) =>
              sl<AiAssistantBloc>()..add(const InitializeAiAssistantEvent()),
          child: AiAssistantPage(initialPrompt: initialPrompt),
        );
        if (disableTransition) {
          return NoTransitionPage<void>(key: state.pageKey, child: child);
        }
        return MaterialPage<void>(key: state.pageKey, child: child);
      },
    ),
  ];
}
