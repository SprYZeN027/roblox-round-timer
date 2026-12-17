# Roblox round timer

A small Luau countdown for Roblox. It measures time from a clock instead of counting waits, so a late update doesn't extend the round. No packages, events, or background tasks are required.

## Try it in Roblox Studio

1. Add a **ModuleScript** named `RoundTimer` under `ServerScriptService`. Paste in [RoundTimer.luau](RoundTimer.luau).
2. Add a **Script** next to it. Paste this example, press **Play**, and watch the countdown in **Output**.

```luau
local RoundTimer = require(script.Parent:WaitForChild("RoundTimer"))
local timer = RoundTimer.new(10)

while not timer.isCanceled() do
    local remaining = timer.remaining()
    if remaining == 0 then
        print("Round over")
        break
    end
    print(math.ceil(remaining))
    task.wait(math.min(1, remaining))
end
```

Use the server timer to decide when a round ends. The module does not send countdown updates to clients.

## API

| Call | Behavior |
| --- | --- |
| `RoundTimer.new(seconds, clock?)` | Starts a timer immediately. Pass a clock that returns seconds, or use the default `os.clock`. |
| `timer.elapsed()` | Returns seconds elapsed, capped at the duration. |
| `timer.remaining()` | Returns seconds left, down to zero. |
| `timer.cancel()` | Freezes both readings. Calling it again has no effect. |
| `timer.isCanceled()` | Reports whether the timer was canceled. Reaching zero on its own doesn't cancel it. |
| `timer.reset(seconds?)` | Starts over and clears cancellation. Omit the duration to reuse the current one. |

Durations must be finite and non-negative. Timer functions use dot syntax, as in `timer.remaining()`.

## Run the tests

With the [Luau CLI](https://github.com/luau-lang/luau/releases) on your path, run these commands from the repository root. The tests use a fake clock and don't need Roblox Studio.

```sh
luau tests/round_timer.test.luau
luau-analyze RoundTimer.luau tests/round_timer.test.luau
```

[MIT license](LICENSE).
