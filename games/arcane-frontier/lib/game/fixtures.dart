import 'laboratory.dart';

class Study {
  const Study(this.id, this.title, this.subtitle, this.prompt, this.spells);
  final String id, title, subtitle, prompt;
  final List<Spell> spells;
}

const studies = [
  Study(
    'briar',
    'The briar passage',
    'A route worth changing',
    'Recover the sample beyond the roots. There is more than one way through.',
    [
      Spell(Magic.heat, Form.touch),
      Spell(Magic.cold, Form.touch),
      Spell(Magic.force, Form.touch),
    ],
  ),
  Study(
    'ember',
    'What the fire takes',
    'A finding worth protecting',
    'Bring the fragile sample back intact. Notice where the fuel connects.',
    [
      Spell(Magic.heat, Form.touch),
      Spell(Magic.cold, Form.touch),
      Spell(Magic.force, Form.touch),
    ],
  ),
  Study(
    'water',
    'Across still water',
    'A crossing to remember',
    'Recover the sample and return. Consider the cost of both journeys.',
    [
      Spell(Magic.cold, Form.line),
      Spell(Magic.heat, Form.touch),
      Spell(Magic.force, Form.touch),
    ],
  ),
  Study(
    'force-water',
    'A change of position',
    'Water at the defender’s back',
    'Clear the threat. Your health is low, but you have room to retreat.',
    [
      Spell(Magic.force, Form.touch),
      Spell(Magic.heat, Form.line),
      Spell(Magic.cold, Form.line),
    ],
  ),
  Study(
    'force-wall',
    'The same, almost',
    'Stone at the defender’s back',
    'Clear the threat. One change in the terrain can change a useful plan.',
    [
      Spell(Magic.force, Form.touch),
      Spell(Magic.heat, Form.line),
      Spell(Magic.cold, Form.line),
    ],
  ),
  Study(
    'departing',
    'A departing target',
    'Motion study · Fixed-cell impact',
    'Watch the walker’s next move. Clear the threat with a carefully placed spell.',
    [
      Spell(Magic.heat, Form.touch),
      Spell(Magic.heat, Form.line),
      Spell(Magic.force, Form.line),
    ],
  ),
  Study(
    'contested',
    'One cell, two intentions',
    'Motion study · Competing moves',
    'Both of you can reach the middle cell. Observe what one shared step means, then clear the threat.',
    [
      Spell(Magic.heat, Form.touch),
      Spell(Magic.heat, Form.line),
      Spell(Magic.force, Form.line),
    ],
  ),
  Study(
    'last-strike',
    'The final strike',
    'Impact study · Simultaneous damage',
    'Both you and the defender have one health. Find a way to survive clearing the threat.',
    [
      Spell(Magic.heat, Form.touch),
      Spell(Magic.heat, Form.line),
      Spell(Magic.force, Form.touch),
    ],
  ),
];

String studyHint(String id) => switch (id) {
  'briar' => 'Select Heat Touch, aim east at the roots, and commit from the entrance. Stay in place and Observe twice: the flames burn out without hurting you. Now compare the opened passage with the long route. Inspection or a long press lets you check a cell without advancing time.',
  'ember' => 'A small flame can spread toward the sample. Try Heat Touch east followed by Cold Touch east before advancing. Compare that with simply walking around. A wider spell is not always an improvement.',
  'water' => 'The return journey crosses the same water. Aim Cold Line east from the entrance, or inspect the longer dry path before choosing.',
  'force-water' => 'Aim Force Touch east and read the landing preview. A successful push interrupts the defender; Observe afterwards to see what the water does. Next, compare The same, almost.',
  'force-wall' => 'Aim Force Touch east without committing. Stone blocks the landing, so the strike would continue. Try moving west first, then use Heat Line from a distance. The spell has not weakened; its surroundings have changed.',
  'departing' => 'Inspect the walker: its committed move takes it east. Heat Touch targets its current cell and will miss. Compare Heat Line covering its destination or Force interrupting the move.',
  'contested' => 'Aim a move east into the middle cell. The walker intends to move west into it. Committing advances a step but neither move wins the collision. No action order gives either actor priority.',
  'last-strike' => 'Killing an adjacent defender with Heat does not cancel its already committed strike. Try retreating or a successful push before attacking. Both damage events belong to the same step.',
  _ => 'Inspect the surroundings and compare two different plans.',
};

