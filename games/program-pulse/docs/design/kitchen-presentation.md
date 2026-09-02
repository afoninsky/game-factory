# Turntable Kitchen presentation candidate

Status: implemented candidate for the next owner device review. This companion
does not modify or replace the byte-stable approved mechanic brief.

## Player model

The target player wants a short deterministic puzzle but does not bring circuit,
graph, or programming vocabulary. They will tolerate learning one physical rule
at a time, and they need to see whether failure came from their timing rather
than from hidden behavior or imprecise controls.

## Experience promise

For players who want a compact planning challenge, the kitchen lets them choose
when serving turntables rotate, then watch recognizable meals move to dining
tables, so every success feels planned and every failure suggests one edit.

## Presentation contract

- Meals replace signal symbols. Every kitchen selects a seed-stable random set
  without replacement from the full roster; the number selected equals the
  number of moving orders.
- Meal identity is redundant through artwork, vessel silhouette, name, and table
  number; color is supplemental.
- Destinations render as dining tables with chairs, tabletop depth, order labels,
  and a faded meal place setting. Food is never framed in an abstract square.
- Switches render as round striped turntables. The player selects a bell, then
  taps a turntable in the kitchen to schedule `TURN` before movement.
- Conveyor belts replace graph lines; bells replace beats; serving replaces
  running a program. The deterministic rules remain unchanged.
- Tap completes every action. Drag may later accelerate rescheduling, but is not
  required for onboarding or puzzle completion.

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

Selected now: **Perfect Service**. A clear compares TURN count with the existing
solver-proven minimum. The same kitchen can be reopened with its plan preserved,
so optimization is a one-tap mastery replay rather than a reset tax.

Next experiment: a three-kitchen shift could create a stronger two-to-five-minute
session arc, but it needs lightweight progress state and human evidence first.

Deferred: café decoration and cosmetic unlocks. They add art, persistence, and
reward-economy cost before the puzzle loop is proven.

Rejected for this prototype: countdown pressure, daily streaks, energy, random
rewards, and reward-gated retries. They conflict with understandable planning,
voluntary replay, and the existing trust contract.

## Build implications and evidence

- Preserve the plain-Dart rules, solver, generator, seeds, result ordering, and
  release identity.
- Verify tutorial placement through bell selection plus an in-world turntable tap.
- Verify Starter/Rush/Chef surfaces expose two, three, and four distinct named
  meals, and that menu selection is repeatable for the same seed.
- Verify small-screen scrolling, text scaling, lifecycle pause/resume, failure
  explanation, same-plan replay, and a fresh generated kitchen.
- Device review must still determine human comprehension, game feel, and replay
  desire; tests and renders cannot prove them.
