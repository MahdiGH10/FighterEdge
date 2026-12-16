import 'dart:convert';
import 'dart:io';

import 'package:fighter_edge/features/training_plan/domain/models/discipline.dart';
import 'package:fighter_edge/features/training_plan/domain/models/experience_level.dart';
import 'package:fighter_edge/features/training_plan/domain/models/intensity.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_kind.dart';
import 'package:fighter_edge/features/training_plan/domain/models/session_template.dart';
import 'package:fighter_edge/features/training_plan/domain/models/training_phase.dart';
import 'package:fighter_edge/features/training_plan/domain/rules/template_selection.dart';
import 'package:fighter_edge/features/training_plan/domain/templates/generic_template_set.dart';
import 'package:fighter_edge/features/training_plan/domain/validation/template_validation.dart';
import 'package:fighter_edge/features/training_plan/presentation/session_cue_labels.dart';
import 'package:fighter_edge/l10n/gen/app_localizations.dart';
import 'package:fighter_edge/training/drills/drill_catalog.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _templates = GenericTemplateSet.instance.templates;

Iterable<SessionTemplate> _withBlocks() =>
    _templates.where((t) => t.kind != SessionKind.gymClass);

Set<String> _allCueKeys() => {
      for (final t in _templates)
        for (final b in t.blocks) ...b.cueKeys,
    };

