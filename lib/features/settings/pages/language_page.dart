import 'package:flutter/material.dart';

import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/core/restart_widget.dart';

/// Lets the user follow the device language or pick one the app is translated
/// into ([kAppLanguages]). The choice is also the language recipes and
/// ingredients are generated and translated into.
class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = LanguageService.instance;
    final device = languageOptionFor(service.deviceCode);
    final deviceName = device?.name ?? service.deviceCode;
    final deviceTranslated = kAppLanguages.contains(service.deviceCode);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.languageTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ListTile(
            title: Text(l10n.languageSystemDefault),
            subtitle: Text(deviceTranslated
                ? l10n.languageFollowsDevice(deviceName)
                : l10n.languageDeviceUnavailable(deviceName)),
            trailing: service.isFollowingDevice ? const Icon(Icons.check) : null,
            onTap: () => _select(context, null),
          ),
          for (final code in kAppLanguages)
            ListTile(
              title: Text(languageOptionFor(code)!.name),
              trailing: service.override == code ? const Icon(Icons.check) : null,
              onTap: () => _select(context, code),
            ),
        ],
      ),
    );
  }

  Future<void> _select(BuildContext context, String? code) async {
    await LanguageService.instance.setOverride(code);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    RestartWidget.restartApp(context);
  }
}
