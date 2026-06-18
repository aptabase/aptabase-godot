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
`track()`/`flush()` become no-ops. Your game keeps running either way.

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
| `Aptabase.flush()` | Send queued events now. |

## How sending works

- `track()` only appends to an in-memory queue and returns immediately.
- Events are flushed on a timer (`flush_interval`), as soon as a batch fills up
  (`max_batch_size`), and once more on quit (best-effort).
- Each batch is sent through its own short-lived `HTTPRequest` node, so requests
  never block the main thread and can overlap safely.
- On a network error or a `5xx` response, the batch is **re-queued** for the next
  flush. A `4xx` response (bad key/payload) is dropped, since retrying can't help.
- The queue is capped at 1000 events; if a long offline period overflows it, the
  oldest events are dropped (with a warning) rather than growing memory forever.

In short: **a failed HTTP call is caught, logged, and never propagates to your game.**

## License

[MIT License](LICENSE)
