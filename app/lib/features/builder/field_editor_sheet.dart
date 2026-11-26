import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'builder_controller.dart';

/// Opens the editor for one question; saving writes it back to the draft.
Future<void> showFieldEditor(
  BuildContext context, {
  required String formId,
  required String fieldId,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => _FieldEditor(formId: formId, fieldId: fieldId),
  ),
);

const _choiceTypes = {
  FieldType.yesNo,
  FieldType.passFailNa,
  FieldType.compliance,
  FieldType.dropdown,
  FieldType.radio,
  FieldType.multiSelect,
  FieldType.checkboxGroup,
  FieldType.severity,
  FieldType.weightedScore,
};

class _FieldEditor extends ConsumerStatefulWidget {
  const _FieldEditor({required this.formId, required this.fieldId});

  final String formId;
  final String fieldId;

  @override
  ConsumerState<_FieldEditor> createState() => _FieldEditorState();
}

class _FieldEditorState extends ConsumerState<_FieldEditor> {
  late Json _f;

  @override
  void initState() {
    super.initState();
    _f = ref.read(builderControllerProvider(widget.formId).notifier).field(widget.fieldId) ?? {};
  }

  FieldType get _type => FieldType.fromWire(_f['type']);
  List<Json> get _options => [for (final o in (_f['options'] as List? ?? const [])) o as Json];

  void _set(String key, Object? value) =>
      setState(() => value == null ? _f.remove(key) : _f[key] = value);

  void _setOption(int i, String key, Object? value) => setState(() {
    final options = _options;
    value == null ? options[i].remove(key) : options[i][key] = value;
    _f['options'] = options;
  });

  void _save() {
    ref.read(builderControllerProvider(widget.formId).notifier).updateField(_f);
    Navigator.pop(context);
  }

