import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/repositories/venue_repository.dart';

class LoadVenueUseCase {
  const LoadVenueUseCase(this._repository);

  final VenueRepository _repository;

  VenueMeta get initialMeta => _repository.initialMeta;

  Future<Venue> call() => _repository.loadVenue();
}
