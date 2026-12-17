--!strict

export type Clock = () -> number

export type Timer = {
	elapsed: () -> number,
	remaining: () -> number,
	cancel: () -> (),
	isCanceled: () -> boolean,
	reset: (durationSeconds: number?) -> (),
}

local RoundTimer = {}

local function isFinite(value: any): boolean
	return type(value) == "number" and value > -math.huge and value < math.huge
end

local function checkedDuration(value: number): number
	assert(isFinite(value) and value >= 0, "duration must be a finite, non-negative number")
	return value
end

function RoundTimer.new(durationSeconds: number, clock: Clock?): Timer
	local duration = checkedDuration(durationSeconds)
	local readClock = if clock == nil then os.clock else clock
	assert(type(readClock) == "function", "clock must be a function")

	local function now(): number
		local sample = readClock()
		assert(isFinite(sample), "clock must return a finite number")
		return sample
	end

	local startedAt = now()
	local elapsedSeconds = 0
	local canceled = false

	local function elapsed(): number
		if not canceled and elapsedSeconds < duration then
			-- A backward clock jump must not add time to a round.
			elapsedSeconds = math.clamp(now() - startedAt, elapsedSeconds, duration)
		end
		return elapsedSeconds
	end

	return {
		elapsed = elapsed,

		remaining = function(): number
			return duration - elapsed()
		end,

		cancel = function()
			if not canceled then
				elapsed()
				canceled = true
			end
		end,

		isCanceled = function(): boolean
			return canceled
		end,

		reset = function(newDurationSeconds: number?)
			local nextDuration = if newDurationSeconds == nil then duration else checkedDuration(newDurationSeconds)
			local nextStart = now()
			duration = nextDuration
			startedAt = nextStart
			elapsedSeconds = 0
			canceled = false
		end,
	}
end

return RoundTimer
