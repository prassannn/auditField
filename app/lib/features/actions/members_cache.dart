import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/database/app_database.dart';
import '../auth/session_controller.dart';

typedef Member = ({String id, String name, String role});

/// The organization's people, for picking an action's owner. Fetched when
/// online and remembered, so the picker also works in a basement with no
/// signal.
final membersCacheProvider = FutureProvider.autoDispose<List<Member>>((ref) async {
  final orgId = ref.watch(currentOrgProvider)?.id ?? '';
  final db = ref.watch(appDatabaseProvider);
  final key = 'members.$orgId';
  List<Member> parse(List<dynamic> list) => [
    for (final m in list.cast<Map<String, dynamic>>())
      (id: m['userId'] as String, name: m['name'] as String, role: m['role'] as String),
  ];
  try {
    final list = await ref.read(apiClientProvider).get<List<dynamic>>('/v1/members');
    await db.writeKv(key, jsonEncode(list));
    return parse(list);
  } on ApiException {
    final cached = await db.readKv(key);
    return cached == null ? const [] : parse(jsonDecode(cached) as List<dynamic>);
  }
});
