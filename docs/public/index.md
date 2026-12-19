---
title: Keypad technical overview
description: PIN entry, randomized layout, and native privacy behavior.
---

## Scope

**Unreleased documentation:** describes the source at the 1.0.0 candidate revision, not confirmation of a published stable package or a security certification.

Secure Scramble Keypad is a Flutter widget and controller for numeric PIN entry. It uses `Random.secure()` to shuffle digits initially and can reshuffle after each accepted digit. The widget is headless: it does not require Material or Cupertino and supports custom keys, backspace, an extra action and a capture shield.

The consuming app owns PIN verification, retry limits, authentication and transaction authorization. Shuffling alone cannot protect against someone who sees both digits and taps.

## Integration

- [Installation](installation.md) — SDK requirements and native setup.
- [Example](examples.md) — controller ownership, callbacks and the demo app.
- [Platform support and limitations](platform-support.md) — protection mechanisms and verification scope.

The package is maintained by Muhammad Ridwan ([PSCHKLLR](https://github.com/PSCHKLLR/secure_scramble_keypad)) and licensed under the [MIT license](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/a422fe615a7904c06ed74c4f26c4dd3f4ea4e819/LICENSE).
