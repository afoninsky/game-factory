import 'laboratory.dart';

const walkDuration = Duration(milliseconds: 160);
const actionDuration = Duration(milliseconds: 240);
const enemyDuration = Duration(milliseconds: 100);
const reducedTravelDuration = Duration(milliseconds: 120);

/// Playback is cosmetic. The complete cycle has already been saved.
Duration cycleBeatDuration(CycleBeat beat) {
  if (beat.actorId == 'hero') {
    return beat.action?.kind == ActionKind.move ? walkDuration : actionDuration;
  }
  if (beat.actorId == 'environment') {
    final changed =
        beat.before.hero.hp != beat.after.hero.hp ||
        beat.before.sample != beat.after.sample ||
        perceivedCreatures(beat.before)
            .any((actor) => beat.after.actors[actor.id]?.hp != actor.hp) ||
        beat.after.tiles.entries.any(
          (e) =>
              playerCanPerceive(beat.after, e.key) &&
              beat.before.at(e.key) != e.value,
        );
    return changed ? const Duration(milliseconds: 80) : Duration.zero;
  }
  final actor = beat.before.actors[beat.actorId];
  final after = beat.after.actors[beat.actorId];
  if (actor == null ||
      (!playerCanPerceive(beat.before, actor.cell) &&
          (after == null || !playerCanPerceive(beat.after, after.cell)))) {
    return Duration.zero;
  }
  return beat.action?.kind == ActionKind.wait ||
          beat.action?.kind == ActionKind.recover
      ? Duration.zero
      : enemyDuration;
}

Duration orderedCycleDuration(List<CycleBeat> beats) => beats.fold(
  Duration.zero,
  (duration, beat) => duration + cycleBeatDuration(beat),
);
