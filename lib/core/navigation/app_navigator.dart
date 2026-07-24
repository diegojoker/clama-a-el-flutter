import 'package:flutter/material.dart';

/// Root navigator key, used when a screen needs to push a route onto the
/// app's main stack from outside the current `BuildContext` chain (e.g.
/// Onboarding's "Ver todos los widgets" finishing onto `RootShell` and then
/// immediately pushing `WidgetStorePage` on top).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
