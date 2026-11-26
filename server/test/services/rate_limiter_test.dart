import 'package:server/server.dart';
import 'package:test/test.dart';

void main() {
  test('allows max attempts per window, then says how long to wait', () {
    var now = DateTime(2026, 11, 26, 10);
    final limiter = RateLimiter(max: 3, window: const Duration(minutes: 15), clock: () => now);
    expect([for (var i = 0; i < 3; i++) limiter.hit('k')], [null, null, null]);
    expect(limiter.hit('k'), const Duration(minutes: 15));
    expect(limiter.hit('other'), isNull, reason: 'keys are separate');

    now = now.add(const Duration(minutes: 16));
    expect(limiter.hit('k'), isNull, reason: 'the window has passed');
  });

  test('LoginGuard: 10 tries per account, success resets it', () {
    final guard = LoginGuard();
    for (var i = 0; i < 10; i++) {
      guard.check('1.2.3.4', 'A@x.co');
    }
    expect(
      () => guard.check('1.2.3.4', 'a@x.co'),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 429)),
      reason: 'email case does not matter',
    );
    guard
      ..check('5.6.7.8', 'a@x.co') // another address is separate
      ..succeeded('1.2.3.4', 'a@x.co')
      ..check('1.2.3.4', 'a@x.co'); // allowed again after a success
  });
}
