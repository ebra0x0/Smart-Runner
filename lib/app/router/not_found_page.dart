import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';

/// Shown for unknown routes. It never shows the requested path or any
/// technical detail.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notFoundTitle)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_outlined, size: 56),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => context.goNamed(RouteNames.today),
              child: Text(l10n.notFoundAction),
            ),
          ],
        ),
      ),
    );
  }
}
