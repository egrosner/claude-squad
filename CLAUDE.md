# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Install

```bash
go build -o build/claude-squad .       # build locally
go install .                           # install to ~/go/bin/
go build -o /opt/homebrew/bin/claude-squad .  # macOS Homebrew: go install puts binary in ~/go/bin/ but PATH resolves /opt/homebrew/bin/
```

## Test & Lint

```bash
go test -v ./...                       # run all tests
go test -v ./session/git/              # run tests for a single package
go test -v -run TestFunctionName ./app # run a single test
gofmt -w .                            # format code (checked in CI)
```

CI also runs `golangci-lint` (v1.60.1, new issues only).

## Architecture

This is a TUI application for managing multiple AI coding agent sessions (Claude, Aider, Codex, Amp) in parallel. Each session runs in an isolated git worktree with its own tmux session.

### Core packages

- **`app/`** — BubbleTea TUI application. `app.go` is the main state machine with states: `stateDefault`, `stateNew`, `stateStarting`, `statePrompt`, `stateHelp`, `stateConfirm`. Entry point is `app.Run()`.
- **`session/`** — Instance lifecycle management. `instance.go` handles creation, start, pause, resume, and cleanup. `storage.go` persists instances to JSON in `~/.claude-squad/state.json`.
- **`session/git/`** — Git worktree operations. Each instance gets its own worktree in `~/.claude-squad/worktrees/`. Branch naming: `{prefix}/{session_name}_{timestamp}`. Uses `go-git/v5` for branch management, shells out for worktree commands.
- **`session/tmux/`** — Tmux session management. Session naming: `claudesquad_{sanitized_title}`. Handles session creation, PTY management, output capture (`capture-pane`), and attachment. Platform-specific files for unix/windows.
- **`ui/`** — TUI components built with BubbleTea/lipgloss. List (30% width), TabbedWindow with PreviewPane + DiffPane (70% width), Menu bar, and modal overlays (text input, confirmation, help).
- **`daemon/`** — Background polling mode for auto-yes. Detects prompts and auto-accepts them. Runs when `--daemon` flag is set (hidden, internal use).
- **`config/`** — Config (`~/.claude-squad/config.json`) and state persistence. Stores default program, auto_yes, branch_prefix, daemon_poll_interval.
- **`cmd/`** — Command executor interface with test mocks in `cmd_test/`.
- **`keys/`** — Keybinding definitions.

### Key patterns

- **Instance flow**: `NewInstance()` → `Start(firstTimeSetup)` → creates tmux session + git worktree → user interacts → `Pause()`/`Resume()` → `Kill()` cleans up both.
- **Dependency injection**: TMux and PTY accept factory/executor interfaces for testability (`cmd/cmd.go`).
- **Metadata polling**: App updates instance metadata (prompt detection, diff stats) every 500ms via `tickMsg`.
- **Error aggregation**: Cleanup operations collect multiple errors into a single combined error.

### CLI framework

Uses `spf13/cobra`. Root command defined in `main.go`, subcommands: `version`, `debug`, `reset`. Root flags: `--program/-p`, `--autoyes/-y`, `--dangerously-skip-permissions`, `--daemon` (hidden).
