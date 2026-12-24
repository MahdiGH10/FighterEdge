import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';
import '../theme/app_icons.dart';

import '../features/edge_fuel/presentation/controllers/edge_fuel_controller.dart';
import '../features/edge_fuel/presentation/controllers/nutrition_mode_controller.dart';
import '../features/edge_fuel/presentation/widgets/nutrition_paused_view.dart';
import '../features/edge_fuel/presentation/screens/edge_fuel_setup_screen.dart';
import '../l10n/decimal_format.dart';
import '../l10n/gen/app_localizations.dart';
import '../models/weight_entry.dart';
import '../routing/app_navigation.dart';
import '../routing/app_router.dart';
import '../state/app_state.dart';
import '../theme/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../widgets/animated_count.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_text_field.dart';
import '../widgets/glass_sheet.dart';
import '../widgets/primary_button.dart';
import '../widgets/stat_card.dart';

class WeightTrackerScreen extends StatefulWidget {
  const WeightTrackerScreen({super.key});

  @override
  State<WeightTrackerScreen> createState() => _WeightTrackerScreenState();
}

class _WeightTrackerScreenState extends State<WeightTrackerScreen> {
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    if (!context.watch<NutritionModeController>().numbersVisible) {
      return NutritionPausedScreen(title: l.weightTrackerTitle);
    }
    final state = context.watch<AppState>();
    // The goal is the target weight the user set in EdgeFuel. There is no
    // other source of truth for it, so without one there is no goal to show.
    final goalKg = context.watch<EdgeFuelController>().draft?.targetWeightKg;
    final delta = state.weeklyDelta;

