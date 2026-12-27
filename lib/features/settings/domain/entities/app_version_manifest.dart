/// Entitas manifest versi aplikasi dari `version.json` (pure Dart).
class AppVersionManifest {
  const AppVersionManifest({
    required this.appName,
    required this.latestVersionName,
    required this.latestBuildNumber,
    this.minSupportedBuildNumber = 0,
    this.releasedAt = '',
    required this.apkUrl,
    required this.releasePageUrl,
    this.changelog = const <String>[],
  });

  final String appName;
  final String latestVersionName;
  final int latestBuildNumber;
  final int minSupportedBuildNumber;
  final String releasedAt;
  final String apkUrl;
  final String releasePageUrl;
  final List<String> changelog;

  factory AppVersionManifest.fromJson(Map<String, dynamic> json) {
    final rawChangelog = json['changelog'];
    final parsedChangelog = rawChangelog is List
        ? rawChangelog
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    return AppVersionManifest(
      appName: (json['app_name']?.toString() ?? 'Biblio').trim(),
      latestVersionName:
          (json['latest_version_name']?.toString() ?? '').trim(),
      latestBuildNumber: _toInt(json['latest_build_number']),
      minSupportedBuildNumber: _toInt(json['min_supported_build_number']),
      releasedAt: (json['released_at']?.toString() ?? '').trim(),
      apkUrl: (json['apk_url']?.toString() ?? '').trim(),
      releasePageUrl: (json['release_page_url']?.toString() ?? '').trim(),
      changelog: parsedChangelog,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString().trim() ?? '') ?? 0;
  }
}

/// Hasil pengecekan pembaruan aplikasi setelah membandingkan build terpasang.
class UpdateCheckResult {
  const UpdateCheckResult({
    required this.manifest,
    required this.currentVersionName,
    required this.currentBuildNumber,
    required this.hasUpdate,
    required this.isForceUpdate,
  });

  factory UpdateCheckResult.fromManifest({
    required AppVersionManifest manifest,
    required String currentVersionName,
    required int currentBuildNumber,
  }) {
    final normalizedCurrent = currentBuildNumber % 1000;
    final normalizedLatest = manifest.latestBuildNumber % 1000;
    final normalizedMin = manifest.minSupportedBuildNumber % 1000;

    final hasUpdate = normalizedLatest > normalizedCurrent;
    final isForceUpdate = hasUpdate &&
        normalizedMin > 0 &&
        normalizedCurrent < normalizedMin;

    return UpdateCheckResult(
      manifest: manifest,
      currentVersionName: currentVersionName,
      currentBuildNumber: normalizedCurrent,
      hasUpdate: hasUpdate,
      isForceUpdate: isForceUpdate,
    );
  }

  final AppVersionManifest manifest;
  final String currentVersionName;
  final int currentBuildNumber;
  final bool hasUpdate;
  final bool isForceUpdate;
}
