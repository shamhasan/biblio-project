import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/update_available_dialog.dart';
import '../../../books/data/datasources/gas_book_datasource.dart';
import '../../../books/presentation/providers/books_provider.dart';
import '../providers/app_update_provider.dart';
import '../providers/settings_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space12,
        AppTokens.space16,
        AppTokens.space24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Semantics(
                button: true,
                label: 'Kembali',
                child: InkWell(
                  key: const Key('settings_back_button'),
                  onTap: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.home);
                    }
                  },
                  borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                  child: Container(
                    width: AppTokens.minTouchTarget,
                    height: AppTokens.minTouchTarget,
                    decoration: BoxDecoration(
                      color: context.appColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.appColors.border),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.arrow_back_outlined,
                      size: 18,
                      color: context.appColors.text,
                    ),
                  ),
                ),
              ),
              Text(
                'Setelan Tampilan',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(
                width: AppTokens.minTouchTarget,
                height: AppTokens.minTouchTarget,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          _SettingsSectionCard(
            title: 'Tema Tampilan',
            subtitle:
                'Sesuaikan kenyamanan latar kertas hangat, mode gelap, atau otomatis mengikuti perangkat.',
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _OptionPillButton(
                    key: const Key('theme_system_button'),
                    icon: Icons.brightness_auto_outlined,
                    title: 'Otomatis',
                    subtitle: 'Ikuti Sistem',
                    isSelected: settings.themeMode == ThemeMode.system,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .updateThemeMode(ThemeMode.system),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: _OptionPillButton(
                    key: const Key('theme_light_button'),
                    icon: Icons.light_mode_outlined,
                    title: 'Terang',
                    subtitle: 'Kertas Hangat',
                    isSelected: settings.themeMode == ThemeMode.light,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .updateThemeMode(ThemeMode.light),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: _OptionPillButton(
                    key: const Key('theme_dark_button'),
                    icon: Icons.dark_mode_outlined,
                    title: 'Gelap',
                    subtitle: 'Arang Hangat',
                    isSelected: settings.themeMode == ThemeMode.dark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .updateThemeMode(ThemeMode.dark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space12),

          // Kartu 2: Gaya Huruf (Tipografi) (.form-card di mockup HTML)
          _SettingsSectionCard(
            title: 'Gaya Huruf (Tipografi)',
            subtitle:
                'Pilih kenyamanan membaca untuk katalog dan catatan bukumu.',
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _OptionPillButton(
                    key: const Key('font_sans_button'),
                    icon: Icons.text_fields_outlined,
                    title: 'Sans-Serif',
                    subtitle: 'Modern & Ringkas',
                    isSelected: settings.fontFamily == AppFontFamily.sans,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .updateFontFamily(AppFontFamily.sans),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: _OptionPillButton(
                    key: const Key('font_serif_button'),
                    icon: Icons.title_outlined,
                    title: 'Serif Buku',
                    subtitle: 'Klasik & Hangat',
                    isSelected: settings.fontFamily == AppFontFamily.serif,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .updateFontFamily(AppFontFamily.serif),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTokens.space12),

          // Kartu 3: Pembaruan Aplikasi Mandiri
          Consumer(
            builder: (context, ref, _) {
              final updateState = ref.watch(appUpdateProvider);
              final isChecking = updateState.isLoading;

              return _SettingsSectionCard(
                title: 'Pembaruan Aplikasi',
                subtitle:
                    'Cek rilis terbaru Biblio secara langsung tanpa Play Store.',
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('settings_check_update_button'),
                    onPressed: isChecking
                        ? null
                        : () async {
                            final result = await ref
                                .read(appUpdateProvider.notifier)
                                .checkForUpdate(silent: false);
                            if (!context.mounted) return;

                            if (result == null) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Gagal memeriksa pembaruan. Pastikan koneksi internet aktif.',
                                    ),
                                  ),
                                );
                            } else if (result.hasUpdate) {
                              await UpdateAvailableDialog.show(
                                context,
                                result: result,
                              );
                            } else {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Aplikasi sudah menggunakan versi terbaru (v${result.currentVersionName}+${result.currentBuildNumber}).',
                                    ),
                                  ),
                                );
                            }
                          },
                    icon: isChecking
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.appColors.primary,
                            ),
                          )
                        : const Icon(Icons.system_update_outlined, size: 18),
                    label: Text(
                      isChecking
                          ? 'Memeriksa Pembaruan...'
                          : 'Cek Pembaruan Sekarang',
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: AppTokens.space12),

          // Kartu 4: Koneksi Backend (BYO-Backend GAS)
          Consumer(
            builder: (context, ref, _) {
              final prefs = ref.watch(appPreferencesProvider);
              final activeEndpoint = prefs.readEndpoint();

              return _SettingsSectionCard(
                title: 'Koneksi Backend (GAS)',
                subtitle: activeEndpoint.isEmpty
                    ? 'Belum ada endpoint terhubung.'
                    : activeEndpoint,
                child: Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space8,
                  children: <Widget>[
                    OutlinedButton.icon(
                      key: const Key('settings_change_gas_button'),
                      onPressed: () =>
                          context.push('${AppRoutes.gasSetup}?edit=1'),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Ganti URL'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('settings_test_gas_button'),
                      onPressed: activeEndpoint.isEmpty
                          ? null
                          : () async {
                              try {
                                final ds = GasBookDataSource(
                                  dio: Dio(),
                                  getGasUrl: () => activeEndpoint,
                                );
                                await ds.pingEndpoint(activeEndpoint);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    const SnackBar(
                                      content: Text('Koneksi GAS aktif & OK.'),
                                    ),
                                  );
                              } catch (error) {
                                if (!context.mounted) return;
                                final msg = error is AppException
                                    ? error.message
                                    : 'Koneksi GAS gagal.';
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(content: Text(msg)));
                              }
                            },
                      icon: const Icon(Icons.wifi_tethering_outlined, size: 16),
                      label: const Text('Uji Koneksi'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('settings_disconnect_gas_button'),
                      onPressed: activeEndpoint.isEmpty
                          ? null
                          : () async {
                              await prefs.clearEndpoint();
                              ref.invalidate(booksProvider);
                              if (!context.mounted) return;
                              context.go(AppRoutes.gasSetup);
                            },
                      icon: Icon(
                        Icons.link_off_outlined,
                        size: 16,
                        color: context.appColors.error,
                      ),
                      label: Text(
                        'Putus Koneksi',
                        style: TextStyle(color: context.appColors.error),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    "Build and Developed by - Sham",
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.neutral500,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space4),
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox.shrink();
                      final info = snapshot.data!;
                      final rawBuild =
                          int.tryParse(info.buildNumber.trim()) ?? 0;
                      final build = rawBuild % 1000;
                      return Text(
                        'v${info.version} (Build $build)',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.neutral500,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(color: palette.textMuted),
          ),
          const SizedBox(height: AppTokens.space12),
          child,
        ],
      ),
    );
  }
}

class _OptionPillButton extends StatelessWidget {
  const _OptionPillButton({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final bgColor = isSelected ? palette.primary : palette.surfaceAlt;
    final fgColor = isSelected ? palette.onPrimary : palette.text;
    final borderColor = isSelected ? palette.primary : palette.border;
    final duration = AppTokens.effectiveDuration(
      context,
      duration: AppTokens.motionFast,
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$title, $subtitle',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: AnimatedContainer(
          duration: duration,
          constraints: const BoxConstraints(minHeight: 54.0),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space8,
            vertical: AppTokens.space8,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 18, color: fgColor),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        color: fgColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: fgColor.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
