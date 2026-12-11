import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/widgets/placeholder_body.dart';

/// Placeholder tab body. Its title comes from the app shell.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderBody(icon: Icons.today_outlined);
  }
}
