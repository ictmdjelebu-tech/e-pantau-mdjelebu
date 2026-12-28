import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_config.dart';
import 'services/api_client.dart';
import 'shell.dart';
import 'theme/clay_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Restore the saved session token and server URL before the first frame.
  await ApiClient.instance.init();

  runApp(
    const ProviderScope(
      child: EPantauApp(),
    ),
  );
}

class EPantauApp extends StatelessWidget {
  const EPantauApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '${AppConfig.appName} - ${AppConfig.appTitle}',
      debugShowCheckedModeBanner: false,
      theme: ClayTheme.theme,
      locale: const Locale('ms'),
      supportedLocales: const [Locale('ms'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RoleBasedShell(),
    );
  }
}
