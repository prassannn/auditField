import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../auth/session_controller.dart';
import '../sync/sync_engine.dart';

typedef Json = Map<String, Object?>;

/// A deep copy, so an edit never changes the previous state by accident.
Json _copy(Json json) => jsonDecode(jsonEncode(json)) as Json;

@immutable
class BuilderState {
  const BuilderState({
    required this.formId,
    required this.json,
    required this.currentVersion,
    this.unsaved = false,
    this.busy = false,
  });

  final String formId;

  /// The draft definition, edited as plain JSON.
  final Json json;
  final int currentVersion;

  /// Edited since the last save.
  final bool unsaved;
  final bool busy;

  FormDefinition get definition => FormDefinition.fromJson(json);
  List<DefinitionIssue> get issues => checkDefinition(definition);

  List<Json> get sections => [for (final s in (json['sections'] as List? ?? const [])) s as Json];

  BuilderState copyWith({Json? json, int? currentVersion, bool? unsaved, bool? busy}) =>
      BuilderState(
        formId: formId,
        json: json ?? this.json,
        currentVersion: currentVersion ?? this.currentVersion,
        unsaved: unsaved ?? this.unsaved,
        busy: busy ?? this.busy,
      );
}

/// Edits one checklist's draft. Every change makes a NEW JSON copy (the
/// state is immutable), then Save sends it to the server; Publish freezes
/// it as a new version that phones download on their next sync.
class BuilderController extends AsyncNotifier<BuilderState> {
  BuilderController(this.formId);

  final String formId;

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<BuilderState> build() async {
    final form = await _api.get<Map<String, dynamic>>('/v1/forms/$formId');
    return BuilderState(
      formId: formId,
      json: Map<String, Object?>.from(form['definition'] as Map),
      currentVersion: form['currentVersion'] as int,
    );
  }

  void _edit(void Function(Json json) change) {
    final current = state.value;
    if (current == null) return;
    final next = _copy(current.json);
    change(next);
    state = AsyncData(current.copyWith(json: next, unsaved: true));
  }

  List<Json> _sections(Json json) => (json['sections'] as List).cast<Json>();

  Json? _field(Json json, String fieldId) {
    for (final s in _sections(json)) {
      for (final f in (s['fields'] as List).cast<Json>()) {
        if (f['id'] == fieldId) return f;
      }
    }
    return null;
  }

  // ---- Form ----

  void setFormInfo({String? title, String? description, bool? scoring}) => _edit((json) {
    if (title != null) json['title'] = title;
    if (description != null) json['description'] = description.isEmpty ? null : description;
    if (scoring != null) {
      json['scoringEnabled'] = scoring;
      // Switching scoring on with no bands: start with the standard ones.
      if (scoring && (json['gradeBands'] as List? ?? const []).isEmpty) {
        json['gradeBands'] = [for (final b in defaultGradeBands) b.toJson()];
      }
    }
  });

  void setGradeBands(List<Json> bands) => _edit((json) => json['gradeBands'] = bands);

  // ---- Sections ----

  String addSection() {
    final id = newId('s', idsInDefinition(state.value!.json));
    _edit((json) => (json['sections'] ??= <Object?>[]) as List..add(defaultSectionJson(id)));
    return id;
  }

  void updateSection(String sectionId, Json changes) => _edit((json) {
    _sections(json).firstWhere((s) => s['id'] == sectionId).addAll(changes);
  });

  void removeSection(String sectionId) =>
      _edit((json) => _sections(json).removeWhere((s) => s['id'] == sectionId));

  void moveSection(int from, int to) => _edit((json) {
    final list = _sections(json);
    list.insert(to > from ? to - 1 : to, list.removeAt(from));
  });

  // ---- Questions ----

  String addField(String sectionId, FieldType type) {
    final id = newId('q', idsInDefinition(state.value!.json));
    _edit((json) {
      final section = _sections(json).firstWhere((s) => s['id'] == sectionId);
      (section['fields'] as List).add(defaultFieldJson(type, id));
    });
    return id;
  }

  /// Replaces a question with its edited JSON (from the question editor).
  void updateField(Json field) => _edit((json) {
    for (final s in _sections(json)) {
      final fields = (s['fields'] as List).cast<Json>();
      final i = fields.indexWhere((f) => f['id'] == field['id']);
      if (i >= 0) fields[i] = _copy(field);
    }
  });

  void removeField(String fieldId) => _edit((json) {
    for (final s in _sections(json)) {
      (s['fields'] as List).removeWhere((f) => (f as Json)['id'] == fieldId);
    }
  });

  void duplicateField(String fieldId) {
    final taken = idsInDefinition(state.value!.json);
    _edit((json) {
      for (final s in _sections(json)) {
        final fields = (s['fields'] as List).cast<Json>();
        final i = fields.indexWhere((f) => f['id'] == fieldId);
        if (i < 0) continue;
        final copy = _copy(fields[i])
          ..['id'] = newId('q', taken)
          ..['label'] = '${fields[i]['label']} (copy)';
        fields.insert(i + 1, copy);
      }
    });
  }

  /// Drag-and-drop inside a section: move the question at [from] so it ends
  /// up at position [to].
  void moveField(String sectionId, int from, int to) => _edit((json) {
    final fields = _sections(json).firstWhere((s) => s['id'] == sectionId)['fields'] as List;
    fields.insert(to, fields.removeAt(from));
  });

  Json? field(String fieldId) {
    final f = _field(state.value!.json, fieldId);
    return f == null ? null : _copy(f);
  }

  // ---- Server ----

  Future<void> save() async {
    final current = state.value!;
    state = AsyncData(current.copyWith(busy: true));
    try {
      await _api.put<void>('/v1/forms/$formId', {'definition': current.json});
      state = AsyncData(state.value!.copyWith(unsaved: false, busy: false));
    } finally {
      if (state.value!.busy) state = AsyncData(state.value!.copyWith(busy: false));
    }
  }

  /// Saves, then publishes. Returns the server's warnings (errors throw).
  Future<List<String>> publish() async {
    await save();
    state = AsyncData(state.value!.copyWith(busy: true));
    try {
      final result = await _api.post<Map<String, dynamic>>('/v1/forms/$formId/publish', {});
      state = AsyncData(
        state.value!.copyWith(currentVersion: result['currentVersion'] as int, busy: false),
      );
      // Phones (including this one) get the new version on the next sync.
      await ref.read(syncEngineProvider.notifier).sync();
      return [
        for (final w in (result['warnings'] as List? ?? const [])) '${(w as Map)['message']}',
      ];
    } finally {
      if (state.value!.busy) state = AsyncData(state.value!.copyWith(busy: false));
    }
  }
}

final builderControllerProvider = AsyncNotifierProvider.autoDispose
    .family<BuilderController, BuilderState, String>(BuilderController.new);

/// All checklists, including drafts (admins only; online).
final builderFormsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(currentOrgProvider);
  final list = await ref.watch(apiClientProvider).get<List<dynamic>>('/v1/forms');
  return list.cast<Map<String, dynamic>>();
});
