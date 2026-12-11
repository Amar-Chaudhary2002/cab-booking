import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/features/driver_tracking/data/models/driver_tracking_models.dart';
import 'package:ryvo_passenger/shared/enums/app_enums.dart';
import 'package:ryvo_passenger/shared/enums/ride_category.dart';
import 'package:ryvo_passenger/shared/enums/ride_status.dart';
import 'package:ryvo_passenger/shared/models/json_converters.dart';
import 'package:ryvo_passenger/shared/models/ride_model.dart';

import '../../fixtures/api_fixtures.dart';

void main() {
  group('RideModel', () {
    test('parses the contract and maps to the entity', () {
      final ride = RideModel.fromJson(rideJson()).toEntity();

      expect(ride.status, RideStatus.driverAssigned);
      expect(ride.category, RideCategory.sedan);
      expect(ride.paymentMethod, PaymentMethodType.upi);
      expect(ride.pickup.location.latitude, 12.9756);
      expect(ride.fare.total, 157.5);
      expect(ride.driver?.vehicle.category, RideCategory.sedan);
      expect(ride.requestedAt, DateTime.utc(2026, 12, 5, 10, 15));
    });

    test('round-trips through toJson with snake_case keys', () {
      final json = RideModel.fromJson(rideJson()).toJson();

      expect(json['status'], 'DRIVER_ASSIGNED');
      expect(json['payment_method'], 'upi');
      expect(json['fare'], containsPair('base_fare', 50.0));
      expect(
        json.containsKey('completed_at'),
        isFalse,
        reason: 'nulls omitted',
      );
      expect(RideModel.fromJson(json).toJson(), json);
    });

    test('every RideStatus survives the wire format', () {
      for (final status in RideStatus.values) {
        const converter = RideStatusConverter();
        expect(converter.fromJson(converter.toJson(status)), status);
      }
      expect(
        const RideStatusConverter().toJson(RideStatus.driverNotFound),
        'DRIVER_NOT_FOUND',
      );
    });

    test('unknown enum values are rejected', () {
      expect(
        () => RideModel.fromJson(rideJson(status: 'TELEPORTED')),
        throwsFormatException,
      );
    });
  });

  test('RideTrackingModel accepts optional fields as absent', () {
    final tracking = RideTrackingModel.fromJson({
      'ride_id': 'ride_1',
      'status': 'SEARCHING',
      'progress': 0.0,
      'updated_at': '2026-12-05T10:15:00.000Z',
    });

    expect(tracking.status, RideStatus.searching);
    expect(tracking.driver, isNull);
    expect(tracking.driverLocation, isNull);
  });
}
