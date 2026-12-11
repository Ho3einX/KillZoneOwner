import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/fa.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Surfaces
// ─────────────────────────────────────────────────────────────────────────────

/// Marks content shown on a raised surface (sheets, alerts): grouped rows
/// and fields step one shade lighter so they stay visible on it.
class ElevatedSurface extends InheritedWidget {
  const ElevatedSurface({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ElevatedSurface>() != null;

  /// Row / card background for the current surface.
  static Color cell(BuildContext context) =>
      of(context) ? AppColors.cellElevated : AppColors.cell;

  /// Text-field fill for the current surface.
  static Color field(BuildContext context) =>
      of(context) ? const Color(0xFF3A3A3C) : AppColors.cellElevated;

  @override
  bool updateShouldNotify(ElevatedSurface oldWidget) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Feedback primitives
// ─────────────────────────────────────────────────────────────────────────────

/// Dims its child while pressed, like UIKit's highlighted state.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onPress,
    this.pressedOpacity = 0.55,
    this.haptic = false,
    this.semanticsLabel,
  });

  final Widget child;
  final VoidCallback? onPress;
  final double pressedOpacity;
  final bool haptic;
  final String? semanticsLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPress != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: enabled ? () => _set(false) : null,
          onTap: enabled
              ? () {
                  if (widget.haptic) HapticFeedback.selectionClick();
                  widget.onPress!();
                }
              : null,
          child: AnimatedOpacity(
            duration: Duration(milliseconds: _down ? 40 : 160),
            opacity: _down ? widget.pressedOpacity : 1,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// iOS activity indicator.
class Spinner extends StatelessWidget {
  const Spinner({super.key, this.radius = 10, this.color});

  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      CupertinoActivityIndicator(radius: radius, color: color);
}

// ─────────────────────────────────────────────────────────────────────────────
// Buttons
// ─────────────────────────────────────────────────────────────────────────────

/// Button styles after iOS 15+: filled, tinted, gray and plain.
enum AppButtonVariant {
  /// Filled blue: the one main action of a screen.
  primary,

  /// Tinted (soft blue): secondary actions.
  secondary,

  /// Gray fill: neutral actions.
  outline,

  /// Text only.
  ghost,

  /// Filled red.
  destructive,

  /// Tinted red.
  destructiveSoft,
}

enum AppButtonSize { large, medium, small }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.child,
    required this.onPress,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.prefix,
    this.mainAxisSize = MainAxisSize.max,
    this.loading = false,
    this.semanticsLabel,
  });

  /// Shorthand for a text button.
  AppButton.text(
    String label, {
    super.key,
    required this.onPress,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    IconData? icon,
    this.mainAxisSize = MainAxisSize.max,
    this.loading = false,
    this.semanticsLabel,
  }) : child = Text(label),
       prefix = icon == null ? null : Icon(icon);

  final Widget child;
  final VoidCallback? onPress;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final Widget? prefix;
  final MainAxisSize mainAxisSize;
  final bool loading;
  final String? semanticsLabel;

  (Color bg, Color fg) _colors() => switch (variant) {
    AppButtonVariant.primary => (AppColors.blue, AppColors.label),
    AppButtonVariant.secondary => (AppColors.blueSoft, AppColors.blue),
    AppButtonVariant.outline => (AppColors.fillTertiary, AppColors.label),
    AppButtonVariant.ghost => (const Color(0x00000000), AppColors.blue),
    AppButtonVariant.destructive => (AppColors.red, AppColors.label),
    AppButtonVariant.destructiveSoft => (AppColors.redSoft, AppColors.red),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors();
    final enabled = onPress != null && !loading;
    final (height, padH, radius, textStyle, iconSize) = switch (size) {
      AppButtonSize.large => (50.0, 20.0, 14.0, AppText.headline, 19.0),
      AppButtonSize.medium => (40.0, 16.0, 11.0, AppText.subheadline, 16.0),
      AppButtonSize.small => (32.0, 12.0, 16.0, AppText.footnote, 14.0),
    };
    final style = textStyle.copyWith(
      color: fg,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );
    final content = Row(
      mainAxisSize: mainAxisSize,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          Spinner(radius: iconSize / 2.2, color: fg),
          const SizedBox(width: 8),
        ] else if (prefix != null) ...[
          IconTheme(
            data: IconThemeData(color: fg, size: iconSize),
            child: prefix!,
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: DefaultTextStyle(
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            child: child,
          ),
        ),
      ],
    );
    return Pressable(
      onPress: enabled
          ? () {
              HapticFeedback.lightImpact();
              onPress!();
            }
          : null,
      semanticsLabel: semanticsLabel,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: enabled || loading ? 1 : 0.4,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(radius),
          ),
          alignment: mainAxisSize == MainAxisSize.max ? Alignment.center : null,
          child: content,
        ),
      ),
    );
  }
}

