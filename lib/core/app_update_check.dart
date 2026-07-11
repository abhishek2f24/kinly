import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'supabase_client.dart';

/// Compares the running app's build number against `app_config.value` for
/// key `latest_build_number` (see supabase/migrations/0013_app_config.sql).
/// Returns null if no update is available or the check fails (e.g. offline —
/// this must never block app startup).
Future<_UpdateInfo?> _checkForUpdate() async {
  try {
    final info = await PackageInfo.fromPlatform();
    final currentBuild = int.tryParse(info.buildNumber) ?? 0;

    final rows = await supabase
        .from('app_config')
        .select('key, value')
        .inFilter('key', ['latest_build_number', 'force_update_below_build']);

    final values = {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
    final latestBuild = int.tryParse(values['latest_build_number'] ?? '') ?? 0;
    final forceBelow = int.tryParse(values['force_update_below_build'] ?? '') ?? 0;

    if (latestBuild <= currentBuild) return null;
    return _UpdateInfo(
      forced: forceBelow > 0 && currentBuild < forceBelow,
    );
  } catch (_) {
    return null;
  }
}

class _UpdateInfo {
  const _UpdateInfo({required this.forced});
  final bool forced;
}

const _playStoreUrl =
    'https://play.google.com/store/apps/details?id=in.launchgrid.kinly';

/// Shows an "update available" banner (dismissible) or, if the server has
/// flagged this build as below the forced-update floor, a non-dismissible
/// "update required" dialog.
Future<void> maybeShowUpdatePrompt(BuildContext context) async {
  final update = await _checkForUpdate();
  if (update == null || !context.mounted) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: !update.forced,
    builder: (context) => PopScope(
      canPop: !update.forced,
      child: AlertDialog(
        title: Text(update.forced ? 'Update required' : 'Update available'),
        content: Text(
          update.forced
              ? 'A new version of Kinly fixes an important issue. Please update to continue.'
              : 'A new version of Kinly is available with fixes and improvements.',
        ),
        actions: [
          if (!update.forced)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Later'),
            ),
          FilledButton(
            onPressed: () async {
              await launchUrl(
                Uri.parse(_playStoreUrl),
                mode: LaunchMode.externalApplication,
              );
              if (!update.forced && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    ),
  );
}
