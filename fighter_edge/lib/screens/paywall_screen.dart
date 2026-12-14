import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_icons.dart';

import '../auth/auth_repository.dart';
import '../billing/billing_gateway.dart';
import '../billing/subscription.dart';
import '../controllers/auth_controller.dart';
import '../l10n/gen/app_localizations.dart';
import '../legal/legal_links.dart';
import 'legal_screen.dart';
import '../observability/telemetry.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/glass_surface.dart';
import '../widgets/press_scale.dart';
import '../widgets/primary_button.dart';
import '../widgets/skeleton.dart';
import '../widgets/stat_card.dart';

/// Fixed, non-personal source codes for conversion analysis.
enum PaywallTrigger {
  direct,

  /// The entry gate right after the plan reveal in onboarding.
  planReady,
  settings,
  profile,
  cornerCoach,
  techniqueLibrary,
  premiumRecipe,

  /// A locked action in a read-only account opened the paywall.
  readOnly,
}

extension PaywallTriggerCode on PaywallTrigger {
  String get code => switch (this) {
        PaywallTrigger.direct => 'direct',
        PaywallTrigger.planReady => 'plan_ready',
        PaywallTrigger.settings => 'settings',
        PaywallTrigger.profile => 'profile',
        PaywallTrigger.cornerCoach => 'corner_coach',
        PaywallTrigger.techniqueLibrary => 'technique_library',
        PaywallTrigger.premiumRecipe => 'premium_recipe',
        PaywallTrigger.readOnly => 'read_only',
      };
}

class PaywallRouteArgs {
  final Feature? highlight;
  final PaywallTrigger trigger;

  const PaywallRouteArgs({this.highlight, required this.trigger});
}

/// The entry gate after the onboarding plan reveal ("Start your free week").
///
/// The onboarding screen calls [open] and carries on into the app when it
/// returns true. The label only promises a free trial when the store offers
/// one for this customer ([BillingProduct.freeTrial]).
abstract final class TrialGate {
  /// Days of the store free trial on the plan the paywall shows first
  /// (annual), or null when the store offers none or has not answered.
  static int? offeredDays(List<BillingProduct> products) {
    final first = products
            .where((p) => p.period == BillingProductPeriod.annual)
            .firstOrNull ??
        products.firstOrNull;
    return first?.freeTrial?.days;
  }

  /// "Start your free week", "Start your 14-day free trial", or "See plans"
  /// when there is no store trial to name.
  static String ctaLabel(L l, int? trialDays) => switch (trialDays) {
        null => l.planReadyViewPlans,
        7 => l.planReadyStartFreeWeek,
        final days => l.planReadyStartTrialDays(days),
      };

  /// Opens the paywall as the onboarding gate. True once the store accepted
  /// a purchase or the account already has access; false when the athlete
  /// backed out. Access itself still only comes from the server.
  static Future<bool> open(BuildContext context) async {
    final started = await AppNavigation.push<bool>(
      context,
      AppRoutes.paywall,
      extra: const PaywallRouteArgs(trigger: PaywallTrigger.planReady),
      fallbackBuilder: (_) =>
          const PaywallScreen(trigger: PaywallTrigger.planReady),
    );
    return started == true;
  }
}

