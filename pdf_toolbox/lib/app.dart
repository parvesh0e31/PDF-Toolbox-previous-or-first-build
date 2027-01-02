import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/recent_files_store.dart';
import 'features/home/home_page.dart';
import 'l10n/app_localizations.dart';

class PdfToolboxApp extends StatefulWidget {
  const PdfToolboxApp({super.key, this.recentFilesStore});

  final RecentFilesStore? recentFilesStore;

  @override
  State<PdfToolboxApp> createState() => _PdfToolboxAppState();
}

class _PdfToolboxAppState extends State<PdfToolboxApp> {
  ThemeMode _themeMode = ThemeMode.system;
  bool _themeLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final preferences = SharedPreferencesAsync();
      final value = await preferences.getString('theme_mode');
      if (!mounted) return;
      setState(() {
        _themeMode = switch (value) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        _themeLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _themeLoaded = true);
    }
  }

  Future<void> _cycleTheme() async {
    final next = switch (_themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    setState(() => _themeMode = next);
    try {
      final preferences = SharedPreferencesAsync();
      await preferences.setString('theme_mode', switch (next) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      });
    } catch (_) {
      return;
    }
  }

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
      themeMode: _themeMode,
      home: HomePage(
        recentFilesStore: widget.recentFilesStore,
        onCycleTheme: _themeLoaded ? _cycleTheme : null,
      ),
    );
  }
}
