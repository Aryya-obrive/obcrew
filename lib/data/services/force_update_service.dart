import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

class ForceUpdateStatus {
  final bool isUpdateRequired;
  final String title;
  final String message;
  final String playStoreUrl;
  final String currentVersion;
  final int currentBuildNumber;
  final String minVersion;
  final int minVersionCode;

  const ForceUpdateStatus({
    required this.isUpdateRequired,
    required this.title,
    required this.message,
    required this.playStoreUrl,
    this.currentVersion = '',
    this.currentBuildNumber = 0,
    this.minVersion = '',
    this.minVersionCode = 0,
  });

  static const ForceUpdateStatus upToDate = ForceUpdateStatus(
    isUpdateRequired: false,
    title: 'Update Required',
    message:
        'A new version is available. Please update the app to continue using all features.',
    playStoreUrl: ForceUpdateService.defaultObcrewPlayStoreUrl,
  );
}

/// Checks Firebase Remote Config for mandatory OBCREW app updates using the
/// shared project's Remote Config keys (`force_update_title`,
/// `force_update_message`, `min_supported_version`,
/// `min_supported_version_code`, `play_store_url`).
class ForceUpdateService {
  ForceUpdateService._();

  static const String keyTitle = 'force_update_title';
  static const String keyMessage = 'force_update_message';
  static const String keyMinVersion = 'min_supported_version';
  static const String keyMinVersionCode = 'min_supported_version_code';
  static const String keyPlayStoreUrl = 'play_store_url';

  static const String defaultObcrewPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=obcrew.app';

  /// Evaluates whether the installed app version/build is below Remote Config's
  /// minimum supported version or build code.
  static bool isVersionOutdated({
    required String currentVersion,
    required int currentBuildNumber,
    required String minVersion,
    required int minVersionCode,
  }) {
    if (minVersionCode > 0 && currentBuildNumber < minVersionCode) {
      return true;
    }

    final cleanMin = minVersion.trim();
    if (cleanMin.isEmpty) return false;

    final currentParts = _parseSemverParts(currentVersion);
    final minParts = _parseSemverParts(cleanMin);
    if (currentParts == null || minParts == null) return false;

    for (var i = 0; i < 3; i++) {
      if (currentParts[i] < minParts[i]) return true;
      if (currentParts[i] > minParts[i]) return false;
    }
    return false;
  }

  static List<int>? _parseSemverParts(String raw) {
    final base = raw.trim().split('+').first.split('-').first.trim();
    if (base.isEmpty) return null;
    final segments = base.split('.');
    final parsed = <int>[];
    for (var i = 0; i < 3; i++) {
      if (i < segments.length) {
        final v = int.tryParse(segments[i].trim());
        if (v == null) return null;
        parsed.add(v);
      } else {
        parsed.add(0);
      }
    }
    return parsed;
  }

  /// Resolves the Play Store URL safely for OBCREW even if `play_store_url` in
  /// the shared Firebase project still has OBPARK's default URL.
  static String resolvePlayStoreUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty || trimmed.contains('id=obpark.app')) {
      return defaultObcrewPlayStoreUrl;
    }
    return trimmed;
  }

  static Future<ForceUpdateStatus> checkForUpdate() async {
    try {
      if (Firebase.apps.isEmpty) {
        return ForceUpdateStatus.upToDate;
      }

      final remoteConfig = FirebaseRemoteConfig.instance;
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(minutes: 5),
        ),
      );

      await remoteConfig.setDefaults(const {
        keyTitle: 'Update Required',
        keyMessage:
            'A new version is available. Please update the app to continue using all features.',
        keyMinVersion: '',
        keyMinVersionCode: 0,
        keyPlayStoreUrl: defaultObcrewPlayStoreUrl,
      });

      await remoteConfig.fetchAndActivate();

      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version.trim();
      final currentBuild = int.tryParse(packageInfo.buildNumber.trim()) ?? 0;

      final minVersion = remoteConfig.getString(keyMinVersion).trim();
      final minVersionCode = remoteConfig.getInt(keyMinVersionCode);
      final title = remoteConfig.getString(keyTitle).trim();
      final message = remoteConfig.getString(keyMessage).trim();
      final playStoreUrl = resolvePlayStoreUrl(
        remoteConfig.getString(keyPlayStoreUrl),
      );

      final required = isVersionOutdated(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
        minVersion: minVersion,
        minVersionCode: minVersionCode,
      );

      debugPrint(
        '[OBCrew RemoteConfig] current=$currentVersion+$currentBuild '
        'min=$minVersion($minVersionCode) updateRequired=$required',
      );

      return ForceUpdateStatus(
        isUpdateRequired: required,
        title: title.isNotEmpty ? title : 'Update Required',
        message: message.isNotEmpty
            ? message
            : 'A new version is available. Please update the app to continue using all features.',
        playStoreUrl: playStoreUrl,
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
        minVersion: minVersion,
        minVersionCode: minVersionCode,
      );
    } catch (e) {
      debugPrint('[OBCrew RemoteConfig] Check failed: $e');
      return ForceUpdateStatus.upToDate;
    }
  }
}
