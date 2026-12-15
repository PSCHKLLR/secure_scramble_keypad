final class KeypadState {
  final List<int> layout;
  final int enteredLength;
  final bool isLocked;
  final String? errorMessage;
  final bool isScreenCaptured;

  KeypadState(
      {required List<int> layout,
      this.enteredLength = 0,
      this.isLocked = false,
      this.errorMessage,
      this.isScreenCaptured = false})
      : layout = List<int>.unmodifiable(layout);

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
