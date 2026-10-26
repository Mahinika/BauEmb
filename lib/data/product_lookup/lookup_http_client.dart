import 'package:http/http.dart' as http;

const _mobileUserAgent =
    'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

class LookupHttpClient {
  LookupHttpClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> getBody(
    Uri uri, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final response = await _client
        .get(
          uri,
          headers: {
            'User-Agent': _mobileUserAgent,
            'Accept': 'text/html,application/json,*/*',
            'Accept-Language': 'sv-SE,sv;q=0.9',
            ...?headers,
          },
        )
        .timeout(timeout);

    if (response.statusCode >= 400) {
      throw ProductLookupHttpException(
        'HTTP ${response.statusCode} för ${uri.host}',
      );
    }
    return response.body;
  }

  Future<String> postJson(
    Uri uri, {
    required String body,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final response = await _client
        .post(
          uri,
          headers: {
            'User-Agent': _mobileUserAgent,
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            ...?headers,
          },
          body: body,
        )
        .timeout(timeout);

    if (response.statusCode >= 400) {
      throw ProductLookupHttpException(
        'HTTP ${response.statusCode} för ${uri.host}',
      );
    }
    return response.body;
  }

  void close() => _client.close();
}

class ProductLookupHttpException implements Exception {
  ProductLookupHttpException(this.message);

  final String message;

  @override
  String toString() => message;
}
