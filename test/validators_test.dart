import 'package:equipshare/core/validators/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('порожній рядок — помилка', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
    });
    test('некоректний формат — помилка', () {
      expect(Validators.email('abc'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });
    test('коректний email — null', () {
      expect(Validators.email('researcher@lab-ops.com'), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('коротший за 8 символів — помилка', () {
      expect(Validators.newPassword('a1!'), isNotNull);
    });
    test('без спецсимволу — помилка', () {
      expect(Validators.newPassword('abcdefgh1'), isNotNull);
    });
    test('8+ символів зі спецсимволом — null', () {
      expect(Validators.newPassword('abcdefg!'), isNull);
    });
  });

  group('Validators.matches', () {
    test('різні значення — помилка, однакові — null', () {
      final v = Validators.matches(() => 'secret!1');
      expect(v('other'), isNotNull);
      expect(v('secret!1'), isNull);
    });
  });

  group('Validators.httpsUrl', () {
    test('приймає лише https', () {
      expect(Validators.httpsUrl('http://a.com/x.png'), isNotNull);
      expect(Validators.httpsUrl('not a url'), isNotNull);
      expect(Validators.httpsUrl('https://a.com/x.png'), isNull);
    });
  });
}
