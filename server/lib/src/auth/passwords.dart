import 'dart:isolate';

import 'package:bcrypt/bcrypt.dart';

/// bcrypt is deliberately SLOW (to make guessing passwords expensive), so it
/// runs on a separate isolate (thread) and doesn't freeze other requests.
Future<String> hashPassword(String password, {int rounds = 10}) => Isolate.run(
  () => BCrypt.hashpw(password, BCrypt.gensalt(logRounds: rounds)),
);

Future<bool> verifyPassword(String password, String hash) =>
    Isolate.run(() => BCrypt.checkpw(password, hash));

final _dummyHashes = <int, Future<String>>{};

/// A real hash of a random value, checked when the email doesn't exist, so a
/// wrong email takes as long as a wrong password and attackers can't tell
/// which emails have accounts. Computed once per cost setting.
Future<String> dummyHash(int rounds) => _dummyHashes[rounds] ??= hashPassword(
  'not-a-real-password',
  rounds: rounds,
);
