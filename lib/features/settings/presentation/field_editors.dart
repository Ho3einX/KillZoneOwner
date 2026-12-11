import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/common.dart';
import '../domain/settings_schema.dart';

/// Value typed into an integer field that does not parse yet.
class RawInput {
  const RawInput(this.text);
  final String text;

  @override
  bool operator ==(Object other) => other is RawInput && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

/// Masked secret returned by the API.
const secretMask = '********';

/// Client-side validation of a draft value against its [FieldSpec].
/// Returns a Persian error or null. Mirrors SettingsValidator rules.
String? validateSetting(FieldSpec spec, Object? value) {
  String? checkInt(Object? v, {int? min, int? max, bool nullable = false}) {
    if (v == null) return nullable ? null : S.vRequired;
    if (v is RawInput) {
      return v.text.trim().isEmpty && nullable ? null : S.vInteger;
    }
    if (v is! int) return S.vInteger;
    final lo = min ?? 0;
    if (v < lo || (max != null && v > max)) {
      return max == null
          ? tr(S.vMin, {'min': PersianFormat.number(lo)})
          : tr(S.vRange, {
              'min': PersianFormat.number(lo),
              'max': PersianFormat.number(max),
            });
    }
    return null;
  }

  switch (spec.kind) {
    case FieldKind.integer:
      return checkInt(value, min: spec.min, max: spec.max);
    case FieldKind.nullableInt:
      return checkInt(value, min: spec.min, max: spec.max, nullable: true);
    case FieldKind.intPair:
      if (value is! List || value.length != 2) return S.vInteger;
      return checkInt(value[0], min: 1) ?? checkInt(value[1], min: 1);
    case FieldKind.capacityLimits:
      if (value is! Map) return S.vInteger;
      for (final mode in value.values) {
        if (mode is! Map) return S.vInteger;
        final e = checkInt(mode['min']) ?? checkInt(mode['max']);
        if (e != null) return e;
      }
      return null;
    case FieldKind.refundPolicy:
      if (value is! Map) return S.vInteger;
      return checkInt(value['cancel_refund_bps'], max: 10000) ??
          checkInt(value['leave_refund_bps'], max: 10000);
    case FieldKind.stringList:
      if (value is! List) return null;
      if (spec.itemPattern != null) {
        for (final item in value) {
          if (!spec.itemPattern!.hasMatch('$item')) {
            return spec.key == 'allowed' ? S.vAvatarKey : S.vHost;
          }
        }
      }
      if (spec.key == 'allowed' && value.isEmpty) return S.vRequired;
      return null;
    case FieldKind.destinationCards:
      if (value is! List) return null;
      for (final c in value) {
        if (c is! Map) return S.vRequired;
        if ('${c['holder'] ?? ''}'.trim().isEmpty) return S.vRequired;
        final digits = PersianFormat.toLatinDigits('${c['card_number'] ?? ''}')
            .replaceAll(RegExp(r'\D'), '');
        if (digits.length != 16) return S.vCardNumber;
      }
      return null;
    case FieldKind.json:
      return value is RawInput ? S.settingsInvalidJson : null;
    default:
      return null;
  }
}

/// Converts a validated draft value to its API representation.
Object? toApiValue(FieldSpec spec, Object? value) {
  if (spec.kind == FieldKind.destinationCards && value is List) {
    return [
      for (final c in value)
        {
          ...Map<String, dynamic>.from(c as Map),
          'card_number': PersianFormat.toLatinDigits(
            '${c['card_number'] ?? ''}',
          ).replaceAll(RegExp(r'\D'), ''),
          'holder': '${c['holder'] ?? ''}'.trim(),
          'bank': '${c['bank'] ?? ''}'.trim(),
        },
    ];
  }
  return value;
}

/// Editor for one settings key.
class SettingFieldEditor extends StatelessWidget {
  const SettingFieldEditor({
    super.key,
    required this.spec,
    required this.value,
    required this.onChanged,
    this.error,
  });

  final FieldSpec spec;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final description = [
      ?spec.help,
      if (spec.unit != null) tr(S.settingsUnit, {'unit': spec.unit!}),
    ].join(' — ');
    final desc = description.isEmpty ? null : description;

