import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/services/ad_service.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../shell/presentation/pages/root_shell.dart';
import 'onboarding_page.dart';

/// Decides whether to show [OnboardingPage] or [RootShell] on launch,
/// based on `vdd:onboarded`.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  final _storage = AppStorageService();
  bool _loading = true;
  bool _onboarded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Read the *previous* open before recordAppOpen() overwrites it — the
    // App Open ad's "4+ hours since last open, or first open today"
    // eligibility (see below) needs that prior value, not the one about to
    // be stamped for this cold start.
    final previousOpen = await _storage.getLastOpenTimestamp();
    // Baseline for the Proactive Guide's "ausencia" trigger — stamped on
    // every cold start, onboarded or not.
    await _storage.recordAppOpen();
    final onboarded = await _storage.getOnboarded();
    if (!mounted) return;
    setState(() {
      _onboarded = onboarded;
      _loading = false;
    });
    if (onboarded) {
      // Only after RootShell is on screen — a cold start from tapping a
      // proactive notification needs a mounted Navigator to push Hablar onto,
      // and the App Open ad is explicitly never supposed to show right after
      // the splash, only once Home/RootShell has actually loaded.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final launchedFromProactiveNotification = await NotificationService().handleLaunchFromNotification();
        if (!mounted || launchedFromProactiveNotification) return;
        // Never for this exact launch — tapping a Proactive Guide
        // notification is an emotional moment; an ad right after would
        // undercut it. Every other cold start is fair game, subject to
        // AdService's own eligibility (hours since last open / first open
        // of the day) and subscriber gate.
        unawaited(AdService().maybeShowAppOpenAd(previousOpenTimestamp: previousOpen));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    return _onboarded ? const RootShell() : const OnboardingPage();
  }
}
