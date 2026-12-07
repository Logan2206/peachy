import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/muscles.dart';
import '../data/starting_loads.dart';
import '../services/health_service.dart';
import '../services/notification_service.dart';
import 'coach.dart';
import 'exercise_library.dart';

/// Une séance en cours (pas encore enregistrée).
class ActiveWorkout {
  ActiveWorkout({required this.name, required this.start, required this.entries, this.programId});

  final String name;
  final String? programId;
  final DateTime start;
  final List<ExerciseEntry> entries;

  int get doneSets => entries.fold(0, (a, e) => a + e.sets.where((s) => s.done).length);
  int get totalSets => entries.fold(0, (a, e) => a + e.sets.length);
  double get volume => entries.fold(0, (a, e) => a + e.volume);

  Map<String, dynamic> toJson() => {
    'name': name,
    'programId': programId,
    'start': start.toIso8601String(),
    'entries': entries.map((e) => e.toJson()).toList(),
  };
  factory ActiveWorkout.fromJson(Map<String, dynamic> j) => ActiveWorkout(
    name: j['name'] as String,
    programId: j['programId'] as String?,
    start: DateTime.parse(j['start'] as String),
    entries: (j['entries'] as List).map((e) => ExerciseEntry.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

class PersonalRecord {
  const PersonalRecord(this.exerciseId, this.kg, this.date);
  final String exerciseId;
  final double kg;
  final DateTime date;
}

class Badge {
  const Badge(this.title, this.subtitle, this.unlocked);
  final String title;
  final String subtitle;
  final bool unlocked;
}

class AppState extends ChangeNotifier {
  AppState({
    required SharedPreferences prefs,
    required this.library,
    HealthService? health,
    NotificationService? notifications,
    DateTime Function()? clock,
  }) : _prefs = prefs, // ignore: prefer_initializing_formals
       health = health ?? HealthService(),
       notifications = notifications ?? NotificationService(),
       _clock = clock ?? DateTime.now {
    _load();
  }

  static const _kProfile = 'profile';
  static const _kLogs = 'logs';
  static const _kBaseline = 'baseline_logs';
  static const _kMeasures = 'measures';
  static const _kActive = 'active';
  static const _kFavs = 'favorites';
  static const _kPlan = 'custom_program';
  static const _kMachine = 'machine_settings';

  final SharedPreferences _prefs;
  final ExerciseLibrary library;
  final HealthService health;
  final NotificationService notifications;
  final DateTime Function() _clock;
  final _uuid = const Uuid();

  late Profile profile;
  List<WorkoutLog> logs = [];

  /// Charges relevées avant Peachy : elles servent au coach, aux « Avant »,
  /// aux exercices habituels et aux records, mais ne comptent pas comme des
  /// séances (série, semaine, trophées, récupération).
  List<WorkoutLog> baseline = [];

  /// Tout ce qui a été soulevé : les séances puis les charges de départ.
  List<WorkoutLog> get pastWork => [...logs, ...baseline];
  List<Measurement> measures = [];
  ActiveWorkout? active;
  Set<String> favorites = {};

  /// Programme créé avec le planificateur (null = Booty Builder).
  List<ProgramSession>? customProgram;
  String? customProgramLabel;

  /// Réglages de machine notés par exercice (« siège 4, dossier 2 »).
  Map<String, String> machineSettings = {};

  DateTime get now => _clock();

  // ---------------------------------------------------------------- stockage

  void _load() {
    final p = _prefs.getString(_kProfile);
    profile = p == null ? Profile() : Profile.fromJson(jsonDecode(p) as Map<String, dynamic>);
    logs = (_decodeList(_kLogs)).map(WorkoutLog.fromJson).toList()..sort((a, b) => b.start.compareTo(a.start));
    baseline = (_decodeList(_kBaseline)).map(WorkoutLog.fromJson).toList();
    measures = (_decodeList(_kMeasures)).map(Measurement.fromJson).toList()..sort((a, b) => a.date.compareTo(b.date));
    final a = _prefs.getString(_kActive);
    active = a == null ? null : ActiveWorkout.fromJson(jsonDecode(a) as Map<String, dynamic>);
    favorites = {...?_prefs.getStringList(_kFavs)};
    final plan = _prefs.getString(_kPlan);
    if (plan != null) {
      final j = jsonDecode(plan) as Map<String, dynamic>;
      customProgram = (j['sessions'] as List).map((e) => ProgramSession.fromJson(e as Map<String, dynamic>)).toList();
      customProgramLabel = j['label'] as String?;
    }
    final machine = _prefs.getString(_kMachine);
    if (machine != null) machineSettings = (jsonDecode(machine) as Map).cast<String, String>();
  }

  List<Map<String, dynamic>> _decodeList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> _saveProfile() => _prefs.setString(_kProfile, jsonEncode(profile.toJson()));
  Future<void> _saveLogs() => _prefs.setString(_kLogs, jsonEncode(logs.map((l) => l.toJson()).toList()));
  Future<void> _saveMeasures() => _prefs.setString(_kMeasures, jsonEncode(measures.map((m) => m.toJson()).toList()));
  Future<void> _saveActive() async {
    if (active == null) {
      await _prefs.remove(_kActive);
    } else {
      await _prefs.setString(_kActive, jsonEncode(active!.toJson()));
    }
  }

  // ---------------------------------------------------------------- profil

  Future<void> completeOnboarding({required String firstName, required Set<String> goals, required Level level}) async {
    profile
      ..firstName = firstName.trim()
      ..goals = goals
      ..level = level
      ..onboarded = true;
    await _saveProfile();
    notifyListeners();
    await rescheduleReminders();
  }

  Future<void> updateProfile(void Function(Profile p) change) async {
    change(profile);
    await _saveProfile();
    notifyListeners();
  }

  Future<void> rescheduleReminders() async {
    try {
      if (profile.remindersOn) {
        await notifications.scheduleWorkoutReminders(
          days: profile.reminderDays,
          hour: profile.reminderHour,
          minute: profile.reminderMinute,
        );
      } else {
        await notifications.cancelWorkoutReminders();
      }
    } catch (e) {
      debugPrint('Rappels non programmés : $e');
    }
  }

  Future<void> setReminders({bool? on, Set<int>? days, int? hour, int? minute}) async {
    profile
      ..remindersOn = on ?? profile.remindersOn
      ..reminderDays = days ?? profile.reminderDays
      ..reminderHour = hour ?? profile.reminderHour
      ..reminderMinute = minute ?? profile.reminderMinute;
    await _saveProfile();
    notifyListeners();
    if (profile.remindersOn) await notifications.requestPermission();
    await rescheduleReminders();
  }

  Future<void> toggleFavorite(String articleId) async {
    favorites.contains(articleId) ? favorites.remove(articleId) : favorites.add(articleId);
    await _prefs.setStringList(_kFavs, favorites.toList());
    notifyListeners();
  }

  // ---------------------------------------------------------------- séance

  /// Dernière charge utilisée sur un exercice (pour pré-remplir).
  double? lastKg(String exerciseId) {
    for (final l in pastWork) {
      for (final e in l.entries) {
        if (e.exerciseId == exerciseId && e.bestKg > 0) return e.bestKg;
      }
    }
    return null;
  }

  /// Ce que le coach propose pour cet exercice (d'après les séances enregistrées).
  CoachTip? coachFor(String exerciseId, {int? targetReps}) {
    final e = library.find(exerciseId);
    return e == null ? null : Coach.suggest(pastWork, e, targetReps: targetReps);
  }

  List<SetEntry> _plannedSets(String exerciseId, int sets, int reps, {bool warmup = false}) {
    final tip = coachFor(exerciseId, targetReps: reps);
    final kg = tip?.kg ?? lastKg(exerciseId) ?? 0;
    final r = tip?.reps ?? reps;
    return [
      if (warmup) ...Coach.warmups(kg, library.get(exerciseId).equipment),
      for (var i = 0; i < sets; i++) SetEntry(kg: kg, reps: r),
    ];
  }

  void startProgram(ProgramSession p) {
    if (active != null) return;
    final ids = [
      for (final pe in p.exercises)
        if (library.find(pe.exerciseId) != null) pe,
    ];
    active = ActiveWorkout(
      name: p.name,
      programId: p.id,
      start: now,
      entries: [
        for (final (i, pe) in ids.indexed)
          ExerciseEntry(
            exerciseId: pe.exerciseId,
            target: pe.target,
            sets: _plannedSets(pe.exerciseId, pe.sets, pe.reps, warmup: i == 0 && profile.warmups),
          ),
      ],
    );
    _saveActive();
    notifyListeners();
  }

  /// Ajoute deux séries d'échauffement avant les séries de travail.
  void addWarmups(int entry) {
    final e = active!.entries[entry];
    if (e.sets.any((s) => s.warmup)) return;
    final work = e.workSets.isEmpty ? 0.0 : e.workSets.first.kg;
    final w = Coach.warmups(work, library.get(e.exerciseId).equipment);
    if (w.isEmpty) return;
    e.sets.insertAll(0, w);
    _saveActive();
    notifyListeners();
  }

  /// Vrai si cette série bat le record de l'exercice (la première à cette charge).
  bool isRecordSet(int entry, int set) {
    final e = active!.entries[entry];
    final s = e.sets[set];
    if (!s.done || s.warmup || s.kg <= 0) return false;
    final prev = bestKg(e.exerciseId);
    if (prev == null || s.kg <= prev) return false;
    final first = e.sets.indexWhere((x) => x.done && !x.warmup && x.kg == e.bestKg);
    return first == set;
  }

  Future<void> setMachineSetting(String exerciseId, String text) async {
    final t = text.trim();
    if (t.isEmpty) {
      machineSettings.remove(exerciseId);
    } else {
      machineSettings[exerciseId] = t;
    }
    await _prefs.setString(_kMachine, jsonEncode(machineSettings));
    notifyListeners();
  }

  // ---------------------------------------------------------------- programme

  List<ProgramSession> get activePrograms => customProgram ?? programs;
  String get programLabel => customProgramLabel ?? 'Booty Builder · 8 semaines';

  Future<void> saveCustomProgram(List<ProgramSession> sessions, String label) async {
    customProgram = sessions;
    customProgramLabel = label;
    await _prefs.setString(_kPlan, jsonEncode({'label': label, 'sessions': sessions.map((e) => e.toJson()).toList()}));
    notifyListeners();
  }

  Future<void> clearCustomProgram() async {
    customProgram = null;
    customProgramLabel = null;
    await _prefs.remove(_kPlan);
    notifyListeners();
  }

  void startFree() {
    if (active != null) return;
    active = ActiveWorkout(name: 'Séance libre', start: now, entries: []);
    _saveActive();
    notifyListeners();
  }

  /// Ajoute un exercice à la séance en cours (en démarre une si besoin).
  void addExerciseToWorkout(String exerciseId) {
    active ??= ActiveWorkout(name: 'Séance libre', start: now, entries: []);
    if (active!.entries.any((e) => e.exerciseId == exerciseId)) return;
    active!.entries.add(ExerciseEntry(exerciseId: exerciseId, sets: _plannedSets(exerciseId, 3, 10)));
    _saveActive();
    notifyListeners();
  }

  bool isInWorkout(String exerciseId) => active?.entries.any((e) => e.exerciseId == exerciseId) ?? false;

  void updateSet(int entry, int set, {double? kg, int? reps}) {
    final s = active!.entries[entry].sets[set];
    if (kg != null) s.kg = kg;
    if (reps != null) s.reps = reps;
    _saveActive();
    notifyListeners();
  }

  void setType(int entry, int set, SetType type) {
    active!.entries[entry].sets[set].type = type;
    _saveActive();
    notifyListeners();
  }

  /// La même série la dernière fois : la n-ième série d'échauffement face à
  /// la n-ième d'échauffement, la n-ième de travail face à la n-ième de travail.
  SetEntry? previousSet(int entry, int set) {
    final e = active!.entries[entry];
    final s = e.sets[set];
    final rank = e.sets.take(set).where((x) => x.warmup == s.warmup).length;
    for (final l in pastWork) {
      for (final past in l.entries) {
        if (past.exerciseId != e.exerciseId) continue;
        final same = past.sets.where((x) => x.done && x.warmup == s.warmup).toList();
        if (same.isEmpty) continue;
        return rank < same.length ? same[rank] : null;
      }
    }
    return null;
  }

  void toggleSet(int entry, int set) {
    final e = active!.entries[entry];
    final s = e.sets[set];
    s.done = !s.done;
    if (s.done) {
      final ex = library.get(e.exerciseId);
      final next = _nextSetLabel(entry, set);
      final following = set + 1 < e.sets.length ? e.sets[set + 1].type : null;
      final rest = switch (following) {
        SetType.degressive => 10,
        SetType.reposPause => 15,
        _ => s.warmup ? 60 : profile.restSeconds,
      };
      startRest(rest, exerciseName: ex.name, next: next);
    }
    _saveActive();
    notifyListeners();
  }

  String? _nextSetLabel(int entry, int set) {
    final w = active!;
    for (var i = entry; i < w.entries.length; i++) {
      final sets = w.entries[i].sets;
      for (var j = i == entry ? set + 1 : 0; j < sets.length; j++) {
        if (!sets[j].done) {
          final s = sets[j];
          final name = library.get(w.entries[i].exerciseId).name;
          return '$name · ${formatKg(s.kg)} kg × ${s.reps}';
        }
      }
    }
    return null;
  }

  void addSet(int entry) {
    final sets = active!.entries[entry].sets;
    final last = sets.isEmpty ? SetEntry() : sets.last;
    sets.add(SetEntry(kg: last.kg, reps: last.reps));
    _saveActive();
    notifyListeners();
  }

  void removeSet(int entry, int set) {
    active!.entries[entry].sets.removeAt(set);
    _saveActive();
    notifyListeners();
  }

  void removeExercise(int entry) {
    active!.entries.removeAt(entry);
    _saveActive();
    notifyListeners();
  }

  void cancelWorkout() {
    active = null;
    stopRest();
    _saveActive();
    notifyListeners();
  }

  /// Records battus pendant la séance en cours.
  List<({String exerciseId, double kg, double previous})> sessionRecords() {
    final w = active;
    if (w == null) return [];
    final out = <({String exerciseId, double kg, double previous})>[];
    for (final e in w.entries) {
      final prev = bestKg(e.exerciseId);
      if (prev != null && e.bestKg > prev) {
        out.add((exerciseId: e.exerciseId, kg: e.bestKg, previous: prev));
      }
    }
    return out;
  }

  /// Termine la séance : essaie d'importer les données de la montre puis enregistre.
  Future<WorkoutLog> finishWorkout({Mood? mood}) async {
    final w = active!;
    final end = now;
    WatchStats? watch;
    if (profile.watchLinked) {
      watch = await _tryWatchImport(w.start, end);
    }
    final log = WorkoutLog(
      id: _uuid.v4(),
      name: w.name,
      programId: w.programId,
      start: w.start,
      end: end,
      entries: w.entries
          .map(
            (e) => ExerciseEntry(
              exerciseId: e.exerciseId,
              target: e.target,
              sets: e.sets.where((s) => s.done).map((s) => s.copy()).toList(),
            ),
          )
          .where((e) => e.sets.isNotEmpty)
          .toList(),
      mood: mood,
      watch: watch,
    );
    logs.insert(0, log);
    active = null;
    stopRest();
    await Future.wait([_saveLogs(), _saveActive()]);
    notifyListeners();
    return log;
  }

  Future<WatchStats?> _tryWatchImport(DateTime start, DateTime end) async {
    try {
      final stats = await health.statsFor(start, end);
      profile.lastWatchSync = now;
      await _saveProfile();
      return stats;
    } catch (e) {
      debugPrint('Import montre impossible : $e');
      return null;
    }
  }

  /// Ré-essaie l'import montre plus tard (la Fit 4 synchronise en différé).
  Future<bool> refreshWatchData(WorkoutLog log) async {
    final stats = await _tryWatchImport(log.start, log.end.add(const Duration(minutes: 10)));
    if (stats == null || stats.isEmpty) return false;
    log.watch = stats;
    await _saveLogs();
    notifyListeners();
    return true;
  }

  void setMood(WorkoutLog log, Mood mood) {
    log.mood = mood;
    _saveLogs();
    notifyListeners();
  }

  Future<void> deleteLog(WorkoutLog log) async {
    logs.remove(log);
    await _saveLogs();
    notifyListeners();
  }

  // ---------------------------------------------------------------- repos

  Timer? _restTimer;
  DateTime? restEndsAt;

  int get restRemaining {
    final end = restEndsAt;
    if (end == null) return 0;
    final s = end.difference(now).inMilliseconds / 1000;
    return s <= 0 ? 0 : s.ceil();
  }

  String? _restExercise;
  String? _restNext;

  void startRest(int seconds, {String? exerciseName, String? next}) {
    restEndsAt = now.add(Duration(seconds: seconds));
    _restExercise = exerciseName;
    _restNext = next;
    _restTimer?.cancel();
    _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (restRemaining <= 0) stopRest();
      notifyListeners();
    });
    _scheduleRestNotification();
    notifyListeners();
  }

  void addRest(int seconds) {
    if (restEndsAt == null) return;
    restEndsAt = restEndsAt!.add(Duration(seconds: seconds));
    _scheduleRestNotification();
    notifyListeners();
  }

  void stopRest() {
    _restTimer?.cancel();
    _restTimer = null;
    restEndsAt = null;
    notifications.cancelRest().catchError((_) {});
    notifyListeners();
  }

  void _scheduleRestNotification() {
    final end = restEndsAt;
    if (end == null) return;
    notifications
        .scheduleRestEnd(at: end, exerciseName: _restExercise, next: _restNext)
        .catchError((Object e) => debugPrint('Notif repos : $e'));
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------- montre

  Future<WatchLinkResult> linkWatch() async {
    final r = await health.connect();
    if (r == WatchLinkResult.connected) {
      profile
        ..watchLinked = true
        ..lastWatchSync = now;
      await _saveProfile();
      notifyListeners();
    }
    return r;
  }

  Future<void> unlinkWatch() async {
    profile.watchLinked = false;
    await _saveProfile();
    notifyListeners();
  }

  // ---------------------------------------------------------------- mesures

  Future<void> addMeasurement(Measurement m) async {
    measures.add(m);
    measures.sort((a, b) => a.date.compareTo(b.date));
    await _saveMeasures();
    notifyListeners();
  }

  // ---------------------------------------------------------------- stats

  /// Meilleure charge par séance, de la plus ancienne à la plus récente.
  List<({DateTime date, double kg})> history(String exerciseId) {
    final out = <({DateTime date, double kg})>[];
    for (final l in pastWork.reversed) {
      for (final e in l.entries) {
        if (e.exerciseId == exerciseId && e.bestKg > 0) out.add((date: l.start, kg: e.bestKg));
      }
    }
    return out;
  }

  double? bestKg(String exerciseId) {
    final h = history(exerciseId);
    if (h.isEmpty) return null;
    return h.map((x) => x.kg).reduce((a, b) => a > b ? a : b);
  }

  List<PersonalRecord> personalRecords() {
    final out = <PersonalRecord>[];
    final ids = {
      for (final l in logs)
        for (final e in l.entries) e.exerciseId,
    };
    for (final id in ids) {
      final h = history(id);
      if (h.isEmpty) continue;
      var best = h.first;
      for (final x in h) {
        if (x.kg >= best.kg) best = x;
      }
      out.add(PersonalRecord(id, best.kg, best.date));
    }
    out.sort((a, b) => b.kg.compareTo(a.kg));
    return out;
  }

  /// La zone d'un exercice : zone booty si elle existe, sinon la catégorie.
  String zoneOf(String exerciseId) {
    final e = library.get(exerciseId);
    return e.group?.label ?? (e.category == ExerciseCategory.fessiers ? 'Fessiers' : e.category.label);
  }

  // ---------------------------------------------------------------- exercices habituels

  /// Les exercices des dernières séances, du plus récent au plus ancien.
  List<String> recentExercises({int limit = 6}) {
    final out = <String>[];
    for (final l in logs) {
      for (final e in l.entries) {
        if (!out.contains(e.exerciseId) && library.find(e.exerciseId) != null) out.add(e.exerciseId);
        if (out.length >= limit) return out;
      }
    }
    return out;
  }

  /// Les exercices faits le plus souvent (au moins deux séances), puis les
  /// machines des charges de départ.
  List<String> frequentExercises({int limit = 6}) {
    final count = <String, int>{};
    for (final l in logs) {
      for (final id in {for (final e in l.entries) e.exerciseId}) {
        count[id] = (count[id] ?? 0) + 1;
      }
    }
    final ids = count.entries.where((e) => e.value >= 2 && library.find(e.key) != null).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final out = [for (final e in ids) e.key];
    for (final l in baseline) {
      for (final e in l.entries) {
        if (!out.contains(e.exerciseId) && library.find(e.exerciseId) != null) out.add(e.exerciseId);
      }
    }
    return out.take(limit).toList();
  }

  bool get hasStartingLoads => baseline.any((l) => l.id == StartingLoads.log().id);

  /// Ajoute les machines et les charges de départ de Lisa (une seule fois).
  Future<void> addStartingLoads() async {
    if (hasStartingLoads) return;
    for (final l in StartingLoads.all) {
      if (library.find(l.id) == null) await library.save(l.toExercise());
      final note = [l.equipment, ?l.note].join(' · ');
      machineSettings[l.id] = machineSettings[l.id] ?? note;
    }
    baseline.add(StartingLoads.log());
    await _prefs.setString(_kBaseline, jsonEncode(baseline.map((l) => l.toJson()).toList()));
    await _prefs.setString(_kMachine, jsonEncode(machineSettings));
    notifyListeners();
  }

  /// Nombre de séances où cet exercice a été fait.
  int timesDone(String exerciseId) => logs.where((l) => l.entries.any((e) => e.exerciseId == exerciseId)).length;

  // ---------------------------------------------------------------- récupération

  /// Six séries ciblées d'affilée = muscle à fond.
  static const _fullLoad = 6.0;

  /// Fatigue de chaque muscle, de 0 (prêt) à 1 (travaillé à fond à l'instant).
  /// Chaque série compte selon la part du muscle dans l'exercice, et s'efface
  /// en 48 h (petits muscles) ou 72 h (gros muscles).
  Map<Muscle, double> fatigue() {
    final t = now;
    final load = <Muscle, double>{};
    for (final l in logs) {
      final hours = t.difference(l.end).inMinutes / 60;
      if (hours > 72) break; // les séances sont de la plus récente à la plus ancienne
      if (hours < 0) continue;
      for (final e in l.entries) {
        final n = e.workSets.where((x) => x.done).length;
        if (n == 0) continue;
        for (final (m, pct) in library.get(e.exerciseId).worked) {
          final left = 1 - hours / m.recoveryHours;
          if (left > 0) load[m] = (load[m] ?? 0) + n * pct / 100 * left;
        }
      }
    }
    return {for (final e in load.entries) e.key: (e.value / _fullLoad).clamp(0.0, 1.0)};
  }

  /// La dernière séance où ce muscle a travaillé.
  DateTime? lastWorked(Muscle m) {
    for (final l in logs) {
      for (final e in l.entries) {
        if (e.workSets.any((x) => x.done) && library.get(e.exerciseId).worked.any((w) => w.$1 == m)) return l.end;
      }
    }
    return null;
  }

  /// Séries de travail faites par zone (pour la semaine, ou une séance).
  Map<String, int> setsByZone(Iterable<ExerciseEntry> entries) {
    final out = <String, int>{};
    for (final e in entries) {
      final n = e.workSets.where((s) => s.done).length;
      if (n == 0) continue;
      final z = zoneOf(e.exerciseId);
      out[z] = (out[z] ?? 0) + n;
    }
    final sorted = out.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in sorted) e.key: e.value};
  }

