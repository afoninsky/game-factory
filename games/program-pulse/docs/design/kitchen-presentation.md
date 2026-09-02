# Turntable Kitchen presentation candidate

Status: direct-control pivot selected for the next owner device review. This
companion records the approved presentation change without modifying or
replacing the byte-stable mechanic brief.

## Player model

The target player wants a short deterministic puzzle but does not bring circuit,
graph, or programming vocabulary. They will tolerate learning one physical rule
at a time, and they need to see whether failure came from their timing rather
than from hidden behavior or imprecise controls.

## Experience promise

For players who want a compact routing challenge, the kitchen lets them turn the
physical device under the next meal and then advance it one visible segment.
Every success feels intentional and every failure immediately returns to the
choice that caused it.

## Presentation contract

- Meals replace signal symbols. Every kitchen selects a seed-stable random set
  without replacement from the full roster; the number selected equals the
  number of moving orders.
- Meal identity is communicated by distinct food artwork and silhouette. Names,
  numbered tables, and other visible product text are absent.
- Destinations render as dining tables with chairs, tabletop depth, and a faded
  copy of the expected dish. Food is never framed in an abstract square.
- Only a turntable currently holding a meal becomes interactive. Tap rotates it;
  a vertical swipe points it toward the upper or lower branch.
- One large play control advances every active meal by one conveyor segment. The
  food itself visibly travels along that segment instead of teleporting.
- A wrong table or collision is marked on the board, then the move visibly
  reverses to the previous decision. There is no failure dialog to dismiss.
- The tutorial uses pulsing destinations, branch highlighting, and a moving hand
  cue rather than explanatory text. The first meal demonstrates delivery before
  the second meal asks for the first turntable action.
- The entire playable surface and its one control fit inside the safe area with
  no scrolling. Portrait uses a board-over-control arrangement; landscape uses
  board-beside-control.

## Complexity and interest curve

| Stage | Meals | Puzzle emphasis | Intended feeling |
| --- | ---: | --- | --- |
| Tutorial | 2 random meals | One turntable; turn-before-move | Immediate comprehension |
| Starter | 2 random meals | Multiple turntables | Confident practice |
| Rush | 3 random meals | Shared paths and collisions | New hypothesis |
| Chef | 4 random meals | Four orders and persistent state | Controlled mastery peak |

Food identities vary between generated kitchens for visual novelty. A repeated
seed uses the exact same meal assignment, so failure review and replay never
change identity. Complexity still controls only N: two, three, or four unique
meals are sampled without replacement.

## Engagement and replayability round

Selected now: direct step-and-correct play. Success turns the same control into
a next-kitchen arrow. Kitchens progress from tutorial through two-, three-, and
four-meal configurations, then continue with generated hard kitchens.

Next experiment: a three-kitchen shift could create a stronger two-to-five-minute
session arc, but it needs lightweight progress state and human evidence first.

Deferred: café decoration and cosmetic unlocks. They add art, persistence, and
reward-economy cost before the puzzle loop is proven.

Rejected for this prototype: countdown pressure, daily streaks, energy, random
rewards, and reward-gated retries. They conflict with understandable planning,
voluntary replay, and the existing trust contract.

## Build implications and evidence

- Preserve the plain-Dart rules, solver, generator, seeds, result ordering, and
  release identity while presenting one deterministic beat at a time.
- Verify the tutorial through two advance actions, one in-world turntable tap or
  swipe, a final advance, and success.
- Verify later kitchens expose two, three, and four visually distinct meals and
  that menu selection is repeatable for the same seed.
- Verify 320×568 and Honor-sized surfaces without scrolling or overflow,
  lifecycle pause/resume, wrong-route forward/hold/reverse feedback, and fresh
  generated kitchens.
- Device review must still determine human comprehension, game feel, and replay
  desire; tests and renders cannot prove them.