/// Round gray icon button (navigation-bar actions, pagers, row actions).
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPress,
    this.semanticsLabel,
    this.color = AppColors.blue,
    this.filled = true,
    this.size = 34,
  });

  final IconData icon;
  final VoidCallback? onPress;
  final String? semanticsLabel;
  final Color color;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) => Pressable(
    onPress: onPress == null
        ? null
        : () {
            HapticFeedback.selectionClick();
            onPress!();
          },
    semanticsLabel: semanticsLabel,
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: onPress == null ? 0.35 : 1,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: filled ? AppColors.fillTertiary : null,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: size * 0.52, color: color),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Inset-grouped lists
// ─────────────────────────────────────────────────────────────────────────────

/// Rounded, filled square behind a white glyph (Settings.app row icons).
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.blue,
    this.size = 30,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(size * 0.25),
    ),
    child: Icon(icon, size: size * 0.6, color: AppColors.label),
  );
}

/// An inset-grouped section: caption, rounded card of rows, footnote.
class AppSection extends StatelessWidget {
  const AppSection({
    super.key,
    this.label,
    this.description,
    this.trailing,
    required this.children,
    this.dividerIndent,
    this.margin = const EdgeInsets.only(bottom: Insets.section),
  });

  /// Section header (rendered as a small caption above the card).
  final Widget? label;

  /// Footnote under the card.
  final Widget? description;

  /// Widget at the end of the header line (e.g. "Edit").
  final Widget? trailing;
  final List<Widget> children;

  /// Start inset of the hairlines between rows; defaults to the text column.
  final double? dividerIndent;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        final prev = children[i - 1];
        final indent =
            dividerIndent ??
            (prev is AppTile && prev.prefix != null ? 58.0 : 16.0);
        rows.add(
          Padding(
            padding: EdgeInsetsDirectional.only(start: indent),
            child: Container(height: 0.5, color: AppColors.separator),
          ),
        );
      }
      rows.add(children[i]);
    }
    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null || trailing != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 12, 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: DefaultTextStyle(
                      style: AppText.footnote.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      child: label ?? const SizedBox.shrink(),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ClipRRect(
            borderRadius: BorderRadius.circular(Insets.radius),
            child: ColoredBox(
              color: ElevatedSurface.cell(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: rows,
              ),
            ),
          ),
          if (description != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 7, 16, 0),
              child: DefaultTextStyle(
                style: AppText.footnote.copyWith(height: 1.6),
                child: description!,
              ),
            ),
        ],
      ),
    );
  }
}

/// A row of an [AppSection]: icon, title/subtitle, detail and accessory.
class AppTile extends StatefulWidget {
  const AppTile({
    super.key,
    required this.title,
    this.prefix,
    this.subtitle,
    this.details,
    this.suffix,
    this.onPress,
    this.destructive = false,
    this.enabled = true,
    this.chevron,
    this.semanticsLabel,
  });

  final Widget title;
  final Widget? prefix;
  final Widget? subtitle;

  /// Secondary value at the end of the row, in secondary label colour.
  final Widget? details;
  final Widget? suffix;
  final VoidCallback? onPress;

  /// Red title (destructive row, e.g. "Log out").
  final bool destructive;
  final bool enabled;

