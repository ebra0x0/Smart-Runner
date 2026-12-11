import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/widgets/placeholder_body.dart';

/// Placeholder tab body. Its title comes from the app shell.
class CardsPage extends StatelessWidget {
  const CardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderBody(icon: Icons.credit_card_outlined);
  }
}
