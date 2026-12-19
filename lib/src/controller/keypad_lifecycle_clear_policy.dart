/// Defines when the keypad clears its PIN during app lifecycle changes.
enum KeypadLifecycleClearPolicy {
  /// Keep the entry through lifecycle changes. Capture still clears it.
  none,

  /// Clear on hidden, paused or detached transitions. This is the default.
  onBackground,

  /// Clear on all [onBackground] transitions and on temporary inactivity.
  onInactive,
}
