/// The notification permission outcomes the app handles.
enum NotificationPermissionStatus {
  granted,
  denied,

  /// Android will not show the dialog again; only app settings can change it.
  permanentlyDenied,

  /// This device or platform cannot show local notifications.
  unavailable,
}