  /// Questions that come BEFORE this one (a condition can only look back).
  List<AuditField> _earlierQuestions() {
    final definition = ref.read(builderControllerProvider(widget.formId)).value!.definition;
    final out = <AuditField>[];
    for (final ref in definition.inputFields) {
      if (ref.field.id == widget.fieldId) break;
      out.add(ref.field);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scoring =
        ref.read(builderControllerProvider(widget.formId)).value?.json['scoringEnabled'] == true;
    final isInput = _type.isInput;
    return Scaffold(
      appBar: AppBar(
        title: Text(fieldTypeLabel(_type)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(onPressed: _save, child: const Text('Done')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Text(
            label: isInput ? 'Question' : 'Text to show',
            value: '${_f['label'] ?? ''}',
            lines: 2,
            autofocus: '${_f['label'] ?? ''}'.isEmpty,
            onChanged: (v) => _set('label', v),
          ),
          if (isInput) ...[
            const SizedBox(height: 12),
            _Text(
              label: 'Help text (optional)',
              value: '${_f['help'] ?? ''}',
              onChanged: (v) => _set('help', v.isEmpty ? null : v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Required'),
              value: _f['required'] == true,
              onChanged: (v) => _set('required', v ? true : null),
            ),
          ],
          if (_choiceTypes.contains(_type)) ..._optionsEditor(text, scoring),
          if (_type == FieldType.temperature) ..._temperatureEditor(),
          if (_type == FieldType.number || _type == FieldType.slider) ..._rangeEditor(),
          if (_type == FieldType.rating)
            _NumberField(label: 'Stars', value: _f['max'], onChanged: (v) => _set('max', v ?? 5)),
          if (scoring && isInput)
            _NumberField(
              label: 'Weight (points ×)',
              value: _f['weight'],
              onChanged: (v) => _set('weight', v),
            ),
          if (isInput) ..._extrasEditor(text),
          if (isInput || _type == FieldType.instruction) ..._conditionEditor(text),
        ],
      ),
    );
  }

  List<Widget> _optionsEditor(TextTheme text, bool scoring) => [
    const SizedBox(height: 16),
    Text('Answers', style: text.titleSmall),
    for (final (i, o) in _options.indexed)
      Card(
        key: ValueKey(o['id']),
        margin: const EdgeInsets.only(top: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Text(
                      label: 'Answer ${i + 1}',
                      value: '${o['label'] ?? ''}',
                      onChanged: (v) => _setOption(i, 'label', v),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove answer',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: _options.length <= 1
                        ? null
                        : () => setState(() => _f['options'] = _options..removeAt(i)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (scoring)
                    Expanded(
                      child: _NumberField(
                        label: 'Points',
                        value: o['score'],
                        onChanged: (v) => _setOption(i, 'score', v),
                      ),
                    ),
                  if (scoring) const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: o['tone'] as String?,
                      isExpanded: true, // shrink to the half-row instead of overflowing
                      decoration: const InputDecoration(labelText: 'Counts as', isDense: true),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Neutral')),
                        DropdownMenuItem(value: 'good', child: Text('Pass')),
                        DropdownMenuItem(value: 'warn', child: Text('Warning')),
                        DropdownMenuItem(value: 'bad', child: Text('Fail')),
                      ],
                      onChanged: (v) => _setOption(i, 'tone', v),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Fails the whole audit'),
                value: o['autoFail'] == true,
                onChanged: (v) => _setOption(i, 'autoFail', v ? true : null),
              ),
            ],
          ),
        ),
      ),
    TextButton.icon(
      onPressed: () => setState(() {
        final ids = {for (final o in _options) '${o['id']}'};
        _f['options'] = [
          ..._options,
          {'id': newId('o', ids), 'label': 'Option ${_options.length + 1}'},
        ];
      }),
      icon: const Icon(Icons.add),
      label: const Text('Add answer'),
    ),
  ];

  List<Widget> _temperatureEditor() => [
    const SizedBox(height: 12),
    SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'C', label: Text('°C')),
        ButtonSegment(value: 'F', label: Text('°F')),
      ],
      selected: {'${_f['unit'] ?? 'C'}'},
      onSelectionChanged: (s) => _set('unit', s.single),
    ),
    ..._rangeEditor(minLabel: 'Lowest acceptable', maxLabel: 'Highest acceptable'),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Out of range fails the whole audit'),
      value: _f['autoFail'] == true,
      onChanged: (v) => _set('autoFail', v ? true : null),
    ),
  ];

  List<Widget> _rangeEditor({String minLabel = 'Minimum', String maxLabel = 'Maximum'}) => [
    const SizedBox(height: 12),
    Row(
      children: [
        Expanded(
          child: _NumberField(label: minLabel, value: _f['min'], onChanged: (v) => _set('min', v)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _NumberField(label: maxLabel, value: _f['max'], onChanged: (v) => _set('max', v)),
        ),
      ],
    ),
  ];

  List<Widget> _extrasEditor(TextTheme text) {
    final req = Map<String, Object?>.from(_f['requireOnFail'] as Map? ?? const {});
    void setReq(String key, bool on) {
      on ? req[key] = true : req.remove(key);
      _set('requireOnFail', req.isEmpty ? null : req);
    }

    final canFail = _choiceTypes.contains(_type) || _type == FieldType.temperature;
    return [
      const SizedBox(height: 16),
      Text('While answering, the inspector can add', style: text.titleSmall),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Photos'),
        value: _f['allowPhoto'] == true,
        onChanged: (v) => _set('allowPhoto', v == true ? true : null),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('A comment'),
        value: _f['allowComment'] == true,
        onChanged: (v) => _set('allowComment', v == true ? true : null),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('A corrective action'),
        value: _f['allowAction'] == true,
        onChanged: (v) => _set('allowAction', v == true ? true : null),
      ),
      if (canFail) ...[
        Text('When the answer FAILS, require', style: text.titleSmall),
        Wrap(
          spacing: 8,
          children: [
            for (final (key, label) in const [
              ('photo', 'Photo'),
              ('comment', 'Comment'),
              ('action', 'Action'),
            ])
              FilterChip(
                label: Text(label),
                selected: req[key] == true,
                onSelected: (on) => setReq(key, on),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _Text(
          label: 'Suggested action text (optional)',
          value: '${_f['defaultActionText'] ?? ''}',
          onChanged: (v) => _set('defaultActionText', v.isEmpty ? null : v),
        ),
      ],
    ];
  }

  List<Widget> _conditionEditor(TextTheme text) {
    final earlier = _earlierQuestions();
    final condition = Map<String, Object?>.from(_f['condition'] as Map? ?? const {});
    final rules = [
      for (final r in (condition['rules'] as List? ?? const []))
        Map<String, Object?>.from(r as Map),
    ];
    void write(List<Json> newRules, {String? logic}) => _set(
      'condition',
      newRules.isEmpty ? null : {'logic': logic ?? condition['logic'] ?? 'all', 'rules': newRules},
    );

    return [
      const SizedBox(height: 16),
      Text('Show this question only if…', style: text.titleSmall),
      if (earlier.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('Add questions before this one to make it conditional.'),
        )
      else ...[
        if (rules.length > 1)
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('All rules')),
              ButtonSegment(value: 'any', label: Text('Any rule')),
            ],
            selected: {'${condition['logic'] ?? 'all'}'},
            onSelectionChanged: (s) => write(rules, logic: s.single),
          ),
        for (final (i, rule) in rules.indexed)
          _RuleEditor(
            key: ValueKey('$i-${jsonEncode(rule)}'),
            rule: rule,
            questions: earlier,
            onChanged: (r) => write([...rules]..[i] = r),
            onRemove: () => write([...rules]..removeAt(i)),
          ),
        TextButton.icon(
          onPressed: () => write([
            ...rules,
            {'fieldId': earlier.last.id, 'operator': 'is_answered'},
          ]),
          icon: const Icon(Icons.add),
          label: Text(rules.isEmpty ? 'Add a rule' : 'Add another rule'),
        ),
      ],
    ];
  }
}

