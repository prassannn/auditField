import 'package:audit_core/audit_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatters.dart';
import 'tones.dart';

/// The input for ONE question, chosen by its type.
///
/// Values follow audit_core's conventions: text as String, numbers as num,
/// choices as the option's LABEL, multi-choice as a List of labels,
/// dates as 'yyyy-mm-dd'.
class FieldInput extends StatelessWidget {
  const FieldInput({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    this.readOnly = false,
  });

  final AuditField field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final change = readOnly ? null : onChanged;
    // Screen readers (TalkBack) announce this with the input, e.g.
    // "Walk-in chiller, required, edit box". Without it a text box is
    // read out as just "edit box": the visible question text above is a
    // separate node.
    return Semantics(
      label: field.required ? '${field.label}, required' : field.label,
      child: _input(change),
    );
  }

  Widget _input(ValueChanged<Object?>? change) {
    return switch (field.type) {
      FieldType.shortText ||
      FieldType.unknown => _TextAnswer(value: value, onChanged: change, hint: field.placeholder),
      FieldType.paragraph => _TextAnswer(
        value: value,
        onChanged: change,
        hint: field.placeholder,
        lines: 4,
      ),
      FieldType.email => _TextAnswer(
        value: value,
        onChanged: change,
        keyboard: TextInputType.emailAddress,
      ),
      FieldType.phone => _TextAnswer(
        value: value,
        onChanged: change,
        keyboard: TextInputType.phone,
      ),
      FieldType.url => _TextAnswer(value: value, onChanged: change, keyboard: TextInputType.url),
      FieldType.number => _TextAnswer(value: value, onChanged: change, numeric: true),
      FieldType.temperature => _TemperatureAnswer(field: field, value: value, onChanged: change),
      FieldType.date => _DateAnswer(value: value, onChanged: change),
      FieldType.time => _TimeAnswer(value: value, onChanged: change),
      FieldType.multiSelect ||
      FieldType.checkboxGroup => _MultiChoice(field: field, value: value, onChanged: change),
      FieldType.dropdown when field.options.length > 6 => _Dropdown(
        field: field,
        value: value,
        onChanged: change,
      ),
      FieldType.dropdown ||
      FieldType.radio ||
      FieldType.yesNo ||
      FieldType.passFailNa ||
      FieldType.compliance ||
      FieldType.severity ||
      FieldType.weightedScore => _SingleChoice(field: field, value: value, onChanged: change),
      FieldType.rating => _Rating(max: (field.max ?? 5).round(), value: value, onChanged: change),
      FieldType.scale ||
      FieldType.slider => _SliderAnswer(field: field, value: value, onChanged: change),
      // Media questions are drawn by the audit screen (it owns camera/GPS).
      FieldType.photo ||
      FieldType.signature ||
      FieldType.location ||
      FieldType.barcode => const Text('Answered while conducting an audit.'),
      // Structural types never get here (they have no input).
      FieldType.instruction ||
      FieldType.sectionHeader ||
      FieldType.pageBreak => const SizedBox.shrink(),
    };
  }
}

class _TextAnswer extends StatefulWidget {
  const _TextAnswer({
    required this.value,
    required this.onChanged,
    this.hint,
    this.lines = 1,
    this.keyboard,
    this.numeric = false,
  });

  final Object? value;
  final ValueChanged<Object?>? onChanged;
  final String? hint;
  final int lines;
  final TextInputType? keyboard;
  final bool numeric;

  @override
  State<_TextAnswer> createState() => _TextAnswerState();
}

class _TextAnswerState extends State<_TextAnswer> {
  late final _controller = TextEditingController(text: _text(widget.value));

  static String _text(Object? v) => v == null ? '' : jsString(v);

  @override
  void didUpdateWidget(_TextAnswer old) {
    super.didUpdateWidget(old);
    // The answer changed from outside (e.g. "use theirs" after a conflict).
    final incoming = _text(widget.value);
    final current = widget.numeric ? _text(_parse(_controller.text)) : _controller.text;
    if (incoming != current) _controller.text = incoming;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Numbers are stored as numbers; text that isn't a number is kept as
  /// typed, so validation can say "Enter a number." instead of losing it.
  Object? _parse(String text) {
    if (!widget.numeric) return text.isEmpty ? null : text;
    if (text.trim().isEmpty) return null;
    return num.tryParse(text.trim()) ?? text;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      enabled: widget.onChanged != null,
      minLines: widget.lines,
      maxLines: widget.lines == 1 ? 1 : 8,
      keyboardType: widget.numeric
          ? const TextInputType.numberWithOptions(decimal: true, signed: true)
          : widget.keyboard ?? (widget.lines > 1 ? TextInputType.multiline : TextInputType.text),
      textCapitalization: widget.keyboard == null && !widget.numeric
          ? TextCapitalization.sentences
          : TextCapitalization.none,
      decoration: InputDecoration(hintText: widget.hint, isDense: true),
      onChanged: (text) => widget.onChanged?.call(_parse(text)),
    );
  }
}

class _TemperatureAnswer extends StatelessWidget {
  const _TemperatureAnswer({required this.field, required this.value, required this.onChanged});