    return ScreenScaffold(
      title: l.weightTrackerTitle,
      showBack: true,
      body: Column(
        children: [
          Expanded(
            child: _WeightView(
              state: state,
              delta: delta,
              goalKg: goalKg,
              onEdit: (entry) => _editWeighIn(context, state, entry),
              onDelete: (entry) => _deleteWeighIn(context, state, entry),
            ),
          ),
          // Pinned like Fuel's Log food: the one crimson control, in reach.
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  Insets.lg, Insets.sm, Insets.lg, Insets.md),
              child: PrimaryButton(
                l.weightAddWeighIn,
                key: const ValueKey('weight-add'),
                icon: AppIcons.plus,
                expand: true,
                onPressed: () => _addWeighIn(context, state),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addWeighIn(BuildContext context, AppState state) async {
    final value = await _showWeighInSheet(context, state);
    if (value != null) {
      state.addWeight(DateTime.now(), state.weightToKg(value));
      AppHaptics.commit();
    }
  }

  Future<void> _editWeighIn(
      BuildContext context, AppState state, WeightEntry entry) async {
    final value = await _showWeighInSheet(context, state, initialKg: entry.kg);
    if (value != null) {
      state.updateWeight(entry, state.weightToKg(value));
      AppHaptics.commit();
    }
  }

  Future<void> _deleteWeighIn(
      BuildContext context, AppState state, WeightEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(L.of(dialogContext).weightDeleteWeighIn),
        content: Text(L.of(dialogContext).weightDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(L.of(dialogContext).commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(L.of(dialogContext).commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) state.deleteWeight(entry);
  }
}

/// The realistic weigh-in range, in kg. Same limits the onboarding form
/// enforces, so the tracker cannot be fed what setup would have refused.
const double _minWeighInKg = 35;
const double _maxWeighInKg = 220;

/// Opens the add / edit weigh-in sheet. Resolves to the weight as typed, in
/// the user's unit (the caller converts to kg), or null when dismissed.
Future<double?> _showWeighInSheet(
  BuildContext context,
  AppState state, {
  double? initialKg,
}) {
  return showGlassSheet<double>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _WeighInSheet(state: state, initialKg: initialKg),
  );
}

/// One weight field and a pinned Save. Owns its controller, so it is disposed
/// with the sheet, after the exit animation.
class _WeighInSheet extends StatefulWidget {
  final AppState state;
  final double? initialKg;
  const _WeighInSheet({required this.state, this.initialKg});

  @override
  State<_WeighInSheet> createState() => _WeighInSheetState();
}

class _WeighInSheetState extends State<_WeighInSheet> {
  final _controller = TextEditingController();
  String? _error;
  bool _prefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Localizations is not reachable until dependencies are wired up, so
    // the locale-formatted pre-fill happens here, not in initState; the
    // flag keeps a later dependency change from overwriting a typed edit.
    final s = widget.state;
    final initial = widget.initialKg ?? s.latestWeight;
    if (!_prefilled && initial != 0) {
      _prefilled = true;
      _controller.text = formatFixedDecimal(
          s.displayWeight(initial), Localizations.localeOf(context).toString());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final s = widget.state;
    final value = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    final kg = value == null ? null : s.weightToKg(value);
    if (kg == null || kg < _minWeighInKg || kg > _maxWeighInKg) {
      final lo = s.displayWeight(_minWeighInKg).round();
      final hi = s.displayWeight(_maxWeighInKg).round();
      setState(() =>
          _error = L.of(context).weightRangeError(lo, hi, s.weightUnitLabel));
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              Insets.xl, Insets.sm, Insets.xl, Insets.md),
          child: Column(
            key: const ValueKey('weigh-in-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.initialKg == null
                    ? l.weightAddWeighIn
                    : l.weightEditWeighIn,
                style: AppType.title1(),
              ),
              const SizedBox(height: Insets.lg),
              AppTextField(
                controller: _controller,
                label: l.weightFieldLabel,
                icon: AppIcons.scales,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  LengthLimitingTextInputFormatter(6),
                ],
                suffix: Padding(
                  padding: const EdgeInsets.only(right: Insets.md),
                  child: Center(
                    widthFactor: 1,
                    child: Text(widget.state.weightUnitLabel,
                        style: AppType.callout(
                            color: AppAccessibility.textSecondary(context))),
                  ),
                ),
                errorText: _error,
                multilineError: true,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: Insets.lg),
              PrimaryButton(
                l.commonSave,
                key: const ValueKey('weigh-in-save'),
                expand: true,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whether the latest change moved the weight closer to [goalKg]. With no
/// goal, or no change, nothing is "toward": the change then stays neutral
/// instead of being judged. [deltaKg] is latest minus previous.
bool weightMovedTowardGoal({
  required double latestKg,
  required double deltaKg,
  required double? goalKg,
}) {
  if (goalKg == null || deltaKg == 0) return false;
  final previousKg = latestKg - deltaKg;
  return (latestKg - goalKg).abs() < (previousKg - goalKg).abs();
}

/// Current weight, trend chart, and editable weigh-in history.
class _WeightView extends StatelessWidget {
  final AppState state;
  final double delta;
  final double? goalKg;
  final ValueChanged<WeightEntry> onEdit;
  final ValueChanged<WeightEntry> onDelete;
  const _WeightView({
    required this.state,
    required this.delta,
    required this.goalKg,
    required this.onEdit,
    required this.onDelete,
  });

  String _fmt(double kg, String locale) =>
      formatFixedDecimal(state.displayWeight(kg), locale);

  @override
  Widget build(BuildContext context) {
    // Read once: the getter is O(n) per call (audit P-4), and the history
    // list below used to call it twice per row inside its loop.
    final history = state.weightHistoryDesc;
    final locale = Localizations.localeOf(context).toString();
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          Insets.lg, Insets.none, Insets.lg, Insets.xxl),
      children: [
        Center(
          child: Column(
            children: [
              // The hero number shrinks to fit rather than overflowing at
              // large text sizes.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    if (state.latestWeight == 0)
                      Text('—', style: AppType.display())
                    else
                      // Counts when a new weigh-in lands; static otherwise.
                      AnimatedCount(
                        value: state.displayWeight(state.latestWeight),
                        formatter: (v) => formatFixedDecimal(v, locale),
                        style: AppType.display(),
                      ),
                    const SizedBox(width: Insets.xs),
                    Padding(
                      padding: const EdgeInsets.only(bottom: Insets.sm),
                      child: Text(state.weightUnitLabel,
                          style: AppType.body(
                              weight: FontWeight.w600,
                              color: AppColors.textMuted)),
                    ),
                  ],
                ),
              ),
              // A change needs something to compare with: at least two
              // weigh-ins, never a fabricated 0.0.
              if (state.weights.length >= 2) ...[
                const SizedBox(height: Insets.xs),
                // Neutral by default: a weight going up or down is not good
                // or bad in itself. Green only when the change moved toward
                // the goal the athlete set; never crimson.
                Builder(builder: (context) {
                  final toward = weightMovedTowardGoal(
                    latestKg: state.latestWeight,
                    deltaKg: delta,
                    goalKg: goalKg,
                  );
                  final color = toward
                      ? AppColors.positive
                      : AppAccessibility.textSecondary(context);
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                          delta == 0
                              ? AppIcons.minus
                              : delta < 0
                                  ? AppIcons.arrowDown
                                  : AppIcons.arrowUp,
                          size: IconSizes.small,
                          color: color),
                      const SizedBox(width: Insets.xs),
                      Flexible(
                        child: Text(
                            L.of(context).weightVsLast(
                                _fmt(delta.abs(), locale),
                                state.weightUnitLabel),
                            textAlign: TextAlign.center,
                            style: AppType.subhead(
                                weight: FontWeight.w600, color: color)),
                      ),
                    ],
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: Insets.xl),
        _StatPair(
          first: StatCard(
            label: L.of(context).weightSevenDayAvg,
            value: state.weights.isEmpty
                ? '—'
                : _fmt(state.sevenDayAverage, locale),
            unit: state.weightUnitLabel,
          ),
          second: _GoalCard(state: state, goalKg: goalKg),
        ),
        const SizedBox(height: Insets.xl),
        AppCard(
          child: SizedBox(
            height: LayoutTokens.weightChart,
            child: _WeightChart(state: state, goalKg: goalKg),
          ),
        ),
        if (history.isNotEmpty) ...[
          const SizedBox(height: Insets.xl),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (int i = 0; i < history.length; i++) ...[
                  if (i > 0)
                    const Divider(
                        height: 1, thickness: 1, color: AppColors.border),
                  _HistoryRow(
                    entry: history[i],
                    display: _fmt(history[i].kg, locale),
                    unit: state.weightUnitLabel,
                    onEdit: onEdit,
                    onDelete: onDelete,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _WeightChart extends StatelessWidget {
  final AppState state;
  final double? goalKg;
  const _WeightChart({required this.state, required this.goalKg});

  /// How many date labels fit under the plot without touching.
  ///
  /// At most four. Labels are spaced evenly, and the end labels are pulled
  /// inside the plot, so the usable span is the plot less one label width.
  /// A narrow phone at large text fits three or even two, where four
  /// printed over one another ("9/27" on "9/28").
  static int dateLabelCount(BuildContext context, double width, int entries) {
    final painter = TextPainter(
      text: TextSpan(text: '00/00', style: AppType.micro()),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final label = painter.width;
    painter.dispose();
    final plot = width - ChartTokens.valueAxis - label;
    final fit = (plot / (label + Insets.sm)).floor() + 1;
    return math.min(entries, fit.clamp(2, 4).toInt());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => _chart(context, constraints.maxWidth),
    );
  }

  Widget _chart(BuildContext context, double width) {
    final entries = state.weights;
    final goal = goalKg == null ? null : state.displayWeight(goalKg!);
    if (entries.length < 2) {
      return Center(
        child: Text(L.of(context).weightAddMore,
            style: AppType.subhead(color: AppAccessibility.textMuted(context))),
      );
    }
    final spots = <FlSpot>[
      for (int i = 0; i < entries.length; i++)
        FlSpot(i.toDouble(), state.displayWeight(entries[i].kg)),
    ];
    final values = [for (final spot in spots) spot.y, if (goal != null) goal];
    // Whole-number steps, with both ends on a step, so no two axis labels
    // land on top of each other (same fix as the fight-camp weight chart).
    final low = values.reduce(math.min) - 1;
    final high = values.reduce(math.max) + 1;
    final interval = math.max(1, ((high - low) / 4).ceil()).toDouble();
    final minY = (low / interval).floorToDouble() * interval;
    final maxY = (high / interval).ceilToDouble() * interval;
    final muted = AppAccessibility.textMuted(context);
    // A handful of evenly spaced labels regardless of how many weigh-ins
    // there are: "every other" still crowded three weeks of daily entries
    // into unreadable overlap, where a few widely spaced dates read fine.
    final labelCount = dateLabelCount(context, width, entries.length);
    final labelled = <int>{
      for (var k = 0; k < labelCount; k++)
        (k * (entries.length - 1) / math.max(1, labelCount - 1)).round(),
    };

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (_) => const FlLine(
              color: AppColors.border, strokeWidth: Insets.hairline),
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: ChartTokens.valueAxis,
              interval: interval,
              getTitlesWidget: (v, _) => Text(v.toStringAsFixed(0),
                  style: AppType.micro(color: muted)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              // Grows with the text size, so a 200% date label is not
              // clipped by a fixed-height strip.
              reservedSize:
                  MediaQuery.textScalerOf(context).scale(ChartTokens.dateAxis),
              interval: 1,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= entries.length || !labelled.contains(i)) {
                  return const SizedBox();
                }
                // Kept inside the chart, so the last date is never cut off
                // at the card's edge.
                return SideTitleWidget(
                  meta: meta,
                  space: Insets.xs,
                  fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                  child: Text(DateFormat('M/d').format(entries[i].date),
                      style: AppType.micro(color: muted)),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.2,
            color: AppColors.textPrimary,
            barWidth: ChartTokens.line,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                radius: ChartTokens.dot,
                color: AppColors.textPrimary,
                strokeWidth: 0,
              ),
            ),
          ),
        ],
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (goal != null)
              HorizontalLine(
                y: goal,
                color: AppColors.textSecondary,
                strokeWidth: ChartTokens.guide,
                dashArray: ChartTokens.dash,
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: AppType.micro(
                      weight: FontWeight.w700, color: AppColors.textSecondary),
                  labelResolver: (_) =>
                      L.of(context).weightChartGoal(goal.toStringAsFixed(0)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final WeightEntry entry;
  final String display;
  final String unit;
  final ValueChanged<WeightEntry> onEdit;
  final ValueChanged<WeightEntry> onDelete;
  const _HistoryRow({
    required this.entry,
    required this.display,
    required this.unit,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: Insets.lg, vertical: Insets.md + Insets.xxs),
      child: Row(
        children: [
          // The date takes the leftover space and wraps at large text; the
          // weight is short, so it keeps its size, flush right.
          Expanded(
            child: Text(DateFormat('MMM d, yyyy').format(entry.date),
                style: AppType.callout(
                    weight: FontWeight.w500, color: AppColors.textSecondary)),
          ),
          const SizedBox(width: Insets.md),
          Text('$display $unit',
              style: AppType.callout(weight: FontWeight.w700)),
          PopupMenuButton<String>(
            key: ValueKey('weight-actions-${entry.stableId}'),
            tooltip: L.of(context).weightWeighInActions,
            icon: const Icon(AppIcons.dotsThreeVertical),
            onSelected: (action) =>
                action == 'edit' ? onEdit(entry) : onDelete(entry),
            itemBuilder: (context) => [
              PopupMenuItem(
                  value: 'edit', child: Text(L.of(context).commonEdit)),
              PopupMenuItem(
                  value: 'delete', child: Text(L.of(context).commonDelete)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two stat cards side by side, or one above the other at large text, where
/// half a narrow screen breaks "EdgeFuel" mid-word.
class _StatPair extends StatelessWidget {
  final Widget first;
  final Widget second;
  const _StatPair({required this.first, required this.second});

  @override
  Widget build(BuildContext context) {
    if (AppAccessibility.isLargeText(context)) {
      return Column(
        children: [
          SizedBox(width: double.infinity, child: first),
          const SizedBox(height: Insets.md),
          SizedBox(width: double.infinity, child: second),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: first),
          const SizedBox(width: Insets.md),
          Expanded(child: second),
        ],
      ),
    );
  }
}

/// Distance to the EdgeFuel target weight — or, with no target set, the way
/// to set one rather than a made-up number.
class _GoalCard extends StatelessWidget {
  final AppState state;
  final double? goalKg;
  const _GoalCard({required this.state, required this.goalKg});

  @override
  Widget build(BuildContext context) {
    final goal = goalKg;
    if (goal == null || state.latestWeight == 0) {
      final l = L.of(context);
      return StatCard(
        label: l.weightGoalLabel,
        value: '—',
        delta: l.weightSetInFuel,
        deltaColor: AppAccessibility.textSecondary(context),
        deltaIcon: AppIcons.flag,
        onTap: () => AppNavigation.push(
          context,
          AppRoutes.fuelSetup,
          fallbackBuilder: (_) => const EdgeFuelSetupScreen(),
        ),
      );
    }
    final gap = state.latestWeight - goal;
    // Within a tenth of the unit counts as there; a scale is not that precise.
    final atGoal = state.displayWeight(gap.abs()) < 0.1;
    final unit = state.weightUnitLabel;
    final locale = Localizations.localeOf(context).toString();
    final l = L.of(context);
    return StatCard(
      label: l.weightGoalGap,
      value: formatFixedDecimal(state.displayWeight(gap.abs()), locale),
      unit: unit,
      delta: atGoal
          ? l.weightAtGoal
          : l.weightToGoal(
              formatFixedDecimal(state.displayWeight(goal), locale), unit),
      deltaColor:
          atGoal ? AppColors.positive : AppAccessibility.textSecondary(context),
      deltaIcon: atGoal ? AppIconsFill.checkCircle : AppIcons.flag,
    );
  }
}
