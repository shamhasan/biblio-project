import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/settings/domain/entities/app_version_manifest.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Dialog pemberitahuan pembaruan aplikasi mandiri (tanpa Play Store).
class UpdateAvailableDialog extends StatelessWidget {
  const UpdateAvailableDialog({
    super.key,
    required this.result,
  });

  final UpdateCheckResult result;

  static Future<void> show(
    BuildContext context, {
    required UpdateCheckResult result,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !result.isForceUpdate,
      builder: (_) => UpdateAvailableDialog(result: result),
    );
  }

  Future<void> _launchDownloadUrl(BuildContext context) async {
    final manifest = result.manifest;
    final rawUrl = manifest.apkUrl.isNotEmpty
        ? manifest.apkUrl
        : manifest.releasePageUrl;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka tautan unduhan.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final manifest = result.manifest;

    return PopScope(
      canPop: !result.isForceUpdate,
      child: AlertDialog(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        ),
        title: Row(
          children: <Widget>[
            Icon(
              Icons.system_update_outlined,
              color: palette.primary,
            ),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                'Pembaruan Tersedia',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${manifest.appName} v${manifest.latestVersionName}',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.primary,
                ),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                'Build ${result.currentBuildNumber} → Build ${manifest.latestBuildNumber}',
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              if (manifest.changelog.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppTokens.space12),
                Text(
                  'Yang Baru:',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppTokens.space4),
                ...manifest.changelog.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.space4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('• ', style: textTheme.bodySmall),
                        Expanded(
                          child: Text(
                            item,
                            style: textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          if (!result.isForceUpdate)
            TextButton(
              key: const Key('update_dialog_later_button'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Nanti Saja'),
            ),
          ElevatedButton.icon(
            key: const Key('update_dialog_download_button'),
            onPressed: () => _launchDownloadUrl(context),
            icon: const Icon(Icons.download_outlined, size: 18),
            label: const Text('Unduh APK'),
          ),
        ],
      ),
    );
  }
}
