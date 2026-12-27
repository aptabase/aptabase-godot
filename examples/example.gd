extends Node
## Minimal example showing how to use the Aptabase autoload singleton.
##
## Attach this script to a node in a scene (the project's main scene works
## well) and run the project. Replace the app key with your own from
## https://aptabase.com — the one below is fake and events will be rejected.

func _ready() -> void:
	# Initialize once, as early as possible.
	Aptabase.init("A-EU-0000000000", {
		"app_version": "1.0.0",
		"is_debug": true,      # logs sent batches to the console
		"flush_interval": 5.0, # seconds
	})

	# Track a simple event.
	Aptabase.track("app_started")

	# Track an event with custom properties.
	Aptabase.track("level_completed", {
		"level": 3,
		"score": 1200,
		"character": "knight",
	})

	# Report an error your game detected and recovered from.
	var err := ConfigFile.new().load("user://missing.cfg")
	if err != OK:
		Aptabase.track_error("Could not load the config: " + error_string(err), {"type": "ConfigError"})

	# Events flush automatically on a timer, when a batch fills up, and on
	# quit. You can also force a flush whenever you like:
	Aptabase.flush()
