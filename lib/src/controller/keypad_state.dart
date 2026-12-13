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
}
