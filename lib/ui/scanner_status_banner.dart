import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/types.dart';
import '../state/providers.dart';

/// NFR-6 / §2 / FR-19: adapter-off, permission-revoked (with Retry),
/// unsupported browser (Safari), and Tier B background-resume notices.
/// Colours come from the theme so the banner stays legible in light and
/// dark modes.
class ScannerStatusBanner extends ConsumerWidget {
  const ScannerStatusBanner({
    super.key,
    this.retryProfile = ScanProfile.balanced,
  });

  final ScanProfile retryProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supported = ref.watch(isBluetoothSupportedProvider);
    final status = ref.watch(scannerStatusProvider).value;
    final resuming = ref.watch(resumeNoticeProvider);
    final scheme = Theme.of(context).colorScheme;

    if (!supported) {
      return Material(
        key: const Key('unsupported-browser-banner'),
        color: scheme.errorContainer,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Web Bluetooth is not supported in this browser. '
              'Please use a Chromium-based browser (Chrome, Edge, or Brave).',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ),
      );
    }

    final (text, background, foreground, showRetry) = switch (status) {
      ScannerStatus.unavailable => (
        'Bluetooth is off — turn it on to resume tracking.',
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        false,
      ),
      ScannerStatus.unauthorized => (
        'Bluetooth permission needed — grant permission to scan.',
        scheme.errorContainer,
        scheme.onErrorContainer,
        true,
      ),
      // Lower priority than a broken scanner: only shown while scanning works.
      _ when resuming => (
        'Updates were paused in the background — resuming.',
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        false,
      ),
      _ => (null, Colors.transparent, Colors.transparent, false),
    };
    if (text == null) return const SizedBox.shrink();
    final recoverable = showRetry
        ? ref.watch(permissionRecoverableProvider)
        : null;
    return Material(
      key: const Key('status-banner'),
      color: background,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: TextStyle(color: foreground)),
            ),
            if (recoverable != null)
              TextButton(
                key: const Key('retry-permission-button'),
                onPressed: () => recoverable.retryPermission(retryProfile),
                style: TextButton.styleFrom(foregroundColor: foreground),
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }
}
