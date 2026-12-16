import '../models/discipline.dart';
import '../models/experience_level.dart';
import '../models/intensity.dart';
import '../models/session_kind.dart';
import '../models/session_template.dart';
import '../models/training_phase.dart';

/// The starter session set. A COACH SHOULD REVIEW IT BEFORE PUBLIC LAUNCH.
///
/// Standard starter structure written by the product team, not by a coach:
/// every session except a gym class is a warm-up, the main work as timed
/// rounds, an optional short finisher, and a cool-down. Skill sessions drill
/// five or so techniques of the athlete's discipline from the drill catalog
/// (one per round, in turn); conditioning and strength sessions give a cue
/// for every round; a recovery session is easy cardio, mobility and
/// breathing. Cue and title keys are l10n keys.
///
/// Lengths per level band are the proposal's session-length defaults
/// (decision 5: 45 / 60 / 75 minutes). The 30-minute recovery session is an
/// app default. No energy (MET) values are set: that is a dietitian decision.
///
/// Sparring slots have no template of their own yet: selection plans them as
/// skill sessions (see `selectTemplate`).
class GenericTemplateSet {
  GenericTemplateSet._();

  /// 2: the first set with real content. Version 1 was one empty timed block
  /// per session (ids `generic.*`). Planned weeks are generated from the
  /// inputs on every load, so an older stored plan picks this up by itself.
  static const int version = 2;

  /// Template ids start with this, so a session from the set of version 1
  /// (`generic.*`) is told apart from these.
  static const String idPrefix = 'starter2';

  static final TemplateSet instance = TemplateSet(
    version: version,
    templates: _build(),
  );

  static const Set<TrainingPhase> _allPhases = {
    TrainingPhase.general,
    TrainingPhase.build,
    TrainingPhase.peak,
    TrainingPhase.taper,
    TrainingPhase.weighIn,
    TrainingPhase.refuel,
    TrainingPhase.fightDay,
    TrainingPhase.postFight,
  };

  /// Level bands with their default length.
  static const _bands = <_Band>[
    _Band('beginner', {ExperienceLevel.beginner}, 45),
    _Band('intermediate', {ExperienceLevel.intermediate}, 60),
    _Band(
      'advanced',
      {ExperienceLevel.advanced, ExperienceLevel.competitor},
      75,
    ),
  ];

  /// The drills of each discipline, in the order the rounds cycle through
  /// them. Every id is in `DrillCatalog` (a test checks it).
  static const Map<Discipline, List<String>> drillsByDiscipline = {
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
  };

  /// For a skill session with no discipline.
  static const List<String> fallbackDrills = [
    'one_two',
    'stance_level_change',
    'double_leg',
    'sprawl',
    'technical_standup',
  ];

  static const _warmUpCues = ['cueWarmUpEasy', 'cueWarmUpMobility'];
  static const _coolDownCues = ['cueCoolDownWalk', 'cueCoolDownStretch'];
  static const _finisherCues = ['cueFinisherCore', 'cueFinisherForm'];
  static const _fightPaceCues = ['cueCondBag', 'cueCondShadow'];
  static const _intervalCues = [
    'cueIntervalSprawl',
    'cueIntervalBag',
    'cueIntervalShadow',
  ];

  /// One exercise per round; a lap is these six.
  static const _circuitCues = [
    'cueStrengthSquat',
    'cueStrengthPushUp',
    'cueStrengthRow',
    'cueStrengthHinge',
    'cueStrengthSplitSquat',
    'cueStrengthPlank',
  ];

  // Per band (beginner, intermediate, advanced): the rounds of the main
  // block, the minutes of the finisher (0 for none) and of the cool-down.
  // Every row adds up to the band's length with a 10 minute warm-up, and
  // the rounds count their rest.
  static const _skillRounds = [6, 8, 10];
  static const _skillFinisher = [0, 8, 12];
  static const _skillCoolDown = [11, 10, 13];

  static const _fightPaceRounds = [7, 8, 12];
  static const _fightPaceFinisher = [0, 8, 8];
  static const _fightPaceCoolDown = [7, 10, 9];

  static const _intervalRounds = [9, 12, 15];
  static const _intervalFinisher = [0, 6, 8];
  static const _intervalCoolDown = [8, 8, 12];

  static const _circuitRounds = [24, 30, 36];
  static const _circuitFinisher = [0, 8, 14];
  static const _circuitCoolDown = [11, 12, 15];

  static const int _warmUpMinutes = 10;

  static BlockTemplate _warmUp() => const BlockTemplate(
        kind: BlockKind.warmUp,
        minutes: _warmUpMinutes,
        cueKeys: _warmUpCues,
      );

  static BlockTemplate _coolDown(int minutes) => BlockTemplate(
        kind: BlockKind.coolDown,
        minutes: minutes,
        cueKeys: _coolDownCues,
      );