  /// Show the disclosure chevron; defaults to true when tappable with no
  /// custom [suffix].
  final bool? chevron;
  final String? semanticsLabel;

  @override
  State<AppTile> createState() => _AppTileState();
}

class _AppTileState extends State<AppTile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final tappable = w.onPress != null && w.enabled;
    final showChevron = w.chevron ?? (tappable && w.suffix == null);
    final titleColor = !w.enabled
        ? AppColors.tertiaryLabel
        : w.destructive
        ? AppColors.red
        : AppColors.label;

    final row = Container(
      color: _down
          ? (ElevatedSurface.of(context)
                ? const Color(0xFF3A3A3C)
                : AppColors.cellPressed)
          : ElevatedSurface.cell(context),
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 9, 14, 9),
      child: Row(
        children: [
          if (w.prefix != null) ...[
            IconTheme(
              data: IconThemeData(
                color: w.destructive ? AppColors.red : AppColors.blue,
                size: 22,
              ),
              child: SizedBox(width: 30, child: Center(child: w.prefix)),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                DefaultTextStyle(
                  style: AppText.body.copyWith(color: titleColor, height: 1.4),
                  child: w.title,
                ),
                if (w.subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: DefaultTextStyle(
                      style: AppText.footnote.copyWith(height: 1.5),
                      child: w.subtitle!,
                    ),
                  ),
              ],
            ),
          ),
          if (w.details != null) ...[
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.42,
              ),
              child: DefaultTextStyle(
                style: AppText.body.copyWith(color: AppColors.secondaryLabel),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                child: w.details!,
              ),
            ),
          ],
          if (w.suffix != null) ...[
            const SizedBox(width: 10),
            IconTheme(
              data: const IconThemeData(
                color: AppColors.tertiaryLabel,
                size: 18,
              ),
              child: w.suffix!,
            ),
          ],
          if (showChevron) ...[
            const SizedBox(width: 6),
            const Icon(
              AppIcons.forward,
              size: 16,
              color: AppColors.tertiaryLabel,
            ),
          ],
        ],
      ),
    );

    if (!tappable) {
      return Semantics(label: w.semanticsLabel, child: row);
    }
    return Semantics(
      button: true,
      label: w.semanticsLabel,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          onTap: () {
            HapticFeedback.selectionClick();
            w.onPress!();
          },
          child: row,
        ),
      ),
    );
  }
}

/// A row with a trailing switch; the whole row toggles it.
class SwitchTile extends StatelessWidget {
  const SwitchTile({
    super.key,
    required this.label,
    required this.value,
    required this.onChange,
    this.description,
    this.prefix,
    this.error,
  });

  final Widget label;
  final Widget? description;
  final Widget? prefix;
  final bool value;
  final ValueChanged<bool>? onChange;
  final Widget? error;

  @override
  Widget build(BuildContext context) => AppTile(
    prefix: prefix,
    title: label,
    subtitle: error == null && description == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ?description,
              if (error != null)
                DefaultTextStyle.merge(
                  style: const TextStyle(color: AppColors.red),
                  child: error!,
                ),
            ],
          ),
    chevron: false,
    onPress: onChange == null ? null : () => onChange!(!value),
    suffix: AppSwitch(value: value, onChange: onChange),
  );
}

/// Green iOS switch.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChange});

  final bool value;
  final ValueChanged<bool>? onChange;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(
    value: value,
    activeTrackColor: AppColors.green,
    onChanged: onChange == null
        ? null
        : (v) {
            HapticFeedback.selectionClick();
            onChange!(v);
          },
  );
}

/// Rounded content card (secondary grouped background).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onPress,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onPress;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? ElevatedSurface.cell(context),
        borderRadius: BorderRadius.circular(Insets.cardRadius),
      ),
      child: child,
    );
    return onPress == null
        ? card
        : Pressable(onPress: onPress, pressedOpacity: 0.7, child: card);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Inputs
// ─────────────────────────────────────────────────────────────────────────────

