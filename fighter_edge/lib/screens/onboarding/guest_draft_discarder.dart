import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import 'onboarding_draft_store.dart';

/// Wraps the app for an account that already finished setup.
///
/// If answers from a guest setup are still on the phone (the person built a
/// plan before signing in, then signed in to an account that already has
/// one), the account is left exactly as it is: the draft is deleted and the
/// person is told so once, briefly.
class GuestDraftDiscarder extends StatefulWidget {
  final Widget child;

  /// Injected so tests can watch the store. The default is the real one.
  final OnboardingDraftStore store;

  const GuestDraftDiscarder({
    super.key,
    required this.child,
    this.store = const OnboardingDraftStore(),
  });

  @override
  State<GuestDraftDiscarder> createState() => _GuestDraftDiscarderState();
}

class _GuestDraftDiscarderState extends State<GuestDraftDiscarder> {
  @override
  void initState() {
    super.initState();
    _discard();
  }

  Future<void> _discard() async {
    if (!await widget.store.hasGuest()) return;
    await widget.store.clearGuest();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(L.of(context).guestDraftDiscarded),
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
