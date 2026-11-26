import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';

import 'package:fieldaudit/core/database/app_database.dart';

/// A fresh in-memory database (the trackex recipe: streams close
/// synchronously so widget tests don't complain about pending timers).
AppDatabase testDatabase() =>
    AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
