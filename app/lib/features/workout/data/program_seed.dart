// Program templates (content_version 1). Each template is a rotation of
// day types; the engine fills 2–6 days for gym, home or bodyweight.
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/domain/workout_models.dart';

const MovementPattern _sq = MovementPattern.squat;
const MovementPattern _hi = MovementPattern.hinge;
const MovementPattern _lu = MovementPattern.lunge;
const MovementPattern _hp = MovementPattern.horizontalPush;
const MovementPattern _vp = MovementPattern.verticalPush;
const MovementPattern _hr = MovementPattern.horizontalPull;
const MovementPattern _vr = MovementPattern.verticalPull;
const MovementPattern _is = MovementPattern.isolation;
const MovementPattern _co = MovementPattern.core;
const MovementPattern _ca = MovementPattern.carry;
const MovementPattern _cd = MovementPattern.conditioning;
const MovementPattern _mo = MovementPattern.mobility;

// Day types shared by several templates.

const _fullA = DayTemplate(
  key: 'full_a',
  focus: 'Full body A',
  heavy: {Muscle.quads, Muscle.chest},
  slots: [
    Slot('a_squat', _sq, priority: 1),
    Slot('a_push', _hp, priority: 1),
    Slot('a_pull', _hr),
    Slot('a_hinge', _hi, muscles: {Muscle.glutes}, priority: 3),
    Slot('a_core', _co, priority: 3),
    Slot('a_arms', _is, muscles: {Muscle.biceps}, priority: 4),
  ],
);

const _fullB = DayTemplate(
  key: 'full_b',
  focus: 'Full body B',
  heavy: {Muscle.hamstrings, Muscle.back},
  slots: [
    Slot('b_hinge', _hi, muscles: {Muscle.hamstrings}, priority: 1),
    Slot('b_vpull', _vr, priority: 1),
    Slot('b_vpush', _vp),
    Slot('b_lunge', _lu, priority: 3),
    Slot('b_core', _co, priority: 3),
    Slot('b_arms', _is, muscles: {Muscle.triceps}, priority: 4),
  ],
);

const _fullC = DayTemplate(
  key: 'full_c',
  focus: 'Full body C',
  heavy: {Muscle.glutes, Muscle.lats},
  slots: [
    Slot('c_lunge', _lu, priority: 1),
    Slot('c_row', _hr, priority: 1),
    Slot('c_push', _hp),
    Slot('c_bridge', _hi, muscles: {Muscle.glutes}, priority: 3),
    Slot('c_carry', _ca, priority: 3),
    Slot(
      'c_delts',
      _is,
      muscles: {Muscle.shoulders, Muscle.rearDelts},
      priority: 4,
    ),
  ],
);

const _upper = DayTemplate(
  key: 'upper',
  focus: 'Upper body',
  heavy: {Muscle.chest, Muscle.back},
  slots: [
    Slot('u_push', _hp, priority: 1),
    Slot('u_row', _hr, priority: 1),
    Slot('u_vpush', _vp),
    Slot('u_vpull', _vr),
    Slot('u_biceps', _is, muscles: {Muscle.biceps}, priority: 3),
    Slot('u_triceps', _is, muscles: {Muscle.triceps}, priority: 3),
    Slot(
      'u_delts',
      _is,
      muscles: {Muscle.shoulders, Muscle.rearDelts},
      priority: 4,
    ),
  ],
);

const _lower = DayTemplate(
  key: 'lower',
  focus: 'Lower body',
  heavy: {Muscle.quads, Muscle.hamstrings, Muscle.glutes},
  slots: [
    Slot('l_squat', _sq, priority: 1),
    Slot('l_hinge', _hi, muscles: {Muscle.hamstrings}, priority: 1),
    Slot('l_lunge', _lu),
    Slot('l_glutes', _hi, muscles: {Muscle.glutes}, priority: 3),
    Slot('l_calves', _is, muscles: {Muscle.calves}, priority: 3),
    Slot('l_core', _co, priority: 4),
  ],
);

const _push = DayTemplate(
  key: 'push',
  focus: 'Push: chest, shoulders, triceps',
  heavy: {Muscle.chest, Muscle.shoulders, Muscle.triceps},
  slots: [
    Slot('p_press', _hp, priority: 1),
    Slot('p_ohp', _vp, priority: 1),
    Slot('p_incline', _hp, muscles: {Muscle.chest}),
    Slot('p_lateral', _is, muscles: {Muscle.shoulders}, priority: 3),
    Slot('p_triceps', _is, muscles: {Muscle.triceps}, priority: 3),
    Slot('p_core', _co, priority: 4),
  ],
);