/// The subscription screen. Store purchases start here, but access is granted
/// only after the server webhook updates the account profile.
///
/// It pops with `true` once the store accepted a purchase, so the onboarding
/// gate can carry on into the app.
class PaywallScreen extends StatefulWidget {
  /// Optional feature that triggered the paywall, highlighted at the top.
  final Feature? highlight;
  final PaywallTrigger trigger;
  const PaywallScreen({
    super.key,
    this.highlight,
    this.trigger = PaywallTrigger.direct,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  /// The plan the athlete picked; null means the default (annual first).
  BillingProductPeriod? _selectedPeriod;

  /// The plan reveal's purchase is going through: when it lands the gate
  /// closes at once, so the paid-status page never flashes in between.
  bool _closingGate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Telemetry.fromContext(context).track(
        TelemetryEvent.paywallViewed,
        parameters: {
          'feature': widget.highlight?.name ?? 'direct',
          'trigger': widget.trigger.code,
        },
      );
      if (mounted) context.read<AuthController>().loadBillingProducts();
    });
  }

  Future<void> _purchase(BillingProduct product) async {
    final l = L.of(context);
    final auth = context.read<AuthController>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final gate = widget.trigger == PaywallTrigger.planReady;
    if (gate) _closingGate = true;
    try {
      await auth.startProCheckout(product);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
        content: Text(
            auth.isPro ? l.paywallPurchaseActive : l.paywallPurchasePending),
        behavior: SnackBarBehavior.floating,
      ));
      // The store accepted the purchase. The onboarding gate carries on; the
      // account itself unlocks only when the server confirms.
      if (gate && (auth.billingState.isPro || auth.accessState.hasPaidAccess)) {
        navigator.maybePop(true);
      } else if (_closingGate) {
        setState(() => _closingGate = false);
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      if (_closingGate) setState(() => _closingGate = false);
      messenger.showSnackBar(SnackBar(
        content: Text(e.message),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _restore() async {
    final l = L.of(context);
    final auth = context.read<AuthController>();
    try {
      await auth.restorePurchases();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(auth.isPro ? l.paywallRestored : l.paywallNothingToRestore),
        behavior: SnackBarBehavior.floating,
      ));
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.message),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  List<BillingProduct> _orderedProducts(List<BillingProduct> products) {
    final ordered = [...products];
    ordered.sort((a, b) {
      if (a.period == b.period) return 0;
      return a.period == BillingProductPeriod.annual ? -1 : 1;
    });
    return ordered;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final auth = context.watch<AuthController>();
    final access = auth.accessState;
    final paid = access.hasPaidAccess;
    final products = _orderedProducts(auth.billingProducts);
    final selected =
        products.where((p) => p.period == _selectedPeriod).firstOrNull ??
            products.firstOrNull;
    final buyable = paid || !auth.billingAvailable ? null : selected;
    // The trial is only ever named when the store offers it for this plan.
    final trial = buyable?.freeTrial;
    final secondary = AppAccessibility.textSecondary(context);
    final quietLink =
        AppType.subhead(weight: FontWeight.w800, color: secondary);
    final showReadOnlyNote =
        access.isReadOnly && widget.trigger != PaywallTrigger.planReady;
    // The buy button and its renewal terms sit in a fixed dock, as on the
    // mockup. At very large text the dock would cover the screen, so they
    // move into the page instead.
    final docked = buyable != null && !AppAccessibility.isLargeText(context);
    final purchase = buyable == null
        ? null
        : _PurchaseControls(
            product: buyable,
            busy: auth.isBusy,
            onPurchase: () => _purchase(buyable),
          );
    return ScreenScaffold(
      title: 'Fighter Edge Pro',
      showBack: true,
      bottomNav:
          docked && purchase != null ? _PurchaseDock(child: purchase) : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            Insets.lg, Insets.none, Insets.lg, Insets.xxl),
        children: [
          const SizedBox(height: Insets.xs),
          Text(
            trial != null
                ? TrialGate.ctaLabel(l, trial.days)
                : l.paywallPlainTitle,
            style: AppType.largeTitle(),
          ),
          const SizedBox(height: Insets.sm),
          if (buyable != null && trial != null)
            _TrialSummary(product: buyable)
          else
            Text(l.paywallPlainSubtitle,
                style: AppType.callout(color: secondary)),
          if (showReadOnlyNote) ...[
            const SizedBox(height: Insets.md),
            Text(l.readOnlyBanner,
                key: const ValueKey('paywall-read-only-note'),
                style: AppType.callout(
                    weight: FontWeight.w700, color: AppColors.textPrimary)),
          ],
          const SizedBox(height: Insets.xl),
          _Benefits(highlight: widget.highlight),
          const SizedBox(height: Insets.xl),
          if (paid && _closingGate)
            // Closing: the gate pops with true right after the purchase.
            const SizedBox.shrink()
          else if (paid)
            _PaidStatus(
              access: access,
              isBusy: auth.isBusy,
              onRefresh: auth.refreshCurrentUser,
              onContinue: widget.trigger == PaywallTrigger.planReady
                  ? () => Navigator.of(context).maybePop(true)
                  : null,
            )
          else ...[
            if (auth.billingState.isPro) ...[
              const _BillingSyncNotice(),
              const SizedBox(height: Insets.md),
            ],
            if (buyable != null) ...[
              for (final product in products) ...[
                _PlanTile(
                  product: product,
                  monthlyProduct: products
                      .where((p) => p.period == BillingProductPeriod.monthly)
                      .firstOrNull,
                  selected: product.id == buyable.id,
                  onTap: auth.isBusy
                      ? null
                      : () => setState(() => _selectedPeriod = product.period),
                ),
                const SizedBox(height: Insets.sm),
              ],
              const SizedBox(height: Insets.xs),
              Text(l.paywallTrust,
                  textAlign: TextAlign.center,
                  style: AppType.subhead(color: secondary)),
              const SizedBox(height: Insets.sm),
              Text(l.paywallAfterTrialNote,
                  textAlign: TextAlign.center,
                  style: AppType.subhead(color: secondary)),
              if (!docked && purchase != null) ...[
                const SizedBox(height: Insets.lg),
                purchase,
              ],
            ] else if (auth.billingAvailable && auth.isBusy) ...[
              const _PlanTilesSkeleton(),
            ] else ...[
              const _UnavailableCard(),
            ],
          ],
          const SizedBox(height: Insets.md),
          // Restore stays reachable in every state, read-only included.
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: auth.isBusy
                    ? null
                    : auth.billingAvailable
                        ? _restore
                        : auth.refreshCurrentUser,
                child: Text(
                  auth.billingAvailable
                      ? l.paywallRestore
                      : l.paywallRefreshStatus,
                  style: quietLink,
                ),
              ),
              ..._legalLinks(context, quietLink),
            ],
          ),
          if (auth.billingManagementUrl case final managementUrl?)
            Center(
              child: TextButton(
                onPressed: () => launchUrl(Uri.parse(managementUrl)),
                child: Text(l.paywallManage, style: quietLink),
              ),
            ),
        ],
      ),
    );
  }
}

