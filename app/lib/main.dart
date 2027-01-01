import 'package:material_ui/material_ui.dart';

import 'data/repositories/life_os_repository.dart';
import 'domain/models/enums_and_themes.dart';
import 'ui/core/app_shell.dart';
import 'ui/features/auth/auth_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LifeOsAiApp());
}

class LifeOsAiApp extends StatefulWidget {
  const LifeOsAiApp({super.key, this.repository});
  final LifeOsRepository? repository;

  @override
  State<LifeOsAiApp> createState() => _LifeOsAiAppState();
}

class _LifeOsAiAppState extends State<LifeOsAiApp> {
  late final LifeOsRepository _repo;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? LifeOsRepository();
    if (!_repo.initialized) {
      _repo.initialize();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final themeId = _repo.data.themeId;
        final mode = _repo.data.brightnessPreference.themeMode;

        return MaterialApp(
          title: 'LIFE OS AI',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: LifeOsThemes.buildTheme(themeId, isDark: false),
          darkTheme: LifeOsThemes.buildTheme(themeId, isDark: true),
          home: !_repo.initialized
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : _repo.user == null
                  ? AuthScreen(repo: _repo)
                  : AppShell(repo: _repo),
        );
      },
    );
  }
}
