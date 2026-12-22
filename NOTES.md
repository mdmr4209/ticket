# StageSeat — Architecture & Design Notes

## 1. Seat Map Rendering & Rejected Alternative
All **2,880 seats** render on a 1200×760 venue canvas via a **three-layer `CustomPainter` stack** inside an `InteractiveViewer`, with each layer isolated in its own `RepaintBoundary`:
- **Static Venue Layer (`VenueBackgroundPainter`)**: Draws the illuminated stage, acoustic rings, sound booth, and 9 section deck pads. Repaints only when the quantized zoom Level-of-Detail (LOD) band changes.
- **Seat Layer (`SeatMapPainter`)**: Listens directly to a mutable `SeatRenderStore` (`ChangeNotifier`) so the 2–4 s live-demand stream mutates a seat in **O(1)** (swap-and-pop available pool) and repaints *only* the canvas with zero widget-tree rebuilds. Inside `paint()`, `canvas.getLocalClipBounds()` culls off-screen seats, all `Paint` instances are pre-allocated, and zoomed-in seat numbers (1–36) reuse static pre-laid-out `TextPainter`s. Tap hit-testing uses a 2D `SpatialGrid` (20-unit cells) for **O(1)** lookup.
- **Transient Effects Layer (`SeatEffectsPainter`)**: Paints live-sale ripples, sightline beams, and conflict arcs. Its `AnimationController` stops automatically when idle (0% idle cost).

**Rejected Alternative — Widget Tree (`Stack` / `GridView` of `GestureDetector` widgets):**
Mounting 2,880 seat widgets inside an `InteractiveViewer` creates thousands of `Element`s, `RenderObject`s, and gesture-arena entries. Every pan/zoom pass and 2–4 s live-demand update triggers expensive reconciliation and frame jank on mid-range phones. A layered `CustomPainter` paired with `Isolate.run` JSON parsing keeps launch instantaneous (no full-screen loader) and maintains 60 fps in profile mode.

## 2. Handling Live Seat Conflicts
When another buyer purchases a seat the user currently holds (on the Seat Map or Checkout), StageSeat preserves momentum instead of clearing the cart or showing a blocking modal:
- **Clarity**: Heavy haptic feedback, a pulsing coral halo on the lost seat, and a non-blocking floating banner naming the seat (`FLOOR-C · R3 S8 was just taken`) while keeping all other selected seats untouched.
- **Smart Recovery (`SeatRecoveryService`)**: Ranks the best available replacement in order — (1) immediately adjacent in the same row to remaining selected seats to keep groups together, (2) nearest seat in the same section & tier, (3) nearest same-tier seat, (4) closest available seat — showing the exact BDT price difference (`Same price` or `±৳`).
- **One-Tap Recovery**: A dashed connector arc links the lost seat to a glowing emerald beacon on the map. **Swap** replaces the seat in one tap (re-validating availability first) and flies the camera to it; **Show on map** inspects nearby seats; **Keep remaining** dismisses cleanly. Evaluators can trigger a conflict on demand via the top-right **open** pill → *Simulate Conflict on Selected Seat*.

## 3. Signature Moment — Live Stage Sightline Preview & Volumetric Beam
Flat dot maps leave concertgoers guessing *"How far is Row 14 really, and am I staring sideways?"* Using the venue's exact `(x, y)` coordinates, `SightlineCalculator` derives arena distance (m), horizontal angle, deck elevation, and an acoustic score:
- **Volumetric On-Map Beam**: Selected/inspected seats project a subtle translucent sightline cone onto the stage edge.
- **Interactive 2.5D Stage View**: Long-pressing any seat (or tapping **Stage View** / a seat chip) opens a 60 fps custom-painted first-person perspective of the stage with sweeping spotlights, angle foreshortening, and crowd depth that morphs smoothly between seats and lets users pick directly from the preview.

## 4. How AI Tools Were Used
I used AI assistance to accelerate scaffolding, verify coordinate bounds across the 2,880-seat JSON, and draft initial test cases. All core engineering choices — the 3-layer `CustomPainter` over a widget tree, O(1) swap-and-pop demand pool, `SpatialGrid` hit-tester, group-preserving conflict recovery priority, and 2.5D sightline geometry — were designed, reviewed, and verified via `flutter analyze`, 17 unit/widget tests, and release APK builds.
