part of 'package:fitness_app/main.dart';

/// Screenshot harness for store assets. Enabled only by building with
/// `--dart-define=IV_SHOT=1`; normal builds are unaffected.
const String _kIronVibeShotDefine = String.fromEnvironment('IV_SHOT');
const bool kIronVibeShotMode =
    _kIronVibeShotDefine == '1' || _kIronVibeShotDefine == 'true';

/// Per-locale demo backup selected at runtime via the IV_SHOT_LANG env var
/// (e.g. `set IV_SHOT_LANG=de` before launching). Falls back to 'en'.
String get ironVibeShotLang {
  final v = Platform.environment['IV_SHOT_LANG'];
  return (v != null && v.isNotEmpty) ? v : 'en';
}

const double _kShotPixelRatio = 3.0;

final GlobalKey _ironVibeShotBoundaryKey = GlobalKey();
final GlobalKey<NavigatorState> ironVibeRootNavigatorKey =
    GlobalKey<NavigatorState>();
final ValueNotifier<Locale?> ironVibeLocaleOverride = ValueNotifier<Locale?>(
  null,
);

/// Seeds SharedPreferences from the bundled anonymized demo backup so the
/// regular [DataService.loadData] path picks it up unchanged.
Future<void> ironVibePrepareShotData([String? lang]) async {
  final l = lang ?? ironVibeShotLang;
  final raw = await rootBundle.loadString('assets/demo_backup_$l.json');
  final decoded = jsonDecode(raw);
  final data = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  List<String> strList(String key) {
    final v = data[key];
    if (v is! List) return <String>[];
    return v.map((e) => e.toString()).toList();
  }

  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(
    DataService._keyExerciseBank,
    strList('exerciseBank'),
  );
  await prefs.setString(
    DataService._keyWorkoutHistory,
    jsonEncode(data['workoutHistory'] ?? const []),
  );
  await prefs.setString(
    DataService._keyClients,
    jsonEncode(data['clients'] ?? const []),
  );
  await prefs.setString(
    DataService._keyTrainerSchedule,
    jsonEncode(data['trainerSchedule'] ?? const []),
  );
  await prefs.setStringList(
    DataService._keyAthleteFavoriteExercises,
    strList('favoriteExercises'),
  );
  await prefs.setString(
    DataService._keyExerciseMuscleGroups,
    jsonEncode(data['exerciseMuscleGroups'] ?? const <String, dynamic>{}),
  );
  await prefs.remove(DataService._keyActiveWorkoutDraft);
  await ironVibeMarkBackupNudgeAcknowledged();
  await ironVibeMarkDeloadNudgeShown(DateTime.now());
}

class IronVibeShotApp extends StatefulWidget {
  const IronVibeShotApp({super.key});

  @override
  State<IronVibeShotApp> createState() => _IronVibeShotAppState();
}

