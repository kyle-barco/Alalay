import '../models/app_settings.dart';
import '../models/offline_command.dart';
import '../models/parsed_intent.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';

/// Result of executing one local application command through
/// [LocalCommandRegistry].
class LocalCommandResult {
  const LocalCommandResult({
    required this.executed,
    required this.reply,
    this.isError = false,
  });

  /// True when the target action succeeded (including already-at-limit
  /// feedback where the command was validly handled).
  final bool executed;

  /// Polite Filipino reply for Lai to display and speak.
  final String reply;

  /// True when persisting a setting failed and the action did not complete.
  final bool isError;
}

/// Centralized registry mapping every [AppCommandIntent] to real
/// [SettingsController] mutations or navigation callbacks.
///
/// Lives in `lib/controllers/` so it can invoke [SettingsController] while
/// keeping `lib/services/nlp/offline_command_engine.dart` pure Dart.
class LocalCommandRegistry {
  const LocalCommandRegistry({
    required this._settings,
    required this._onOpenScreen,
    required this._onNavigateBack,
  });

  final SettingsController _settings;
  final void Function(AppScreen screen) _onOpenScreen;
  final void Function() _onNavigateBack;

  /// Executes [intent] and returns a confirmation only after the underlying
  /// action completes.
  Future<LocalCommandResult> execute(AppCommandIntent intent) async {
    switch (intent) {
      case AppCommandIntent.navigateHome:
        _onOpenScreen(AppScreen.home);
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdNavHome,
        );
      case AppCommandIntent.navigatePaalala:
        _onOpenScreen(AppScreen.paalala);
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdNavPaalala,
        );
      case AppCommandIntent.navigateSanayin:
        _onOpenScreen(AppScreen.sanayin);
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdNavSanayin,
        );
      case AppCommandIntent.navigateMagsalita:
        _onOpenScreen(AppScreen.lai);
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdNavMagsalita,
        );
      case AppCommandIntent.navigateLai:
        _onOpenScreen(AppScreen.lai);
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdNavLai,
        );
      case AppCommandIntent.navigateSettings:
        _onOpenScreen(AppScreen.settings);
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdNavSettings,
        );
      case AppCommandIntent.navigateBack:
        _onNavigateBack();
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdNavBack,
        );

      case AppCommandIntent.setLightMode:
        final ok = await _settings.setThemeMode(AppThemeMode.light);
        if (!ok) {
          return const LocalCommandResult(
            executed: false,
            reply: ReplyTemplates.settingNotSaved,
            isError: true,
          );
        }
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdLightMode,
        );
      case AppCommandIntent.setDarkMode:
        final ok = await _settings.setThemeMode(AppThemeMode.dark);
        if (!ok) {
          return const LocalCommandResult(
            executed: false,
            reply: ReplyTemplates.settingNotSaved,
            isError: true,
          );
        }
        return const LocalCommandResult(
          executed: true,
          reply: ReplyTemplates.cmdDarkMode,
        );

      case AppCommandIntent.increaseTextSize:
        return _fromAdjustment(
          await _settings.stepTextSize(1),
          changed: ReplyTemplates.cmdTextBigger,
          atLimit: ReplyTemplates.cmdTextAtMax,
        );
      case AppCommandIntent.decreaseTextSize:
        return _fromAdjustment(
          await _settings.stepTextSize(-1),
          changed: ReplyTemplates.cmdTextSmaller,
          atLimit: ReplyTemplates.cmdTextAtMin,
        );
      case AppCommandIntent.resetTextSize:
        return _fromAdjustment(
          await _settings.resetTextSize(),
          changed: ReplyTemplates.cmdTextReset,
          atLimit: ReplyTemplates.cmdTextReset,
        );

      case AppCommandIntent.increaseTtsVolume:
        return _fromAdjustment(
          await _settings.stepVolume(1),
          changed: ReplyTemplates.cmdVolumeUp,
          atLimit: ReplyTemplates.cmdVolumeAtMax,
        );
      case AppCommandIntent.decreaseTtsVolume:
        return _fromAdjustment(
          await _settings.stepVolume(-1),
          changed: ReplyTemplates.cmdVolumeDown,
          atLimit: ReplyTemplates.cmdVolumeAtMin,
        );
      case AppCommandIntent.resetTtsVolume:
        return _fromAdjustment(
          await _settings.resetVolume(),
          changed: ReplyTemplates.cmdVolumeReset,
          atLimit: ReplyTemplates.cmdVolumeReset,
        );

      case AppCommandIntent.increaseTtsSpeed:
        return _fromAdjustment(
          await _settings.stepSpeechRate(1),
          changed: ReplyTemplates.cmdSpeedUp,
          atLimit: ReplyTemplates.cmdSpeedAtMax,
        );
      case AppCommandIntent.decreaseTtsSpeed:
        return _fromAdjustment(
          await _settings.stepSpeechRate(-1),
          changed: ReplyTemplates.cmdSpeedDown,
          atLimit: ReplyTemplates.cmdSpeedAtMin,
        );
      case AppCommandIntent.resetTtsSpeed:
        return _fromAdjustment(
          await _settings.resetSpeechRate(),
          changed: ReplyTemplates.cmdSpeedReset,
          atLimit: ReplyTemplates.cmdSpeedReset,
        );
    }
  }

  static LocalCommandResult _fromAdjustment(
    SettingAdjustment adjustment, {
    required String changed,
    required String atLimit,
  }) => switch (adjustment) {
    SettingAdjustment.changed || SettingAdjustment.unchanged =>
      LocalCommandResult(executed: true, reply: changed),
    SettingAdjustment.atMax || SettingAdjustment.atMin => LocalCommandResult(
      executed: true,
      reply: atLimit,
    ),
    SettingAdjustment.failed => const LocalCommandResult(
      executed: false,
      reply: ReplyTemplates.settingNotSaved,
      isError: true,
    ),
  };
}
