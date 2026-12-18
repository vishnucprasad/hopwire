import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/features/server/domain/server_settings.dart';

void main() {
  test('defaults are 127.0.0.1:8080', () {
    expect(ServerSettings.defaults.host, '127.0.0.1');
    expect(ServerSettings.defaults.port, 8080);
    expect(ServerSettings.defaults.baseUrl, 'http://127.0.0.1:8080');
  });

  group('parse', () {
    test('uses valid stored values', () {
      final s = ServerSettings.parse(host: 'localhost', port: '3000');
      expect(s.host, 'localhost');
      expect(s.port, 3000);
      expect(s.baseUrl, 'http://localhost:3000');
    });

    test('falls back to defaults when nothing is stored', () {
      expect(ServerSettings.parse(), ServerSettings.defaults);
    });

    test('trims whitespace', () {
      final s = ServerSettings.parse(host: '  0.0.0.0 ', port: ' 9000 ');
      expect(s.host, '0.0.0.0');
      expect(s.port, 9000);
    });

    test('a blank host falls back', () {
      expect(ServerSettings.parse(host: '   ').host, '127.0.0.1');
    });

    test('an invalid port falls back', () {
      for (final bad in ['abc', '', '0', '-5', '65536', '99999', '80.5']) {
        expect(ServerSettings.parse(port: bad).port, 8080, reason: bad);
      }
    });

    test('the port range limits are accepted', () {
      expect(ServerSettings.parse(port: '1').port, 1);
      expect(ServerSettings.parse(port: '65535').port, 65535);
    });

    test('one bad field does not discard the other', () {
      final s = ServerSettings.parse(host: 'myhost', port: 'nope');
      expect(s.host, 'myhost');
      expect(s.port, 8080);
    });
  });

  group('validation for the settings form', () {
    test('port', () {
      expect(ServerSettings.validatePort('8080'), isNull);
      expect(ServerSettings.validatePort('abc'), isNotNull);
      expect(ServerSettings.validatePort('0'), contains('between'));
      expect(ServerSettings.validatePort('70000'), contains('between'));
    });

    test('host', () {
      expect(ServerSettings.validateHost('127.0.0.1'), isNull);
      expect(ServerSettings.validateHost('  '), isNotNull);
      expect(ServerSettings.validateHost('a b'), contains('spaces'));
    });
  });

  test('value equality', () {
    expect(
      const ServerSettings(host: 'h', port: 1),
      const ServerSettings(host: 'h', port: 1),
    );
    expect(
      const ServerSettings(host: 'h', port: 1) ==
          const ServerSettings(host: 'h', port: 2),
      isFalse,
    );
  });
}
