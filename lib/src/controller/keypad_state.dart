/// Immutable snapshot of keypad presentation and input availability.
///
/// The snapshot exposes the number of entered digits. Only the completion
/// handler receives the PIN itself.
final class KeypadState {
  /// Unmodifiable list of digit labels in display order, excluding actions.
  final List<int> layout;

  /// Number of digits to represent in a masked PIN indicator.
  ///
  /// This can stay at the target length while submission is pending.
  final int enteredLength;

  /// Whether a manual lock, capture or submission blocks input.
  final bool isLocked;

  /// Message supplied by the app or keypad, or null if there is no error.
  final String? errorMessage;

  /// Whether the controller reports capture, causing the widget to hide its grid.
  final bool isScreenCaptured;

  /// Creates a snapshot with a defensive copy of [layout].
  ///
  /// The caller supplies the display order. This constructor does not check
  /// that it contains each decimal digit exactly once.
  KeypadState(
      {required List<int> layout,
      this.enteredLength = 0,
      this.isLocked = false,
      this.errorMessage,
      this.isScreenCaptured = false})
      : layout = List<int>.unmodifiable(layout);

  /// Returns a snapshot with the supplied fields replaced.
  ///
  /// Omitted or null arguments keep their previous values. Set [clearError]
  /// to true to remove the error even when [errorMessage] is supplied.
  KeypadState copyWith({
    List<int>? layout,
    int? enteredLength,
    bool? isLocked,
    String? errorMessage,
    bool? isScreenCaptured,
    bool clearError = false,
  }) {
    return KeypadState._(
      layout: layout == null ? this.layout : List<int>.unmodifiable(layout),
      enteredLength: enteredLength ?? this.enteredLength,
      isLocked: isLocked ?? this.isLocked,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isScreenCaptured: isScreenCaptured ?? this.isScreenCaptured,
    );
  }

  const KeypadState._({
    required this.layout,
    required this.enteredLength,
    required this.isLocked,
    required this.errorMessage,
    required this.isScreenCaptured,
  });
}
