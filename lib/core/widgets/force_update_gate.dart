import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/services/force_update_service.dart';
import '../theme/app_colors.dart';
import 'obcrew_pressable.dart';

/// Wraps the root app and overlays a non-dismissible force-update lock screen
/// whenever Firebase Remote Config requires a newer OBCREW version/build.
class ForceUpdateGate extends StatefulWidget {
  final Widget child;
  final Future<ForceUpdateStatus> Function()? checkUpdateOverride;

  const ForceUpdateGate({
    super.key,
    required this.child,
    this.checkUpdateOverride,
  });

  @override
  State<ForceUpdateGate> createState() => _ForceUpdateGateState();
}

class _ForceUpdateGateState extends State<ForceUpdateGate>
    with WidgetsBindingObserver {
  ForceUpdateStatus _status = ForceUpdateStatus.upToDate;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_runCheck());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_runCheck());
    }
  }

  Future<void> _runCheck() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      final result = await (widget.checkUpdateOverride?.call() ??
          ForceUpdateService.checkForUpdate());
      if (mounted) {
        setState(() => _status = result);
      }
    } finally {
      _isChecking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_status.isUpdateRequired) {
      return widget.child;
    }

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: PopScope(
            canPop: false,
            child: ForceUpdateLockScreen(
              status: _status,
              onRetryCheck: _runCheck,
            ),
          ),
        ),
      ],
    );
  }
}

class ForceUpdateLockScreen extends StatefulWidget {
  final ForceUpdateStatus status;
  final Future<void> Function()? onRetryCheck;

  const ForceUpdateLockScreen({
    super.key,
    required this.status,
    this.onRetryCheck,
  });

  @override
  State<ForceUpdateLockScreen> createState() => _ForceUpdateLockScreenState();
}

class _ForceUpdateLockScreenState extends State<ForceUpdateLockScreen> {
  bool _openingStore = false;

  Future<void> _openPlayStore() async {
    if (_openingStore) return;
    setState(() => _openingStore = true);
    try {
      final uri = Uri.tryParse(widget.status.playStoreUrl);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _openingStore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final versionLabel = widget.status.currentVersion.isNotEmpty
        ? 'Current: v${widget.status.currentVersion} (${widget.status.currentBuildNumber})'
        : null;

    return Material(
      color: AppColors.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              decoration: AppColors.neumorphicDecoration(radius: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: AppColors.flatIconBadgeDecoration(
                      isCircle: true,
                    ),
                    child: const Icon(
                      Icons.system_update_rounded,
                      color: AppColors.brandContrast,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.status.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandContrast,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.status.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 13.5,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (versionLabel != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: AppColors.formCardDecoration(radius: 8),
                      child: Text(
                        versionLabel,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  ObcrewPressable(
                    onTap: _openPlayStore,
                    child: Container(
                      width: double.infinity,
                      height: 50,
                      decoration: AppColors.skeuomorphicCtaDecoration(radius: 10),
                      alignment: Alignment.center,
                      child: _openingStore
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.brandContrast,
                              ),
                            )
                          : const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                  color: AppColors.brandContrast,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Update Now',
                                  style: TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brandContrast,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
