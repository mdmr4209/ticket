# StageSeat — Architecture & Design Notes

## 1. Seat Map Rendering & Rejected Alternative
All **2,880 seats** render on a 1200×760 venue canvas via a **three-layer `CustomPainter` stack** inside an `InteractiveViewer`, with each layer isolated in its own `RepaintBoundary`:
- **Static Venue Layer (`VenueBackgroundPainter`)**: Draws the illuminated stage, acoustic rings, sound booth, and 9 section deck pads. Repaints only when the quantized zoom Level-of-Detail (LOD) band changes.
- **Seat Layer (`SeatMapPainter`)**: Driven directly by a mutable `SeatRenderStore` (`ChangeNotifier`) so the 2–4 s `LiveDemandSource` **Stream → `BookingCubit`** pipeline mutates a seat in **O(1)** (swap-and-pop available pool) and repaints *only* the seat canvas. On `SeatMapScreen`, granular `BlocSelector` widgets ensure only the tiny `"open"` counter pill rebuilds on unselected seat ticks — `SeatMapViewport` and `OrderSummaryPanel` never rebuild. Inside `paint()`, `canvas.getLocalClipBounds()` culls off-screen seats, all `Paint`s are pre-allocated, and zoomed-in seat numbers (1–36) reuse static pre-laid-out `TextPainter`s. Tap hit-testing uses an **O(1)** 2D `SpatialGrid` (20-unit cells) with zoom-adaptive hit radius.
- **Transient Effects Layer (`SeatEffectsPainter`)**: Paints live-sale ripples, sightline beams, and conflict arcs. Its `AnimationController` stops automatically when idle (0% idle cost).

**Rejected Alternative — Widget Tree (`Stack` / `GridView` of `GestureDetector` widgets):**
Mounting 2,880 seat widgets inside an `InteractiveViewer` creates thousands of `Element`s, `RenderObject`s, and gesture-arena entries, causing layout/reconciliation jank during pan/zoom and 2–4 s updates on mid-range phones. Layered `CustomPainter` + `Isolate.run` JSON parsing keeps launch instant (no full-screen loaders) and maintains 60 fps in profile mode.

## 2. Handling Live Seat Conflicts
When the live-demand stream marks a held seat sold (on the Seat Map or Checkout), `BookingCubit` removes it and publishes a `SeatConflictAlert` (with a monotonic `eventId`) in a single atomic `emit(...)`:
- **Clarity**: Heavy haptic feedback via `BlocListener`, a pulsing coral halo on the lost seat, and a non-blocking floating banner (`FLOOR-C · R3 S8 was just taken`) while keeping all remaining selected seats intact.
- **Smart Recovery (`SeatRecoveryService`)**: Ranks the best available replacement in priority order — (1) immediately adjacent in the same row to remaining seats to keep a group together, (2) nearest seat in the same section & tier, (3) nearest same-tier seat, (4) closest available seat — showing the exact BDT price delta (`Same price` or `±৳`).
- **One-Tap Recovery**: A dashed arc links the lost seat to an emerald beacon. **Swap** re-validates availability, swaps in one tap, and flies the camera there; **Show on map** inspects the area; **Keep remaining** dismisses cleanly. Evaluators can trigger this on demand via the top-right **open** pill → *Simulate Conflict on Selected Seat*.

## 3. Signature Moment — Live Stage Sightline Preview & Volumetric Beam
Flat dot maps leave concertgoers guessing *"How far is Row 14 really, and am I viewing from the side?"* Using each seat's exact `(x, y)` coordinates relative to the stage, `SightlineCalculator` computes arena distance (m), horizontal viewing angle, deck elevation, and an acoustic score:
- **Volumetric On-Map Beam**: Selected/inspected seats project a translucent sightline cone onto the stage edge.
- **Interactive 2.5D Stage View**: Long-pressing any seat (or tapping **Stage View**) opens a 60 fps custom-painted first-person stage perspective with sweeping spotlights, angle foreshortening, and crowd depth that morphs smoothly between seats and lets users pick directly from the preview.

## 4. How AI Tools Were Used
I used AI coding assistance to accelerate scaffolding, verify coordinate bounds across the 2,880-seat JSON, and draft initial test cases. All core engineering choices — layer-first Clean Architecture (`core/`, `data/`, `di/`, `domain/`, `presentation/`) with `get_it` DI, domain `UseCase`s, centralized `go_router` `AppRouter`, feature-wise page Cubits (`EventCubit`, `SeatMapCubit`, `CheckoutCubit`, `TicketCubit`) backed by a shared `BookingCubit` + injectable `Stream`, the 3-layer `CustomPainter` over a widget tree, O(1) swap-and-pop pool, `SpatialGrid` hit-tester, group-preserving conflict recovery, collapsible phone bottom sheet, and 2.5D sightline geometry — were directed, reviewed, and verified via `flutter analyze`, 23 unit/widget tests, and release APK builds.
