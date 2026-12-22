import 'package:stageseat/features/venue/data/datasources/local_venue_datasource.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';
import 'package:stageseat/features/venue/domain/repositories/venue_repository.dart';

class VenueRepositoryImpl implements VenueRepository {
  VenueRepositoryImpl({LocalVenueDataSource? dataSource})
      : _dataSource = dataSource ?? const LocalVenueDataSource();

  final LocalVenueDataSource _dataSource;
  Venue? _cachedVenue;

  @override
  VenueMeta get initialMeta => VenueMeta(
        eventName: 'Echoes of Dhaka Live (fictional)',
        venueName: 'Bashundhara Arena (fictional)',
        eventDate: DateTime.parse('2027-02-12T19:00:00+06:00'),
        currency: 'BDT',
        maxSeatsPerOrder: 6,
      );

  @override
  Venue loadVenueSyncFromRaw(String rawJson) {
    final venue = LocalVenueDataSource.parseVenueJson(rawJson);
    _cachedVenue = venue;
    return venue;
  }

  @override
  Future<Venue> loadVenue() async {
    if (_cachedVenue != null) return _cachedVenue!;
    final venue = await _dataSource.loadVenue();
    _cachedVenue = venue;
    return venue;
  }
}