const _pull = DayTemplate(
  key: 'pull',
  focus: 'Pull: back, biceps',
  heavy: {Muscle.back, Muscle.lats, Muscle.biceps},
  slots: [
    Slot('q_vpull', _vr, priority: 1),
    Slot('q_row', _hr, priority: 1),
    Slot('q_row2', _hr, muscles: {Muscle.rearDelts, Muscle.back}),
    Slot('q_biceps', _is, muscles: {Muscle.biceps}, priority: 3),
    Slot('q_rear', _is, muscles: {Muscle.rearDelts}, priority: 3),
    Slot('q_carry', _ca, priority: 4),
  ],
);

const _legs = DayTemplate(
  key: 'legs',
  focus: 'Legs and core',
  heavy: {Muscle.quads, Muscle.hamstrings, Muscle.glutes},
  slots: [
    Slot('g_squat', _sq, priority: 1),
    Slot('g_hinge', _hi, muscles: {Muscle.hamstrings}, priority: 1),
    Slot('g_lunge', _lu),
    Slot(
      'g_quads',
      _is,
      muscles: {Muscle.quads, Muscle.hamstrings},
      priority: 3,
    ),
    Slot('g_calves', _is, muscles: {Muscle.calves}, priority: 3),
    Slot('g_core', _co, priority: 3),
  ],
);

const _circuitA = DayTemplate(
  key: 'circuit_a',
  focus: 'Full-body circuit',
  heavy: {Muscle.quads},
  slots: [
    Slot('ca_squat', _sq, priority: 1),
    Slot('ca_push', _hp, priority: 1),
    Slot('ca_row', _hr),
    Slot('ca_cardio', _cd),
    Slot('ca_core', _co, priority: 3),
    Slot('ca_cardio2', _cd, priority: 4),
  ],
);

const _circuitB = DayTemplate(
  key: 'circuit_b',
  focus: 'Lower-body circuit',
  heavy: {Muscle.glutes, Muscle.hamstrings},
  slots: [
    Slot('cb_hinge', _hi, priority: 1),
    Slot('cb_lunge', _lu, priority: 1),
    Slot('cb_vpush', _vp),
    Slot('cb_cardio', _cd),
    Slot('cb_core', _co, priority: 3),
    Slot('cb_carry', _ca, priority: 4),
  ],
);

const _cardio = DayTemplate(
  key: 'cardio',
  focus: 'Conditioning',
  heavy: {},
  slots: [
    Slot('cd_1', _cd, priority: 1),
    Slot('cd_2', _cd, priority: 1),
    Slot('cd_core', _co),
    Slot('cd_3', _cd),
    Slot('cd_mob', _mo, priority: 3),
  ],
);

const _gluteDay = DayTemplate(
  key: 'glutes',
  focus: 'Glutes and hamstrings',
  heavy: {Muscle.glutes, Muscle.hamstrings},
  slots: [
    Slot('gl_thrust', _hi, muscles: {Muscle.glutes}, priority: 1),
    Slot('gl_rdl', _hi, muscles: {Muscle.hamstrings}, priority: 1),
    Slot('gl_lunge', _lu),
    Slot('gl_abduct', _is, muscles: {Muscle.glutes}, priority: 3),
    Slot('gl_curl', _is, muscles: {Muscle.hamstrings}, priority: 3),
    Slot('gl_core', _co, priority: 4),
  ],
);

const _quadDay = DayTemplate(
  key: 'quads',
  focus: 'Quads and glutes',
  heavy: {Muscle.quads, Muscle.glutes},
  slots: [
    Slot('qd_squat', _sq, priority: 1),
    Slot('qd_split', _lu, priority: 1),
    Slot('qd_bridge', _hi, muscles: {Muscle.glutes}),
    Slot('qd_ext', _is, muscles: {Muscle.quads, Muscle.glutes}, priority: 3),
    Slot('qd_calves', _is, muscles: {Muscle.calves}, priority: 4),
    Slot('qd_core', _co, priority: 3),
  ],
);

const _upperTone = DayTemplate(
  key: 'upper_tone',
  focus: 'Upper body and core',
  heavy: {Muscle.back, Muscle.shoulders},
  slots: [
    Slot('ut_row', _hr, priority: 1),
    Slot('ut_push', _hp, priority: 1),
    Slot('ut_vpull', _vr),
    Slot('ut_vpush', _vp),
    Slot(
      'ut_delts',
      _is,
      muscles: {Muscle.shoulders, Muscle.rearDelts},
      priority: 3,
    ),
    Slot('ut_core', _co, priority: 3),
    Slot('ut_arms', _is, muscles: {Muscle.triceps, Muscle.biceps}, priority: 4),
  ],
);

const _lowerTone = DayTemplate(
  key: 'lower_tone',
  focus: 'Lower body and core',
  heavy: {Muscle.glutes, Muscle.quads},
  slots: [
    Slot('lt_squat', _sq, priority: 1),
    Slot('lt_hinge', _hi, priority: 1),
    Slot('lt_lunge', _lu),
    Slot('lt_glutes', _is, muscles: {Muscle.glutes}, priority: 3),
    Slot('lt_core', _co, priority: 3),
    Slot('lt_cardio', _cd, priority: 4),
  ],
);

