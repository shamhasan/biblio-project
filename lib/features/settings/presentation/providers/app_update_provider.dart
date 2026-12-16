import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/app_update_datasource.dart';
import '../../domain/entities/app_version_manifest.dart';

final appUpdateDataSourceProvider = Provider<AppUpdateDataSource>((ref) {
  return AppUpdateDataSource();
});

/// Notifier untuk mengelola pengecekan pembaruan aplikasi mandiri.
class AppUpdateNotifier extends AsyncNotifier<UpdateCheckResult?> {
  bool _hasAutoChecked = false;

  @override
  Future<UpdateCheckResult?> build() async => null;

  /// Cek pembaruan secara otomatis (hanya sekali per sesi) atau manual.
  Future<UpdateCheckResult?> checkForUpdate({bool silent = true}) async {
    if (silent && _hasAutoChecked) {
      return state.valueOrNull;
    }
    if (silent) {
      _hasAutoChecked = true;
    }

    if (!silent) {
      state = const AsyncLoading();
    }

    final result =
        await ref.read(appUpdateDataSourceProvider).checkForUpdate();
    state = AsyncData(result);
    return result;
  }
}

final appUpdateProvider =
    AsyncNotifierProvider<AppUpdateNotifier, UpdateCheckResult?>(
  AppUpdateNotifier.new,
);
