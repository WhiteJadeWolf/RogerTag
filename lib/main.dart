import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/lookup_screen.dart';
import 'core/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await AppSettings.load();
  runApp(const RogerTagApp());
}

class _NoTransitionsBuilder extends PageTransitionsBuilder {
  const _NoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

class RogerTagApp extends StatelessWidget {
  const RogerTagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppSettings.theme,
        AppSettings.reduceAnimations,
        AppSettings.fontFamily,
      ]),
      builder: (context, _) {
        final disableAnimations = AppSettings.reduceAnimations.value;
        final baseTheme = AppSettings.themeData;

        final effectiveTheme = disableAnimations
            ? baseTheme.copyWith(
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                pageTransitionsTheme: const PageTransitionsTheme(
                  builders: {
                    TargetPlatform.android: _NoTransitionsBuilder(),
                    TargetPlatform.iOS: _NoTransitionsBuilder(),
                    TargetPlatform.linux: _NoTransitionsBuilder(),
                    TargetPlatform.macOS: _NoTransitionsBuilder(),
                    TargetPlatform.windows: _NoTransitionsBuilder(),
                  },
                ),
              )
            : baseTheme;

        return MaterialApp(
          title: 'RogerTag',
          debugShowCheckedModeBanner: false,
          theme: effectiveTheme,
          home: const LookupScreen(),
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                disableAnimations:
                    disableAnimations || mediaQuery.disableAnimations,
              ),
              child: GestureDetector(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                behavior: HitTestBehavior.translucent,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        );
      },
    );
  }
}