class _RuleEditor extends StatelessWidget {
  const _RuleEditor({
    super.key,
    required this.rule,
    required this.questions,
    required this.onChanged,
    required this.onRemove,
  });

  final Json rule;
  final List<AuditField> questions;
  final ValueChanged<Json> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final controller =
        questions.where((q) => q.id == rule['fieldId']).firstOrNull ?? questions.last;
    final operator = ConditionOperator.fromWire(rule['operator']);
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: controller.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Question', isDense: true),
              items: [
                for (final q in questions)
                  DropdownMenuItem(
                    value: q.id,
                    child: Text(
                      q.label.isEmpty ? '(no text)' : q.label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => onChanged({...rule, 'fieldId': v}),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ConditionOperator>(
              initialValue: operator,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Condition', isDense: true),
              items: [
                for (final o in ConditionOperator.values)
                  DropdownMenuItem(value: o, child: Text(o.label)),
              ],
              onChanged: (v) => onChanged(
                {...rule, 'operator': v!.wire, if (!v.needsValue) 'value': null}
                  ..removeWhere((_, v) => v == null),
              ),
            ),
            if (operator.needsValue) ...[
              const SizedBox(height: 8),
              if (controller.options.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: controller.options.any((o) => o.label == rule['value'])
                      ? rule['value'] as String?
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Answer', isDense: true),
                  items: [
                    for (final o in controller.options)
                      DropdownMenuItem(value: o.label, child: Text(o.label)),
                  ],
                  onChanged: (v) => onChanged({...rule, 'value': v}),
                )
              else
                _Text(
                  label: 'Value',
                  value: '${rule['value'] ?? ''}',
                  onChanged: (v) => onChanged({...rule, 'value': v}),
                ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onRemove, child: const Text('Remove rule')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Text input that owns its controller.
class _Text extends StatefulWidget {
  const _Text({
    required this.label,
    required this.value,
    required this.onChanged,
    this.lines = 1,
    this.autofocus = false,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final int lines;
  final bool autofocus;

  @override
  State<_Text> createState() => _TextState();
}

class _TextState extends State<_Text> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    autofocus: widget.autofocus,
    minLines: 1,
    maxLines: widget.lines,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(labelText: widget.label, isDense: true),
    onChanged: widget.onChanged,
  );
}

/// Number input: empty = null.
class _NumberField extends StatelessWidget {
  const _NumberField({required this.label, required this.value, required this.onChanged});

  final String label;
  final Object? value;
  final ValueChanged<num?> onChanged;

  @override
  Widget build(BuildContext context) => _Text(
    label: label,
    value: value == null ? '' : jsString(value),
    onChanged: (v) => onChanged(num.tryParse(v.trim())),
  );
}
