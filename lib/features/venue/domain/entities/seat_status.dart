enum SeatStatus {
  available('available'),
  sold('sold'),
  blocked('blocked');

  const SeatStatus(this.id);
  final String id;

  static SeatStatus fromId(String value) {
    return switch (value.toLowerCase()) {
      'available' => SeatStatus.available,
      'sold' => SeatStatus.sold,
      'blocked' => SeatStatus.blocked,
      _ => SeatStatus.blocked,
    };
  }
}
