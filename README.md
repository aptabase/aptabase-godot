# Aptabase Godot SDK

Godot SDK for [Aptabase](https://aptabase.com/) — privacy-first, open source analytics for games and apps.

## Features

- 🎮 **Made for games** — ships as a drop-in autoload singleton
- 🚀 **Fully async** — events are sent in the background with `HTTPRequest`; tracking never blocks your game loop
- 🛡️ **Crash-proof** — GDScript has no exceptions, so every network failure is caught via result codes, logged, and retried. A failed HTTP call can never affect your game
- 🔒 **Privacy-first** — no personal data collection
- 🔄 **Auto-batching** — efficient batching (up to 25 events) and periodic flushing

## Requirements

- Godot **4.2+**

## Installation

### From the Asset Library / manually

1. Copy the `addons/aptabase` folder into your project's `addons/` directory.
2. Enable the plugin in **Project → Project Settings → Plugins**.

That registers an autoload singleton named `Aptabase`, available globally from any script.

> You can also open this repository directly in Godot — it's a minimal project with the plugin already enabled.

## Quick Start

```gdscript
func _ready() -> void:
    # Initialize once, as early as possible (e.g. your main scene).
    Aptabase.init("A-EU-0000000000", {"app_version": "1.2.3"})

    # Track a simple event.
    Aptabase.track("app_started")

    # Track an event with properties.
    Aptabase.track("level_completed", {
        "level": 3,
        "score": 1200,
        "character": "knight",
    })
```

Get your app key from the [Aptabase dashboard](https://aptabase.com/).

## Configuration

`init()` takes the app key and an optional options dictionary:

```gdscript
Aptabase.init("A-EU-0000000000", {
    "app_version": "1.2.3",   # Your app version (default "1.0.0")
    "is_debug": false,        # Debug flag (default: OS.is_debug_build())
    "max_batch_size": 25,     # Max events per request (max & default 25)
    "flush_interval": 10.0,   # Auto-flush interval in seconds (default 10)
    "timeout": 30.0,          # HTTP timeout in seconds (default 30)
    "base_url": "",           # Required for self-hosted A-SH-* keys
})
```

If the configuration is invalid (missing/malformed app key, unresolved base URL),
analytics are **disabled silently** — an error is logged via `push_error`, and
`track()`/`track_error()`/`flush()` become no-ops. Your game keeps running either way.

## Error Reporting

> Error reporting is in beta. Reports appear on the `Errors` page of your Aptabase dashboard.

GDScript has no exceptions, so report the failures your game detects with `track_error`:

```gdscript
var err := ResourceSaver.save(data, path)
if err != OK:
    Aptabase.track_error("Could not save: " + error_string(err), {"type": "SaveError"})
```

It takes a message and an optional options dictionary:

```gdscript
Aptabase.track_error("Could not load the level", {
    "type": "LevelError",  # Groups similar errors (default "Error")
    "fatal": true,         # For errors the game can't recover from (default false)
    "stack_trace": "",     # Default: the stack of this call, where available
})
```

A few important notes about error reporting:

- Each report includes the type, message, stack trace, severity (`error` or `fatal`), OS and app version.
- Godot 4.5+ provides the stack trace in debug builds, and in release builds when the
  `debug/settings/gdscript/always_track_call_stacks` project setting is enabled. Older
  versions only provide it when running with the debugger, such as from the editor.
- Reports are sent right away, one at a time. On a network error, `408`, `429` or `5xx`
  they're retried on the next flush; up to 25 are kept in memory. Any other `4xx` is dropped.
- Script errors and engine crashes are not captured automatically.
- Errors count against a separate monthly error quota. When the quota is exhausted, the
  server rejects new reports until it resets.

## App Key Format

Your app key determines the server region:

- `A-EU-*` — European servers
- `A-US-*` — US servers
- `A-SH-*` — Self-hosted (pass your instance URL via the `base_url` option)

## API

| Method | Description |
| --- | --- |
| `Aptabase.init(app_key: String, options := {})` | Configure and start the client. Call once. |
| `Aptabase.track(event_name: String, props := {})` | Queue an event (non-blocking). |
| `Aptabase.track_error(message: String, options := {})` | Report an error (non-blocking). |
| `Aptabase.flush()` | Send queued events and error reports now. |

## How sending works

- `track()` only appends to an in-memory queue and returns immediately.
- Events are flushed on a timer (`flush_interval`), as soon as a batch fills up
  (`max_batch_size`), and once more on quit (best-effort — the async round-trip
  may not finish during shutdown, so the last unsent batch can be lost).
- Each batch is sent through a short-lived `HTTPRequest` node that is freed as
  soon as the request finishes, so requests never block the main thread.
- Only **one request is in flight at a time**. When it succeeds, any backlog is
  drained immediately; on failure it waits for the next tick, so the client
  never hammers the network or stacks up requests.
- On a network error or a `5xx` response, the batch is **re-queued** for the next
  flush. A `4xx` response (bad key/payload) is dropped, since retrying can't help.

### Offline safety (bounded memory)

The queue is hard-capped at **1000 events**. While offline, `track()` keeps the
most recent 1000 events and drops the oldest — memory stays bounded no matter how
long the game runs without a connection, and only a single `HTTPRequest` node is
ever alive. No leaks, no unbounded growth, no OOM.

In short: **a failed HTTP call is caught, logged, and never propagates to your game.**

## License

[MIT License](LICENSE)
