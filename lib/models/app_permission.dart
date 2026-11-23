/// The permissions Setup asks for (SU-07).
enum AppPermission {
  camera,
  microphone,
  notifications,
  exactAlarms,
  fullScreenAlerts,
  batteryExemption,
}

enum PermissionState {
  granted,

  /// Not granted yet; asking again may work.
  denied,

  /// Blocked; the senior must change it in the phone's Settings.
  blocked,
}
