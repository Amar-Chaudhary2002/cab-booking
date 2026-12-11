import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/state/state_status.dart';
import 'package:ryvo_passenger/features/admin/presentation/cubit/admin_documents_cubit.dart';
import 'package:ryvo_passenger/features/admin/presentation/cubit/admin_drivers_cubit.dart';
import 'package:ryvo_passenger/features/admin/presentation/cubit/admin_vehicles_cubit.dart';
import 'package:ryvo_passenger/shared/enums/review_status.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/test_app.dart';

Map<String, dynamic> _driver(int id, String status) => {
  'id': id,
  'user_id': 100 + id,
  'license_number': 'DL$id',
  'approval_status': status,
  'is_online': false,
  'created_at': '2026-12-10T09:00:00',
};

Map<String, dynamic> _vehicle(int id, {required bool active}) => {
  'id': id,
  'driver_id': 4,
  'category_id': 2,
  'registration_number': 'KA0$id',
  'make': 'Bajaj',
  'model': 'RE',
  'color': 'Green',
  'is_active': active,
  'created_at': '2026-12-10T09:00:00',
};

void main() {
  late FakeHttpAdapter api;

  setUp(() async {
    api = FakeHttpAdapter((options) {
      final path = options.path;
      final body = options.data as Map<String, dynamic>? ?? const {};
      if (path == '/admin/drivers') {
        final status = options.queryParameters['approval_status'];
        return FakeResponse(200, [
          if (status == 'pending') ...[
            _driver(1, 'pending'),
            _driver(2, 'pending'),
          ],
        ]);
      }
      if (path == '/admin/drivers/1/approval') {
        return FakeResponse(200, _driver(1, body['approval_status'] as String));
      }
      if (path == '/admin/documents') return const FakeResponse(200, []);
      if (path == '/admin/vehicles') {
        return FakeResponse(200, [_vehicle(1, active: false)]);
      }
      if (path == '/admin/vehicles/1/approval') {
        return FakeResponse(
          200,
          _vehicle(1, active: body['is_active'] as bool),
        );
      }
      return const FakeResponse(404, {'detail': 'Not Found'});
    });
    await setUpTestDependencies(httpAdapter: api);
    await signIn('1');
  });
  tearDown(sl.reset);

  test('drivers: loads pending, approving removes it from the list', () async {
    final cubit = sl<AdminDriversCubit>();
    await cubit.load();
    expect(cubit.state.status, StateStatus.success);
    expect(cubit.state.items.map((d) => d.id), [1, 2]);
    expect(api.lastRequest.queryParameters, {'approval_status': 'pending'});

    final failure = await cubit.decide(1, approve: true);
    expect(failure, isNull);
    expect(api.lastRequest.method, 'PATCH');
    expect(api.lastRequest.data, {'approval_status': 'approved'});
    expect(cubit.state.items.map((d) => d.id), [2]);
    expect(cubit.state.processingIds, isEmpty);
  });

  test('drivers: switching filter reloads, empty list is "empty"', () async {
    final cubit = sl<AdminDriversCubit>();
    await cubit.filterChanged(ReviewStatus.approved);
    expect(cubit.state.filter, ReviewStatus.approved);
    expect(cubit.state.status, StateStatus.empty);
    expect(api.lastRequest.queryParameters, {'approval_status': 'approved'});
  });

  test('documents: 403 for non-admins keeps the status code', () async {
    api.responder = (_) =>
        const FakeResponse(403, {'detail': 'Admin access required'});
    final cubit = sl<AdminDocumentsCubit>();
    await cubit.load();
    expect(cubit.state.status, StateStatus.failure);
    expect(cubit.state.failure!.isForbidden, isTrue);
    expect(cubit.state.errorMessage, 'Admin access required');
  });

  test('vehicles: activating moves it out of "awaiting approval"', () async {
    final cubit = sl<AdminVehiclesCubit>();
    await cubit.load();
    expect(api.lastRequest.queryParameters, {'is_active': false});
    expect(cubit.state.items, hasLength(1));

    await cubit.decide(1, approve: true);
    expect(api.lastRequest.data, {'is_active': true});
    expect(cubit.state.status, StateStatus.empty);
  });

  test('a failed decision returns the failure and keeps the item', () async {
    final cubit = sl<AdminDriversCubit>();
    await cubit.load();
    api.responder = (_) => const FakeResponse(404, {'detail': 'Not found'});
    final failure = await cubit.decide(1, approve: false);
    expect(failure!.isNotFound, isTrue);
    expect(cubit.state.items.map((d) => d.id), [1, 2]);
  });
}
