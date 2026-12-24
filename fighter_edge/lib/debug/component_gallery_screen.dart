import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../theme/poster.dart';
import '../widgets/animated_count.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_text_field.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/empty_state.dart';
import '../widgets/filter_chips.dart';
import '../widgets/glass_surface.dart';
import '../widgets/grouped_list.dart';
import '../widgets/password_strength_meter.dart';
import '../widgets/poster_parts.dart';
import '../widgets/poster_section.dart';
import '../widgets/poster_type.dart';
import '../widgets/premium_effects.dart';
import '../widgets/press_scale.dart';
import '../widgets/primary_button.dart';
import '../widgets/progress_ring.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/skeleton.dart';
import '../widgets/stat_card.dart';

/// Debug-only component gallery: every shared part in every state it has, and
/// the subject of the golden tests. The rules behind it are in
/// `design/DESIGN.md`.
///
/// Keep this screen focused on shared primitives. Feature-specific examples
/// belong in their own tests.
class ComponentGalleryScreen extends StatelessWidget {
  const ComponentGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: ComponentGalleryCanvas());
  }
}

class ComponentGalleryCanvas extends StatelessWidget {
  const ComponentGalleryCanvas({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppBackground(
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(),
              _Sheet(ink: PosterInk.up, title: 'Up: training day'),
              _Sheet(ink: PosterInk.wall, title: 'Wall: every other screen'),
              _Sheet(ink: PosterInk.rest, title: 'Rest'),
              _Sheet(ink: PosterInk.paused, title: 'Paused'),
              _Section('Type', _TypeScale()),
              _Section('Button states', _ButtonStates()),
              _Section('Selection', _SelectorStates()),
              _Section('Switch and tick', _SwitchStates()),
              _Section('Fields', _FieldStates()),
              _Section('Password strength', _PasswordStrengthStates()),
              _Section('Rows', _RowStates()),
              _Section('Progress', _ProgressStates()),
              _Section('Notices', _NoticeStates()),
              _Section('Objects', _ObjectStates()),
              _Section('Dialog and snackbar', _MessageStates()),
              _Section('Empty and loading', _EmptyAndLoading()),
              _Section('Bars', _BarStates()),
              _Section('Press', _PressTarget()),
            ],
          ),
        ),
      ),
    );
  }
}

void _nothing() {}

const _gap = SizedBox(height: Insets.md);

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Insets.lg),
      child: Text('Component gallery', style: AppType.largeTitle()),
    );
  }
}

/// The same parts printed on one ground.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.ink, required this.title});

  final PosterInk ink;
  final String title;

  @override
  Widget build(BuildContext context) {
    return PosterSheet(
      ink: ink,
      child: ColoredBox(
        color: ink.ground,
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: PosterType.title(color: ink.display)),
              Text('Second line of text',
                  style: PosterType.secondary(color: ink.soft)),
              _gap,
              const MinutesTable(entries: [
                MinutesEntry('10 min', 'Warm-up'),
                MinutesEntry('36 min', 'Conditioning, 12 rounds',
                    detail: 'Sprawls, Bag burst, Shadow burst'),
              ]),
              _gap,
              const PosterRule(),
              _gap,
              Row(
                children: [
                  const Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: WeekBlocks(completed: 1, planned: 4),
                    ),
                  ),
                  PosterSwitch(label: 'On', value: true, onChanged: (_) {}),
                  PosterSwitch(label: 'Off', value: false, onChanged: (_) {}),
                ],
              ),
              _gap,
              const PosterBar(value: .6),
              _gap,
              Row(
                children: [
                  Icon(AppIcons.checkCircle, color: ink.ok),
                  const SizedBox(width: Insets.sm),
                  Text('Done', style: PosterType.strong(color: ink.ok)),
                  const SizedBox(width: Insets.xl),
                  Icon(AppIcons.warning, color: ink.alert),
                  const SizedBox(width: Insets.sm),
                  Text('Not saved', style: PosterType.strong(color: ink.alert)),
                ],
              ),
              _gap,
              const Row(
                children: [
                  Expanded(
                    child: PrimaryButton('Start',
                        scale: ButtonScale.large,
                        expand: true,
                        onPressed: _nothing),
                  ),
                  SizedBox(width: Insets.md),
                  GhostButton('Skip',
                      scale: ButtonScale.large, onPressed: _nothing),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.child);

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
      child: PosterSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppType.title1()),
            _gap,
            child,
          ],
        ),
      ),
    );
  }
}