/// Terms of Use (EULA) and Privacy Policy, reachable from the paywall itself.
List<Widget> _legalLinks(BuildContext context, TextStyle style) {
  final l = L.of(context);
  return [
    TextButton(
      onPressed: () => LegalLinks.open(context, LegalDocument.terms),
      child: Text(l.legalTermsLink, style: style),
    ),
    TextButton(
      onPressed: () => LegalLinks.open(context, LegalDocument.privacy),
      child: Text(l.legalPrivacyLink, style: style),
    ),
  ];
}

/// The one buy button and the renewal terms that must sit beside it.
class _PurchaseControls extends StatelessWidget {
  const _PurchaseControls({
    required this.product,
    required this.busy,
    required this.onPurchase,
  });

  final BillingProduct product;
  final bool busy;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryButton(
          product.freeTrial != null
              ? l.paywallStartTrial
              : product.period == BillingProductPeriod.annual
                  ? l.paywallContinueAnnual
                  : l.paywallContinueMonthly,
          icon: AppIcons.lockSimpleOpen,
          expand: true,
          onPressed: busy ? null : onPurchase,
        ),
        _RenewalDisclosure(product: product),
      ],
    );
  }
}

/// The fixed bottom dock that holds [_PurchaseControls]. Content scrolls
/// under it, so it is a navigation-layer glass surface; [GlassSurface] falls
/// back to a solid surface on its own.
class _PurchaseDock extends StatelessWidget {
  const _PurchaseDock({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      kind: GlassKind.nav,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              Insets.lg, Insets.md, Insets.lg, Insets.sm),
          child: child,
        ),
      ),
    );
  }
}

