# StageSeat

A Flutter concert seat booking app for **Echoes of Dhaka Live** at Bashundhara Arena, built around a 2,880-seat interactive venue map with live simulated ticket demand.

## Features
- **Fast startup**: The event overview loads right away while `assets/data/stageseat-venue.json` parses in the background via `Isolate.run`.
- **Interactive 2,880-seat map**: Pan and zoom smoothly at 60 fps using a 3-layer `CustomPainter` (`VenueBackgroundPainter`, `SeatMapPainter`, `SeatEffectsPainter`), viewport culling, cached seat number labels, and a 2D `SpatialGrid` for fast tap hit-testing.
- **Live demand & conflict handling**: A background stream marks a random available seat as sold every 2–4 seconds. If one of your selected seats gets taken, the app alerts you without clearing the rest of your seats, suggests the closest replacement (keeping groups together when possible), and lets you swap in one tap.
- **Stage sightline preview**: Long-press any seat (or tap **Stage View**) to see a first-person stage perspective, distance, viewing angle, and acoustic rating calculated from that seat's position.
- **Phone & tablet layouts**: Phones use a full-screen map with a collapsible bottom sheet tucked at the bottom; tablets (`>= 840dp`) switch to a side-by-side map and order summary panel.

## Architecture
The project follows a layer-first Clean Architecture setup under `lib/`:
- `core/` — shared helpers (`SpatialGrid`, BDT currency formatter, responsive utilities)
- `data/` — local JSON venue data source, repository implementation, and live demand stream simulator
- `di/` — `get_it` dependency injection setup (`InjectionContainer`)
- `domain/` — entities, repository interfaces, domain services, and use cases
- `presentation/` — flat light theme, `go_router` navigation (`AppRouter`), shared `BookingCubit`, and feature-wise Cubits for each page (`EventCubit`, `SeatMapCubit`, `CheckoutCubit`, `TicketCubit`)

## Getting Started

```bash
flutter pub get
flutter analyze
flutter test
```

### Run in Profile Mode (FPS Overlay)
```bash
flutter run --profile --dart-define=PERF_OVERLAY=true
```
You can also toggle the FPS overlay directly in the app from the top-right **FPS** button on the Event screen or from the **open** pill on the Seat Map screen.

### Build Release APK
```bash
flutter build apk --release
```
The release build is generated at `build/app/outputs/flutter-apk/app-release.apk` (also copied to `stageseat-release.apk` in the project root).

For architecture trade-offs and design details, see [NOTES.md](NOTES.md).
