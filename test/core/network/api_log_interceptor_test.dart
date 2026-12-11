import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/core/network/api_log_interceptor.dart';

import '../../helpers/fake_http_adapter.dart';

void main() {
  late List<String> lines;
  late FakeHttpAdapter adapter;
  late Dio dio;

  Dio build({bool maskSecrets = true}) =>
      Dio(BaseOptions(baseUrl: 'https://api.test.example/api/v1'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          ApiLogInterceptor(maskSecrets: maskSecrets, printer: lines.add),
        );

  setUp(() {
    lines = [];
    adapter = FakeHttpAdapter(
      (_) => const FakeResponse(200, {
        'access_token': 'eyJhbGciOiJIUzI1NiJ9.payload.signature-part',
        'user': {'id': 11},
      }),
    );
    dio = build();
  });

  test('prints request and response boxes', () async {
    await dio.post<dynamic>(
      '/auth/login',
      data: {'email_or_phone': 'test@example.com', 'password': 'amar@12345'},
      options: Options(
        headers: {'Authorization': 'Bearer abcdefghijklmnopqrstuvwxyz'},
      ),
    );
    final log = lines.join('\n');

    expect(
      log,
      contains(
        '│ [http-request] [POST] https://api.test.example/api/v1/auth/login',
      ),
    );
    expect(log, contains('│ Headers: {'));
    expect(log, contains('│ Body: {'));
    expect(log, contains('│   "email_or_phone": "test@example.com"'));
    expect(
      log,
      contains(
        '│ [http-response] [POST] https://api.test.example/api/v1/auth/login',
      ),
    );
    expect(log, contains('│ Status: 200'));
    expect(log, contains('│ Data: {'));
    expect(log, contains('│     "id": 11'));
    expect(lines.where((l) => l.startsWith('┌')), hasLength(2));
    expect(lines.where((l) => l.startsWith('└')), hasLength(2));
  });

  test('hides passwords and shortens tokens by default', () async {
    await dio.post<dynamic>(
      '/auth/login',
      data: {'password': 'amar@12345'},
      options: Options(
        headers: {'Authorization': 'Bearer abcdefghijklmnopqrstuvwxyz'},
      ),
    );
    final log = lines.join('\n');

    expect(log, isNot(contains('amar@12345')));
    expect(log, contains('"password": "••••••••"'));
    expect(log, contains('Bearer abcdefghij…uvwxyz'));
    expect(log, contains('"access_token": "eyJhbGciOi…e-part"'));
  });

  test('maskSecrets: false prints raw values', () async {
    dio = build(maskSecrets: false);
    await dio.post<dynamic>('/auth/login', data: {'password': 'amar@12345'});
    expect(lines.join('\n'), contains('"password": "amar@12345"'));
  });

  test('errors print status and the server body', () async {
    adapter.responder = (_) =>
        const FakeResponse(401, {'detail': 'Invalid email/phone or password.'});
    await expectLater(
      dio.post<dynamic>('/auth/login'),
      throwsA(isA<DioException>()),
    );
    final log = lines.join('\n');
    expect(log, contains('│ [http-error] [POST]'));
    expect(log, contains('│ Status: 401'));
    expect(log, contains('"detail": "Invalid email/phone or password."'));
  });

  test('multipart bodies list fields and file names', () async {
    await dio.post<dynamic>(
      '/drivers/me/documents',
      data: FormData.fromMap({
        'document_type': 'driving_license',
        'file': MultipartFile.fromBytes([1, 2, 3], filename: 'licence.jpg'),
      }),
    );
    final log = lines.join('\n');
    expect(log, contains('"document_type": "driving_license"'));
    expect(log, contains('<file licence.jpg (3 bytes)>'));
  });
}
