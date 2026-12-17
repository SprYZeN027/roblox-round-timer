--!strict

local RoundTimer = require("../RoundTimer")

local passed = 0

local function test(name: string, run: () -> ())
	local ok, failure = pcall(run)
	assert(ok, name .. ": " .. tostring(failure))
	passed += 1
end

local function expectError(run: () -> (), fragment: string)
	local ok, failure = pcall(run)
	assert(not ok, "expected an error")
	assert(string.find(tostring(failure), fragment, 1, true), tostring(failure))
end

test("starts immediately and handles fractional seconds", function()
	local now = 100
	local timer = RoundTimer.new(5, function() return now end)
	assert(timer.elapsed() == 0 and timer.remaining() == 5)
	now = 102.25
	assert(timer.elapsed() == 2.25 and timer.remaining() == 2.75)
end)

test("expires at its deadline and stays clamped on late reads", function()
	local now = 20
	local timer = RoundTimer.new(3, function() return now end)
	now = 23
	assert(timer.elapsed() == 3 and timer.remaining() == 0)
	now = 900
	assert(timer.elapsed() == 3 and timer.remaining() == 0)
	assert(not timer.isCanceled())
end)

test("zero duration works with the default clock", function()
	local timer = RoundTimer.new(0)
	assert(timer.elapsed() == 0 and timer.remaining() == 0)
	assert(not timer.isCanceled())
end)

test("cancel freezes both readings and is idempotent", function()
	local now = 5
	local timer = RoundTimer.new(10, function() return now end)
	now = 8
	timer.cancel()
	now = 50
	timer.cancel()
	assert(timer.isCanceled())
	assert(timer.elapsed() == 3 and timer.remaining() == 7)
end)

test("reset clears cancellation and can replace the duration", function()
	local now = 10
	local timer = RoundTimer.new(8, function() return now end)
	timer.cancel()
	now = 100
	timer.reset()
	now = 102
	assert(not timer.isCanceled() and timer.remaining() == 6)
	timer.reset(3)
	assert(timer.remaining() == 3 and timer.elapsed() == 0)
	now = 105
	assert(timer.remaining() == 0)
	timer.reset()
	assert(timer.remaining() == 3)
end)

test("a backward clock jump does not restore time", function()
	local now = -8
	local timer = RoundTimer.new(8, function() return now end)
	now = -5
	assert(timer.elapsed() == 3)
	now = -6
	assert(timer.remaining() == 5)
	now = -4
	assert(timer.elapsed() == 4)
end)

test("timers do not share state", function()
	local now = 0
	local function clock(): number return now end
	local first = RoundTimer.new(10, clock)
	now = 2
	local second = RoundTimer.new(10, clock)
	first.cancel()
	now = 4
	assert(first.isCanceled() and not second.isCanceled())
	assert(first.remaining() == 8 and second.remaining() == 8)
	now = 5
	assert(first.remaining() == 8 and second.remaining() == 7)
end)

test("rejects invalid durations and clocks", function()
	local invalidDurations: {any} = {-1, math.huge, -math.huge, 0 / 0, "5"}
	for _, value in invalidDurations do
		expectError(function() RoundTimer.new(value) end, "duration must be")
	end
	expectError(function() RoundTimer.new(3, false :: any) end, "clock must be a function")
	expectError(function()
		RoundTimer.new(3, function() return 0 / 0 end)
	end, "clock must return a finite number")
end)

test("a failed reset preserves the current round", function()
	local now = 0
	local timer = RoundTimer.new(5, function() return now end)
	now = 2
	expectError(function() timer.reset(-1) end, "duration must be")
	now = math.huge
	expectError(function() timer.reset(10) end, "clock must return a finite number")
	now = 3
	assert(timer.elapsed() == 3 and timer.remaining() == 2)
end)

print(string.format("%d timer tests passed", passed))
