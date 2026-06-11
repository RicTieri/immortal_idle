import '../models/cultivation_path.dart';

const cultivationPaths = <CultivationPath>[
  CultivationPath(
    id: 'knowledge',
    name: 'Via del Sapere',
    description: 'Studio strutturato, materie e apprendimento teorico.',
    symbol: '知',
    sortOrder: 0,
  ),
  CultivationPath(
    id: 'world',
    name: 'Via del Mondo',
    description: 'Cultura generale, storia, arte e civiltà.',
    symbol: '界',
    sortOrder: 1,
  ),
  CultivationPath(
    id: 'self',
    name: 'Via del Sé',
    description: 'Crescita interiore, disciplina e riflessione personale.',
    symbol: '心',
    sortOrder: 2,
  ),
];
