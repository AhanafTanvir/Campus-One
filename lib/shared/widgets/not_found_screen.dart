import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'page_scaffolds.dart';
import 'states.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) => const DetailScaffold(
    title: 'Not Found',
    children: [
      MessageCard(
        icon: Symbols.search_off,
        title: 'This page does not exist',
        message: 'Go back and try another one.',
      ),
    ],
  );
}
