import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'conversation_film.dart';

/// The chat fades in over its opening scene, which ends on the same picture.
/// Without a film this is the page go_router would have
/// made itself.
Page<void> chatPageAfterFilm(
  GoRouterState state,
  ConversationFilm? film,
  Widget child,
) {
  if (film == null) return plainPage(state, child);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    name: state.name ?? state.path,
    arguments: _arguments(state),
    restorationId: state.pageKey.value,
    transitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
    child: child,
  );
}

/// What go_router makes for a route with a plain `builder`.
Page<void> plainPage(GoRouterState state, Widget child) => MaterialPage<void>(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: _arguments(state),
      restorationId: state.pageKey.value,
      child: child,
    );

Map<String, String> _arguments(GoRouterState state) => {
      ...state.pathParameters,
      ...state.uri.queryParameters,
    };