class _TypeScale extends StatelessWidget {
  const _TypeScale();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FitLine('Rest day', size: PosterTokens.title),
        _gap,
        Text('Title 52', style: PosterType.title()),
        Text('77.2', style: AppType.display()),
        Text('Large title 34', style: AppType.largeTitle()),
        Text('Title one 24', style: AppType.title1()),
        Text('Title two 20', style: AppType.title2()),
        Text('Headline 17', style: AppType.headline()),
        Text('Body 17. Turn the lead fist over.', style: AppType.body()),
        Text('Callout 16. Turn the lead fist over.', style: AppType.callout()),
        Text('Subhead 14. Turn the lead fist over.', style: AppType.subhead()),
        Text('Micro 13', style: AppType.micro()),
      ],
    );
  }
}

class _ButtonStates extends StatelessWidget {
  const _ButtonStates();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PrimaryButton('Log food', expand: true, onPressed: _nothing),
        _gap,
        const PrimaryButton('Saving', expand: true, busy: true),
        _gap,
        const PrimaryButton('Log food', expand: true),
        _gap,
        const GhostButton('Review plan',
            icon: AppIcons.chartLineUp, expand: true, onPressed: _nothing),
        _gap,
        const GhostButton('Review plan', expand: true),
        _gap,
        const GhostButton('Open camp',
            scale: ButtonScale.medium, expand: true, onPressed: _nothing),
        _gap,
        Wrap(
          spacing: Insets.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const PosterLink('Log session', onTap: _nothing),
            TextButton(onPressed: _nothing, child: const Text('Cancel')),
            const TextButton(onPressed: null, child: Text('Cancel')),
            const HeaderIcon(AppIcons.lockSimple,
                label: 'Locked', onTap: _nothing),
          ],
        ),
      ],
    );
  }
}

class _SelectorStates extends StatelessWidget {
  const _SelectorStates();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedTabs(
          labels: const ['Week', 'History', 'Drills', 'Reaction'],
          selected: 0,
          onSelected: (_) {},
        ),
        _gap,
        FilterChips(
          options: const ['Week', 'Month', 'Camp'],
          selectedIndex: 1,
          scrollable: false,
          onSelected: (_) {},
        ),
        _gap,
        FilterChips(
          options: const ['Boxing', 'Wrestling', 'BJJ', 'Recovery', 'Clinch'],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
      ],
    );
  }
}

class _SwitchStates extends StatelessWidget {
  const _SwitchStates();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Insets.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Switch(value: true, onChanged: (_) {}),
        Switch(value: false, onChanged: (_) {}),
        const Switch(value: true, onChanged: null),
        const Switch(value: false, onChanged: null),
        Checkbox(value: true, onChanged: (_) {}),
        Checkbox(value: false, onChanged: (_) {}),
      ],
    );
  }
}

class _FieldStates extends StatefulWidget {
  const _FieldStates();

  @override
  State<_FieldStates> createState() => _FieldStatesState();
}

class _FieldStatesState extends State<_FieldStates> {
  final _empty = TextEditingController();
  final _filled = TextEditingController(text: '77.2');

  @override
  void dispose() {
    _empty.dispose();
    _filled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTextField(
            controller: _empty, label: 'Email', icon: AppIcons.envelopeSimple),
        _gap,
        AppTextField(
            controller: _filled, label: 'Weight in kg', icon: AppIcons.scales),
        _gap,
        AppTextField(
          controller: _filled,
          label: 'Weight in kg',
          icon: AppIcons.scales,
          errorText: 'Enter a weight between 30 and 250 kg.',
        ),
      ],
    );
  }
}

class _PasswordStrengthStates extends StatelessWidget {
  const _PasswordStrengthStates();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PasswordStrengthMeter(password: 'jab'),
        PasswordStrengthMeter(password: 'password'),
        PasswordStrengthMeter(password: 'southpaw1234'),
        PasswordStrengthMeter(password: 'Southpaw-Jab-42'),
      ],
    );
  }
}

class _RowStates extends StatelessWidget {
  const _RowStates();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupedList(children: [
          const GroupedRow(
              title: 'Round timer',
              subtitle: 'Open intervals for sparring, MMA, boxing or BJJ',
              onTap: _nothing),
          GroupedRow(
            title: 'Coach voice',
            trailing: Switch(value: true, onChanged: (_) {}),
          ),
          const GroupedRow(title: 'Version', trailing: Text('2.0')),
        ]),
        _gap,
        const PosterRow(
            title: 'Add your next fight',
            subtitle: 'Countdown and a safe weight path',
            onTap: _nothing),
      ],
    );
  }
}

