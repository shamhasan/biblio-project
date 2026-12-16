import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/api_constants.dart';
import '../../domain/entities/app_version_manifest.dart';

/// DataSource untuk mengecek manifest versi terbaru aplikasi (`version.json`)
/// dari GitHub Pages tanpa Play Store.
class AppUpdateDataSource {
  AppUpdateDataSource({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 6),
              ),
            );

  final Dio _dio;

  /// Mengambil `version.json` dengan cache-buster dan membandingkannya dengan
  /// `buildNumber` aplikasi terpasang. Mengembalikan `null` jika gagal/offline.
  Future<UpdateCheckResult?> checkForUpdate() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.appVersionManifestUrl,
        queryParameters: <String, dynamic>{
          '_t': DateTime.now().millisecondsSinceEpoch,
        },
        options: Options(
          headers: const <String, dynamic>{
            'Cache-Control': 'no-cache',
          },
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );

      if (response.statusCode != 200) {
        return null;
      }

      final Map<String, dynamic>? jsonMap = _decodeToMap(response.data);
      if (jsonMap == null) {
        return null;
      }

      final manifest = AppVersionManifest.fromJson(jsonMap);
      if (manifest.latestBuildNumber <= 0) {
        return null;
      }

      final packageInfo = await PackageInfo.fromPlatform();
      final currentBuildNumber =
          int.tryParse(packageInfo.buildNumber.trim()) ?? 0;

      return UpdateCheckResult.fromManifest(
        manifest: manifest,
        currentVersionName: packageInfo.version,
        currentBuildNumber: currentBuildNumber,
      );
    } catch (_) {
      // Aman untuk alur offline-first: tidak melempar error ke UI.
      return null;
    }
  }

  static Map<String, dynamic>? _decodeToMap(dynamic rawData) {
    if (rawData is Map<String, dynamic>) {
      return rawData;
    }
    if (rawData is String && rawData.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawData);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
