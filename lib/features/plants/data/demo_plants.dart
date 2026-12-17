import '../domain/plant.dart';

const demoPlants = <Plant>[
  Plant(
    id: '1',
    name: 'Seriguela',
    scientificName: 'Spondias purpurea',
    health: 15,
    location: 'Quintal',
    nextTask: 'Inspecionar caule e raízes',
    overdueDays: 71,
  ),
  Plant(
    id: '2',
    name: 'Azulzinho do Quintal',
    scientificName: 'Evolvulus glomeratus',
    health: 48,
    location: 'Jardim frontal',
    nextTask: 'Inspeção geral',
    overdueDays: 4,
  ),
  Plant(
    id: '3',
    name: 'Jiboia',
    scientificName: 'Epipremnum aureum',
    health: 92,
    location: 'Sala',
    nextTask: 'Verificar umidade do substrato',
    overdueDays: 0,
  ),
];
