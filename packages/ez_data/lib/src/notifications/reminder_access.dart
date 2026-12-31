enum ReminderSetting {
  notifications,
  exact,
  sound,
  channels,
  autoStart,
  battery,
  app
}

abstract interface class ReminderAccess {
  static const settingsTarget = 'diary:alarm-settings';
  Future<ReminderStatus> check();
  Future<void> refresh();
  Future<bool> openSetting(ReminderSetting setting, {String? channel});
}

class ReminderStatus {
  const ReminderStatus({
    required this.notifications,
    required this.exact,
    required this.volume,
    required this.doNotDisturb,
    required this.batteryRestricted,
    required this.autoStart,
    required this.fallback,
    required this.count,
    this.missingDefault = false,
    this.channel,
    this.nextAlarm,
    this.nextReminder,
    this.lastMissed,
    this.unavailableTitle,
    this.unavailableAt,
    this.unavailableEntry,
    this.unavailableShift,
  });

  factory ReminderStatus.fromMap(Map<String, Object?> raw) {
    DateTime? instant(String key) {
      final value = raw[key];
      return value is int ? DateTime.fromMillisecondsSinceEpoch(value) : null;
    }

    return ReminderStatus(
      notifications: raw['notifications'] as bool,
      exact: raw['exact'] as bool,
      volume: raw['volume'] as int,
      doNotDisturb: raw['doNotDisturb'] as bool,
      batteryRestricted: raw['batteryRestricted'] as bool,
      autoStart: raw['autoStart'] as bool,
      fallback: raw['fallback'] as bool,
      count: raw['count'] as int,
      missingDefault: raw['missingDefault'] == true,
      channel: raw['channel'] as String?,
      nextAlarm: instant('nextAlarm'),
      nextReminder: instant('nextReminder'),
      lastMissed: instant('lastMissed'),
      unavailableTitle: raw['unavailableTitle'] as String?,
      unavailableAt: instant('unavailableAt'),
      unavailableEntry: raw['unavailableEntry'] as String?,
      unavailableShift: raw['unavailableShift'] as String?,
    );
  }

  final bool notifications;
  final bool exact;
  final int volume;
  final bool doNotDisturb;
  final bool batteryRestricted;
  final bool autoStart;
  final bool fallback;
  final int count;
  final bool missingDefault;
  final String? channel;
  final DateTime? nextAlarm;
  final DateTime? nextReminder;
  final DateTime? lastMissed;
  final String? unavailableTitle;
  final DateTime? unavailableAt;
  final String? unavailableEntry;
  final String? unavailableShift;
}