/// Labelled iOS text field with description and inline (server) error.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.description,
    this.error,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.ltr = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.autofocus = false,
    this.obscure = false,
    this.onSubmit,
    this.onChange,
    this.autofillHints,
    this.prefixIcon,
    this.suffix,
    this.inputFormatters,
    this.focusNode,
    this.autocorrect = true,
    this.textAlign,
  });

  /// Password field with a show/hide toggle.
  const AppTextField.password({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.description,
    this.error,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    this.autofocus = false,
    this.onSubmit,
    this.onChange,
    this.autofillHints = const [AutofillHints.password],
    this.focusNode,
  }) : obscure = true,
       ltr = true,
       keyboardType = TextInputType.visiblePassword,
       maxLines = 1,
       minLines = null,
       prefixIcon = null,
       suffix = null,
       inputFormatters = null,
       autocorrect = false,
       textAlign = null;

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final String? description;
  final String? error;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;

  /// Left-to-right input (emails, IPs, identifiers, numbers).
  final bool ltr;
  final bool enabled;
  final int maxLines;
  final int? minLines;
  final bool autofocus;
  final bool obscure;
  final ValueChanged<String>? onSubmit;
  final ValueChanged<String>? onChange;
  final Iterable<String>? autofillHints;
  final IconData? prefixIcon;
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool autocorrect;
  final TextAlign? textAlign;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted && _focused != _focus.hasFocus) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  /// iOS shows the clear button only while a non-empty field is focused.
  Widget? _clearButton(bool multiline) {
    if (multiline || !_focused || !widget.enabled) return null;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => widget.controller.text.isEmpty
          ? const SizedBox.shrink()
          : Pressable(
              onPress: () {
                widget.controller.clear();
                widget.onChange?.call('');
              },
              semanticsLabel: S.clearSelection,
              child: const Padding(
                padding: EdgeInsetsDirectional.only(end: 10, start: 6),
                child: Icon(
                  AppIcons.clear,
                  size: 18,
                  color: AppColors.tertiaryLabel,
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final hasError = w.error != null;
    final borderColor = hasError
        ? AppColors.red
        : _focused
        ? AppColors.blue
        : const Color(0x00000000);
    final multiline = w.maxLines > 1 || (w.minLines ?? 1) > 1;

    final field = CupertinoTextField(
      controller: w.controller,
      focusNode: _focus,
      placeholder: w.hint,
      placeholderStyle: AppText.body.copyWith(color: AppColors.tertiaryLabel),
      style: AppText.body,
      keyboardType: multiline
          ? TextInputType.multiline
          : (w.keyboardType ?? TextInputType.text),
      keyboardAppearance: Brightness.dark,
      textInputAction: multiline ? TextInputAction.newline : w.textInputAction,
      textDirection: w.ltr ? TextDirection.ltr : null,
      textAlign: w.textAlign ?? TextAlign.start,
      enabled: w.enabled,
      maxLines: w.obscure ? 1 : w.maxLines,
      minLines: w.minLines,
      autofocus: w.autofocus,
      obscureText: _hidden,
      obscuringCharacter: '•',
      autocorrect: w.autocorrect && !w.obscure,
      enableSuggestions: !w.obscure && !w.ltr,
      autofillHints: w.autofillHints,
      inputFormatters: w.inputFormatters,
      cursorColor: AppColors.blue,
      scrollPadding: const EdgeInsets.only(bottom: 120, top: 80),
      onSubmitted: w.onSubmit,
      onChanged: w.onChange,
      onTapOutside: (_) => _focus.unfocus(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      prefix: w.prefixIcon == null
          ? null
          : Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Icon(
                w.prefixIcon,
                size: 18,
                color: AppColors.secondaryLabel,
              ),
            ),
      suffix: w.obscure
          ? Pressable(
              onPress: () => setState(() => _hidden = !_hidden),
              semanticsLabel: _hidden ? S.showPassword : S.hidePassword,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 12, start: 6),
                child: Icon(
                  _hidden ? AppIcons.eye : AppIcons.eyeOff,
                  size: 19,
                  color: AppColors.secondaryLabel,
                ),
              ),
            )
          : (w.suffix ?? _clearButton(multiline)),
      clearButtonMode: OverlayVisibilityMode.never,
      decoration: BoxDecoration(
        color: w.enabled
            ? ElevatedSurface.field(context)
            : ElevatedSurface.cell(context),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: borderColor, width: 1.2),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (w.label != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
            child: Text(
              w.label!,
              style: AppText.footnote.copyWith(
                fontWeight: FontWeight.w600,
                color: hasError ? AppColors.red : AppColors.secondaryLabel,
              ),
            ),
          ),
        field,
        if (hasError)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(AppIcons.error, size: 14, color: AppColors.red),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    w.error!,
                    style: AppText.footnote.copyWith(color: AppColors.red),
                  ),
                ),
              ],
            ),
          )
        else if (w.description != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 0),
            child: Text(
              w.description!,
              style: AppText.footnote.copyWith(height: 1.6),
            ),
          ),
      ],
    );
  }
}