void main() {
  test('passes the content checks', () {
    expect(TemplateSetValidator.validate(GenericTemplateSet.instance), isEmpty);
  });

  test('the header is honest: a coach reviews it, there are no energy values',
      () {
    final source = File(
      'lib/features/training_plan/domain/templates/generic_template_set.dart',
    ).readAsStringSync();
    expect(source, isNot(contains('LAUNCH PLACEHOLDER')));
    expect(source, contains('COACH SHOULD REVIEW'));
    for (final t in _templates) {
      expect(t.energyMet, isNull, reason: t.id);
    }
  });

  group('lengths', () {
    test('every session adds up to its band, give or take two minutes', () {
      for (final t in _withBlocks()) {
        expect(
          t.totalBlockMinutes,
          closeTo(t.estimatedMinutes, 2),
          reason: t.id,
        );
        final expected = t.kind == SessionKind.recovery
            ? 30
            : t.levels.contains(ExperienceLevel.beginner)
                ? 45
                : t.levels.contains(ExperienceLevel.intermediate)
                    ? 60
                    : 75;
        expect(t.estimatedMinutes, expected, reason: t.id);
      }
    });

    test('every level band has a template for every kind and intensity', () {
      for (final level in ExperienceLevel.values) {
        for (final (kind, intensity) in const [
          (SessionKind.skill, Intensity.moderate),
          (SessionKind.conditioning, Intensity.moderate),
          (SessionKind.conditioning, Intensity.hard),
          (SessionKind.strength, Intensity.moderate),
          (SessionKind.strength, Intensity.hard),
        ]) {
          expect(
            _templates.any(
              (t) =>
                  t.kind == kind &&
                  t.intensity == intensity &&
                  t.levels.contains(level),
            ),
            isTrue,
            reason: '$level $kind $intensity',
          );
        }
      }
    });
  });

  group('structure', () {
    test(
        'every training session opens with a warm-up and ends with a '
        'cool-down of at least five minutes', () {
      for (final t
          in _withBlocks().where((t) => t.kind != SessionKind.recovery)) {
        expect(t.blocks.first.kind, BlockKind.warmUp, reason: t.id);
        expect(t.blocks.last.kind, BlockKind.coolDown, reason: t.id);
        expect(t.blocks.last.minutes, greaterThanOrEqualTo(5), reason: t.id);
      }
    });

    test('skill: drill rounds of 3:00 work and 1:00 rest, drills cycled', () {
      final skill = _templates.where((t) => t.kind == SessionKind.skill);
      // Six disciplines and the fallback, three bands each.
      expect(skill, hasLength(7 * 3));
      for (final t in skill) {
        final rounds = t.blocks.singleWhere(
          (b) => b.kind == BlockKind.drillRounds,
        );
        expect(rounds.workSec, 180, reason: t.id);
        expect(rounds.restSec, 60, reason: t.id);
        expect(rounds.drillIds, isNotEmpty, reason: t.id);
        // Every drill is used at least once.
        expect(rounds.rounds, greaterThanOrEqualTo(rounds.drillIds.length));
      }
      // More rounds as the session gets longer.
      int roundsOf(int minutes) => skill
          .where((t) => t.estimatedMinutes == minutes)
          .map((t) => t.blocks.firstWhere((b) => b.isRounds).rounds!)
          .toSet()
          .single;
      expect([roundsOf(45), roundsOf(60), roundsOf(75)], [6, 8, 10]);
    });

    test('only the 60 and 75 minute skill sessions have a finisher', () {
      for (final t in _templates.where((t) => t.kind == SessionKind.skill)) {
        final hasFinisher =
            t.blocks.any((b) => b.kind == BlockKind.conditioning);
        expect(hasFinisher, t.estimatedMinutes > 45, reason: t.id);
      }
    });

    test('conditioning: fight-pace rounds 3:00/1:00, hard intervals 2:00/1:00',
        () {
      for (final t
          in _templates.where((t) => t.kind == SessionKind.conditioning)) {
        final rounds = t.blocks.firstWhere((b) => b.isRounds);
        expect(rounds.restSec, 60, reason: t.id);
        expect(
          rounds.workSec,
          t.intensity == Intensity.hard ? 120 : 180,
          reason: t.id,
        );
        expect(rounds.cueKeys, isNotEmpty, reason: t.id);
      }
    });

    test('strength: a circuit of six exercises, 40/20 moderate and 45/15 hard',
        () {
      for (final t in _templates.where((t) => t.kind == SessionKind.strength)) {
        final circuit =
            t.blocks.firstWhere((b) => b.kind == BlockKind.strength);
        expect(circuit.cueKeys, hasLength(6), reason: t.id);
        expect(circuit.rounds! % 6, 0, reason: '${t.id} ends on a full lap');
        expect(circuit.workSec, t.intensity == Intensity.hard ? 45 : 40);
        expect(circuit.restSec, t.intensity == Intensity.hard ? 15 : 20);
        expect(circuit.workSec! + circuit.restSec!, 60);
      }
    });

    test('recovery: easy cardio 10, mobility 15, breathing 5', () {
      final recovery = _templates.singleWhere(
        (t) => t.kind == SessionKind.recovery,
      );
      expect(recovery.intensity, Intensity.light);
      expect([
        for (final b in recovery.blocks) b.kind
      ], [
        BlockKind.easyCardio,
        BlockKind.mobility,
        BlockKind.breathing,
      ]);
      expect([for (final b in recovery.blocks) b.minutes], [10, 15, 5]);
    });

    test('a gym class has no blocks', () {
      final gym = _templates.singleWhere((t) => t.kind == SessionKind.gymClass);
      expect(gym.blocks, isEmpty);
    });

    test('every other session has content to follow', () {
      for (final t in _withBlocks()) {
        for (final b in t.blocks) {
          final hasContent = b.drillIds.isNotEmpty || b.cueKeys.isNotEmpty;
          expect(hasContent, isTrue, reason: '${t.id} ${b.kind}');
        }
      }
    });
  });

  group('drills', () {
    test('every drill id is in the catalog', () {
      final ids = {for (final d in DrillCatalog.all) d.id};
      for (final t in _templates) {
        for (final b in t.blocks) {
          for (final id in b.drillIds) {
            expect(ids, contains(id), reason: '${t.id} uses $id');
          }
        }
      }
      for (final list in [
        ...GenericTemplateSet.drillsByDiscipline.values,
        GenericTemplateSet.fallbackDrills,
      ]) {
        for (final id in list) {
          expect(DrillCatalog.byId(id), isNotNull, reason: id);
        }
      }
    });

    test('each discipline drills its own list', () {
      expect(GenericTemplateSet.drillsByDiscipline, {
        Discipline.boxing: [
          'jab',
          'one_two',
          'lead_hook',
          'slip_counter',
          'pivot_angle',
        ],
        Discipline.kickboxing: [
          'jab',
          'one_two',
          'round_kick',
          'low_kick_check',
          'teep',
        ],
        Discipline.muayThai: [
          'teep',
          'round_kick',
          'low_kick_check',
          'plum_knees',
          'one_two',
        ],
        Discipline.mma: [
          'one_two',
          'stance_level_change',
          'double_leg',
          'sprawl',
          'technical_standup',
        ],
        Discipline.wrestling: [
          'stance_level_change',
          'double_leg',
          'sprawl',
          'pummeling',
          'technical_standup',
        ],
        Discipline.bjj: [
          'shrimp',
          'closed_guard_posture',
          'mount_escape',
          'technical_standup',
        ],
      });
      expect(
        GenericTemplateSet.fallbackDrills,
        GenericTemplateSet.drillsByDiscipline[Discipline.mma],
      );
    });

    test('selection gives a discipline its own session, none gets the mix', () {
      for (final discipline in [...Discipline.values, null]) {
        final choice = selectTemplate(
          templates: GenericTemplateSet.instance,
          kind: SessionKind.skill,
          discipline: discipline,
          level: ExperienceLevel.intermediate,
          phase: TrainingPhase.build,
          intensity: Intensity.moderate,
          rotationIndex: 0,
        );
        final template = choice.template!;
        expect(template.discipline, discipline, reason: '$discipline');
        final drills = template.blocks
            .firstWhere((b) => b.kind == BlockKind.drillRounds)
            .drillIds;
        expect(
          drills,
          discipline == null
              ? GenericTemplateSet.fallbackDrills
              : GenericTemplateSet.drillsByDiscipline[discipline],
        );
      }
    });

    test('sparring slots still plan as skill sessions, now with content', () {
      final choice = selectTemplate(
        templates: GenericTemplateSet.instance,
        kind: SessionKind.sparring,
        discipline: Discipline.boxing,
        level: ExperienceLevel.advanced,
        phase: TrainingPhase.build,
        intensity: Intensity.hard,
        rotationIndex: 0,
      );
      expect(choice.kind, SessionKind.skill);
      expect(choice.template!.blocks.length, greaterThan(1));
    });
  });

  group('cues', () {
    final en = lookupL(const Locale('en'));
    final de = lookupL(const Locale('de'));

    test('every cue key has English and German text', () {
      final keys = _allCueKeys();
      expect(keys, isNotEmpty);
      for (final key in keys) {
        final english = SessionCueLabels.text(en, key);
        final german = SessionCueLabels.text(de, key);
        expect(english, isNotNull, reason: 'EN $key');
        expect(german, isNotNull, reason: 'DE $key');
        expect(german, isNot(english), reason: 'DE $key is not translated');
        for (final text in [english!, german!]) {
          final parsed = SessionCueText.parse(text);
          expect(parsed.title, isNotEmpty, reason: key);
          expect(parsed.body, isNotEmpty, reason: '$key has no instructions');
        }
      }
    });

    test('the keys are in both ARB files', () {
      Map<String, dynamic> arb(String name) =>
          jsonDecode(File('lib/l10n/$name.arb').readAsStringSync())
              as Map<String, dynamic>;
      final english = arb('app_en');
      final german = arb('app_de');
      for (final key in _allCueKeys()) {
        expect(english, contains(key));
        expect(german, contains(key));
      }
    });

    test('there is no cue text that no session uses', () {
      final source = File('lib/l10n/app_en.arb').readAsStringSync();
      final defined = RegExp(r'^\s*"(cue[A-Za-z]+)"', multiLine: true)
          .allMatches(source)
          .map((m) => m.group(1)!)
          .toSet();
      expect(defined, _allCueKeys());
    });

    test('strength cues ask for no max lifts, neck work or jumping', () {
      for (final key
          in _allCueKeys().where((k) => k.startsWith('cueStrength'))) {
        final text = SessionCueLabels.text(en, key)!.toLowerCase();
        for (final banned in [
          'max',
          'neck',
          'jump',
          'plyo',
          'bounce',
          'one rep'
        ]) {
          expect(text, isNot(contains(banned)), reason: key);
        }
      }
    });

    test('a key from a later set has no text rather than a wrong one', () {
      expect(SessionCueLabels.text(en, 'cueFromTheFuture'), isNull);
    });

    test('a cue splits into title and instructions', () {
      final cue = SessionCueText.parse('Plank: Hold it: tight.');
      expect(cue.title, 'Plank');
      expect(cue.body, 'Hold it: tight.');
      expect(SessionCueText.parse('Plank').body, isEmpty);
    });
  });
}
