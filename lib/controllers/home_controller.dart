import 'package:flutter/foundation.dart';

import '../models/medicine.dart';
import '../models/reminder.dart';
import '../repositories/medicine_repository.dart';
import '../repositories/practice_repository.dart';
import '../repositories/reminder_repository.dart';
import '../services/clock.dart';
import '../utils/strings_fil.dart';

/// Home: today at a glance (next reminder, today's medicines, whether
/// today's practice is done). Home only reads; it never speaks on its own.
class HomeController extends ChangeNotifier {
  HomeController({
    required this._reminders,
    required this._medicines,
    required this._practice,
    required this._clock,
  });

  final ReminderRepository _reminders;
  final MedicineRepository _medicines;
  final PracticeRepository _practice;
  final Clock _clock;
  bool _disposed = false;

  Reminder? _nextReminder;
  List<Medicine> _todayMedicines = const [];
  bool _practiceDoneToday = false;
  int _practiceDue = 0;
  int _remindersLeftToday = 0;
  bool _loaded = false;

  Reminder? get nextReminder => _nextReminder;
  List<Medicine> get todayMedicines => List.unmodifiable(_todayMedicines);
  bool get practiceDoneToday => _practiceDoneToday;

  /// Pending reminders for the rest of today.
  int get remindersLeftToday => _remindersLeftToday;

  /// When the next practice invitation is: today at the set time, or
  /// tomorrow once today's practice is done or the time has passed.
  DateTime nextPracticeAt(int hour, int minute) {
    final n = _clock.now();
    final today = DateTime(n.year, n.month, n.day, hour, minute);
    return _practiceDoneToday || today.isBefore(n)
        ? today.add(const Duration(days: 1))
        : today;
  }

  /// Questions Sanayin would ask now (at most three).
  int get practiceDueCount => _practiceDue;

  /// Rough session length for the card ("Mga 2 minuto").
  int get practiceMinutes => (_practiceDue * 2 / 3).ceil();
  bool get loaded => _loaded;
  DateTime get now => _clock.now();

  /// Time-of-day greeting for the Home header: "Magandang umaga, Lola Rosa",
  /// or "Magandang umaga po" until a name is known.
  String greetingFor(String? name) {
    final h = _clock.now().hour;
    final base = h < 12
        ? StringsFil.greetMorning
        : h < 18
        ? StringsFil.greetAfternoon
        : StringsFil.greetEvening;
    final who = name?.trim() ?? '';
    return who.isEmpty ? '$base po' : '$base, $who';
  }

  Future<void> load() async {
    final now = _clock.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    _nextReminder = await _reminders.nextPending(now);
    _todayMedicines = await _medicines.activeOn(now);
    _practiceDoneToday = await _practice.logsSince(startOfDay) > 0;
    _practiceDue = (await _practice.dueItems(now)).length;
    _remindersLeftToday = (await _reminders.pendingBetween(
      now,
      startOfDay.add(const Duration(days: 1)),
    )).length;
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
