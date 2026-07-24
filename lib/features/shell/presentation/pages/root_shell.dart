import 'package:flutter/material.dart';
import '../../../../data/services/ad_service.dart';
import '../../../ajustes/presentation/pages/settings_page.dart';
import '../../../explorar/presentation/pages/explorar_page.dart';
import '../../../gracias/presentation/pages/gracias_page.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../mural/presentation/pages/mural_page.dart';
import '../../../widget_store/presentation/pages/widget_store_page.dart';
import '../widgets/bottom_nav_bar.dart';

/// Hosts the 6 bottom-nav tabs (Hoy / Explorar / Gracias / Mural / Widgets /
/// Ajustes), ported from `src/components/BottomNav.tsx`.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _currentIndex = 0;
  final _adService = AdService();

  // IndexedStack keeps every tab's State alive across switches, so
  // HomePage's didChangeDependencies never refires just from tapping back
  // into the Hoy tab (no route or inherited dependency actually changes).
  // This notifier is the explicit "you're visible again" signal HomePage
  // listens to instead.
  final _homeRefreshSignal = ValueNotifier(0);

  // Index kWidgetsTabIndex is never assigned to _currentIndex (see _onTap),
  // so this slot is never actually shown — it only keeps the list aligned
  // with kBottomNavItems' indices.
  late final _pages = [
    HomePage(refreshSignal: _homeRefreshSignal),
    const ExplorarPage(),
    const GraciasPage(),
    const MuralPage(),
    const SizedBox.shrink(),
    const SettingsPage(),
  ];

  @override
  void dispose() {
    _homeRefreshSignal.dispose();
    super.dispose();
  }

  void _onTap(int i) {
    if (i == kWidgetsTabIndex) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WidgetStorePage()));
      return;
    }
    if (i == 0 && _currentIndex != 0) {
      _homeRefreshSignal.value++;
      // Second interstitial trigger point (alongside HablarPage's exit) —
      // e.g. returning to Home from Explorar. AdService's own cooldown and
      // subscriber gate decide whether this actually shows anything; most
      // taps back to Home are a no-op here.
      _adService.maybeShowInterstitial();
    }
    setState(() => _currentIndex = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
      ),
    );
  }
}
