# Turntable Kitchen presentation candidate

Status: Arcade and Step presentation approved for the next owner device review.
This companion records the approved presentation change without modifying or
replacing the byte-stable mechanic brief.

## Player model

The target player wants a short deterministic puzzle but does not bring circuit,
graph, or programming vocabulary. They will tolerate learning one physical rule
at a time, and they need to see whether failure came from their timing rather
than from hidden behavior or imprecise controls.

## Experience promise

For players who want a compact routing challenge, the kitchen asks them to turn
the physical device under the next meal before a visible musical pulse closes.
Arcade advances every meal automatically on the musical pulse. Step lets the
player prepare the same turntables without time pressure and ring an in-world
service bell to commit the same deterministic simultaneous movement.

## Presentation contract

- Meals replace signal symbols. Every kitchen selects a seed-stable random set
  without replacement from the full roster; the number selected equals the
  number of moving orders.
- Meal identity is communicated by distinct food artwork and silhouette. Names,
  numbered tables, and other visible product text are absent.
- Destinations render as dining tables with chairs, tabletop depth, and a faded
  copy of the expected dish. Food is never framed in an abstract square.
- A vertical delivery conveyor on the left shows every meal still waiting in
  the current kitchen, ordered downward toward a lit stainless prep pass. The
  route canvas starts to its right; there is no decorative left border.
- Only a turntable currently holding a meal becomes interactive. Tap rotates it;
  a vertical swipe points it toward the upper or lower branch. One final state
  per switch/beat is used, and raw taps never score.
- A persistent closing ring and 120 BPM audio subdivisions announce the next
  automatic move. The movement is animated and rules advance from the logical
  service clock, never from audio availability or render-frame count.
- A wrong table or collision moves the failed meal directly to a recognizable
  trash bin in the bottom-left corner beneath the delivery feed, without a pipe
  or teleport. Outside the
  tutorial it breaks one plate, resets the streak, and restores only the causal
  decision beat. One failure can break at most one plate.
- Easy starts with five plates; Medium and Hard start with three. Empty plates
  are the single game-over condition. Failure grants one extended recovery
  window rather than increasing speed.
- The tutorial uses pulsing destinations and branch highlighting rather than
  explanatory text. Arcade may cue a turntable; Step uses only illuminated
  turntables and its animated bell. Its six-second Arcade decision window lets the
  first meal demonstrate delivery before the second asks for a turn. A tutorial
  miss replays that decision without consuming a plate.
- The kitchen canvas is edge-to-edge and has no bottom control or scrolling.
  Only pause, score, service ring, and plate state overlay the world.
- The start screen owns exactly three equal, centered text buttons: Play,
  Difficulty, and Settings, plus a burger mark. Play opens an in-game full-screen
  Arcade/Step choice and starts immediately after selection. Difficulty is a
  separate full-screen menu containing only Easy, Medium, and Hard. Settings is
  also full-screen; no submenu uses a platform bottom sheet. Music, sounds, and
  haptics remain independent persistent local switches. A missing saved mode
  migrates to Arcade for existing players.
- In Step, every currently actionable turntable has a persistent illuminated
  ring. A recognizable service bell sits in the bottom-right of the kitchen
  canvas and pulses only while a step can be accepted. One tap on the bell or
  open kitchen floor locks every gameplay input, animates every active dish by
  one segment, resolves the shared rules, and then unlocks the next decision.
  Protected space around actionable turntables absorbs near misses. There is no
  countdown, pointer, or prep tick.
- Shift Over identifies mode and difficulty, then shows the descending local
  top five for that exact pair. Arcade and Step scores never share a board. No
  account or network is involved.

## Service timing

Every duration stays on the fixed 120 BPM musical grid. The final half-second
of each decision window is therefore both an audible and visible warning.

