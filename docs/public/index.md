---
title: Keypad technical overview
description: PIN entry, randomized layout, and native privacy behavior.
---

## Scope

These guides cover secure_scramble_keypad 1.2.0. Use the [published package](https://pub.dev/packages/secure_scramble_keypad) once this version is listed, or a local checkout before publication. Stable versioning does not certify the privacy controls.

Secure Scramble Keypad is a Flutter widget and controller for numeric PIN entry. It uses `Random.secure()` to shuffle digits initially and can reshuffle after each accepted digit. The widget is headless: it does not require Material or Cupertino and supports custom keys, backspace, an extra action and a capture shield.

The consuming app owns PIN verification, retry limits, authentication and transaction authorization. Shuffling alone cannot protect against someone who sees both digits and taps.

## Integration

- [Installation](installation.md) — SDK requirements and native setup.
- [Example](examples.md) — controller ownership, callbacks and the demo app.
- [Platform support and limitations](platform-support.md) — protection mechanisms and verification scope.

The package is maintained by Muhammad Ridwan ([PSCHKLLR](https://github.com/PSCHKLLR/secure_scramble_keypad)) and licensed under the [MIT license](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/c6fde79ad3224a46a7ea342feb7316f9c3d486e8/LICENSE).
