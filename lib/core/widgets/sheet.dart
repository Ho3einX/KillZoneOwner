import 'package:cupertino_ui/cupertino_ui.dart';

import '../l10n/fa.dart';
import '../theme/app_theme.dart';
import 'kit.dart';

/// Shows an iOS-style sheet: a bottom card on phones, a centred form sheet
/// on tablets and desktop.
///
/// The sheet is keyboard-aware: it rises with the keyboard, never grows past
/// the space left above it, and scrolls its content so the focused field
/// stays visible (the old sheet padded itself inside a fixed-height frame, so
/// the keyboard squeezed the form and hid the buttons).
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showCupertinoModalPopup<T>(
    context: context,
    barrierColor: const Color(0x99000000),
    builder: (context) => _SheetFrame(title: title, builder: builder),
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.builder});

  final String title;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final wide = mq.size.width >= 600;
    final available = mq.size.height - keyboard;

    final header = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!wide)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.tertiaryLabel,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        SizedBox(
          height: 48,
          child: NavigationToolbar(
            leading: Pressable(
              onPress: () => Navigator.of(context).pop(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  S.cancel,
                  style: AppText.body.copyWith(color: AppColors.blue),
                ),
              ),
            ),
            middle: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.headline,
            ),
            middleSpacing: 8,
          ),
        ),
        Container(height: 0.5, color: AppColors.separator),
      ],
    );

    final body = Flexible(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          20 + (wide || keyboard > 0 ? 0 : mq.padding.bottom),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [ElevatedSurface(child: Builder(builder: builder))],
        ),
      ),
    );

    final card = Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: wide
            ? BorderRadius.circular(16)
            : const BorderRadius.vertical(top: Radius.circular(14)),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 30, spreadRadius: 4),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: DefaultTextStyle(
        style: AppText.body,
        child: Column(mainAxisSize: MainAxisSize.min, children: [header, body]),
      ),
    );

    // Popup routes do not resize for the keyboard by themselves.
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: wide
            ? Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight: (available - 48).clamp(200, 900),
                  ),
                  child: card,
                ),
              )
            : Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: (available - mq.padding.top - 12).clamp(
                      160,
                      double.infinity,
                    ),
                  ),
                  child: card,
                ),
              ),
      ),
    );
  }
}
