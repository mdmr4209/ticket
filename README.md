# StageSeat — Concert Seat Booking (Flutter)

High-performance concert seat booking app for **Echoes of Dhaka Live** at Bashundhara Arena (2,880 seats, live buyer demand, tablet side-by-side responsive layout, empathetic seat-conflict recovery, and live 2.5D stage sightline preview).

## Key Highlights
- **Instant Launch (No Full-Screen Loaders)**: Event page renders at frame 0 while `assets/data/stageseat-venue.json` (2,880 seats) parses off the UI thread via `Isolate.run`.
- **60 fps Layered `CustomPainter` Seat Map**:
  - Static venue layer (`VenueBackgroundPainter`) + high-speed seat layer (`SeatMapPainter` with `canvas.getLocalClipBounds()` viewport culling, pre-allocated `Paint`s, cached 1–36 `TextPainter`s, and O(1) `SpatialGrid` hit-testing) + idle-pausing `SeatEffectsPainter`.
  - O(1) swap-and-pop available-seat pool updates live demand every 2–4 seconds without rebuilding the widget tree.
- **Empathetic Seat Conflict Recovery**: Non-blocking recovery banner, pulsing map beacon + dashed connector arc, smart group-preserving replacement suggestion, 1-tap swap, and inline Checkout protection.
- **Signature Moment — Live Stage Sightline Preview**: Long-press any seat (or tap **Stage View**) to inspect a 60 fps custom-painted first-person stage perspective computed from the seat's exact `(x, y)` geometry, paired with volumetric on-map sightline beams.
- **Responsive Phone & Tablet Layouts**: Side-by-side seat map + order summary panel at `width >= 840dp`, docked bottom tray on phones.
- **Clean Architecture + Riverpod**: Pure domain services (`PricingCalculator`, `SeatRecoveryService`, `SightlineCalculator`, `AdjacentSeatFinder`) with unit and widget tests.

## Running & Profiling

```bash
flutter pub get
flutter test
flutter analyze
```

### Profile Mode with Performance Overlay (for 1–2 min screen recording)
```bash
flutter run --profile --dart-define=PERF_OVERLAY=true
```
You can also toggle the built-in **FPS** performance overlay at runtime from the top-right badge on the Event screen or from the **Live open** sheet on the Seat Map screen.

### Build Release APK
```bash
flutter build apk --release
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk` (also copied to `stageseat-release.apk` in the repo root for convenience).

See [NOTES.md](NOTES.md) for concise architecture, rendering, conflict-handling, and design notes.
