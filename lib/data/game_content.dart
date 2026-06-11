import '../models/realm.dart';
import '../models/technique.dart';

const List<Technique> techniques = <Technique>[
  Technique(
    id: 'slow_breath',
    name: 'Respiro Lento',
    description: 'Ogni respiro guida nuovo Qi nel Dantian.',
    baseCost: 10,
    costMultiplier: 1.18,
    effect: TechniqueEffect.flatQiProduction,
    effectValue: 1,
    effectLabel: '+1 Qi/sec',
  ),
  Technique(
    id: 'rooted_posture',
    name: 'Postura Radicata',
    description: 'Il corpo diventa un vaso piu ampio e quieto.',
    baseCost: 25,
    costMultiplier: 1.18,
    effect: TechniqueEffect.qiCapacity,
    effectValue: 25,
    effectLabel: '+25 capacita Qi',
  ),
  Technique(
    id: 'calm_dantian',
    name: 'Dantian Calmo',
    description: 'L energia si raccoglie senza disperdersi.',
    baseCost: 100,
    costMultiplier: 1.35,
    effect: TechniqueEffect.productionMultiplier,
    effectValue: .02,
    effectLabel: '+2% produzione',
  ),
  Technique(
    id: 'mountain_silence',
    name: 'Silenzio della Montagna',
    description: 'Anche lontano, la pratica continua.',
    baseCost: 250,
    costMultiplier: 1.35,
    effect: TechniqueEffect.offlineCapacity,
    effectValue: .02,
    effectLabel: '+2% ratio offline',
  ),
  Technique(
    id: 'subtle_meridians',
    name: 'Meridiani Sottili',
    description: 'Le soglie interiori cedono con dolcezza.',
    baseCost: 500,
    costMultiplier: 1.35,
    effect: TechniqueEffect.breakthroughChance,
    effectValue: 1,
    effectLabel: '+1% breakthrough',
  ),
];

const List<Realm> realms = <Realm>[
  Realm(
    name: 'Corpo Mortale',
    description: 'Il primo respiro rompe il sonno della forma.',
  ),
  Realm(
    name: 'Respiro Interno',
    description: 'Yin e Yang iniziano a rispondere alla tua pratica.',
  ),
  Realm(
    name: 'Dantian Risvegliato',
    description: 'Uno stagno luminoso riposa sotto l ombelico.',
  ),
  Realm(
    name: 'Fondazione del Dao',
    description: 'La volontà si ancora al principio sottile della Via.',
  ),
  Realm(
    name: 'Nucleo Dorato',
    description: 'Il Qi si condensa in una stella silenziosa nel corpo.',
  ),
  Realm(
    name: 'Anima Nascente',
    description: 'Una coscienza luminosa apre gli occhi oltre la carne.',
  ),
  Realm(
    name: 'Vuoto Profondo',
    description: 'La forma impara a riposare dentro l assenza.',
  ),
  Realm(
    name: 'Ascensione Celeste',
    description: 'Il respiro umano sfiora le soglie del cielo.',
  ),
];

const List<BreakthroughRequirement> breakthroughs = <BreakthroughRequirement>[
  BreakthroughRequirement(qi: 100, stability: 20, harmony: 50),
  BreakthroughRequirement(qi: 300, stability: 25, harmony: 55),
  BreakthroughRequirement(qi: 800, stability: 35, harmony: 60),
  BreakthroughRequirement(qi: 1500, stability: 40, harmony: 65),
  BreakthroughRequirement(qi: 3000, stability: 45, harmony: 70),
  BreakthroughRequirement(qi: 6000, stability: 55, harmony: 75),
  BreakthroughRequirement(qi: 10000, stability: 65, harmony: 80),
  BreakthroughRequirement(qi: 18000, stability: 75, harmony: 85),
];
