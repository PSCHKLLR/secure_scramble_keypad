## 0.1.0-beta.1

> Initial public prerelease candidate for evaluation and feedback. Physical-device security verification remains incomplete; do not rely on its native privacy controls for production security until verified on your target devices.

### Added

- Secure randomized numeric keypad using `Random.secure()`.
- Optional reshuffling after each accepted digit.
- Configurable PIN length, entry clearing, errors and input locking.
- Mutable PIN buffer with explicit overwriting on clearing, submission and disposal.
- Configurable lifecycle clearing policies.
- Headless keypad widgets without Material or Cupertino dependencies.
- Customizable digit keys, backspace, extra action and capture shield.
- Configurable haptic feedback, visual feedback and accessibility masking.
- Example PIN login and transaction approval flows.

### Platform security

- Reference-counted Android window protection using `FLAG_SECURE`, preserving the host's pre-existing flag.
- Android 15+ screen recording detection when the required permission is available.
- iOS app-switcher privacy blur and active screen recording or mirroring detection.
- Partial PIN clearing and input locking when active capture is detected.

### Known limitations

- iOS screenshots cannot be blocked by this plugin.
- Capture detection is reactive; frames may be visible before the capture signal arrives.
- The maintainer reported successful normal Android example testing on Galaxy A16 5G (Android 16 / API 36). Direct native API 36 host-flag/reference-count, manually driven recreation and permission-omitted fixtures passed. Full Flutter embedding/lifecycle, live capture/older OS paths and physical iOS blur and capture checks remain outstanding.
- Completed PIN strings and authentication remain the responsibility of the consuming application.