  /// A short core finisher, or nothing for 0 minutes.
  static List<BlockTemplate> _finisher(int minutes) => minutes == 0
      ? const []
      : [
          BlockTemplate(
            kind: BlockKind.conditioning,
            minutes: minutes,
            cueKeys: _finisherCues,
          ),
        ];

  static List<SessionTemplate> _build() {
    final templates = <SessionTemplate>[];

    void add({
      required String name,
      required SessionKind kind,
      Discipline? discipline,
      required Intensity intensity,
      required _Band band,
      required List<BlockTemplate> blocks,
    }) {
      templates.add(
        SessionTemplate(
          id: '$idPrefix.${kind.name}.$name.${band.name}.${intensity.name}',
          version: version,
          kind: kind,
          discipline: discipline,
          levels: band.levels,
          intensity: intensity,
          phases: _allPhases,
          titleKey: kind.fallbackTitleKey,
          estimatedMinutes: band.minutes,
          blocks: blocks,
        ),
      );
    }

    for (var i = 0; i < _bands.length; i++) {
      final band = _bands[i];

      // Skill: one set per discipline, plus one for no discipline.
      final skill = <(Discipline?, List<String>)>[
        for (final entry in drillsByDiscipline.entries)
          (entry.key, entry.value),
        (null, fallbackDrills),
      ];
      for (final (discipline, drills) in skill) {
        add(
          name: discipline?.name ?? 'any',
          kind: SessionKind.skill,
          discipline: discipline,
          intensity: Intensity.moderate,
          band: band,
          blocks: [
            _warmUp(),
            BlockTemplate(
              kind: BlockKind.drillRounds,
              rounds: _skillRounds[i],
              workSec: 180,
              restSec: 60,
              drillIds: drills,
            ),
            ..._finisher(_skillFinisher[i]),
            _coolDown(_skillCoolDown[i]),
          ],
        );
      }

      add(
        name: 'any',
        kind: SessionKind.conditioning,
        intensity: Intensity.moderate,
        band: band,
        blocks: [
          _warmUp(),
          BlockTemplate(
            kind: BlockKind.conditioning,
            rounds: _fightPaceRounds[i],
            workSec: 180,
            restSec: 60,
            cueKeys: _fightPaceCues,
          ),
          ..._finisher(_fightPaceFinisher[i]),
          _coolDown(_fightPaceCoolDown[i]),
        ],
      );
      add(
        name: 'any',
        kind: SessionKind.conditioning,
        intensity: Intensity.hard,
        band: band,
        blocks: [
          _warmUp(),
          BlockTemplate(
            kind: BlockKind.conditioning,
            rounds: _intervalRounds[i],
            workSec: 120,
            restSec: 60,
            cueKeys: _intervalCues,
          ),
          ..._finisher(_intervalFinisher[i]),
          _coolDown(_intervalCoolDown[i]),
        ],
      );

      for (final (intensity, work, rest) in const [
        (Intensity.moderate, 40, 20),
        (Intensity.hard, 45, 15),
      ]) {
        add(
          name: 'any',
          kind: SessionKind.strength,
          intensity: intensity,
          band: band,
          blocks: [
            _warmUp(),
            BlockTemplate(
              kind: BlockKind.strength,
              rounds: _circuitRounds[i],
              workSec: work,
              restSec: rest,
              cueKeys: _circuitCues,
            ),
            ..._finisher(_circuitFinisher[i]),
            _coolDown(_circuitCoolDown[i]),
          ],
        );
      }
    }

    templates
      ..add(
        SessionTemplate(
          id: '$idPrefix.recovery.all.light',
          version: version,
          kind: SessionKind.recovery,
          levels: ExperienceLevel.values.toSet(),
          intensity: Intensity.light,
          phases: _allPhases,
          titleKey: SessionKind.recovery.fallbackTitleKey,
          estimatedMinutes: 30,
          blocks: const [
            BlockTemplate(
              kind: BlockKind.easyCardio,
              minutes: 10,
              cueKeys: ['cueRecoveryCardio'],
            ),
            BlockTemplate(
              kind: BlockKind.mobility,
              minutes: 15,
              cueKeys: ['cueRecoveryHips', 'cueRecoveryShoulders'],
            ),
            BlockTemplate(
              kind: BlockKind.breathing,
              minutes: 5,
              cueKeys: ['cueRecoveryBreathing'],
            ),
          ],
        ),
      )
      ..add(
        SessionTemplate(
          id: '$idPrefix.gymClass.all.moderate',
          version: version,
          kind: SessionKind.gymClass,
          levels: ExperienceLevel.values.toSet(),
          intensity: Intensity.moderate,
          phases: _allPhases,
          titleKey: SessionKind.gymClass.fallbackTitleKey,
          estimatedMinutes: 60,
        ),
      );
    return List.unmodifiable(templates);
  }
}

class _Band {
  const _Band(this.name, this.levels, this.minutes);

  final String name;
  final Set<ExperienceLevel> levels;
  final int minutes;
}
