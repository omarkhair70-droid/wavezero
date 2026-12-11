import 'package:flutter/material.dart';

import '../../design/wavezero_design_system.dart';
import '../../design/analog198x.dart';

class WzEmptyCatalogMessage extends StatelessWidget {
  const WzEmptyCatalogMessage({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Wz198x.active(context) ? Wz198xEmptyReadout(message: message) : Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: WzColors.surfaceMuted,
          borderRadius: BorderRadius.circular(WzRadius.md),
        ),
        child: Text(message, style: WzText.body),
      );
}
