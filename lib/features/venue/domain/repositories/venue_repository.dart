import 'package:stageseat/features/venue/domain/entities/venue.dart';

abstract interface class VenueRepository {
  /// Immediate lightweight metadata so the Event screen renders at frame 0
  /// with zero full-screen loading indicators.
  VenueMeta get initialMeta;

  /// Loads and parses the full ~2,880-seat venue off the UI thread.
  Future<Venue> loadVenue();
}