/// The auto-renewal terms App Review Guideline 3.1.2 and Google Play's
/// subscription policy require beside the purchase button (audit M-1). With a
/// trial the wording says when the charge starts and how to avoid it.
class _RenewalDisclosure extends StatelessWidget {
  const _RenewalDisclosure({required this.product});

  final BillingProduct product;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final trial = product.freeTrial;
    return Padding(
      padding: const EdgeInsets.only(top: Insets.xs),
      child: Text(
        trial == null
            ? l.paywallRenewalDisclosure
            : l.paywallTrialRenewalDisclosure(
                trial.days, _priceWithPeriod(l, product)),
        key: const ValueKey('paywall-renewal-disclosure'),
        style: AppType.micro(color: AppAccessibility.textSecondary(context)),
      ),
    );
  }
}

/// "$59.99 / year" or "$7.99 / month".
String _priceWithPeriod(L l, BillingProduct product) =>
    product.period == BillingProductPeriod.annual
        ? l.paywallPerYear(product.priceString)
        : l.paywallPerMonth(product.priceString);

/// The store's free trial for the selected plan, with the price that follows
/// it. One text style for both halves, so the price is never smaller than the
/// word "free". Only built when the store reports a trial.
class _TrialSummary extends StatelessWidget {
  const _TrialSummary({required this.product});

  final BillingProduct product;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final trial = product.freeTrial!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // One Text in one style: the price after the trial is exactly as
        // large and as bright as "free" (Apple 3.1.2, Play disclosure).
        Text(
          l.paywallTrialThen(trial.days, _priceWithPeriod(l, product)),
          key: const ValueKey('paywall-trial-line'),
          style: AppType.title1(),
        ),
        const SizedBox(height: Insets.xs),
        Text(
          l.paywallTrialCancelNote,
          style:
              AppType.callout(color: AppAccessibility.textSecondary(context)),
        ),
      ],
    );
  }
}

/// What the athlete sees when the account already has paid access.
class _PaidStatus extends StatelessWidget {
  const _PaidStatus({
    required this.access,
    required this.isBusy,
    required this.onRefresh,
    this.onContinue,
  });

  final AccessState access;
  final bool isBusy;
  final Future<void> Function() onRefresh;

  /// Set on the onboarding gate: the account already has access, so the
  /// gate just lets the athlete through.
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final effective = access.effective;
    final days = access.trialDaysLeft(clock.now());
    return Column(
      children: [
        if (effective != null && effective.isTrial && days != null)
          GlassCard(
            tone: GlassTone.gold,
            padding: const EdgeInsets.all(Insets.lg),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.trialChipDaysLeft(days).toUpperCase(),
                      style: AppType.micro(
                          color: AppColors.premium, weight: FontWeight.w900)),
                  const SizedBox(height: Insets.xs),
                  Text(l.paywallTrialActiveTitle, style: AppType.title2()),
                  const SizedBox(height: Insets.xs),
                  Text(l.paywallTrialActiveBody,
                      style: AppType.subhead(
                          color: AppAccessibility.textSecondary(context))),
                ],
              ),
            ),
          )
        else ...[
          const Icon(AppIconsFill.sealCheck,
              color: AppColors.positive, size: IconSizes.badge),
          const SizedBox(height: Insets.sm),
          Text(l.paywallOnPro,
              style: AppType.title2(color: AppColors.positive)),
        ],
        const SizedBox(height: Insets.lg),
        if (onContinue case final proceed?) ...[
          PrimaryButton(l.paywallContinue, expand: true, onPressed: proceed),
          const SizedBox(height: Insets.sm),
        ],
        GhostButton(
          l.paywallOnProRefresh,
          icon: AppIcons.arrowClockwise,
          onPressed: isBusy ? null : onRefresh,
        ),
      ],
    );
  }
}