const _mobilityA = DayTemplate(
  key: 'mobility_a',
  focus: 'Mobility and core',
  heavy: {},
  slots: [
    Slot('ma_1', _mo, priority: 1),
    Slot('ma_2', _mo, priority: 1),
    Slot('ma_core', _co, priority: 1),
    Slot('ma_3', _mo),
    Slot('ma_core2', _co),
    Slot('ma_4', _mo, priority: 3),
  ],
);

const _mobilityB = DayTemplate(
  key: 'mobility_b',
  focus: 'Mobility and gentle strength',
  heavy: {},
  slots: [
    Slot('mb_1', _mo, priority: 1),
    Slot('mb_bridge', _hi, muscles: {Muscle.glutes}, priority: 1),
    Slot('mb_2', _mo),
    Slot('mb_row', _hr),
    Slot('mb_core', _co),
    Slot('mb_3', _mo, priority: 3),
  ],
);

const programTemplates = <ProgramTemplate>[
  ProgramTemplate(
    id: 'full_body_strength',
    name: 'Full-Body Strength',
    description:
        'Three full-body sessions that train every muscle with big '
        'compound lifts. The best start for most people.',
    goals: {
      Goal.strength,
      Goal.muscleBuilding,
      Goal.generalFitness,
      Goal.weightLoss,
      Goal.fatLoss,
      Goal.healthyLifestyle,
    },
    minDays: 2,
    maxDays: 4,
    rotation: [_fullA, _fullB, _fullC],
    priority: 1,
    preferredDays: (2, 3),
  ),
  ProgramTemplate(
    id: 'upper_lower',
    name: 'Upper / Lower',
    description:
        'Alternates upper- and lower-body days, so each muscle gets two '
        'quality sessions a week with recovery in between.',
    goals: {Goal.muscleBuilding, Goal.strength, Goal.generalFitness},
    minDays: 4,
    maxDays: 6,
    rotation: [_upper, _lower],
    priority: 3,
    preferredDays: (4, 6),
  ),
  ProgramTemplate(
    id: 'ppl',
    name: 'Push / Pull / Legs',
    description:
        'Classic bodybuilding split for experienced lifters: push, pull and '
        'leg days with plenty of volume.',
    goals: {Goal.muscleBuilding, Goal.strength},
    minDays: 3,
    maxDays: 6,
    experienceMin: Experience.intermediate,
    rotation: [_push, _pull, _legs],
    featuredFor: {'men'},
    priority: 2,
    preferredDays: (5, 6),
  ),
  ProgramTemplate(
    id: 'fat_loss_conditioning',
    name: 'Fat-Loss Circuits',
    description:
        'Strength circuits mixed with conditioning to keep muscle while '
        'burning more energy.',
    goals: {Goal.fatLoss, Goal.weightLoss, Goal.endurance},
    minDays: 2,
    maxDays: 5,
    rotation: [_circuitA, _cardio, _circuitB],
    priority: 2,
    preferredDays: (2, 4),
  ),
  ProgramTemplate(
    id: 'lower_glute',
    name: 'Lower Body and Glute Focus',
    description: 'Extra glute and leg work with balanced upper-body days.',
    goals: {Goal.muscleBuilding, Goal.fatLoss, Goal.strength},
    minDays: 3,
    maxDays: 5,
    experienceMin: Experience.intermediate,
    rotation: [_gluteDay, _upperTone, _quadDay],
    featuredFor: {'women'},
    priority: 3,
  ),
  ProgramTemplate(
    id: 'upper_lower_toning',
    name: 'Upper / Lower Toning',
    description:
        'Moderate weights and higher reps across upper and lower days, '
        'with core work every session.',
    goals: {Goal.generalFitness, Goal.fatLoss, Goal.healthyLifestyle},
    minDays: 2,
    maxDays: 5,
    rotation: [_upperTone, _lowerTone],
    featuredFor: {'women'},
    priority: 4,
    preferredDays: (2, 4),
  ),
  ProgramTemplate(
    id: 'core_mobility',
    name: 'Core and Mobility',
    description:
        'Gentle mobility flows and core strength for moving better and '
        'feeling less stiff.',
    goals: {Goal.flexibility, Goal.healthyLifestyle},
    minDays: 2,
    maxDays: 6,
    rotation: [_mobilityA, _mobilityB],
    priority: 4,
  ),
  ProgramTemplate(
    id: 'conditioning',
    name: 'Conditioning',
    description:
        'Intervals and strength-endurance circuits to build your engine.',
    goals: {Goal.endurance, Goal.generalFitness, Goal.weightLoss},
    minDays: 2,
    maxDays: 6,
    rotation: [_cardio, _circuitA],
  ),
];

final Map<String, ProgramTemplate> templateById = {
  for (final t in programTemplates) t.id: t,
};
