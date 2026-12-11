import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/widgets/placeholder_body.dart';

/// Placeholder page. Where it is reached from is provisional (OQ-043).
class ClosingPage extends StatelessWidget {
  const ClosingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.titleClosing)),
      body: const PlaceholderBody(icon: Icons.fact_check_outlined),
    );
  }
}
