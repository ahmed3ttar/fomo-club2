import 'package:flutter_test/flutter_test.dart';
import 'package:fomo_club/features/guest/guest_portal_screen.dart';

void main() {
  group('GuestPassLink', () {
    test('parses the Firebase Hosting hash route', () {
      final value = GuestPassLink.fromUri(
        Uri.parse(
          'https://fomo-pantry.web.app/#/guest?session=AbCdEf123456&code=ab12cd34',
        ),
      );

      expect(value?.sessionId, 'AbCdEf123456');
      expect(value?.code, 'AB12CD34');
      expect(value?.isOfficeEntry, isFalse);
    });

    test(
      'accepts the permanent office QR route without expiring credentials',
      () {
        final value = GuestPassLink.fromUri(
          Uri.parse('https://fomo-pantry.web.app/#/guest'),
        );

        expect(value, isNotNull);
        expect(value?.isOfficeEntry, isTrue);
        expect(value?.sessionId, isEmpty);
        expect(value?.code, isEmpty);
      },
    );

    test('parses a clean path route', () {
      final value = GuestPassLink.fromUri(
        Uri.parse(
          'https://club.example/guest?session=GuestSession123&code=ZX90QW12',
        ),
      );

      expect(value?.sessionId, 'GuestSession123');
      expect(value?.code, 'ZX90QW12');
    });

    test('rejects missing, short or malformed pass values', () {
      expect(
        GuestPassLink.fromUri(
          Uri.parse('https://fomo-pantry.web.app/#/guest?session=x&code=1234'),
        ),
        isNull,
      );
      expect(
        GuestPassLink.fromUri(Uri.parse('https://fomo-pantry.web.app/')),
        isNull,
      );
    });
  });
}
