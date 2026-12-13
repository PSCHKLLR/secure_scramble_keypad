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
    return KeypadState(
      layout: layout ?? this.layout,
      enteredLength: enteredLength ?? this.enteredLength,
      isLocked: isLocked ?? this.isLocked,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isScreenCaptured: isScreenCaptured ?? this.isScreenCaptured,
    );
  }
}
