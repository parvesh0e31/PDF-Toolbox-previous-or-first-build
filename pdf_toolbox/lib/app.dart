import 'package:material_ui/material_ui.dart';

import 'data/recent_files_store.dart';
import 'features/home/home_page.dart';
import 'l10n/app_localizations.dart';

class PdfToolboxApp extends StatelessWidget {
  const PdfToolboxApp({super.key, this.recentFilesStore});

  final RecentFilesStore? recentFilesStore;

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF2563EB);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seedColor),
        useMaterial3: true,
        visualDensity: VisualDensity.standard,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        visualDensity: VisualDensity.standard,
      ),
      home: HomePage(recentFilesStore: recentFilesStore),
    );
  }
}