/// iOS search field.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    this.placeholder = S.search,
    this.onChanged,
    this.onSubmitted,
    this.ltr = false,
  });

  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool ltr;

  @override
  Widget build(BuildContext context) => CupertinoSearchTextField(
    controller: controller,
    placeholder: placeholder,
    placeholderStyle: AppText.body.copyWith(color: AppColors.secondaryLabel),
    style: AppText.body,
    backgroundColor: AppColors.fillTertiary,
    itemColor: AppColors.secondaryLabel,
    prefixIcon: const Icon(AppIcons.search),
    suffixIcon: const Icon(AppIcons.clear),
    borderRadius: BorderRadius.circular(10),
    padding: const EdgeInsetsDirectional.fromSTEB(6, 9, 6, 9),
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    onSuffixTap: () {
      controller.clear();
      onChanged?.call('');
      onSubmitted?.call('');
    },
  );
}

/// Full-width iOS segmented control.
class AppSegmented<T extends Object> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.value,
    required this.segments,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> segments;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: CupertinoSlidingSegmentedControl<T>(
      groupValue: value,
      backgroundColor: AppColors.fillTertiary,
      thumbColor: const Color(0xFF636366),
      padding: const EdgeInsets.all(2),
      onValueChanged: (v) {
        if (v == null || v == value) return;
        HapticFeedback.selectionClick();
        onChanged(v);
      },
      children: {
        for (final e in segments.entries)
          e.key: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
            child: Text(
              e.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.subheadline.copyWith(
                fontWeight: e.key == value ? FontWeight.w600 : FontWeight.w500,
                height: 1.3,
              ),
            ),
          ),
      },
    ),
  );
}

/// Picks one value from a list in an iOS sheet; shows the current choice as
/// a row value. Used instead of drop-down menus.
class AppSelectTile<T> extends StatelessWidget {
  const AppSelectTile({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint = S.select,
    this.clearable = false,
    this.prefix,
    this.error,
  });

  final String label;
  final T? value;

  /// value → label, in display order.
  final Map<T, String> options;
  final ValueChanged<T?>? onChanged;
  final String hint;
  final bool clearable;
  final Widget? prefix;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final current = value == null ? null : options[value];
    return AppTile(
      prefix: prefix,
      title: Text(label),
      subtitle: error == null
          ? null
          : Text(error!, style: const TextStyle(color: AppColors.red)),
      details: Text(
        current ?? hint,
        style: current == null
            ? const TextStyle(color: AppColors.tertiaryLabel)
            : null,
      ),
      suffix: const Icon(AppIcons.upDown, size: 15),
      chevron: false,
      onPress: onChanged == null
          ? null
          : () async {
              final picked = await showOptionsSheet<T>(
                context,
                title: label,
                options: options,
                selected: value,
                clearable: clearable,
              );
              if (picked == null) return;
              onChanged!(picked.isClear ? null : picked.value);
            },
    );
  }
}

/// Result of [showOptionsSheet]: a value, or "clear" when [isClear].
class OptionPick<T> {
  const OptionPick(this.value) : isClear = false;
  const OptionPick.clear() : value = null, isClear = true;
  final T? value;
  final bool isClear;
}

