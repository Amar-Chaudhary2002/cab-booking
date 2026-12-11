/// Vehicle classes offered to passengers.
enum RideCategory {
  bike(displayName: 'Bike', capacity: 1, tagline: 'Beat the traffic'),
  auto(displayName: 'Auto', capacity: 3, tagline: 'Everyday rides'),
  mini(displayName: 'Mini', capacity: 4, tagline: 'Compact & affordable'),
  sedan(displayName: 'Sedan', capacity: 4, tagline: 'Extra legroom'),
  premium(displayName: 'Premium', capacity: 4, tagline: 'Top-rated drivers');

  const RideCategory({
    required this.displayName,
    required this.capacity,
    required this.tagline,
  });

  final String displayName;
  final int capacity;
  final String tagline;
}
