enum SeatTier {
  platinum('platinum', 'Platinum', 'Front Floor Center'),
  gold('gold', 'Gold', 'Floor & Front Lower'),
  silver('silver', 'Silver', 'Lower Bowl & Mid Center'),
  bronze('bronze', 'Bronze', 'Upper Deck Panorama');

  const SeatTier(this.id, this.label, this.tagline);

  final String id;
  final String label;
  final String tagline;

  static SeatTier fromId(String value) {
    return switch (value.toLowerCase()) {
      'platinum' => SeatTier.platinum,
      'gold' => SeatTier.gold,
      'silver' => SeatTier.silver,
      'bronze' => SeatTier.bronze,
      _ => SeatTier.bronze,
    };
  }
}