| Stage | Decision | Movement | Failed-meal travel |
| --- | ---: | ---: | ---: |
| Tutorial | 6.0 s | 1.0 s | 1.5 s |
| Easy | 4.0 s | 1.0 s | 1.5 s |
| Medium | 2.5 s | 1.0 s | 1.5 s |
| Hard | 1.5 s | 1.0 s | 1.5 s |

## Complexity and interest curve

| Stage | Meals | Puzzle emphasis | Intended feeling |
| --- | ---: | --- | --- |
| Tutorial | 2 random meals | Slow automatic pulse; turn-before-move | Immediate comprehension |
| Easy | 2 random meals | Generous service window and five plates | Confident practice |
| Medium | 3 random meals | Quicker pulse, shared paths and collisions | Focused pressure |
| Hard | 4 random meals | Short decision window and persistent state | Controlled mastery peak |

Food identities vary between generated kitchens for visual novelty. A repeated
seed uses the exact same meal assignment, so failure review and replay never
change identity. Complexity still controls only N: two, three, or four unique
meals are sampled without replacement.

## Engagement and replayability round

Selected now: automatic Service Beat play. Successful deliveries add causal
score and streak value; a clear moves directly to another generated kitchen at
the chosen difficulty. Outside the forgiving tutorial, idle play eventually
breaks every plate, while repeated touches have no scoring value and risk
leaving the switch in the wrong state.

Step is the untimed companion to Arcade, not a second ruleset. Delivery and
streak points still come only from unique completed meal opportunities. A
non-tutorial kitchen clear adds up to 200 efficiency points, reduced by 50 for
each accepted switch change beyond the proven minimum and 25 for each accepted
step beyond the certified completion length. The bonus floors at zero. Waiting,
rejected bell presses, and raw switch input never score; reversible switch spam
only reduces efficiency.

Deferred: café decoration and cosmetic unlocks. They add art, persistence, and
reward-economy cost before the puzzle loop is proven.

Rejected for this prototype: continuous free-running belt physics, punishment
speed-ups, daily streaks, energy, random rewards, and reward-gated retries.
They weaken timing clarity or the existing trust contract.

## Music and feedback contract

- The adaptive score is an original, locally generated 120 BPM loop with
  sample-aligned base and percussion stems. Difficulty and delivery streak
  change percussion gain without restarting the musical grid.
- Prep ticks divide the visible service window; the movement sound lands on the
  same logical boundary that commits the deterministic rules beat.
- Step keeps the base layer relaxed and suppresses prep ticks. Rotation, an
  in-key physical bell strike, movement, delivery, failure, and success remain
  reactive on the same musical palette.
- Delivery, failure, and success stingers temporarily duck the music, then
  restore the current intensity. Repeated prep cues use restrained pitch
  variants rather than identical machine-gun playback.
- Rotation has a light haptic, delivery a medium click, and failure/success a
  strong or double response. No essential information depends on audio or
  vibration, and both can be disabled without changing timing.
- Backgrounding freezes gameplay, visuals, and music. Resuming is explicit from
  a pause overlay; no hidden service time elapses off screen.

## Build implications and evidence

- Preserve the plain-Dart rules, solver, generator, seeds, result ordering, and
  release identity while presenting one deterministic beat at a time.
- Verify the Arcade tutorial advances without a button; verify Step remains
  still until the bell or open-floor action, has no pointer, accepts turntable
  tap and swipe, protects their surrounding space, locks input during movement,
  and preserves forgiving retries.
- Verify later kitchens expose two, three, and four visually distinct meals and
  that menu selection is repeatable for the same seed.
- Verify 320×568, Pixel 7a, and Honor-sized surfaces without scrolling or
  overflow; lifecycle pause/resume; persisted settings; beat/music alignment;
  direct wrong-route trash recovery; mode/difficulty-scoped top-five scores;
  efficiency score invariants; and fresh generated kitchens.
- Device review must still determine human comprehension, game feel, and replay
  desire; tests and renders cannot prove them.