LabState createStudy(
  String id, {
  required String runId,
  List<Spell>? prepared,
}) {
  final study = studies.firstWhere((s) => s.id == id);
  final tiles = <Cell, Terrain>{};
  void ground(List<Cell> cells) {
    for (final c in cells) {
      tiles[c] = Terrain.ground;
    }
  }

  late Cell entrance, sample;
  final creatures = <Actor>[];
  var hp = 6;
  var combat = false;
  switch (id) {
    case 'briar':
      ground([
        const Cell(0, 0),
        const Cell(1, 0),
        const Cell(2, 0),
        const Cell(0, 1),
        const Cell(2, 1),
        const Cell(0, 2),
        const Cell(2, 2),
        const Cell(0, 3),
        const Cell(0, 4),
        const Cell(1, 4),
        const Cell(2, 4),
        const Cell(2, 3),
      ]);
      tiles[const Cell(1, 2)] = Terrain.roots;
      entrance = const Cell(0, 2);
      sample = const Cell(2, 2);
      creatures.add(Actor(id: 'warden', cell: const Cell(1, 0), hp: 3));
    case 'ember':
      ground([
        const Cell(0, 1),
        const Cell(0, 2),
        const Cell(1, 2),
        const Cell(2, 2),
      ]);
      tiles[const Cell(1, 1)] = Terrain.roots;
      tiles[const Cell(2, 1)] = Terrain.fuel;
      entrance = const Cell(0, 1);
      sample = const Cell(2, 1);
    case 'water':
      for (var x = 0; x <= 4; x++) {
        ground([Cell(x, 0), Cell(x, 2)]);
      }
      ground([
        const Cell(0, 1),
        const Cell(4, 1),
        const Cell(1, -1),
        const Cell(2, -1),
        const Cell(3, -1),
      ]);
      for (var x = 1; x <= 3; x++) {
        tiles[Cell(x, 2)] = Terrain.water;
      }
      entrance = const Cell(0, 2);
      sample = const Cell(4, 2);
      creatures.add(Actor(id: 'warden', cell: const Cell(2, 0), hp: 3));
    case 'force-water':
    case 'force-wall':
      ground([const Cell(-1, 0), const Cell(0, 0), const Cell(1, 0)]);
      if (id == 'force-water') tiles[const Cell(2, 0)] = Terrain.water;
      entrance = const Cell(0, 0);
      sample = entrance;
      hp = 1;
      combat = true;
      creatures.add(Actor(id: 'warden', cell: const Cell(1, 0), hp: 3));
    case 'departing':
    case 'contested':
      for (var x = 0; x < 4; x++) {
        ground([Cell(x, 0)]);
      }
      entrance = const Cell(0, 0);
      sample = entrance;
      combat = true;
      creatures.add(
        Actor(
          id: 'walker',
          cell: Cell(id == 'departing' ? 1 : 2, 0),
          hp: 3,
          behavior: Behavior.walker,
          script: [
            Intent(
              ActionKind.move,
              direction: id == 'departing' ? Direction.east : Direction.west,
            ),
          ],
        ),
      );
    case 'last-strike':
      for (var x = -1; x < 3; x++) {
        ground([Cell(x, 0)]);
      }
      entrance = const Cell(0, 0);
      sample = entrance;
      hp = 1;
      combat = true;
      creatures.add(Actor(id: 'warden', cell: const Cell(1, 0), hp: 1));
    default:
      throw ArgumentError.value(id);
  }
  final spells = prepared ?? study.spells;
  if (spells.length != 3 || spells.toSet().length != 3) {
    throw ArgumentError('Prepare exactly three different spells.');
  }
  final actors = {
    for (final a in creatures) a.id: a,
    'hero': Actor(id: 'hero', cell: entrance, hp: hp, behavior: Behavior.hero),
  };
  return LabState(
    fixture: id,
    runId: runId,
    tiles: tiles,
    actors: chooseIntents(actors, tiles),
    entrance: entrance,
    sampleOrigin: sample,
    prepared: spells,
    clearThreat: combat,
    events: [study.prompt],
  );
}
