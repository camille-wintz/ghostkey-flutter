import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'access/quota_refusals.dart';
import 'app_update/gate.dart';
import 'auth/session.dart';
import 'ds/tokens.dart';
import 'screens/account/quota_notice.dart';
import 'screens/auth/signed_out_root.dart';
import 'screens/project/project_root.dart';
import 'screens/shelf/shelf_root.dart';
import 'screens/update/update_required_screen.dart';
import 'server/providers.dart';
import 'store/active_project.dart';

/// The app: one theme, and a root that is exactly one of three things.
class GhostkeyApp extends ConsumerStatefulWidget {
  const GhostkeyApp({super.key});

  @override
  ConsumerState<GhostkeyApp> createState() => _GhostkeyAppState();
}

class _GhostkeyAppState extends ConsumerState<GhostkeyApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final StreamSubscription<QuotaRefusalReport> _quotaRefusals;
  bool _quotaNoticeOpen = false;

  @override
  void initState() {
    super.initState();
    ref.read(sessionProvider.notifier).hydrate();
    _quotaRefusals = quotaRefusals.listen(_showQuotaNotice);
  }

  @override
  void dispose() {
    _quotaRefusals.cancel();
    super.dispose();
  }

  /// Every room's 402 lands here. One notice at a time: dictation refuses
  /// chunk after chunk, and the writer needs telling once.
  Future<void> _showQuotaNotice(QuotaRefusalReport report) async {
    final context = _navigator.currentContext;
    if (_quotaNoticeOpen || context == null) return;
    _quotaNoticeOpen = true;
    final feature = report.feature;
    final snapshot = feature == null ? null : ref.read(quotaProvider).value?.lineFor(feature);
    ref.invalidate(quotaProvider);
    try {
      await showQuotaNotice(context, snapshot: snapshot, refused: report.refused);
    } finally {
      _quotaNoticeOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Ghostkey',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _Root(),
    );
  }
}

/// Signed out, on the shelf, or inside a book — never two at once. A build
/// the server no longer serves is none of them: it is asked to update.
///
/// Opening a project is a change of MODE, not a drill-down: the open project
/// decides which subtree exists, and nothing navigates between them. The
/// shelf is gone while the book is open, so an author writing in Apparition
/// is not carrying the shelf's queries, covers and animating backdrop.
class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(sessionProvider.select((s) => s.status));
    final projectId = ref.watch(activeProjectProvider.select((p) => p.projectId));
    final updateRequired = ref.watch(appUpdateProvider.select((u) => u.required));

    final Widget child = updateRequired
        ? const UpdateRequiredScreen(key: ValueKey('update'))
        : switch (status) {
            AuthStatus.hydrating => Container(key: const ValueKey('hydrating'), color: Ds.void_),
            AuthStatus.signedOut => const SignedOutRoot(key: ValueKey('signed-out')),
            AuthStatus.signedIn =>
              projectId == null
                  ? const ShelfRoot(key: ValueKey('shelf'))
                  : ProjectRoot(
                      key: ValueKey('project-$projectId'),
                      projectId: projectId,
                      preview: ref.read(activeProjectProvider).preview,
                    ),
          };

    return AnimatedSwitcher(
      duration: DsMotion.screenIn,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: child,
    );
  }
}

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: Ds.void_,
    canvasColor: Ds.void_,
    colorScheme: base.colorScheme.copyWith(
      primary: Ds.accent,
      secondary: Ds.accent,
      surface: Ds.panel,
      error: Ds.destructive,
    ),
    textTheme: base.textTheme.apply(fontFamily: DsFonts.ui, bodyColor: Ds.soft, displayColor: Ds.hi),
    splashFactory: NoSplash.splashFactory,
    highlightColor: const Color(0x00000000),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: Ds.accent,
      selectionColor: Ds.accentMix(35),
      selectionHandleColor: Ds.accent,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: _SlideInTransitions(), TargetPlatform.iOS: _SlideInTransitions()},
    ),
    appBarTheme: AppBarTheme(backgroundColor: Ds.void_, foregroundColor: Ds.hi, elevation: 0),
    dividerColor: Ds.edge,
  );
}

/// The design's own screen transition: a slide on a long ease-out tail.
class _SlideInTransitions extends PageTransitionsBuilder {
  const _SlideInTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
      child: child,
    );
  }
}

/// Answer Android's back button for a root that has nothing to pop.
class HardwareBack extends StatelessWidget {
  const HardwareBack({super.key, required this.onBack, required this.child});
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) onBack();
    },
    child: child,
  );
}

/// Leave the app from a root that has nowhere further back to go.
void exitApp() => SystemNavigator.pop();
