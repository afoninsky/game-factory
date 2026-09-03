# Turntable Kitchen presentation candidate

Status: timed Service Beat pivot approved for the next owner device review.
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
Every pulse advances all meals automatically, so route reading becomes an
arcade rhythm without hiding the deterministic result order.

## Presentation contract

- Meals replace signal symbols. Every kitchen selects a seed-stable random set
  without replacement from the full roster; the number selected equals the
  number of moving orders.
- Meal identity is communicated by distinct food artwork and silhouette. Names,
  numbered tables, and other visible product text are absent.
- Destinations render as dining tables with chairs, tabletop depth, and a faded
  copy of the expected dish. Food is never framed in an abstract square.
- Only a turntable currently holding a meal becomes interactive. Tap rotates it;
  a vertical swipe points it toward the upper or lower branch. One final state
  per switch/beat is used, and raw taps never score.
- A persistent closing ring and 120 BPM audio subdivisions announce the next
  automatic move. The movement is animated and rules advance from the logical
  service clock, never from audio availability or render-frame count.
- A wrong table or collision sends the failed meal through a visible return
  chute, breaks one plate, resets the streak, and restores only the causal
  decision beat. One failure can break at most one plate.
- Relaxed starts with five plates; Rush and Chef start with three. Empty plates
  are the single game-over condition. Failure grants one extended recovery
  window rather than increasing speed.
- The tutorial uses pulsing destinations, branch highlighting, and a moving hand
  cue rather than explanatory text. Its first two service windows are slower;
  the first meal demonstrates delivery before the second asks for a turn.
- The kitchen canvas is edge-to-edge and has no bottom control or scrolling.
  Only pause, score, service ring, and plate state overlay the world.
- The start screen owns Play, Difficulty, and Settings. Music, sounds, and
  haptics are independent persistent local switches.

## Complexity and interest curve

| Stage | Meals | Puzzle emphasis | Intended feeling |
| --- | ---: | --- | --- |
| Tutorial | 2 random meals | Slow automatic pulse; turn-before-move | Immediate comprehension |
| Relaxed | 2 random meals | Generous service window and five plates | Confident practice |
| Rush | 3 random meals | Quicker pulse, shared paths and collisions | Focused pressure |
| Chef | 4 random meals | One-second cycle and persistent state | Controlled mastery peak |

Food identities vary between generated kitchens for visual novelty. A repeated
seed uses the exact same meal assignment, so failure review and replay never
change identity. Complexity still controls only N: two, three, or four unique
meals are sampled without replacement.

## Engagement and replayability round

Selected now: automatic Service Beat play. Successful deliveries add causal
score and streak value; a clear moves directly to another generated kitchen at
the chosen difficulty. Idle play eventually breaks every plate, while repeated
touches have no scoring value and risk leaving the switch in the wrong state.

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
- Verify the tutorial advances without a button, exposes one in-world turntable
  before the causal beat, accepts tap and swipe, and succeeds after the turn.
- Verify later kitchens expose two, three, and four visually distinct meals and
  that menu selection is repeatable for the same seed.
- Verify 320×568, Pixel 7a, and Honor-sized surfaces without scrolling or
  overflow; lifecycle pause/resume; persisted settings; beat/music alignment;
  wrong-route return recovery; and fresh generated kitchens.
- Device review must still determine human comprehension, game feel, and replay
  desire; tests and renders cannot prove them.