class _IronVibeShotAppState extends State<IronVibeShotApp> {
  static const _langs = <String>[
    'en',
    'ru',
    'ar',
    'de',
    'es',
    'fr',
    'hi',
    'it',
    'pl',
    'pt',
    'uk',
    'zh',
  ];
  static const _themes = <ThemeMode>[ThemeMode.light, ThemeMode.dark];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_run());
    });
  }

  Future<void> _settle([int ms = 900]) async {
    // endOfFrame can stall if the OS stops delivering frames (occluded or
    // minimized window); cap the wait so the run always progresses.
    await Future.any([
      WidgetsBinding.instance.endOfFrame,
      Future<void>.delayed(const Duration(seconds: 2)),
    ]);
    await Future<void>.delayed(Duration(milliseconds: ms));
  }

  Future<void> _shot(String name) async {
    await _settle();
    final object = _ironVibeShotBoundaryKey.currentContext
        ?.findRenderObject();
    if (object is! RenderRepaintBoundary) {
      debugPrint('IRONSHOT miss $name');
      return;
    }
    final image = await object.toImage(pixelRatio: _kShotPixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      debugPrint('IRONSHOT empty $name');
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    final shotsDir = Directory('${dir.path}/shots')
      ..createSync(recursive: true);
    await File('${shotsDir.path}/$name.png').writeAsBytes(
      byteData.buffer.asUint8List(),
      flush: true,
    );
    debugPrint('IRONSHOT saved $name');
  }

  Future<void> _push(Widget screen, String name) async {
    final nav = ironVibeRootNavigatorKey.currentState;
    if (nav == null) return;
    nav.push(MaterialPageRoute(builder: (_) => screen));
    await _shot(name);
    nav.pop();
    await _settle(400);
  }

  /// Pushes a screen, opens the statistics/export dialog over it (the same
  /// dialog the top-bar chart button shows), captures it, then dismisses.
  Future<void> _pushStatsShot(
    Widget screen,
    bool isTrainer,
    String name,
  ) async {
    final nav = ironVibeRootNavigatorKey.currentState;
    if (nav == null) return;
    nav.push(MaterialPageRoute(builder: (_) => screen));
    await _settle(1000);
    final ctx = ironVibeRootNavigatorKey.currentContext;
    if (ctx != null) {
      _showStatistics(ctx, isTrainer);
      await _settle(900);
    }
    await _shot(name);
    nav.pop(); // dismiss the dialog
    await _settle(400);
    nav.pop(); // leave the screen
    await _settle(400);
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: _ironVibeShotBoundaryKey,
      child: const IronVibeApp(),
    );
  }

  Future<void> _run() async {
    // Give the host a moment to resize the window into a phone-like portrait
    // canvas before the first capture (desktop builds only).
    await Future<void>.delayed(const Duration(seconds: 5));
    // Richest completed trainer session for the history-mode screenshot.
    final sessions = List<TrainerSession>.of(trainerSchedule)
      ..sort(
        (a, b) => b.exercises.length.compareTo(a.exercises.length),
      );
    final bestSession = sessions.isEmpty ? null : sessions.first;
    final profileClient = clients.firstWhere(
      (c) => c.attachments.isNotEmpty || c.goal.isNotEmpty,
      orElse: () => clients.isNotEmpty ? clients.first : Client('', ''),
    );

    final envLang = Platform.environment['IV_SHOT_LANG'];
    final langs = (envLang != null &&
            envLang.isNotEmpty &&
            _langs.contains(envLang))
        ? <String>[envLang]
        : _langs;
    for (final lang in langs) {
      for (final mode in _themes) {
        final themeTag = mode == ThemeMode.dark ? 'dark' : 'light';
        final tag = '${lang}_$themeTag';
        ironVibeLocaleOverride.value = Locale(lang);
        await ironVibeSetThemeMode(mode);
        await _settle(1100);

        await _shot('${tag}_01_home');
        await _push(const AthleteScreen(), '${tag}_02_athlete');
        await _push(const MuscleLoadScreen(), '${tag}_03_muscle_load');
        await _push(const RhythmInsightScreen(), '${tag}_04_rhythm');
        await _push(const CalendarScreen(), '${tag}_05_calendar');
        await _push(
          const PersonalProgressScreen(),
          '${tag}_06_progress',
        );
        await _push(const TrainerScreen(), '${tag}_07_trainer');
        await _push(const ClientListScreen(), '${tag}_08_clients');
        if (clients.isNotEmpty) {
          await _push(
            ClientProfileScreen(client: profileClient),
            '${tag}_09_client',
          );
        }
        if (bestSession != null) {
          await _push(
            TrainerWorkoutSessionScreen(
              session: bestSession,
              mode: TrainerSessionUiMode.history,
            ),
            '${tag}_10_session',
          );
        }
        await _pushStatsShot(
          const AthleteScreen(),
          false,
          '${tag}_11_save_athlete',
        );
        await _pushStatsShot(
          const TrainerScreen(),
          true,
          '${tag}_12_save_trainer',
        );
      }
    }
    debugPrint('IRONSHOT done');
  }
}
