import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kit.dart';
import '../data/staff_repository.dart';

/// Role picker row fed by `GET /owner/roles`. A null value means "no role".
///
/// Renders as a single grouped row; tapping it opens an action sheet.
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
    final list = roles.value;
    final Widget row;
    if (list != null) {
      row = AppSelectTile<int>(
        label: label,
        prefix: const IconBadge(icon: AppIcons.role, color: AppColors.indigo),
        value: value,
        options: {for (final r in list) r.id: Labels.roleName(r.name)},
        hint: S.noRole,
        clearable: true,
        error: error,
        onChanged: onChange,
      );
    } else if (roles.hasError) {
      row = AppTile(
        prefix: const IconBadge(icon: AppIcons.role, color: AppColors.indigo),
        title: Text(label),
        subtitle: const Text(
          S.errorTitle,
          style: TextStyle(color: AppColors.red),
        ),
        suffix: const Icon(AppIcons.refresh, color: AppColors.blue),
        onPress: () => ref.invalidate(rolesProvider),
      );
    } else {
      row = AppTile(
        prefix: const IconBadge(icon: AppIcons.role, color: AppColors.indigo),
        title: Text(label),
        suffix: const Spinner(radius: 8),
      );
    }
    return AppSection(margin: EdgeInsets.zero, children: [row]);
  }
}