    switch (spec.kind) {
      case FieldKind.boolean:
        return _SwitchRow(
          label: spec.label,
          description: desc,
          value: value == true,
          onChanged: onChanged,
          error: error,
        );
      case FieldKind.integer:
      case FieldKind.nullableInt:
        return IntInput(
          label: spec.label,
          description: desc,
          initial: value,
          error: error,
          onChanged: onChanged,
        );
      case FieldKind.text:
      case FieldKind.nullableText:
        return _TextInput(
          label: spec.label,
          description: desc,
          initial: value == null ? '' : '$value',
          ltr: spec.ltr,
          error: error,
          onChanged: (t) => onChanged(
            spec.kind == FieldKind.nullableText && t.trim().isEmpty ? null : t,
          ),
        );
      case FieldKind.secret:
        return _TextInput(
          label: spec.label,
          description: value == secretMask ? S.settingsSecretMasked : desc,
          initial: '',
          obscure: true,
          ltr: true,
          error: error,
          onChanged: (t) => onChanged(t.isEmpty ? _initialSecret : t),
        );
      case FieldKind.choice:
        return _ChoiceInput(
          spec: spec,
          value: value,
          onChanged: onChanged,
          error: error,
        );
      case FieldKind.intPair:
        final list = value is List ? value : const [null, null];
        return _Fieldset(
          label: spec.label,
          error: error,
          child: Row(
            children: [
              Expanded(
                child: IntInput(
                  label: S.settingsRequests,
                  initial: list.isNotEmpty ? list[0] : null,
                  onChanged: (v) =>
                      onChanged([v, list.length > 1 ? list[1] : null]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: IntInput(
                  label: S.settingsWindow,
                  initial: list.length > 1 ? list[1] : null,
                  onChanged: (v) =>
                      onChanged([list.isNotEmpty ? list[0] : null, v]),
                ),
              ),
            ],
          ),
        );
      case FieldKind.stringList:
        return _StringListInput(
          spec: spec,
          items: value is List ? value.map((e) => '$e').toList() : <String>[],
          onChanged: onChanged,
          error: error,
        );
      case FieldKind.choiceList:
        final selected = value is List
            ? value.map((e) => '$e').toSet()
            : <String>{};
        return _Fieldset(
          label: spec.label,
          error: error,
          child: AppSection(
            margin: EdgeInsets.zero,
            children: [
              for (final o in {
                ...spec.options.keys.whereType<String>(),
                ...selected,
              })
                AppTile(
                  title: Text(spec.options[o] ?? o),
                  chevron: false,
                  suffix: selected.contains(o)
                      ? const Icon(AppIcons.check, color: AppColors.blue)
                      : const SizedBox(width: 24),
                  onPress: () {
                    HapticFeedback.selectionClick();
                    final next = {...selected};
                    next.contains(o) ? next.remove(o) : next.add(o);
                    onChanged(next.toList());
                  },
                ),
            ],
          ),
        );
      case FieldKind.boolMap:
        final map = value is Map
            ? Map<String, dynamic>.from(value)
            : <String, dynamic>{};
        final keys = {...spec.options.keys.whereType<String>(), ...map.keys};
        return _Fieldset(
          label: spec.label,
          error: error,
          child: AppSection(
            margin: EdgeInsets.zero,
            children: [
              for (final k in keys)
                _SwitchRow(
                  label: spec.options[k] ?? k,
                  value: map[k] == true,
                  onChanged: (v) => onChanged({...map, k: v}),
                ),
            ],
          ),
        );
      case FieldKind.capacityLimits:
        final map = value is Map
            ? Map<String, dynamic>.from(value)
            : <String, dynamic>{};
        return _Fieldset(
          label: spec.label,
          error: error,
          child: Column(
            children: [
              for (final mode in map.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MinMax(
                    title: spec.options[mode] ?? mode,
                    value: map[mode] is Map
                        ? Map<String, dynamic>.from(map[mode] as Map)
                        : <String, dynamic>{},
                    onChanged: (v) => onChanged({...map, mode: v}),
                  ),
                ),
            ],
          ),
        );
      case FieldKind.refundPolicy:
        final map = value is Map
            ? Map<String, dynamic>.from(value)
            : <String, dynamic>{};
        return _Fieldset(
          label: spec.label,
          error: error,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntInput(
                label: S.settingsCancelRefund,
                description: S.settingsBpsHint,
                initial: map['cancel_refund_bps'],
                onChanged: (v) => onChanged({...map, 'cancel_refund_bps': v}),
              ),
              const SizedBox(height: 12),
              AppSection(
                margin: EdgeInsets.zero,
                children: [
                  _SwitchRow(
                    label: S.settingsLeaveAllowed,
                    value: map['leave_allowed'] == true,
                    onChanged: (v) => onChanged({...map, 'leave_allowed': v}),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              IntInput(
                label: S.settingsLeaveRefund,
                description: S.settingsBpsHint,
                initial: map['leave_refund_bps'],
                onChanged: (v) => onChanged({...map, 'leave_refund_bps': v}),
              ),
            ],
          ),
        );
      case FieldKind.destinationCards:
        return _CardsInput(
          label: spec.label,
          cards: value is List
              ? [
                  for (final c in value)
                    c is Map
                        ? Map<String, dynamic>.from(c)
                        : <String, dynamic>{},
                ]
              : <Map<String, dynamic>>[],
          onChanged: onChanged,
          error: error,
        );
      case FieldKind.json:
        return _TextInput(
          label: spec.label,
          description: S.settingsUnknownJson,
          initial: const JsonEncoder.withIndent('  ').convert(value),
          ltr: true,
          maxLines: 6,
          error: error,
          onChanged: (t) {
            try {
              onChanged(jsonDecode(t));
            } catch (_) {
              onChanged(RawInput(t));
            }
          },
        );
    }
  }

  Object? get _initialSecret => value == secretMask ? secretMask : value;
}

// ── Building blocks ─────────────────────────────────────────────────────────

class _Fieldset extends StatelessWidget {
  const _Fieldset({required this.label, required this.child, this.error});

  final String label;
  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 7),
          child: Text(
            label,
            style: AppText.footnote.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        child,
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(error!, style: AppText.footnote.copyWith(color: AppColors.red)),
        ],
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
    this.error,
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) => SwitchTile(
    label: Text(label),
    description: description == null ? null : Text(description!),
    error: error == null ? null : Text(error!),
    value: value,
    onChange: onChanged,
  );
}

/// Integer input accepting Persian/Arabic/Latin digits. Emits an `int`, null
/// when empty, or a [RawInput] when the text is not a valid integer.
class IntInput extends StatefulWidget {
  const IntInput({
    super.key,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.description,
    this.error,
    this.hint,
  });

