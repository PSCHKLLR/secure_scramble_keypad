# secure_scramble_keypad_example

Demonstrates how to use the secure_scramble_keypad plugin.

## Capture diagnostics

Open **Capture diagnostics** to check the capture signal without enabling
window protection. The screen starts with **Capture: unknown**.

- **Query capture** takes a snapshot. **Last observed** shows its value,
  source and local timestamp. A delayed query cannot overwrite a newer event.
- **Start listening** waits for a fresh stream event before displaying a live
  reading. If monitoring ends or fails, start it again to reconnect.
- **Stop listening** keeps earlier observations in the log. Check the
  monitoring state and timestamp before using a reading in a device report.

A false reading can also mean that the recording signal is unavailable.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
