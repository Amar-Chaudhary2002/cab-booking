import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_dimensions.dart';

/// Consistent modal bottom sheet: drag handle, optional title, keyboard-aware
/// padding and safe-area handling.
abstract final class AppBottomSheet {
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String? title,
    bool isDismissible = true,
    bool scrollable = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: isDismissible,
      useSafeArea: true,
      builder: (sheetContext) => _SheetBody(
        title: title,
        scrollable: scrollable,
        child: builder(sheetContext),
      ),
    );
  }
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.child, required this.scrollable, this.title});

  final Widget child;
  final String? title;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            child: Text(title!, style: Theme.of(context).textTheme.titleLarge),
          ),
        child,
      ],
    );

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: scrollable ? SingleChildScrollView(child: content) : content,
        ),
      ),
    );
  }
}
