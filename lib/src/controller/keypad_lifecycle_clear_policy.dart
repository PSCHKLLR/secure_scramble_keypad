/// Defines when the keypad clears its PIN during app lifecycle changes.
enum KeypadLifecycleClearPolicy {
  /// Never automatically clear the PIN on lifecycle changes.
  none,

  /// Clear the PIN when the application enters the background.
  onBackground,

  /// Also clear the PIN when the application becomes inactive.
  onInactive,
}
