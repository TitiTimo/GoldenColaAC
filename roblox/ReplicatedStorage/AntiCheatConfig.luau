--!strict

export type Action = "log" | "kick"

return {
	Speed = {
		Enabled = true,
		MaxStudsPerSecond = 42, -- Sprint normal + marge réseau
		ToleranceBursts = 3,
		Action = "kick" :: Action,
	},

	Teleport = {
		Enabled = true,
		MaxInstantDistance = 85, -- Distance max entre 2 ticks (~0.25s)
		ToleranceBursts = 2,
		Action = "kick" :: Action,
	},

	Fly = {
		Enabled = true,
		MaxAirTime = 3.5, -- Temps en l'air sans contact au sol
		ToleranceBursts = 2,
		Action = "kick" :: Action,
	},

	AntiTamper = {
		Enabled = true,
		DetectWalkSpeedEdit = true,
		DetectJumpPowerEdit = true,
		ExpectedWalkSpeed = 16,
		ExpectedJumpPower = 50,
		Tolerance = 0.1,
		Action = "kick" :: Action,
	},

	General = {
		SampleInterval = 0.25,
		GracePeriodAfterSpawn = 2,
		MaxViolationsBeforeKick = 4,
	},
}
