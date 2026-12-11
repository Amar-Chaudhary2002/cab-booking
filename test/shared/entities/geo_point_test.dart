import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/shared/entities/app_user.dart';
import 'package:ryvo_passenger/shared/entities/geo_point.dart';

void main() {
  group('GeoPoint', () {
    test('haversine distance matches a known reference', () {
      // Bengaluru city railway station → airport: ≈ 28.7 km straight line.
      const station = GeoPoint(12.9767, 77.5713);
      const airport = GeoPoint(13.1986, 77.7066);
      expect(station.distanceKmTo(airport), closeTo(28.6, 0.5));
      expect(station.distanceKmTo(station), 0);
    });

    test('bearing points the right way', () {
      const origin = GeoPoint(12.0, 77.0);
      expect(origin.bearingTo(const GeoPoint(13.0, 77.0)), closeTo(0, 0.01));
      expect(origin.bearingTo(const GeoPoint(12.0, 78.0)), closeTo(90, 0.5));
      expect(origin.bearingTo(const GeoPoint(11.0, 77.0)), closeTo(180, 0.01));
    });

    test('lerp interpolates', () {
      const a = GeoPoint(10, 70);
      const b = GeoPoint(20, 80);
      expect(a.lerpTo(b, 0.5), const GeoPoint(15, 75));
    });
  });

  test('AppUser derives display helpers', () {
    const user = AppUser(
      id: 1,
      fullName: '  Asha  Rao Menon ',
      email: 'asha@example.com',
      phone: '9876543210',
    );
    expect(user.firstName, 'Asha');
    expect(user.initials, 'AR');
  });
}
