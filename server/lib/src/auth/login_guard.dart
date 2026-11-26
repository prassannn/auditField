import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

import '../config.dart';
import '../http/api_error.dart';
import '../http/rate_limiter.dart';

/// Slows down password guessing: at most 10 tries per account+IP and 50
/// per IP, every 15 minutes. Over the limit → 429 "Too many attempts".
class LoginGuard {
  LoginGuard({RateLimiter? perAccount, RateLimiter? perIp})
    : _perAccount = perAccount ?? RateLimiter(max: 10, window: const Duration(minutes: 15)),
      _perIp = perIp ?? RateLimiter(max: 50, window: const Duration(minutes: 15));

  final RateLimiter _perAccount;
  final RateLimiter _perIp;

  static String clientIp(RequestContext context, Config config) {
    final forwarded = context.request.headers['x-forwarded-for'];
    if (config.trustProxy && forwarded != null && forwarded.isNotEmpty) {
      return forwarded.split(',').first.trim();
    }
    return context.request.connectionInfo.remoteAddress.address;
  }

  void check(String ip, String email) {
    final wait = _perIp.hit('ip:$ip') ?? _perAccount.hit('acct:$ip:${email.trim().toLowerCase()}');
    if (wait != null) {
      throw ApiError(
        HttpStatus.tooManyRequests,
        'too_many_attempts',
        'Too many attempts. Try again in ${(wait.inSeconds / 60).ceil()} minutes.',
      );
    }
  }

  /// A successful sign-in clears that account's counter.
  void succeeded(String ip, String email) =>
      _perAccount.reset('acct:$ip:${email.trim().toLowerCase()}');
}
