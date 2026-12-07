import 'package:flutter/material.dart';

import 'package:flutter_demo/components/custom_button.dart';
import 'package:flutter_demo/components/playground_console.dart';

import 'package:flutter_insider/flutter_insider.dart';

/// Re-initialises the SDK against the partner typed in — the native demos'
/// `ReinitAction`.
class Reinit extends StatefulWidget {
  const Reinit({super.key});

  @override
  State<Reinit> createState() => _ReinitState();
}

class _ReinitState extends State<Reinit> {
  final TextEditingController _partnerController = TextEditingController();

  @override
  void dispose() {
    _partnerController.dispose();
    super.dispose();
  }

  void _reinit() {
    final String partnerName = _partnerController.text.trim();
    if (partnerName.isEmpty) {
      logInsider('[INSIDER][reinitWithPartnerName]: Partner name is empty.');
      return;
    }

    FlutterInsider.Instance.reinitWithPartnerName(partnerName);

    logInsider('[INSIDER][reinitWithPartnerName]: $partnerName');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _partnerController,
            decoration: const InputDecoration(hintText: 'e.g., qaautomation1'),
            textInputAction: TextInputAction.done,
            maxLines: 1,
            onSubmitted: (_) => _reinit(),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: CustomButton(
            buttonText: 'Reinit with partner name',
            onPressed: _reinit,
          ),
        ),
      ],
    );
  }
}
