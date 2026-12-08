import 'package:flutter/material.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_pane.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_pane.dart';

/// Two-pane IDE-style workspace: a fixed 300px endpoint list on the left,
/// the endpoint editor filling the rest.
class EndpointsScreen extends StatelessWidget {
  const EndpointsScreen({super.key});

  static const double listWidth = 300;

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SizedBox(width: listWidth, child: EndpointListPane()),
        Expanded(child: EndpointEditorPane()),
      ],
    );
  }
}
