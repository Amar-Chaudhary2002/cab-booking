import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/mock/mock_api_simulator.dart';
import 'package:ryvo_passenger/core/mock/mock_ride_controls.dart';
import 'package:ryvo_passenger/features/location/data/datasources/location_mock_catalogue.dart';
import 'package:ryvo_passenger/features/payments/domain/entities/payment_method.dart';
import 'package:ryvo_passenger/features/payments/domain/usecases/payment_usecases.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/entities/fare_estimate.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/usecases/ride_usecases.dart';
import 'package:ryvo_passenger/shared/entities/place.dart';
import 'package:ryvo_passenger/shared/enums/app_enums.dart';
import 'package:ryvo_passenger/shared/enums/ride_category.dart';
import 'package:ryvo_passenger/shared/models/place_model.dart';

/// A place from the mock catalogue, as the app sees it.
Place catalogPlace(String id) =>
    PlaceModel.fromJson(LocationMockCatalogue.byId(id)!).toEntity();

/// About 5 km apart: every ride category is available.
Place get koramangala => catalogPlace('plc_koramangala');
Place get indiranagar => catalogPlace('plc_indiranagar');

/// Drives the simulated ride server's clock.
///
/// Simulated time is real time plus [offset], so estimates stay fresh for
/// the client-side expiry check while tests jump the timeline forward.
class RideClock {
  RideClock() : controls = sl<MockRideControls>() {
    controls.now = () => DateTime.now().add(offset);
    controls.noDriverChance = 0;
  }

  final MockRideControls controls;
  Duration offset = Duration.zero;

  void advance(Duration by) => offset += by;
}

Future<PaymentMethod> paymentMethodOfType(PaymentMethodType type) async {
  final methods = (await sl<GetPaymentMethods>()()).valueOrNull!;
  return methods.firstWhere((m) => m.type == type);
}

/// Prices the trip through the real use case and builds a draft.
Future<BookingDraft> bookingDraft({
  RideCategory category = RideCategory.mini,
  PaymentMethodType payWith = PaymentMethodType.cash,
  Place? pickup,
  Place? destination,
}) async {
  final from = pickup ?? koramangala;
  final to = destination ?? indiranagar;
  final estimate = (await sl<EstimateFare>()(
    EstimateFareParams(pickup: from, destination: to),
  )).valueOrNull!;
  return BookingDraft(
    pickup: from,
    destination: to,
    estimate: estimate,
    option: estimate.option(category)!,
    paymentMethod: await paymentMethodOfType(payWith),
  );
}

/// The next [count] mock API calls fail with a network error.
void failNextApiCalls([int count = 1]) =>
    sl<MockApiSimulator>().failNext(MockFault.network, count: count);