String? _monthlyEquivalent(BillingProduct product, String locale) {
  final price = product.price;
  if (price == null || !price.isFinite || price <= 0) return null;
  return NumberFormat.simpleCurrency(
    locale: locale,
    name: product.currencyCode,
    decimalDigits: 2,
  ).format(price / 12);
}

int? _annualSavingsPercent(
  BillingProduct annual,
  BillingProduct? monthly,
) {
  final annualPrice = annual.price;
  final monthlyPrice = monthly?.price;
  if (annualPrice == null ||
      monthlyPrice == null ||
      !annualPrice.isFinite ||
      !monthlyPrice.isFinite ||
      annualPrice <= 0 ||
      monthlyPrice <= 0) {
    return null;
  }
  final savings = 1 - annualPrice / (monthlyPrice * 12);
  if (!savings.isFinite || savings <= 0) return null;
  return (savings * 100).round();
}

/// One plan to pick. Tapping selects it; the button below buys it.
class _PlanTile extends StatelessWidget {
  final BillingProduct product;
  final BillingProduct? monthlyProduct;
  final bool selected;
  final VoidCallback? onTap;

  const _PlanTile({
    required this.product,
    required this.monthlyProduct,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final annual = product.period == BillingProductPeriod.annual;
    final equivalent = annual
        ? _monthlyEquivalent(
            product, Localizations.localeOf(context).toLanguageTag())
        : null;
    final savings =
        annual ? _annualSavingsPercent(product, monthlyProduct) : null;
    final secondary = AppAccessibility.textSecondary(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: PressScale(
        onTap: onTap,
        haptic: AppHaptics.selection,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : MotionTokens.fast,
          constraints:
              const BoxConstraints(minHeight: AppAccessibility.minTouchTarget),
          padding: const EdgeInsets.all(Insets.md),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceAlt : AppColors.surface,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(
              color: selected
                  ? AppColors.textPrimary
                  : AppAccessibility.border(context),
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? AppIconsFill.checkCircle : AppIcons.circle,
                color: selected ? AppColors.textPrimary : secondary,
                size: IconSizes.row,
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: Insets.sm,
                      runSpacing: Insets.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          annual ? l.paywallAnnualPlan : l.paywallMonthlyPlan,
                          style: AppType.callout(weight: FontWeight.w800),
                        ),
                        if (annual)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Insets.sm,
                              vertical: Insets.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(Radii.chip),
                            ),
                            child: Text(
                              l.paywallBestValue,
                              style: AppType.micro(
                                color: AppColors.textPrimary,
                                weight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: Insets.xxs),
                    Text(
                      _priceWithPeriod(l, product),
                      style: AppType.subhead(
                          weight: FontWeight.w700, color: secondary),
                    ),
                    if (product.freeTrial case final trial?) ...[
                      const SizedBox(height: Insets.xxs),
                      Text(l.paywallTrialBadge(trial.days),
                          style: AppType.subhead(color: secondary)),
                    ],
                    if (equivalent != null || savings != null) ...[
                      const SizedBox(height: Insets.xxs),
                      Wrap(
                        spacing: Insets.sm,
                        children: [
                          if (equivalent != null)
                            Text(l.paywallAboutPerMonth(equivalent),
                                style: AppType.subhead(color: secondary)),
                          if (savings != null)
                            Text(l.paywallSave(savings),
                                style: AppType.subhead(
                                    weight: FontWeight.w700,
                                    color: AppColors.textPrimary)),
                        ],
                      ),
                    ],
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

/// What the subscription is for, as outcomes the athlete can check against
/// the app: the camp week, session mode, fuel for training days, the weekly
/// review, the safe weight path and drills. When a shipped locked feature
/// brought the athlete here, its outcome leads the list.
class _Benefits extends StatelessWidget {
  final Feature? highlight;
  const _Benefits({required this.highlight});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // (feature behind it, row). Outcomes without a single gated feature
    // carry null.
    final rows = <(Feature?, _BenefitRow)>[
      (
        null,
        _BenefitRow(
          icon: AppIcons.calendarBlank,
          title: l.paywallBenefitCampTitle,
          body: l.paywallBenefitCampBody,
        ),
      ),
      (
        Feature.cornerCoach,
        _BenefitRow(
          icon: AppIcons.timer,
          title: l.paywallBenefitSessionTitle,
          body: l.paywallBenefitSessionBody,
        ),
      ),
      (
        null,
        _BenefitRow(
          icon: AppIcons.forkKnife,
          title: l.paywallBenefitFuelTitle,
          body: l.paywallBenefitFuelBody,
        ),
      ),
      (
        null,
        _BenefitRow(
          icon: AppIcons.chartLineUp,
          title: l.paywallBenefitReviewTitle,
          body: l.paywallBenefitReviewBody,
        ),
      ),
      (
        null,
        _BenefitRow(
          icon: AppIcons.scales,
          title: l.paywallBenefitWeightTitle,
          body: l.paywallBenefitWeightBody,
        ),
      ),
      (
        Feature.fullTechniqueLibrary,
        _BenefitRow(
          icon: Feature.fullTechniqueLibrary.icon,
          title: l.paywallBenefitDrillsTitle,
          body: l.paywallBenefitDrillsBody,
        ),
      ),
    ];
    final lead = rows.where((r) => r.$1 != null && r.$1 == highlight).toList();
    final ordered = [
      ...lead,
      ...rows.where((r) => !lead.contains(r)),
    ];
    return Column(
      children: [
        for (final (index, (_, row)) in ordered.indexed) ...[
          if (index > 0) const SizedBox(height: Insets.md),
          row,
        ],
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              color: AppAccessibility.textSecondary(context),
              size: IconSizes.row),
          const SizedBox(width: Insets.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppType.callout(weight: FontWeight.w800)),
                const SizedBox(height: Insets.xxs),
                Text(
                  body,
                  style: AppType.subhead(
                      color: AppAccessibility.textSecondary(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown on a build that cannot start a subscription (no store key).
class _UnavailableCard extends StatelessWidget {
  const _UnavailableCard();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.paywallUnavailableTitle, style: AppType.title2()),
          const SizedBox(height: Insets.xs),
          Text(
            l.paywallUnavailableBody,
            style:
                AppType.subhead(color: AppAccessibility.textSecondary(context)),
          ),
        ],
      ),
    );
  }
}

class _BillingSyncNotice extends StatelessWidget {
  const _BillingSyncNotice();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.arrowsClockwise,
              color: AppAccessibility.textSecondary(context)),
          const SizedBox(width: Insets.md),
          Expanded(
            child: Text(
              L.of(context).paywallSync,
              style: AppType.subhead(
                  color: AppAccessibility.textSecondary(context)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stands in for the plan tiles while the store answers: two blocks shaped
/// like [_PlanTile] (radio mark, plan name, price, a detail line), so the page
/// does not jump when the real plans land.
class _PlanTilesSkeleton extends StatelessWidget {
  const _PlanTilesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        key: const ValueKey('paywall-plans-skeleton'),
        children: [
          for (var i = 0; i < 2; i++) ...[
            if (i > 0) const SizedBox(height: Insets.sm),
            Container(
              padding: const EdgeInsets.all(Insets.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: AppAccessibility.border(context)),
              ),
              child: const Row(
                children: [
                  SkeletonBox(
                    width: IconSizes.row,
                    height: IconSizes.row,
                    radius: Radii.chip,
                  ),
                  SizedBox(width: Insets.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox.line(width: 140),
                        SizedBox(height: Insets.xs),
                        SkeletonBox.line(width: 96),
                        SizedBox(height: Insets.xs),
                        SkeletonBox.line(width: 180),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
