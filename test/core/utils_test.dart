import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/core/utils/debouncer.dart';
import 'package:ryvo_passenger/core/utils/validators.dart';

void main() {
  group('Validators.phoneNumber', () {
    String? check(String v) => Validators.phoneNumber(v);

    test('accepts a well-formed number', () {
      expect(check('9876543210'), isNull);
    });

    test('rejects empty, non-digit, short and all-zero input', () {
      expect(check(''), 'Enter your mobile number');
      expect(check('98765abcde'), 'Use digits only');
      expect(check('98765'), 'Mobile number must be 10 digits');
      expect(check('0000000000'), 'Enter a valid mobile number');
    });
  });

  test('Validators.password needs at least 8 characters', () {
    expect(Validators.password(''), 'Enter your password');
    expect(Validators.password('short'), 'Use at least 8 characters');
    expect(Validators.password('amar@12345'), isNull);
  });

  test('Validators.emailOrPhone checks whichever was typed', () {
    expect(Validators.emailOrPhone(''), 'Enter your email or mobile number');
    expect(Validators.emailOrPhone('test@example.com'), isNull);
    expect(Validators.emailOrPhone('test@'), 'Enter a valid email address');
    expect(Validators.emailOrPhone('7049820851'), isNull);
    expect(Validators.emailOrPhone('70498'), 'Mobile number must be 10 digits');
  });

  test('Validators.fullName', () {
    expect(Validators.fullName('Priya Nair'), isNull);
    expect(Validators.fullName("D'Souza-Rao"), isNull);
    expect(Validators.fullName(''), 'Enter your name');
    expect(Validators.fullName('A'), 'Name is too short');
    expect(Validators.fullName('R2D2'), 'Use letters only');
  });

  test('Validators.email', () {
    expect(Validators.email('priya@example.com'), isNull);
    expect(Validators.email('priya@'), 'Enter a valid email address');
    expect(Validators.email(''), 'Enter your email address');
    expect(Validators.email('', required: false), isNull);
  });

  test('Debouncer runs only the last action after the quiet period', () {
    fakeAsync((async) {
      final debouncer = Debouncer(const Duration(milliseconds: 300));
      final calls = <int>[];
      debouncer.run(() => calls.add(1));
      async.elapse(const Duration(milliseconds: 200));
      debouncer.run(() => calls.add(2));
      async.elapse(const Duration(milliseconds: 299));
      expect(calls, isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      expect(calls, [2]);

      debouncer.run(() => calls.add(3));
      debouncer.dispose();
      async.elapse(const Duration(seconds: 1));
      expect(calls, [2]);
    });
  });
}
