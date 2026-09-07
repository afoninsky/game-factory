> **HISTORICAL EXPERIMENT — superseded by the accepted cell framework.**
> These captures and verdicts describe earlier artifacts; they do not approve this implementation today.
> See [the handoff](../../implementation/location-framework-handoff.md).

# Layered interior revision

2026-09-07. Review candidate responding to the owner's rejection of the
[first dungeon implementation](../dungeon-study/README.md). The accepted
Victorian, steampunk and magic direction remains the baseline; this revision
does not establish the owner's aesthetic acceptance.

The [live Flutter comparison](http://192.168.1.110:48591/#/art-study) offers
Conservatory, Archive and Service hall. **New layout** switches the arrangement.
**Structure only** exposes wall joins and portals; **Environment only** hides
the three interactable assemblies to assess the surrounding room's identity.
**Grayscale** checks value separation. Inspection does not operate devices or
advance the saved game.

## What changed

- Wall prisms share miter vertices and closed end faces. Portals have modeled
  jambs, an overhead arch, depth and a threshold, with fitted doorway artwork.
- Conservatory planting/glazing, archive storage/reading bays and service
  structures provide distinct perimeter layers. Modules retain their scale
  when clipped into side bands. Supporting layers precede interactive artwork.
- The propagation bench, reading cabinet and boiler controls are connected
  assemblies. Local inspection targets align with the visible control or book;
  surrounding artwork can overlap without creating large empty object buffers.

The [research](../../research/seamless-environments/layered-interiors.md) separates
primary-source construction patterns from their game adaptations. The
[asset manifest](../../../art/production/layered-interiors/export-manifest.json)
binds seven new exports to retained masters, exact prompts, deterministic alpha
extraction and measured attachment coordinates. RGB generator output was
processed using the existing owner-authorized offline workflow; native alpha
was not supplied by those generations.

## Runtime comparison

| Interior | Arrangement 41 | Arrangement 42 | Without workstations | Structure |
| --- | --- | --- | --- | --- |
| Conservatory | [Phone](buried-conservatory-phone.png) | [Variant](buried-conservatory-variant.png) | [Environment](buried-conservatory-environment.png) | [Structure](buried-conservatory-structure.png) |
| Archive vault | [Phone](flooded-archive-phone.png) | [Variant](flooded-archive-variant.png) | [Environment](flooded-archive-environment.png) | [Structure](flooded-archive-structure.png) |
| Service hall | [Phone](breached-service-hall-phone.png) | [Variant](breached-service-hall-variant.png) | [Environment](breached-service-hall-environment.png) | [Structure](breached-service-hall-structure.png) |

The captures come from the actual Flutter renderer. The browser report also
includes grayscale, 360 × 800 portrait, 960 × 540 landscape, object inspection,
review controls and the previously accepted outdoor composition.

## Scope and limits

This is an implementable asset-composition study with two authored structural
families per biome and deterministic variation. It is not the W2 world generator
or a replacement for the training renderer. Browser captures and Android
compilation do not establish physical-device performance or owner acceptance.
The seven additional images occupy approximately 9.16 MiB as decoded RGBA8,
before GPU copies and other application memory.

## Verification

`./tool/gf check-game arcane-frontier` passed all **191 tests** with clean
formatting and analysis. The 360-scene sweep covers all six biomes over 60 seeds,
including local target spacing, dry approaches, furniture support points,
connected wall joints and height transitions, supported portals within the
camera, constant-width plumbing and square-ended decking. Supporting scenery
may overlap targets because it renders behind interactive artwork; foreground
scenery remains excluded from them.

All 30 runtime image hashes match their export manifests. The seven new exports
reproduce byte-for-byte from retained masters. Their padding is transparent,
control centers remain opaque and the measured doorway aperture is transparent.

Independent capture review found connected visible wall transitions, distinct
biome contents and coherent workstations. Repeated side bays remain visibly
authored arrangements, and the floor fittings are simpler than the painted
assemblies. Neither that review nor the test count establishes owner acceptance.

The [browser report](browser-check.json) records **18 passing cases** with zero
captured runtime errors or layout overflows. The smallest inspected world target
is approximately 57.6 logical pixels; review controls retain at least 48-pixel targets. Actual
clicks exercise inspection, layout changes, grayscale, structure/environment
toggles, scrolling and biome/family switches. The outdoor world is
[pixel-identical](outdoor-comparison.json) to its accepted capture.

Web product-source SHA-256:
`53746ef380a335707c08d50d3a7eba1d98078879686add731a8101dad0c1ae1e`.
Web artifact SHA-256:
`ce7d3dbc5458408f314a452282d3a662b33e68b6c9fe6f58f0e4ca0edc06f93a`.

Android compile, exact-source artifact and final review receipts are retained
in the bound worktree’s `.gf/layered-handoff.json`. No device installation or
physical-device performance claim is part of this art comparison.