  final String label;
  final Object? initial;
  final ValueChanged<Object?> onChanged;
  final String? description;
  final String? error;
  final String? hint;

  @override
  State<IntInput> createState() => _IntInputState();
}

class _IntInputState extends State<IntInput> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _c = TextEditingController(
      text: switch (init) {
        int() => '$init',
        RawInput(:final text) => text,
        _ => '',
      },
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _c,
    label: widget.label,
    hint: widget.hint,
    description: widget.description,
    error: widget.error,
    keyboardType: TextInputType.number,
    ltr: true,
    onChange: (t) {
      if (t.trim().isEmpty) return widget.onChanged(null);
      final v = PersianFormat.parseInt(t);
      widget.onChanged(v ?? RawInput(t));
    },
  );
}

class _TextInput extends StatefulWidget {
  const _TextInput({
    super.key,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.description,
    this.error,
    this.ltr = false,
    this.obscure = false,
    this.maxLines = 1,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final String? description;
  final String? error;
  final bool ltr;
  final bool obscure;
  final int maxLines;

  @override
  State<_TextInput> createState() => _TextInputState();
}

class _TextInputState extends State<_TextInput> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.obscure) {
      return AppTextField.password(
        controller: _c,
        label: widget.label,
        description: widget.description,
        error: widget.error,
        autofillHints: const [],
        onChange: widget.onChanged,
      );
    }
    return AppTextField(
      controller: _c,
      label: widget.label,
      description: widget.description,
      error: widget.error,
      ltr: widget.ltr,
      maxLines: widget.maxLines,
      textInputAction: widget.maxLines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      onChange: widget.onChanged,
    );
  }
}

class _ChoiceInput extends StatelessWidget {
  const _ChoiceInput({
    required this.spec,
    required this.value,
    required this.onChanged,
    this.error,
  });

