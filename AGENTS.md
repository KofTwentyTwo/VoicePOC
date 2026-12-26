# VoicePOC

Level: Everything

Use `KofTwentyTwo/standards` on `main` at `~/.local/share/standards`. For a fresh copy, run `git clone --depth 1 --branch main git@git.kof22.com:KofTwentyTwo/standards.git ../kof-standards` in bash.
Read `CORE.md`, `practice/agents.md`, `code/README.md` and `practice/changes.md`. For the files you change, see `code/shell.md`, `code/swift.md`.

## Commands

```bash
swift build -c release && swift test
```

## Map

`Package.swift` selects the engine targets in `Sources/`. `Tests/` holds the tests and `scripts/` manages model setup.

## Traps

Build on macOS. Keep model downloads separate and avoid capturing personal audio during tests.

## Differences

None.
