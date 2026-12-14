# Test Duration Shard Balance

Distribute estimated test durations among CI shards to reduce the longest shard.

![Sample run from Test Duration Shard Balance](docs/demo.webp)

## Run

Install PowerShell 7 or newer. Run these commands from the repository root.

```sh
pwsh -NoProfile -File app.ps1 sample.json
```

Replace `sample.json` with a JSON file following the same structure. The app prints a JSON report to standard output.

Provide durations as non-negative, whole JSON numbers in seconds. The planner assigns longest tests first to the shard with the lightest load. The load of the longest shard estimates runtime when shards run in parallel. The spread shows how far apart the longest and shortest shards are, including empty shards.

## Verify

Run `python check.py` with Python 3.11 or newer after the build step when applicable. The check verifies the bundled scenario and confirms that an invalid input returns an error.