/// A sheet listing [options] with a checkmark on [selected].
Future<OptionPick<T>?> showOptionsSheet<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
  T? selected,
  bool clearable = false,
}) {
  return showCupertinoModalPopup<OptionPick<T>>(
    context: context,
    builder: (context) => CupertinoActionSheet(
      title: Text(title, style: AppText.footnote),
      actions: [
        for (final e in options.entries)
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(OptionPick<T>(e.key)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    e.value,
                    style: AppText.body.copyWith(
                      color: AppColors.blue,
                      fontWeight: e.key == selected
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (e.key == selected) ...[
                  const SizedBox(width: 8),
                  const Icon(AppIcons.check, size: 17, color: AppColors.blue),
                ],
              ],
            ),
          ),
        if (clearable && selected != null)
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(OptionPick<T>.clear()),
            child: Text(
              S.clearSelection,
              style: AppText.body.copyWith(color: AppColors.red),
            ),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(
          S.cancel,
          style: AppText.body.copyWith(
            color: AppColors.blue,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Status
// ─────────────────────────────────────────────────────────────────────────────

/// Tone of a [StatusPill] / [Banner].
enum Tone { success, warning, danger, info, neutral }

extension ToneColors on Tone {
  Color get color => switch (this) {
    Tone.success => AppColors.green,
    Tone.warning => AppColors.orange,
    Tone.danger => AppColors.red,
    Tone.info => AppColors.blue,
    Tone.neutral => AppColors.gray,
  };
}

/// Tinted inline message with an icon (form errors, notes, warnings).
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.tone = Tone.info,
    this.icon,
  });

  final Widget title;
  final Widget? subtitle;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = tone.color;
    final glyph =
        icon ??
        switch (tone) {
          Tone.success => AppIcons.success,
          Tone.warning => AppIcons.warning,
          Tone.danger => AppIcons.error,
          _ => AppIcons.info,
        };
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Insets.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(glyph, size: 19, color: c),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle(
                  style: AppText.subheadline.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.6,
                    color: tone == Tone.neutral ? AppColors.label : c,
                  ),
                  child: title,
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: DefaultTextStyle(
                      style: AppText.footnote.copyWith(
                        height: 1.6,
                        color: AppColors.label.withValues(alpha: 0.75),
                      ),
                      child: subtitle!,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin rounded determinate progress bar.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    this.color = AppColors.blue,
    this.height = 6,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.fillTertiary),
          FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: value.clamp(0.0, 1.0),
            child: ColoredBox(color: color),
          ),
        ],
      ),
    ),
  );
}

/// Horizontally scrolling capsule filters (Mail/Photos-style).
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;

  /// value → label, in display order.
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    physics: const BouncingScrollPhysics(),
    child: Row(
      children: [
        for (final e in options.entries)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Pressable(
              onPress: () {
                if (e.key == value) return;
                HapticFeedback.selectionClick();
                onChanged(e.key);
              },
              pressedOpacity: 0.7,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: e.key == value
                      ? AppColors.label
                      : AppColors.fillTertiary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  e.value,
                  style: AppText.subheadline.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                    color: e.key == value
                        ? AppColors.background
                        : AppColors.label,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Round avatar with a person's initials (contacts style).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 38,
    this.color,
    this.dimmed = false,
  });

  final String name;
  final double size;
  final Color? color;
  final bool dimmed;

  static const _palette = [
    AppColors.blue,
    AppColors.indigo,
    AppColors.purple,
    AppColors.pink,
    AppColors.orange,
    AppColors.green,
    AppColors.teal,
  ];

  @override
  Widget build(BuildContext context) {
    final clean = name.trim();
    final initials = clean.isEmpty
        ? '?'
        : clean.characters.take(2).toString().toUpperCase();
    final c =
        color ??
        _palette[clean.codeUnits.fold<int>(0, (a, b) => a + b) %
            _palette.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dimmed
              ? const [Color(0xFF8E8E93), Color(0xFF636366)]
              : [Color.lerp(c, AppColors.label, 0.18)!, c],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        textDirection: TextDirection.ltr,
        style: AppText.headline.copyWith(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