  final FieldSpec spec;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final nullable = spec.options.containsKey(null);
    final items = <String, String>{
      for (final e in spec.options.entries)
        if (e.key != null) e.key!: e.value,
    };
    final current = value is String ? value as String : null;
    if (current != null && !items.containsKey(current)) {
      items[current] = current;
    }
    return AppSection(
      margin: EdgeInsets.zero,
      children: [
        AppSelectTile<String>(
          label: spec.label,
          value: current,
          options: items,
          hint: nullable ? (spec.options[null] ?? S.select) : S.select,
          clearable: nullable,
          error: error,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _MinMax extends StatelessWidget {
  const _MinMax({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final Map<String, dynamic> value;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppText.subheadline.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: IntInput(
                label: S.settingsMin,
                initial: value['min'],
                onChanged: (v) => onChanged({...value, 'min': v}),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: IntInput(
                label: S.settingsMax,
                initial: value['max'],
                onChanged: (v) => onChanged({...value, 'max': v}),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _StringListInput extends StatefulWidget {
  const _StringListInput({
    required this.spec,
    required this.items,
    required this.onChanged,
    this.error,
  });

  final FieldSpec spec;
  final List<String> items;
  final ValueChanged<Object?> onChanged;
  final String? error;

  @override
  State<_StringListInput> createState() => _StringListInputState();
}

class _StringListInputState extends State<_StringListInput> {
  final _c = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _add() {
    final v = _c.text.trim();
    if (v.isEmpty) return;
    final p = widget.spec.itemPattern;
    if (p != null && !p.hasMatch(v)) {
      setState(
        () =>
            _localError = widget.spec.key == 'allowed' ? S.vAvatarKey : S.vHost,
      );
      return;
    }
    setState(() => _localError = null);
    if (!widget.items.contains(v)) widget.onChanged([...widget.items, v]);
    _c.clear();
  }

  @override
  Widget build(BuildContext context) {
    return _Fieldset(
      label: widget.spec.label,
      error: widget.error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.items.isEmpty)
            Text(
              S.settingsListEmpty,
              style: AppText.footnote.copyWith(color: AppColors.secondaryLabel),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in widget.items)
                  Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 5, 6, 5),
                    decoration: BoxDecoration(
                      color: AppColors.fillTertiary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item,
                          textDirection: TextDirection.ltr,
                          style: AppText.footnote.copyWith(
                            color: AppColors.label,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Pressable(
                          onPress: () {
                            HapticFeedback.selectionClick();
                            widget.onChanged([...widget.items]..remove(item));
                          },
                          semanticsLabel: S.remove,
                          child: const Icon(
                            AppIcons.clear,
                            size: 17,
                            color: AppColors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AppTextField(
                  controller: _c,
                  label: S.settingsNewItem,
                  ltr: widget.spec.ltr,
                  error: _localError,
                  textInputAction: TextInputAction.done,
                  onSubmit: (_) => _add(),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: AppIconButton(
                  icon: AppIcons.plus,
                  size: 40,
                  semanticsLabel: S.add,
                  onPress: _add,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardsInput extends StatelessWidget {
  const _CardsInput({
    required this.label,
    required this.cards,
    required this.onChanged,
    this.error,
  });

  final String label;
  final List<Map<String, dynamic>> cards;
  final ValueChanged<Object?> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return _Fieldset(
      label: label,
      error: error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cards.isEmpty)
            Text(
              S.settingsListEmpty,
              style: AppText.footnote.copyWith(color: AppColors.secondaryLabel),
            ),
          for (var i = 0; i < cards.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(S.settingsCardN, {
                              'n': PersianFormat.digits(i + 1),
                            }),
                            style: AppText.subheadline,
                          ),
                        ),
                        AppIconButton(
                          icon: AppIcons.trash,
                          color: AppColors.red,
                          semanticsLabel: S.delete,
                          onPress: () => onChanged([...cards]..removeAt(i)),
                        ),
                      ],
                    ),
                    for (final f in const [
                      ('bank', S.settingsBank, false),
                      ('card_number', S.settingsCardNumber, true),
                      ('holder', S.settingsHolder, false),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _TextInput(
                          key: ValueKey('card-$i-${f.$1}-${cards.length}'),
                          label: f.$2,
                          initial: '${cards[i][f.$1] ?? ''}',
                          ltr: f.$3,
                          onChanged: (v) {
                            final next = [...cards];
                            next[i] = {...next[i], f.$1: v};
                            onChanged(next);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          AppButton(
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.medium,
            prefix: const Icon(AppIcons.plus),
            onPress: () => onChanged([
              ...cards,
              {'bank': '', 'card_number': '', 'holder': ''},
            ]),
            child: const Text(S.settingsAddCard),
          ),
        ],
      ),
    );
  }
}