class _ProgressStates extends StatelessWidget {
  const _ProgressStates();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PosterBar.thin(value: .35),
        _gap,
        const LinearProgressIndicator(value: .6, minHeight: Insets.sm),
        _gap,
        Row(
          children: [
            const ProgressRing(progress: .72, size: 64, strokeWidth: 8),
            const SizedBox(width: Insets.lg),
            // Renders as its settled value here: the golden disables
            // animations, which is the reduced-motion path this must honour.
            AnimatedCount(
              value: 2750,
              from: 0,
              formatter: (v) => '${v.round()} kcal',
              style: AppType.title1(),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoticeStates extends StatelessWidget {
  const _NoticeStates();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PosterNotice(
          icon: AppIcons.lockSimple,
          message: 'Your data is saved. Subscribe to keep training.',
          action: 'See plans',
          onAction: _nothing,
        ),
        _gap,
        PosterNotice(
          icon: AppIcons.cloudSlash,
          alert: true,
          message: 'Not saved to your account yet.',
          action: 'Try again',
          onAction: _nothing,
        ),
      ],
    );
  }
}

class _ObjectStates extends StatelessWidget {
  const _ObjectStates();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Wrestling', style: AppType.largeTitle()),
              Text('6 rounds, about 50 min',
                  style: AppType.callout(color: AppColors.textSecondary)),
            ],
          ),
        ),
        _gap,
        AppCard(
          onTap: _nothing,
          child: Text('Card you can press', style: AppType.headline()),
        ),
        _gap,
        AppCard(
          accent: AppColors.textPrimary,
          child: Text('Selected card', style: AppType.headline()),
        ),
        _gap,
        const Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Weight',
                value: '77.2',
                unit: 'kg',
                delta: '-0.4 this week',
                deltaIcon: AppIcons.trendDown,
                onTap: _nothing,
              ),
            ),
            SizedBox(width: Insets.md),
            PremiumBadge('Pro', icon: AppIcons.lockSimple),
          ],
        ),
      ],
    );
  }
}

/// The dialog and the snackbar as they look, without opening them.
class _MessageStates extends StatelessWidget {
  const _MessageStates();

  @override
  Widget build(BuildContext context) {
    final bar = Theme.of(context).snackBarTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AlertDialog(
          insetPadding: EdgeInsets.zero,
          title: const Text('Delete this weigh-in?'),
          content: const Text('Your trend is worked out again without it.'),
          actions: [
            TextButton(onPressed: _nothing, child: const Text('Keep it')),
            TextButton(
              onPressed: _nothing,
              style: TextButton.styleFrom(foregroundColor: AppColors.negative),
              child: const Text('Delete'),
            ),
          ],
        ),
        _gap,
        Material(
          color: bar.backgroundColor,
          shape: bar.shape,
          child: Padding(
            padding: const EdgeInsets.only(left: Insets.lg),
            child: Row(
              children: [
                Expanded(
                    child: Text('Oats added', style: bar.contentTextStyle)),
                TextButton(onPressed: _nothing, child: const Text('Undo')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyAndLoading extends StatelessWidget {
  const _EmptyAndLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmptyState(
          icon: AppIcons.bowlFood,
          title: 'Nothing logged today',
          message: 'Log your first meal and what is left shows up here.',
          actionLabel: 'Log food',
          onAction: _nothing,
        ),
        _gap,
        Skeleton(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox.line(width: 160),
              SizedBox(height: Insets.sm),
              SkeletonBox(height: 72),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarStates extends StatelessWidget {
  const _BarStates();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSurface(
          kind: GlassKind.nav,
          edge: GlassEdge.bottom,
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Text('Header over a list', style: AppType.title1()),
          ),
        ),
        _gap,
        GlassSurface(
          kind: GlassKind.sheet,
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Text('Bottom sheet', style: AppType.title1()),
          ),
        ),
        _gap,
        AppBottomNav(
          currentIndex: 1,
          onTap: (_) {},
          items: const [
            NavItem(AppIcons.house, 'Home', activeIcon: AppIconsFill.house),
            NavItem(AppIcons.barbell, 'Train',
                activeIcon: AppIconsFill.barbell),
            NavItem(AppIcons.forkKnife, 'Fuel',
                activeIcon: AppIconsFill.forkKnife),
            NavItem(AppIcons.user, 'Profile', activeIcon: AppIconsFill.user),
          ],
        ),
      ],
    );
  }
}

/// Last on the page: the golden test holds it down.
class _PressTarget extends StatelessWidget {
  const _PressTarget();

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: _nothing,
      child: AppCard(
        child: Text('Hold to see the pressed colour', style: AppType.body()),
      ),
    );
  }
}
