--!strict

--[[
	Anti-cheat Roblox (serveur)
	- Détection vitesse anormale
	- Détection téléport suspect
	- Détection vol prolongé (air-time)
	- Détection altération WalkSpeed / JumpPower

	Installation:
	1) Place AntiCheatConfig.luau dans ReplicatedStorage
	2) Place ce script dans ServerScriptService
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("AntiCheatConfig"))

type PlayerState = {
	lastPosition: Vector3?,
	lastSampleTime: number,
	airTime: number,
	violations: number,
	burstSpeed: number,
	burstTeleport: number,
	burstFly: number,
	spawnGraceEnd: number,
}

local states: {[Player]: PlayerState} = {}

local function now(): number
	return os.clock()
end

local function getState(player: Player): PlayerState
	if not states[player] then
		states[player] = {
			lastPosition = nil,
			lastSampleTime = now(),
			airTime = 0,
			violations = 0,
			burstSpeed = 0,
			burstTeleport = 0,
			burstFly = 0,
			spawnGraceEnd = now() + Config.General.GracePeriodAfterSpawn,
		}
	end
	return states[player]
end

local function isInGrace(state: PlayerState): boolean
	return now() < state.spawnGraceEnd
end

local function flag(player: Player, state: PlayerState, reason: string, action: string)
	state.violations += 1
	warn(string.format("[AC] %s flagged: %s (v=%d)", player.Name, reason, state.violations))

	if action == "kick" and state.violations >= Config.General.MaxViolationsBeforeKick then
		player:Kick("Anti-cheat: activité suspecte détectée (" .. reason .. ")")
	end
end

local function handleHumanoidTamper(player: Player, state: PlayerState, humanoid: Humanoid)
	if not Config.AntiTamper.Enabled or isInGrace(state) then
		return
	end

	if Config.AntiTamper.DetectWalkSpeedEdit then
		local delta = math.abs(humanoid.WalkSpeed - Config.AntiTamper.ExpectedWalkSpeed)
		if delta > Config.AntiTamper.Tolerance then
			flag(player, state, string.format("WalkSpeed modifié: %.2f", humanoid.WalkSpeed), Config.AntiTamper.Action)
			-- Optionnel: remettre valeur légitime
			humanoid.WalkSpeed = Config.AntiTamper.ExpectedWalkSpeed
		end
	end

	if Config.AntiTamper.DetectJumpPowerEdit then
		local delta = math.abs(humanoid.JumpPower - Config.AntiTamper.ExpectedJumpPower)
		if delta > Config.AntiTamper.Tolerance then
			flag(player, state, string.format("JumpPower modifié: %.2f", humanoid.JumpPower), Config.AntiTamper.Action)
			humanoid.JumpPower = Config.AntiTamper.ExpectedJumpPower
		end
	end
end

local function isGrounded(humanoid: Humanoid): boolean
	local state = humanoid:GetState()
	return state == Enum.HumanoidStateType.Running
		or state == Enum.HumanoidStateType.RunningNoPhysics
		or state == Enum.HumanoidStateType.Landed
		or state == Enum.HumanoidStateType.Climbing
		or state == Enum.HumanoidStateType.Swimming
end

local function processMovement(player: Player, state: PlayerState, root: BasePart, humanoid: Humanoid, dt: number)
	if isInGrace(state) then
		state.lastPosition = root.Position
		return
	end

	local currentPosition = root.Position
	local lastPosition = state.lastPosition
	state.lastPosition = currentPosition

	if not lastPosition then
		return
	end

	local distance = (currentPosition - lastPosition).Magnitude
	local speed = if dt > 0 then distance / dt else 0

	if Config.Speed.Enabled then
		if speed > Config.Speed.MaxStudsPerSecond then
			state.burstSpeed += 1
			if state.burstSpeed >= Config.Speed.ToleranceBursts then
				flag(player, state, string.format("Speed hack: %.2f studs/s", speed), Config.Speed.Action)
				state.burstSpeed = 0
			end
		else
			state.burstSpeed = math.max(0, state.burstSpeed - 1)
		end
	end

	if Config.Teleport.Enabled then
		if distance > Config.Teleport.MaxInstantDistance then
			state.burstTeleport += 1
			if state.burstTeleport >= Config.Teleport.ToleranceBursts then
				flag(player, state, string.format("Teleport suspect: %.2f studs", distance), Config.Teleport.Action)
				state.burstTeleport = 0
			end
		else
			state.burstTeleport = math.max(0, state.burstTeleport - 1)
		end
	end

	if Config.Fly.Enabled then
		if isGrounded(humanoid) then
			state.airTime = 0
			state.burstFly = math.max(0, state.burstFly - 1)
		else
			state.airTime += dt
			if state.airTime > Config.Fly.MaxAirTime then
				state.burstFly += 1
				state.airTime = 0
				if state.burstFly >= Config.Fly.ToleranceBursts then
					flag(player, state, "Fly suspect (air-time prolongé)", Config.Fly.Action)
					state.burstFly = 0
				end
			end
		end
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local state = getState(player)
	state.spawnGraceEnd = now() + Config.General.GracePeriodAfterSpawn
	state.lastPosition = nil
	state.airTime = 0
	state.burstSpeed = 0
	state.burstTeleport = 0
	state.burstFly = 0

	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart

	humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		handleHumanoidTamper(player, state, humanoid)
	end)

	humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function()
		handleHumanoidTamper(player, state, humanoid)
	end)

	task.spawn(function()
		while character.Parent and player.Parent do
			task.wait(Config.General.SampleInterval)
			if not root.Parent or not humanoid.Parent then
				break
			end

			local t = now()
			local dt = t - state.lastSampleTime
			state.lastSampleTime = t
			processMovement(player, state, root, humanoid, dt)
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	getState(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

for _, player in Players:GetPlayers() do
	getState(player)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
end

RunService.Heartbeat:Connect(function()
	-- Hook disponible pour statistiques globales si besoin.
end)
