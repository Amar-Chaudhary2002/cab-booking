import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/state/state_status.dart';
import 'package:ryvo_passenger/features/driver/data/models/driver_requests.dart';
import 'package:ryvo_passenger/features/driver/domain/entities/driver_options.dart';
import 'package:ryvo_passenger/features/driver/presentation/cubit/document_upload_cubit.dart';
import 'package:ryvo_passenger/features/driver/presentation/cubit/driver_dashboard_cubit.dart';
import 'package:ryvo_passenger/features/driver/presentation/cubit/driver_register_cubit.dart';
import 'package:ryvo_passenger/features/driver/presentation/cubit/vehicle_register_cubit.dart';
import 'package:ryvo_passenger/shared/enums/review_status.dart';
import 'package:ryvo_passenger/shared/enums/user_role.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/test_app.dart';

Map<String, dynamic> driverJson({String status = 'pending'}) => {
  'id': 4,
  'user_id': 21,
  'license_number': 'DL0420110012345',
  'approval_status': status,
  'is_online': false,
};

/// Fake backend for the driver endpoints (and login as a driver).
FakeHttpAdapter fakeDriverApi() => FakeHttpAdapter((options) {
  return switch (options.path) {
    '/drivers/register' => FakeResponse(201, {
      'message': 'Driver registered. Awaiting approval.',
      'user_id': 21,
      'driver': driverJson(),
    }),
    '/auth/login' => FakeResponse(
      200,
      loginJson(
        sub: '21',
        user: userJson(id: 21, role: 'driver'),
      ),
    ),
    '/drivers/me/documents' => const FakeResponse(201, {
      'id': 7,
      'driver_id': 4,
      'document_type': 'driving_license',
      'verification_status': 'pending',
      'uploaded_at': '2026-12-10T10:00:00',
    }),
    '/drivers/me/vehicles' => const FakeResponse(201, {
      'id': 3,
      'driver_id': 4,
      'category_id': 4,
      'registration_number': 'KA01AB1234',
      'make': 'Maruti Suzuki',
      'model': 'Dzire',
      'color': 'White',
      'is_active': false,
      'created_at': '2026-12-10T10:05:00',
    }),
    _ => const FakeResponse(404, {'detail': 'Not Found'}),
  };
});

void main() {
  late FakeHttpAdapter api;

  setUp(() async {
    api = fakeDriverApi();
    await setUpTestDependencies(httpAdapter: api);
  });
  tearDown(sl.reset);

  test('register (201) then signs in as a driver', () async {
    final cubit = sl<DriverRegisterCubit>();
    await cubit.submit(
      fullName: 'Imran Khan',
      email: 'Imran@Example.com',
      phone: '9123456780',
      password: 'secret123',
      licenseNumber: 'dl0420110012345',
    );

    expect(cubit.state.status, StateStatus.success);
    expect(cubit.state.driver!.approvalStatus, ReviewStatus.pending);
    expect(cubit.state.user!.userRole, UserRole.driver);
    final register = api.requests.first;
    expect(register.path, '/drivers/register');
    expect(register.data, {
      'full_name': 'Imran Khan',
      'email': 'imran@example.com',
      'phone': '9123456780',
      'password': 'secret123',
      'license_number': 'DL0420110012345',
    });
    expect(register.headers.containsKey('Authorization'), isFalse);
  });

  test('register 409 is a page-level conflict', () async {
    api.responder = (_) => const FakeResponse(409, {
      'detail': 'An account with that email or phone already exists.',
    });
    final cubit = sl<DriverRegisterCubit>();
    await cubit.submit(
      fullName: 'Imran Khan',
      email: 'imran@example.com',
      phone: '9123456780',
      password: 'secret123',
      licenseNumber: 'DL01',
    );
    expect(cubit.state.failure!.isConflict, isTrue);
    expect(cubit.state.fieldErrors, isEmpty);
  });

  test('document upload sends multipart with the bearer token', () async {
    await signIn('21');
    final cubit = sl<DocumentUploadCubit>(
      param1: DriverOptions.documentTypes.first,
    )..fileChanged(const UploadFile(name: 'licence.jpg', bytes: [1, 2, 3]));
    await cubit.submit();

    expect(cubit.state.status, StateStatus.success);
    expect(cubit.state.document!.documentLabel, 'Driving license');
    final request = api.lastRequest;
    expect(request.path, '/drivers/me/documents');
    expect(request.headers['Authorization'], startsWith('Bearer '));
    final form = request.data as FormData;
    expect(form.fields.single.key, 'document_type');
    expect(form.fields.single.value, 'driving_license');
    expect(form.files.single.value.filename, 'licence.jpg');
  });

  test('upload by a non-driver shows a 403 failure', () async {
    await signIn('21');
    api.responder = (_) =>
        const FakeResponse(403, {'detail': 'Driver access required'});
    final cubit = sl<DocumentUploadCubit>()
      ..fileChanged(const UploadFile(name: 'a.pdf', bytes: [1]));
    await cubit.submit();
    expect(cubit.state.status, StateStatus.failure);
    expect(cubit.state.failure!.isForbidden, isTrue);
  });

  test('vehicle registration (201) and 422 field errors', () async {
    await signIn('21');
    final cubit = sl<VehicleRegisterCubit>();
    await cubit.submit(
      categoryId: 4,
      registrationNumber: 'ka01ab1234',
      make: 'Maruti Suzuki',
      model: 'Dzire',
      color: 'White',
    );
    expect(cubit.state.status, StateStatus.success);
    expect(cubit.state.vehicle!.title, 'Maruti Suzuki Dzire');
    expect((api.lastRequest.data as Map)['registration_number'], 'KA01AB1234');

    api.responder = (_) => const FakeResponse(422, {
      'detail': [
        {
          'loc': ['body', 'registration_number'],
          'msg': 'String should have at least 3 characters',
        },
      ],
    });
    await cubit.submit(
      categoryId: 4,
      registrationNumber: 'K',
      make: 'a',
      model: 'b',
      color: 'c',
    );
    expect(cubit.state.failure!.statusCode, 422);
    expect(cubit.state.fieldErrors.keys, ['registration_number']);
  });

  test('dashboard keeps the latest upload per document type', () async {
    final cubit = sl<DriverDashboardCubit>();
    await signIn('21');
    final upload = sl<DocumentUploadCubit>()
      ..fileChanged(const UploadFile(name: 'a.jpg', bytes: [1]));
    await upload.submit();
    cubit
      ..documentUploaded(upload.state.document!)
      ..documentUploaded(upload.state.document!);
    expect(cubit.state.documents, hasLength(1));
    expect(cubit.state.hasDocument('driving_license'), isTrue);

    cubit.reset();
    expect(cubit.state.documents, isEmpty);
  });
}
