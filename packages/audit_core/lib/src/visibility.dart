/// Which questions are live, given the current answers.
/// Port of auditForm `lib/audits/visibility.ts`.
///
/// Scoring, validation, auto-fail, progress and the conduct screen all use
/// this ONE function, so they can never disagree about what is visible.
library;

import 'package:meta/meta.dart';

import 'answers.dart';
import 'conditions.dart';
import 'models.dart';

@immutable
class VisibilityResult {
  const VisibilityResult({required this.visibleFieldIds, required this.hiddenSectionIds});

  /// Input questions currently shown.
  final Set<String> visibleFieldIds;

  /// Sections switched off by their OWN condition (heading hidden too).
  final Set<String> hiddenSectionIds;
}

/// Resolves every condition in the form.
///
/// **Cascade:** a rule whose controller is hidden is false, whatever its
/// operator, because the hidden answer is stale. So hiding a question also
/// hides everything that depends on it.
///
/// **Why the loop always ends:** hiding more can only turn rules from true
/// to false, never back. So we start with everything visible and keep
/// removing until nothing changes; each pass removes something or stops.
///
/// A rule pointing at a question that doesn't exist (or at a structural
/// field) is ignored: it's safer to ask one question too many than to hide
/// a required one forever.
VisibilityResult resolveVisibility(FormDefinition definition, Answers answers) {
  final fields = definition.inputFields.toList();
  final byId = {for (final f in fields) f.field.id: f.field};
  final sectionOf = {for (final f in fields) f.field.id: f.section.id};

  ConditionGroup? prune(ConditionGroup? group) {
    if (group == null) return null;
    final rules = group.rules.where((r) => byId.containsKey(r.fieldId)).toList();
    return rules.isEmpty ? null : ConditionGroup(matchAll: group.matchAll, rules: rules);
  }

  // `key: ?value` adds the entry only when value isn't null.
  final fieldConditions = <String, ConditionGroup>{
    for (final f in fields) f.field.id: ?prune(f.field.condition),
  };
  final sectionConditions = <String, ConditionGroup>{
    for (final s in definition.sections) s.id: ?prune(s.condition),
  };

  final visible = byId.keys.toSet();
  final hiddenSections = <String>{};

  bool holds(ConditionGroup group) {
    bool test(ConditionRule r) =>
        visible.contains(r.fieldId) && evaluateRule(r, byId[r.fieldId]!, answers[r.fieldId]);
    return group.matchAll ? group.rules.every(test) : group.rules.any(test);
  }

  final limit = fields.length + sectionConditions.length + 1;
  for (var pass = 0; pass < limit; pass++) {
    var changed = false;
    for (final MapEntry(key: sectionId, value: group) in sectionConditions.entries) {
      if (hiddenSections.contains(sectionId) || holds(group)) continue;
      hiddenSections.add(sectionId);
      changed = true;
    }
    for (final id in visible.toList()) {
      final group = fieldConditions[id];
      if (hiddenSections.contains(sectionOf[id]) || (group != null && !holds(group))) {
        visible.remove(id);
        changed = true;
      }
    }
    if (!changed) break;
  }
  return VisibilityResult(visibleFieldIds: visible, hiddenSectionIds: hiddenSections);
}

Set<String> visibleFieldIds(FormDefinition definition, Answers answers) =>
    resolveVisibility(definition, answers).visibleFieldIds;

/// How far through the form the inspector is.
typedef Progress = ({int answered, int total, int percent});

/// Over the LIVE questions only: answering a question that hides three
/// others moves the bar forward instead of leaving it stuck.
Progress answeredProgress(FormDefinition definition, Answers answers) {
  final visible = visibleFieldIds(definition, answers);
  final answered = visible.where((id) => isAnswered(answers[id])).length;
  final total = visible.length;
  return (
    answered: answered,
    total: total,
    percent: total == 0 ? 0 : (answered * 100 / total).round(),
  );
}

@immutable
class SectionProgress {
  const SectionProgress({
    required this.sectionId,
    required this.title,
    required this.answered,
    required this.total,
  });

  final String sectionId;
  final String title;
  final int answered;
  final int total;

  int get percent => total == 0 ? 0 : (answered * 100 / total).round();
}

/// The same counts per section (for the "jump to section" menu).
/// Sections with no visible questions are left out.
List<SectionProgress> sectionProgress(FormDefinition definition, Answers answers) {
  final visible = visibleFieldIds(definition, answers);
  final out = <SectionProgress>[];
  for (final section in definition.sections) {
    final ids = [
      for (final f in section.fields)
        if (f.type.isInput && visible.contains(f.id)) f.id,
    ];
    if (ids.isEmpty) continue;
    out.add(
      SectionProgress(
        sectionId: section.id,
        title: section.title.isEmpty ? 'Untitled section' : section.title,
        answered: ids.where((id) => isAnswered(answers[id])).length,
        total: ids.length,
      ),
    );
  }
  return out;
}
