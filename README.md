# StageSeat — Concert Seat Booking (Flutter)

High-performance concert seat booking app for **Echoes of Dhaka Live** at Bashundhara Arena (2,880 seats, live Stream-driven buyer demand, Clean Architecture with `flutter_bloc` `Cubit`, tablet side-by-side & phone collapsible draggable sheet responsive layouts, empathetic seat-conflict recovery, and live 2.5D stage sightline preview).

## Key Highlights
- **Instant Launch (No Full-Screen Loaders)**: Event page renders at frame 0 while `assets/data/stageseat-venue.json` (2,880 seats) parses off the UI thread via `Isolate.run`.
- **Layer-First Clean Architecture (`core/`, `data/`, `di/`, `domain/`, `presentation/`)**:
  - **Dependency Injection (`get_it`)**: `InjectionContainer` (`lib/di/injection_container.dart`) wires data sources, repositories, domain services, 5 domain `UseCase`s, `SeatRenderStore`, and Cubits.
  - **Centralized Routing (`go_router`)**: `AppRouter` + `RoutePath` (`lib/presentation/navigation/`) manage typed navigation and custom transitions across Event, Seat Map, Checkout, and Ticket flows.
  - **Feature-Wise Cubits + Shared Session Stream**: Each page owns its own `cubit/` logic and UI conditions (`EventCubit` availability & entry guards, `SeatMapCubit` filters/Quick Pick/sightline/zone bounds, `CheckoutCubit` form validation & confirmation state machine, `TicketCubit` pass-save & copy state), backed by `BookingCubit` + `LiveDemandSource` (`Stream<int?>` every 2–4 s in production, deterministic `StreamController<int?>` in tests).
  - Granular `BlocSelector` scoping ensures 2–4 s live demand ticks only repaint the seat canvas and update the tiny `"open"` counter pill — zero rebuilds of `SeatMapViewport` or `OrderSummaryPanel`.
- **60 fps Layered `CustomPainter` Seat Map**: Static venue layer + 2,880-seat layer (`canvas.getLocalClipBounds()` viewport culling, pre-allocated `Paint`s, cached 1–36 `TextPainter`s, O(1) `SpatialGrid` hit-testing) + idle-pausing `SeatEffectsPainter`.
- **Empathetic Seat Conflict Recovery**: Non-blocking recovery banner, pulsing map beacon + dashed connector arc, smart group-preserving replacement suggestion, 1-tap swap, and inline Checkout protection.
- **Signature Moment — Live Stage Sightline Preview**: Long-press any seat (or tap **Stage View**) to inspect a 60 fps custom-painted first-person stage perspective computed from the seat's `(x, y)` geometry, paired with volumetric on-map sightline beams.
- **Responsive Phone & Tablet Layouts**: Side-by-side seat map + persistent order panel on tablets (`width >= 840dp`); full-bleed map + collapsible `DraggableScrollableSheet` tucked cleanly at the bottom on phones.

## Running & Profiling

```bash
flutter pub get
flutter analyze
flutter test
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
