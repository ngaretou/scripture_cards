import 'package:material_ui/material_ui.dart';

import 'app_bar_menu.dart';

class SetScaffold extends StatelessWidget {
  final Widget child;
  final Widget? floatingActionButton;
  final List<Widget>? actions;
  final Widget? leading;
  final bool sliver;

  const SetScaffold({
    this.sliver = false,
    required this.child,
    this.floatingActionButton,
    this.actions,
    this.leading,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    const double maxWidth = 600;

    if (sliver) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Scaffold(
              extendBodyBehindAppBar: false,
              floatingActionButton: floatingActionButton,
              body: child,
            ),
          ),
        ),
      );
    } else {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Scaffold(
              extendBodyBehindAppBar: true,
              // floatingActionButton: floatingActionButton,
              appBar: AppBar(
                leading: leading,
                automaticallyImplyLeading: true,
                shadowColor: Colors.transparent,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                actions: [...?actions, AppBarMenu()],
              ),
              body: child,
            ),
          ),
        ),
      );
    }
  }
}
