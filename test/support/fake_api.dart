import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers by path from [routes]; records every call.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.routes);
  final Map<String, (int, Object?, Map<String, List<String>>) Function(RequestOptions)> routes;
  final calls = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add('${o.method} ${o.path}');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final route = routes[o.path];
    if (route == null) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    final (status, data, headers) = route(o);
    return ResponseBody.fromString(
      data == null ? '' : jsonEncode(data),
      status,
      headers: {
        'content-type': ['application/json'],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object> err(String code, String message) => {
  'error': {'code': code, 'message': message},
};