  DateTime _monday(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// Séances faites pour chaque jour de la semaine en cours (lundi → dimanche).
  List<bool> weekDone() {
    final monday = _monday(now);
    return List.generate(7, (i) {
      final d = monday.add(Duration(days: i));
      return logs.any((l) => _sameDay(l.start, d));
    });
  }

  List<WorkoutLog> get weekLogs {
    final monday = _monday(now);
    return logs.where((l) => !l.start.isBefore(monday)).toList();
  }

  double get weekVolume => weekLogs.fold(0, (a, l) => a + l.volume);

  bool get trainedToday => logs.any((l) => _sameDay(l.start, now));

  /// Nombre de semaines consécutives où l'objectif hebdo est atteint.
  int get weekStreak {
    var streak = 0;
    var monday = _monday(now);
    // La semaine en cours compte seulement si l'objectif est déjà atteint.
    var count = logs.where((l) => !l.start.isBefore(monday)).length;
    if (count >= profile.weeklyTarget) streak++;
    while (true) {
      final prev = monday.subtract(const Duration(days: 7));
      count = logs.where((l) => !l.start.isBefore(prev) && l.start.isBefore(monday)).length;
      if (count < profile.weeklyTarget) break;
      streak++;
      monday = prev;
    }
    return streak;
  }

  double get totalVolume => logs.fold(0, (a, l) => a + l.volume);

  /// Prochaine séance du programme (rotation A → B → C).
  ProgramSession get nextProgram {
    final last = logs.where((l) => l.programId != null).firstOrNull;
    final list = activePrograms;
    if (last == null) return list.first;
    final i = list.indexWhere((p) => p.id == last.programId);
    return list[(i + 1) % list.length];
  }

  int get programWeek => (logs.where((l) => l.programId != null).length ~/ 3) + 1;

  Set<int> trainedDaysIn(int year, int month) => {
    for (final l in logs)
      if (l.start.year == year && l.start.month == month) l.start.day,
  };

  List<Badge> badges() {
    final n = logs.length;
    final hasHundred = logs.any((l) => l.entries.any((e) => e.bestKg >= 100));
    final tonnes = totalVolume / 1000;
    final streak = weekStreak;
    final programDone = logs.where((l) => l.programId != null).length;
    return [
      Badge('Première séance', n >= 1 ? 'Débloqué' : 'Fais ta 1re séance', n >= 1),
      Badge('10 séances', n >= 10 ? 'Débloqué' : '$n / 10', n >= 10),
      Badge('Pêche d’or · 100 kg', hasHundred ? 'Débloqué' : 'Une charge à 100 kg', hasHundred),
      Badge('Booty Queen · 10 tonnes', tonnes >= 10 ? 'Débloqué' : '${tonnes.toStringAsFixed(1)} / 10 t', tonnes >= 10),
      Badge('6 semaines d’affilée', streak >= 6 ? 'Débloqué' : '$streak / 6 sem.', streak >= 6),
      Badge(
        'Programme terminé',
        programDone >= 24 ? 'Débloqué' : 'Sem. ${(programDone ~/ 3).clamp(0, 8)}/8',
        programDone >= 24,
      ),
    ];
  }
}

String formatKg(double kg) {
  final s = kg == kg.roundToDouble() ? kg.toStringAsFixed(0) : kg.toStringAsFixed(1);
  return s.replaceAll('.', ',');
}

String formatThousands(num n) {
  final s = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}
