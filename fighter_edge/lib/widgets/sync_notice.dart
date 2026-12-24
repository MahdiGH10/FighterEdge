import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/sync_tracker.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/mat_theme.dart';
import 'mat_section.dart';

/// One line that appears only while a change was refused by the server, with
/// a way to send it again. Shared by Home and Fuel so the athlete hears about
/// it wherever they are, in the same words.
///
/// Amber, not red: nothing is lost on the device, it just hasn't reached the
/// account yet.
class SyncNotice extends StatelessWidget {
  /// Space below the notice when it shows; nothing when it doesn't.
  final double bottomSpacing;

  const SyncNotice({super.key, this.bottomSpacing = Insets.md});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncTracker>();
    if (!sync.hasFailure && !sync.isRetrying) return const SizedBox.shrink();
    final l = L.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: MatNotice(
          icon: AppIcons.cloudSlash,
          iconColor: MatColors.warning,
          text: l.syncNotSaved,
          action: sync.isRetrying ? l.syncRetrying : l.syncRetry,
          onAction: sync.isRetrying ? null : sync.retry,
        ),
      ),
    );
  }
}
