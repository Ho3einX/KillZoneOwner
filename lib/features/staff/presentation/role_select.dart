import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/widgets/state_views.dart';
import '../data/staff_repository.dart';

/// Role picker fed by `GET /owner/roles`. A null value means "no role".
class RoleSelect extends ConsumerWidget {
  const RoleSelect({
    super.key,
    required this.value,
    required this.onChange,
    this.label = S.role,
    this.error,
  });

  final int? value;
  final ValueChanged<int?> onChange;
  final String label;
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roles = ref.watch(rolesProvider);
    return AsyncBody(
      value: roles,
      onRetry: () => ref.invalidate(rolesProvider),
      loading: const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: FCircularProgress()),
      ),
      data: (list) => FSelect<int>(
        items: {for (final r in list) Labels.roleName(r.name): r.id},
        control: FSelectControl.lifted(value: value, onChange: onChange),
        label: Text(label),
        hint: S.noRole,
        clearable: true,
        forceErrorText: error,
      ),
    );
  }
}
