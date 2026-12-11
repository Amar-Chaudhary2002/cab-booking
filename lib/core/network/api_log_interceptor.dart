import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Prints every request, response and error as a readable box:
///
/// ```text
/// ┌────────────────────────────────────────
/// │ [http-request] [POST] https://host/api/v1/auth/login
/// │ Headers: { ... }
/// │ Body: { ... }
/// └────────────────────────────────────────
/// ┌────────────────────────────────────────
/// │ [http-response] [POST] https://host/api/v1/auth/login
/// │ Status: 200
/// │ Message: OK
/// │ Data: { ... }
/// │ Headers: { ... }
/// └────────────────────────────────────────
/// ```
///
/// Added only in debug builds (see `ApiClient`). With [maskSecrets] on,
/// passwords are hidden and tokens shortened so they never sit in full in
/// the device log; turn it off to see raw values while debugging auth.
class ApiLogInterceptor extends Interceptor {
  ApiLogInterceptor({
    this.maskSecrets = true,
    this.logHeaders = true,
    void Function(String line)? printer,
  }) : _print = printer ?? _debugPrintLine;

  final bool maskSecrets;
  final bool logHeaders;
  final void Function(String line) _print;

  static const int _width = 110;
  static const _encoder = JsonEncoder.withIndent('  ');
  static const _secretKeys = {'password', 'new_password', 'old_password'};
  static const _tokenKeys = {'access_token', 'refresh_token', 'token'};

  static void _debugPrintLine(String line) => debugPrint(line);

  /// A one-line note inside the network log (e.g. token refresh).
  static void note(String message) => debugPrint('│ [http-auth] $message');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _box([
      '[http-request] [${options.method}] ${options.uri}',
      if (logHeaders) ..._section('Headers', _headers(options.headers)),
      if (options.data != null) ..._section('Body', _body(options.data)),
    ]);
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final request = response.requestOptions;
    _box([
      '[http-response] [${request.method}] ${request.uri}',
      'Status: ${response.statusCode}',
      'Message: ${response.statusMessage ?? ''}',
      ..._section('Data', _body(response.data)),
      if (logHeaders) ..._section('Headers', response.headers.map),
    ]);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final request = err.requestOptions;
    final response = err.response;
    _box([
      '[http-error] [${request.method}] ${request.uri}',
      'Status: ${response?.statusCode ?? '-'}',
      'Type: ${err.type.name}',
      'Message: ${response?.statusMessage ?? err.message ?? ''}',
      if (response?.data != null) ..._section('Data', _body(response!.data)),
    ]);
    handler.next(err);
  }

  void _box(List<String> lines) {
    _print('┌${'─' * _width}');
    for (final line in lines) {
      _print('│ $line');
    }
    _print('└${'─' * _width}');
  }

  /// "Label: {" + indented JSON lines (first line joins the label).
  List<String> _section(String label, Object? value) {
    final lines = _pretty(value).split('\n');
    return ['$label: ${lines.first}', ...lines.skip(1)];
  }

  String _pretty(Object? value) {
    if (value == null) return 'null';
    if (value is String) {
      try {
        return _encoder.convert(jsonDecode(value));
      } on FormatException {
        return value;
      }
    }
    try {
      return _encoder.convert(value);
    } on Object {
      return value.toString();
    }
  }

  Map<String, Object?> _headers(Map<String, dynamic> headers) => {
    for (final entry in headers.entries)
      entry.key: entry.key.toLowerCase() == 'authorization'
          ? _maskAuthorization(entry.value?.toString())
          : entry.value,
  };

  Object? _body(Object? data) {
    if (data is FormData) {
      return {
        for (final field in data.fields) field.key: field.value,
        for (final file in data.files)
          file.key:
              '<file ${file.value.filename ?? ''} (${file.value.length} bytes)>',
      };
    }
    return maskSecrets ? _maskJson(data) : data;
  }

  Object? _maskJson(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key: switch (entry.key.toString()) {
            final key when _secretKeys.contains(key) => '••••••••',
            final key when _tokenKeys.contains(key) && entry.value is String =>
              _shorten(entry.value as String),
            _ => _maskJson(entry.value),
          },
      };
    }
    if (value is List) return [for (final item in value) _maskJson(item)];
    return value;
  }

  String? _maskAuthorization(String? value) {
    if (value == null || !maskSecrets) return value;
    const prefix = 'Bearer ';
    return value.startsWith(prefix)
        ? '$prefix${_shorten(value.substring(prefix.length))}'
        : _shorten(value);
  }

  static String _shorten(String token) => token.length <= 20
      ? token
      : '${token.substring(0, 10)}…${token.substring(token.length - 6)}';
}
