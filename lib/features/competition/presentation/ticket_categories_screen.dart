import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../data/competition_repository.dart';

final _codeRe = RegExp(r'^[a-z0-9_]+$');

/// Ticket categories — `GET` / `POST /owner/ticket-categories`,
/// `PATCH /owner/ticket-categories/{id}`.
class TicketCategoriesScreen extends ConsumerWidget {
  const TicketCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(ticketCategoriesProvider);
    return AppPage(
      title: S.ticketCategoriesTitle,
      nested: true,
      actions: [
        FHeaderAction(
          icon: const Icon(FLucideIcons.plus),
          semanticsLabel: S.ticketCategoryCreate,
          onPress: () => _openEditor(context, null),
        ),
      ],
      onRefresh: () => ref.refresh(ticketCategoriesProvider.future),
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(ticketCategoriesProvider),
        data: (list) {
          if (list.isEmpty) {
            return EmptyView(
              icon: FLucideIcons.tags,
              title: S.ticketCategoriesEmpty,
              action: FButton(
                mainAxisSize: MainAxisSize.min,
                prefix: const Icon(FLucideIcons.plus),
                onPress: () => _openEditor(context, null),
                child: const Text(S.ticketCategoryCreate),
              ),
            );
          }
          final sorted = [...list]
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          return FTileGroup(
            children: [
              for (final c in sorted)
                FTile(
                  prefix: Icon(
                    FLucideIcons.tags,
                    color: c.active
                        ? AppColors.blue
                        : context.theme.colors.mutedForeground,
                  ),
                  title: Text(c.name),
                  subtitle: Text(
                    '${c.code} · ${S.ticketCategorySort} ${PersianFormat.digits(c.sortOrder)}',
                  ),
                  details: StatusPill(
                    c.active ? S.active : S.inactive,
                    tone: c.active ? Tone.success : Tone.neutral,
                  ),
                  suffix: Icon(forwardIcon(context)),
                  onPress: () => _openEditor(context, c),
                ),
            ],
          );
        },
      ),
    );
  }

  void _openEditor(BuildContext context, TicketCategory? c) {
    HapticFeedback.selectionClick();
    showAppSheet<void>(
      context,
      title: c == null ? S.ticketCategoryCreate : S.ticketCategoryEdit,
      builder: (_) => _CategoryForm(category: c),
    );
  }
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({this.category});

  final TicketCategory? category;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  late final _code = TextEditingController(text: widget.category?.code ?? '');
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late final _sort = TextEditingController(
    text: '${widget.category?.sortOrder ?? 0}',
  );
  late bool _active = widget.category?.active ?? true;
  bool _busy = false;
  FormErrors _errors = FormErrors.empty;

  bool get _isNew => widget.category == null;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _sort.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    final name = _name.text.trim();
    final sort = PersianFormat.parseInt(_sort.text);
    final fields = <String, String>{
      if (_isNew && code.isEmpty) 'code': S.vRequired,
      if (_isNew && code.isNotEmpty && !_codeRe.hasMatch(code)) 'code': S.vCode,
      if (_isNew && code.length > 32)
        'code': tr(S.vMaxLength, {'max': PersianFormat.digits(32)}),
      if (name.runes.length < 2)
        'name': tr(S.vMinLength, {'min': PersianFormat.digits(2)}),
      if (name.runes.length > 100)
        'name': tr(S.vMaxLength, {'max': PersianFormat.digits(100)}),
      if (sort == null || sort < 0 || sort > 1000)
        'sort_order': tr(S.vRange, {
          'min': PersianFormat.digits(0),
          'max': PersianFormat.digits(1000),
        }),
    };
    if (fields.isNotEmpty) {
      setState(() => _errors = FormErrors(fields: fields));
      return;
    }
    setState(() {
      _busy = true;
      _errors = FormErrors.empty;
    });
    final repo = ref.read(competitionRepositoryProvider);
    try {
      final String message;
      if (_isNew) {
        message = (await repo.createTicketCategory(
          code: code,
          name: name,
          active: _active,
          sortOrder: sort,
        )).message;
      } else {
        final c = widget.category!;
        message = (await repo.updateTicketCategory(
          c.id,
          name: name != c.name ? name : null,
          active: _active != c.active ? _active : null,
          sortOrder: sort != c.sortOrder ? sort : null,
        )).message;
      }
      ref.invalidate(ticketCategoriesProvider);
      if (!mounted) return;
      Toasts.success(context, message);
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {'code', 'name', 'active', 'sort_order'},
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_errors.general != null) ErrorBanner(_errors.general!),
      AppTextField(
        controller: _code,
        label: S.ticketCategoryCode,
        hint: S.ticketCategoryCodeHint,
        description: _isNew ? S.ticketCategoryCodeNote : null,
        ltr: true,
        enabled: _isNew,
        error: _errors['code'],
      ),
      const Gap(14),
      AppTextField(
        controller: _name,
        label: S.ticketCategoryName,
        error: _errors['name'],
      ),
      const Gap(14),
      AppTextField(
        controller: _sort,
        label: S.ticketCategorySort,
        hint: S.ticketCategorySortHint,
        keyboardType: TextInputType.number,
        ltr: true,
        error: _errors['sort_order'],
      ),
      const Gap(14),
      FCard(
        child: FSwitch(
          label: const Text(S.ticketCategoryActive),
          description: const Text(S.ticketCategoryActiveDesc),
          value: _active,
          onChange: (v) => setState(() => _active = v),
        ),
      ),
      const Gap(20),
      LoadingButton(
        label: _isNew ? S.create : S.saveChanges,
        loading: _busy,
        onPress: _submit,
      ),
    ],
  );
}
