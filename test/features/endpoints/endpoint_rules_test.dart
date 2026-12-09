import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';

void main() {
  group('validatePath', () {
    test('accepts normal paths, with or without leading slash', () {
      expect(EndpointRules.validatePath('/api/products'), isNull);
      expect(EndpointRules.validatePath('api/products'), isNull);
      expect(EndpointRules.validatePath('/'), isNull);
      expect(EndpointRules.validatePath('/api/users/:id'), isNull);
    });

    test('rejects empty paths', () {
      expect(EndpointRules.validatePath(''), isNotNull);
      expect(EndpointRules.validatePath('   '), isNotNull);
    });

    test('rejects spaces', () {
      expect(EndpointRules.validatePath('/api/my products'), contains('spaces'));
    });

    test('rejects query strings and fragments', () {
      expect(EndpointRules.validatePath('/api?x=1'), contains('Request tab'));
      expect(EndpointRules.validatePath('/api#top'), contains('Request tab'));
    });

    test('rejects empty segments', () {
      expect(EndpointRules.validatePath('/api//products'), contains('empty'));
    });

    test('rejects very long paths', () {
      expect(EndpointRules.validatePath('/${'a' * 200}'), isNotNull);
    });
  });

  group('normalizePath', () {
    test('adds the leading slash', () {
      expect(EndpointRules.normalizePath('api/products'), '/api/products');
    });

    test('removes trailing slashes but keeps the root', () {
      expect(EndpointRules.normalizePath('/api/products/'), '/api/products');
      expect(EndpointRules.normalizePath('/'), '/');
    });

    test('trims whitespace', () {
      expect(EndpointRules.normalizePath('  /api  '), '/api');
    });
  });

  group('status code and delay', () {
    test('status code must be 100-599', () {
      expect(EndpointRules.validateStatusCode(200), isNull);
      expect(EndpointRules.validateStatusCode(100), isNull);
      expect(EndpointRules.validateStatusCode(599), isNull);
      expect(EndpointRules.validateStatusCode(99), isNotNull);
      expect(EndpointRules.validateStatusCode(600), isNotNull);
    });

    test('delay must be 0-60000 ms', () {
      expect(EndpointRules.validateDelay(0), isNull);
      expect(EndpointRules.validateDelay(60000), isNull);
      expect(EndpointRules.validateDelay(-1), isNotNull);
      expect(EndpointRules.validateDelay(60001), isNotNull);
    });
  });

  group('validateAuthToken', () {
    test('is always valid when authentication is None', () {
      expect(EndpointRules.validateAuthToken(AuthType.none, 'has spaces'), isNull);
    });

    test('accepts an empty token (any bearer token allowed)', () {
      expect(EndpointRules.validateAuthToken(AuthType.bearer, ''), isNull);
      expect(EndpointRules.validateAuthToken(AuthType.bearer, '   '), isNull);
    });

    test('accepts a typical JWT-like token', () {
      expect(
        EndpointRules.validateAuthToken(AuthType.bearer, 'eyJhbGci.eyJzdWIi.sig-_'),
        isNull,
      );
    });

    test('rejects whitespace inside the token', () {
      expect(
        EndpointRules.validateAuthToken(AuthType.bearer, 'abc def'),
        contains('spaces'),
      );
    });

    test('rejects very long tokens', () {
      expect(
        EndpointRules.validateAuthToken(AuthType.bearer, 'a' * 4097),
        isNotNull,
      );
    });
  });
}