  final AuditField field;
  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final unit = field.unit == TemperatureUnit.f ? '°F' : '°C';
    final inRange = isInRange(field, value);
    final scheme = Theme.of(context).colorScheme;
    final range = switch ((field.min, field.max)) {
      (final double min?, final double max?) =>
        'Acceptable: ${jsString(min)} to ${jsString(max)} $unit',
      (final double min?, null) => 'Acceptable: at least ${jsString(min)} $unit',
      (null, final double max?) => 'Acceptable: at most ${jsString(max)} $unit',
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 140,
              child: _TextAnswer(value: value, onChanged: onChanged, numeric: true),
            ),
            const SizedBox(width: 8),
            Text(unit, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(width: 12),
            if (inRange != null)
              Icon(
                inRange ? Icons.check_circle : Icons.error,
                color: inRange ? toneColor(OptionTone.good, scheme) : scheme.error,
                semanticLabel: inRange ? 'In range' : 'Out of range',
              ),
            if (inRange == false) ...[
              const SizedBox(width: 4),
              Text('Out of range', style: TextStyle(color: scheme.error)),
            ],
          ],
        ),
        if (range != null) ...[
          const SizedBox(height: 4),
          Text(range, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _SingleChoice extends StatelessWidget {
  const _SingleChoice({required this.field, required this.value, required this.onChanged});

  final AuditField field;
  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selected = selectedOption(field, value);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in field.options)
          ChoiceChip(
            label: Text(option.label),
            selected: identical(option, selected),
            showCheckmark: false,
            selectedColor: toneColor(option.tone, scheme).withValues(alpha: 0.22),
            side: identical(option, selected)
                ? BorderSide(color: toneColor(option.tone, scheme), width: 1.5)
                : null,
            // Tapping the chosen option again clears the answer.
            onSelected: onChanged == null
                ? null
                : (_) => onChanged!(identical(option, selected) ? null : option.label),
          ),
      ],
    );
  }
}

class _MultiChoice extends StatelessWidget {
  const _MultiChoice({required this.field, required this.value, required this.onChanged});

  final AuditField field;
  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chosen = value is List ? (value! as List).map((v) => '$v').toList() : <String>[];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in field.options)
          FilterChip(
            label: Text(option.label),
            selected: chosen.contains(option.label),
            selectedColor: toneColor(option.tone, scheme).withValues(alpha: 0.22),
            onSelected: onChanged == null
                ? null
                : (on) {
                    final next = [...chosen]..remove(option.label);
                    if (on) next.add(option.label);
                    onChanged!(next.isEmpty ? null : next);
                  },
          ),
      ],
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.field, required this.value, required this.onChanged});

  final AuditField field;
  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: selectedOption(field, value)?.label,
      isExpanded: true,
      decoration: const InputDecoration(isDense: true),
      hint: const Text('Choose…'),
      items: [
        for (final o in field.options) DropdownMenuItem(value: o.label, child: Text(o.label)),
      ],
      onChanged: onChanged,
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.max, required this.value, required this.onChanged});

  final int max;
  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final current = toNumber(value)?.round() ?? 0;
    return Row(
      children: [
        for (var i = 1; i <= max; i++)
          IconButton(
            tooltip: '$i of $max',
            onPressed: onChanged == null ? null : () => onChanged!(i == current ? null : i),
            icon: Icon(i <= current ? Icons.star : Icons.star_border, color: Colors.amber.shade700),
          ),
      ],
    );
  }
}

class _SliderAnswer extends StatelessWidget {
  const _SliderAnswer({required this.field, required this.value, required this.onChanged});

  final AuditField field;
  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isScale = field.type == FieldType.scale;
    final min = field.min ?? 0;
    final max = field.max ?? (isScale ? 10 : 100);
    final step = field.step ?? 1;
    final current = toNumber(value);
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: (current ?? min).clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: ((max - min) / step).round().clamp(1, 1000),
            label: current == null ? null : jsString(current),
            onChanged: onChanged == null ? null : (v) => onChanged!(step % 1 == 0 ? v.round() : v),
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(current == null ? '–' : jsString(current), textAlign: TextAlign.end),
        ),
      ],
    );
  }
}

class _DateAnswer extends StatelessWidget {
  const _DateAnswer({required this.value, required this.onChanged});

  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final date = value is String ? DateTime.tryParse(value! as String) : null;
    return OutlinedButton.icon(
      onPressed: onChanged == null
          ? null
          : () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: date ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) onChanged!(isoDate(picked));
            },
      icon: const Icon(Icons.calendar_today_outlined),
      label: Text(date == null ? 'Pick a date' : formatDate(date)),
    );
  }
}

class _TimeAnswer extends StatelessWidget {
  const _TimeAnswer({required this.value, required this.onChanged});

  final Object? value;
  final ValueChanged<Object?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onChanged == null
          ? null
          : () async {
              final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
              if (picked != null) {
                onChanged!(
                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
                );
              }
            },
      icon: const Icon(Icons.schedule),
      label: Text(value is String ? value! as String : 'Pick a time'),
    );
  }
}
