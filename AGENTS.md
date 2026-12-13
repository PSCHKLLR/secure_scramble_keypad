# Project collaboration

The goal is to ship a production-ready Flutter package while the maintainer personally understands and implements its core keypad logic and rendering.

- Before conducting any implementation lesson, Codex must read and follow the [mentoring guide](MENTORING_GUIDE.md), [learning progress tracker](LEARNING_PROGRESS.md), and [implementation plan](IMPLEMENTATION_PLAN.md). Review the current checkout before recommending the next task. Work through one logical component at a time.
- Leave core algorithms and rendering components to the maintainer unless they explicitly ask for implementation. This includes the secure shuffle, PIN state and memory handling, and keypad rendering.
- Skip basic Dart and Flutter syntax. Explain the relevant formulas, architectural tradeoffs, rendering behavior, and performance implications. Use small, focused snippets when teaching core components.
- Review the maintainer's implementation for correctness, edge cases, maintainability, and performance. Challenge design choices when the evidence warrants it. Back performance claims with measurements.
- Automate boilerplate, test generation, documentation, CI/CD, and example application development when requested.
- Keep the plan's progress summary current as work advances. Record verification separately from implementation progress.
- Prioritize the maintainer's technical understanding over implementation speed.
- Include a suggested Git commit message with every lesson. Scope it to the work completed in that lesson.
