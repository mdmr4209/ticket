import 'package:equatable/equatable.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

class Seat extends Equatable {
  const Seat({
    required this.index,
    required this.id,
    required this.section,
    required this.row,
    required this.number,
    required this.x,
    required this.y,
    required this.tier,
    required this.status,
    this.accessible = false,
  });

  /// Stable index in the venue's flat seat array for O(1) lookups.
  final int index;
  final String id;
  final String section;
  final int row;
  final int number;
  final double x;
  final double y;
  final SeatTier tier;
  final SeatStatus status;
  final bool accessible;

  String get shortLabel => '$section · R$row S$number';
  String get rowSeatLabel => 'Row $row, Seat $number';

  Seat copyWith({SeatStatus? status}) {
    return Seat(
      index: index,
      id: id,
      section: section,
      row: row,
      number: number,
      x: x,
      y: y,
      tier: tier,
      status: status ?? this.status,
      accessible: accessible,
    );
  }

  @override
  List<Object?> get props => [
        index,
        id,
        section,
        row,
        number,
        x,
        y,
        tier,
        status,
        accessible,
      ];
}
