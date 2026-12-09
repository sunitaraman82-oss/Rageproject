local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer

local rng = Random.new()

local cfg = {

	RageOn = false,
	RageKey = nil,
	RageAutoEquip = true,
	RageAutoSwap = true,
	RageWeapon = "Primary",
	RageModes = { Gun = true, Knife = true, Melee = true },
	RageVoidHide = true,
	RageArriveMin = 150,
	RageRapid = true,
	RageAttackWindow = 1.0,
	RageHideTime = 0.25,
	RagePrioAttackers = true,
	RagePrioVoided = true,
	NoSpread = false,
	FullAuto = false,
	AlwaysBackstab = true,
	FireRate = 100,
	RageAutoPriority = true,
	RagePriority = "Nearest",
	RagePriorityNotify = false,
	RageVoid = true,
	RageVoidMode = "Between every shot",
	RageVoidMin = 150,
	RageVoidSpread = 2000,
	RageKiciaFire = true,
	RageShootFrames = 2,
	RageLinger = 1,
	RageJitter = true,
	RageJitterMs = 40,
	RageArrive = 0,
	RageHeight = 12,
	RageSpinSpeed = 360,
	RageHopMs = 600,
	RageSpawnGrace = 3,
	RageAvoidShield = true,
	RageShieldAngle = 80,
	RageBackShieldAngle = 60,
	RageMeleeSafe = true,
	RageMeleeDist = 10,
	RageLeadHide = true,
	RageLeadMargin = 1,
	RageSmart = true,
	RageSafeOnly = true,
	RageSpotMin = 3,
	RageSpotMax = 14,
	RageWalls = true,
	RageHoldView = true,
	RageDesync = true,
	RageCamSpeed = 40,
	RageCamSens = 30,
	SafeMaxSize = 20,
	SafeMinCover = 75,

	CtrOn = false,
	CtrMode = "ue counter",
	CtrTeamCheck = true,
	CtrDeadCheck = true,
	CtrLegits = true,
	CtrLegitDelay = 3,
	CtrMaxLegits = 1,
	CtrPriority = "Lowest health",
	CtrBots = true,
	CtrBotStay = 35,
	CtrBotGap = 50,
	CtrBotLead = 6,
	CtrLegitStay = 35,
	CtrLegitGap = 50,
	CtrLegitLead = 6,
	CtrVoidSpeed = 3000,
	CtrMelee = true,
	CtrMeleeEvery = 30,
	CtrHud = true,
	CtrMarker = true,
	CtrCamSpeed = 50,
	CtrCamSens = 1,
	CtrKiciaDepth = 6,
	CtrKiciaRadius = 30,
	CtrKiciaCycleMs = 50,
	CtrKiciaFlyMs = 25,
	CtrKiciaFlySpeed = 15000,
	CtrKiciaBoost = 100000,
	CtrKiciaBoostMs = 600,
	CtrKiciaZigFreq = 8,
	CtrKiciaZigAmp = 400,

	CtrAutoShoot = true,

	SilentTeamCheck = true,
	SilentDeadCheck = true,
	SilentTargetPart = "Head",
	SkipProtected = true,
	ZombieTower = false,
	NoclipOn = false,

	DebugStatus = false,
}

local function opt(key, default)
	local v = cfg[key]
	if v == nil then
		return default
	end
	return v
end

local ctx = {}
ctx.rageActive = false
ctx.collideOrig = {}
ctx.playerList = Players:GetPlayers()
ctx.zombies = {}
ctx.dummyByModel = {}
ctx.SILENT = { targetPart = nil, canShoot = false, currentTarget = nil }
ctx.ui = { RageStatus = "RageStatus", CounterStatus = "CounterStatus" }
ctx.status = {}
ctx.menuOpen = false
ctx.Fire = { syncRate = function() end }
ctx.Identity = {
	get = getthreadidentity or (syn and syn.get_thread_identity) or getthreadcontext,
	set = setthreadidentity or (syn and syn.set_thread_identity) or setthreadcontext,
}

function ctx.say(key, text)
	if not key or ctx.status[key] == text then
		return
	end
	ctx.status[key] = text
	if opt("DebugStatus", false) then
		print(("[nebula_rc] %s: %s"):format(tostring(key), tostring(text)))
	end
end

local function withIdentity2(fn)
	local prev = ctx.Identity.get and ctx.Identity.get() or nil
	if ctx.Identity.set then
		pcall(ctx.Identity.set, 2)
	end
	local ok, err = pcall(fn)
	if ctx.Identity.set and prev then
		pcall(ctx.Identity.set, prev)
	end
	return ok, err
end

function ctx.isMobile()

	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

local unboundKeys = { [""] = true, ["Enum.KeyCode.Backspace"] = true, ["Enum.KeyCode.None"] = true, ["Enum.KeyCode.Unknown"] = true }
function ctx.keyBound(name)
	if ctx.isMobile() then
		return false
	end
	local bind = cfg[name]
	if type(bind) ~= "table" or not bind.Key then
		return false
	end
	return not unboundKeys[tostring(bind.Key)]
end

local function keyHeld(name)
	local bind = cfg[name]
	if type(bind) ~= "table" or typeof(bind.Key) ~= "EnumItem" then
		return false
	end
	return UserInputService:IsKeyDown(bind.Key)
end

local function getCharacter()
	return LocalPlayer.Character
end
local function getHRP()
	local char = getCharacter()
	return char and char:FindFirstChild("HumanoidRootPart")
end
local function getRoot()
	local char = getCharacter()
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
end

function ctx.fighterController()
	if ctx._fc then
		return ctx._fc
	end
	local now = os.clock()
	if now - (ctx._fcTriedAt or 0) < 1 then
		return nil
	end
	ctx._fcTriedAt = now
	local ok, mod = pcall(function()
		local controllers = LocalPlayer.PlayerScripts:FindFirstChild("Controllers")
		local fc = controllers and controllers:FindFirstChild("FighterController")
		return fc and require(fc)
	end)
	if ok and type(mod) == "table" then
		ctx._fc = mod
	end
	return ctx._fc
end

function ctx.localFighter()
	local fc = ctx.fighterController()
	local lf = fc and rawget(fc, "LocalFighter")
	if type(lf) ~= "table" then
		return nil
	end
	local hasInput = false
	pcall(function()
		hasInput = type(lf.Input) == "function"
	end)
	return hasInput and lf or nil
end

local fighterScanAt, fighterScanBackoff = 0, 0
function ctx.fighter()
	local lf = ctx.localFighter()
	if lf then
		if getgenv then
			getgenv().__nb_cf = lf
		end
		return lf
	end
	local cached = getgenv and getgenv().__nb_cf or nil
	if cached then
		local ok = false
		pcall(function()
			ok = type(cached.Input) == "function"
		end)
		if ok then
			return cached
		end
		if getgenv then
			getgenv().__nb_cf = nil
		end
	end
	local now = os.clock()
	if now - fighterScanAt < fighterScanBackoff then
		return nil
	end
	if getgc then
		for _, obj in ipairs(getgc(true)) do
			if type(obj) == "table" and rawget(obj, "IsLocalPlayer") == true then
				local hasInput = false
				pcall(function()
					hasInput = type(obj.Input) == "function"
				end)
				if hasInput then
					if getgenv then
						getgenv().__nb_cf = obj
					end
					fighterScanAt, fighterScanBackoff = 0, 0
					return obj
				end
			end
		end
	end
	fighterScanAt = now
	fighterScanBackoff = math.min(fighterScanBackoff > 0 and fighterScanBackoff * 2 or 1, 15)
	return nil
end

function ctx.refreshFighters()
	local map
	pcall(function()
		local fc = ctx.fighterController()
		map = fc and rawget(fc, "_player_to_fighter")
	end)
	return type(map) == "table" and map or {}
end

local function slotItemOf(fighter, slot)
	if not fighter then
		return nil
	end
	local items
	pcall(function()
		items = fighter.Items
	end)
	return type(items) == "table" and items[slot] or nil
end

function ctx.slotItem(slot)
	return slotItemOf(ctx.fighter and ctx.fighter(), slot)
end

function ctx.isEquipped(slot)
	local fighter = ctx.fighter and ctx.fighter()
	local item = slotItemOf(fighter, slot)
	return item ~= nil and fighter.EquippedItem == item
end

local function equipItem(fighter, slotOrItem)
	withIdentity2(function()
		fighter:EquipItem(slotOrItem)
	end)
end

local function waitEquipped(fighter, item)
	for _ = 1, 8 do
		task.wait(0.03)
		if fighter.EquippedItem == item then
			return true
		end
	end
	return false
end

local slotKeyCodes = { 49, 50, 51, 52 }
local slotKeyEnums = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
local function keyTap(slot)
	pcall(function()
		if type(keypress) == "function" and type(keyrelease) == "function" then
			keypress(slotKeyCodes[slot])
			task.wait(0.05)
			keyrelease(slotKeyCodes[slot])
		else
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, slotKeyEnums[slot], false, game)
			task.wait(0.05)
			vim:SendKeyEvent(false, slotKeyEnums[slot], false, game)
		end
	end)
end

local equipBusyTbl = {}
local equipSlots = { [1] = true, [2] = true, [3] = true, [4] = true }
local equipMethodOk, equipMethod, equipFails = nil, nil, 0
function ctx.equipSlot(slot)
	if equipBusyTbl[slot] or not equipSlots[slot] then
		return
	end
	local fighter = ctx.fighter and ctx.fighter()
	local item = slotItemOf(fighter, slot)
	if not item or fighter.EquippedItem == item then
		return
	end
	equipBusyTbl[slot] = true
	task.spawn(function()
		local done, hasEquip = false, false
		pcall(function()
			hasEquip = type(fighter.EquipItem) == "function"
		end)
		if equipMethodOk ~= false and hasEquip then
			local methods = equipMethod and { equipMethod } or { "slot", "item" }
			for _, method in ipairs(methods) do
				equipItem(fighter, method == "slot" and slot or item)
				if waitEquipped(fighter, item) then
					equipMethodOk, equipMethod, equipFails, done = true, method, 0, true
					break
				end
			end
			if not done and not equipMethodOk then
				equipFails += 1
				if equipFails >= 3 then
					equipMethodOk = false
				end
			end
		end
		if not done and not ctx.menuOpen then
			keyTap(slot)
		end
		equipBusyTbl[slot] = nil
	end)
end

function ctx.equipBusy()
	return next(equipBusyTbl) ~= nil
end

local enemyCacheAt, enemyCacheVal = {}, {}
function ctx.isEnemy(plr, teamCheck)
	if not plr or not plr.Character then
		return false
	end
	if not teamCheck then
		return true
	end
	if type(plr) == "table" and plr.IsZombie then
		return true
	end
	local myTeam, theirTeam = LocalPlayer:GetAttribute("TeamID"), plr:GetAttribute("TeamID")
	if myTeam ~= nil and theirTeam ~= nil then
		return myTeam ~= theirTeam
	end
	local now = tick()
	if enemyCacheAt[plr] and now - enemyCacheAt[plr] < 0.4 then
		return enemyCacheVal[plr]
	end
	local friendly = false
	for _, d in ipairs(plr.Character:GetDescendants()) do
		if d:IsA("BillboardGui") or d:IsA("Highlight") then
			friendly = true
			break
		end
	end
	enemyCacheVal[plr] = not friendly
	enemyCacheAt[plr] = now
	return not friendly
end

function ctx.isAlive(plr, deadCheck)
	if not deadCheck then
		return true
	end
	if not plr or not plr.Character then
		return false
	end
	local hum = plr.Character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function firstPart(char, names)
	for _, name in ipairs(names) do
		local p = char:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end

local BODY_NAMES = { "HitboxBody", "HumanoidRootPart", "UpperTorso", "Torso" }
local HEAD_NAMES = { "HitboxHead", "Head", "HitboxBody", "HumanoidRootPart" }
function ctx.findTargetPart(char, which)
	if not char or not which then
		return nil
	end
	if which == "Body" then
		return firstPart(char, BODY_NAMES)
	end
	if which == "Head" then
		return firstPart(char, HEAD_NAMES)
	end
	local p = char:FindFirstChild(which)
	if p and p:IsA("BasePart") then
		return p
	end
	return firstPart(char, BODY_NAMES)
end

function ctx.targets()
	if opt("ZombieTower", false) then
		return ctx.zombies
	end
	return ctx.playerList
end

local protectedCache = {}
function ctx.spawnProtected(char)
	if not char then
		return false
	end
	local now = os.clock()
	local c = protectedCache[char]
	if c and now - c.at < 0.2 then
		return c.v
	end
	local v = char:FindFirstChildOfClass("ForceField") ~= nil or char:FindFirstChild("InvincibilityParticles", true) ~= nil
	if not v then
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			for _, ch in ipairs(root:GetChildren()) do
				if ch:IsA("Attachment") and ch.Name == "Attachment" then
					v = true
					break
				end
			end
		end
	end
	protectedCache[char] = { at = now, v = v }
	return v
end

function ctx.skipProtected(char)
	return opt("SkipProtected", true) and ctx.spawnProtected(char)
end

function ctx.getPlayerFromPart(part)
	if not part then
		return nil
	end
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local plr = Players:GetPlayerFromCharacter(model)
		if plr then
			return plr
		end
		local dummy = ctx.dummyByModel and ctx.dummyByModel[model]
		if dummy then
			return dummy
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function ctx.noCollide(part)
	if part.CanCollide then
		if ctx.collideOrig[part] == nil then
			ctx.collideOrig[part] = true
		end
		part.CanCollide = false
	end
end

function ctx.restoreCollide()
	for part, v in pairs(ctx.collideOrig) do
		if part.Parent then
			pcall(function()
				part.CanCollide = v
			end)
		end
	end
	table.clear(ctx.collideOrig)
end

local function envId()
	local id = LocalPlayer:GetAttribute("EnvironmentID")
	if id == nil and LocalPlayer.Character then
		id = LocalPlayer.Character:GetAttribute("EnvironmentID")
	end
	return id
end

local blockersCache = {}
function ctx.rageBlockers()
	local env, now = envId(), os.clock()
	if blockersCache.params and blockersCache.env == env and now - blockersCache.at < 5 then
		return blockersCache
	end
	local list, roots, seen = {}, {}, {}
	local function noteRoot(inst)
		local top = inst
		while top.Parent and top.Parent ~= Workspace do
			top = top.Parent
		end
		if top.Parent == Workspace and not seen[top] then
			seen[top] = true
			roots[#roots + 1] = top
		end
	end
	local function collect(inst)
		if inst:IsA("BasePart") then
			list[#list + 1] = inst
		end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then
				list[#list + 1] = d
			end
		end
		noteRoot(inst)
	end
	if env ~= nil then
		for _, inst in ipairs(CollectionService:GetTagged("RaycastWhitelist" .. tostring(env))) do
			collect(inst)
		end
	end
	if #list == 0 then
		for _, tag in ipairs(CollectionService:GetAllTags()) do
			if tag:sub(1, 16) == "RaycastWhitelist" then
				for _, inst in ipairs(CollectionService:GetTagged(tag)) do
					collect(inst)
				end
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	blockersCache = { env = env, at = now, list = list, params = params, roots = roots }
	return blockersCache
end

local hazardCache = {}
local function hazards()
	local now = os.clock()
	if hazardCache.params and now - hazardCache.at < 5 then
		return hazardCache
	end
	local list = {}
	local function collect(inst)
		if inst:IsA("BasePart") then
			list[#list + 1] = inst
		end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then
				list[#list + 1] = d
			end
		end
	end
	for _, inst in ipairs(CollectionService:GetTagged("KillBrick")) do
		collect(inst)
	end
	for _, inst in ipairs(CollectionService:GetTagged("OutOfBoundsPart")) do
		if inst:GetAttribute("KillDelay") ~= 0 then
			collect(inst)
		end
	end
	for _, root in ipairs(ctx.rageBlockers().roots or {}) do
		local barriers = root:FindFirstChild("Barriers", true)
		if barriers then
			collect(barriers)
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	hazardCache = { at = now, params = params, count = #list }
	return hazardCache
end

function ctx.rageSpotSafe(pos)
	if pos.Y < Workspace.FallenPartsDestroyHeight + 40 then
		return false
	end
	local hz = hazards()
	if hz.count == 0 then
		return true
	end
	local ok, hits = pcall(function()
		return Workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.new(0, 0.5, 0)), Vector3.new(4, 7, 4), hz.params)
	end)
	return ok and #hits == 0
end

local rageStarted = false
local rageStartPos = nil
local rageStatus = "off"
local noTargetSince = nil
local rageStartCF = nil
local rageSpin = 0
local rageMode = nil
local attackDeadline = 0
local hideSpot = nil
local attackTarget = nil
local lastShot = 0
local attackItem = nil
local arrivedFrames = 0
local lastFired = nil
local attackStart = 0
local desyncSavedCF, desyncSavedVel = nil, nil
local phase = { phase = "void", fired = 0, lingered = 0, nextAt = 0, confirm = nil, hitCheck = nil, shielded = false, noSafe = false }

local function desyncOn()
	return opt("RageDesync", true)
end

local function ammoAndItem()
	local fighter = ctx.fighter and ctx.fighter()
	local item = fighter and fighter.EquippedItem
	local data = item and rawget(item, "Data")
	local ammo = data and rawget(data, "Ammo")
	return type(ammo) == "number" and ammo or nil, item
end

local function itemAmmo(item)
	if not item then
		return nil
	end
	local info = rawget(item, "Info")
	local max = info and rawget(info, "MaxAmmo")
	if type(max) ~= "number" or max <= 0 then
		return nil
	end
	local data = rawget(item, "Data")
	local ammo = data and rawget(data, "Ammo")
	return type(ammo) == "number" and ammo or nil
end

local function isReloading(item)
	local cd = rawget(item, "_reload_cooldown")
	return type(cd) == "number" and tick() < cd
end

local function reloadItem(fighter, item)
	withIdentity2(function()
		local ok = pcall(function()
			item:SimulateInputFromGameplayMechanic("StartReloading")
		end)
		if not ok then
			pcall(function()
				fighter:Input("StartReloading")
			end)
		end
	end)
end

local function shootCooldown()
	local ok, cd = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		return item and item.Info and item.Info.ShootCooldown
	end)
	local base = ok and type(cd) == "number" and cd > 0 and cd or 0.12
	return base * (1 - 0.8 * math.clamp(opt("FireRate", 0), 0, 100) / 100)
end

local function cooldownElapsed()
	local ok, cd = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		return item and rawget(item, "_shoot_cooldown")
	end)
	if not ok or type(cd) ~= "number" or cd >= 1e9 then
		return true
	end
	return tick() >= cd
end

local function reloadRemaining()
	local _, item = ammoAndItem()
	local cd = item and rawget(item, "_reload_cooldown")
	if type(cd) ~= "number" or cd >= 1e9 then
		return nil
	end
	local left = cd - tick()
	return left > 0 and left or nil
end

local function readyToFire()
	local ok, ready = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		if not item then
			return false
		end
		local info = rawget(item, "Info")
		local max = info and rawget(info, "MaxAmmo")
		if type(max) ~= "number" or max <= 0 then
			return true
		end
		local data = rawget(item, "Data")
		local ammo = data and rawget(data, "Ammo")
		if type(ammo) == "number" and ammo <= 0 then
			return false
		end
		local now = tick()
		local function num(key)
			local v = rawget(item, key)
			return type(v) == "number" and v or nil
		end
		local noAmmoCd = num("_shoot_cooldown_no_ammo")
		if noAmmoCd and now < noAmmoCd then
			return false
		end
		local reloadCd = num("_reload_cooldown")
		if reloadCd and now < reloadCd then
			local cancelCd, cancelExp = num("_reload_cancel_cooldown") or 0, num("_reload_cancel_expiration") or 0
			if now < cancelCd or cancelExp <= now then
				return false
			end
			local okE, equipping = pcall(function()
				return item:IsEquipping()
			end)
			if okE and equipping then
				return false
			end
			return true
		end
		local threads = rawget(item, "_reload_threads")
		if type(threads) == "table" then
			for _, th in pairs(threads) do
				if type(th) == "thread" and coroutine.status(th) ~= "dead" then
					return false
				end
			end
		end
		return true
	end)
	return ok and ready or false
end

local function magEmpty()
	local ok, empty = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		if not item then
			return false
		end
		local info = rawget(item, "Info")
		local max = info and rawget(info, "MaxAmmo")
		if type(max) ~= "number" or max <= 0 then
			return false
		end
		local data = rawget(item, "Data")
		local ammo = data and rawget(data, "Ammo")
		return type(ammo) == "number" and ammo <= 0
	end)
	return ok and empty or false
end

local function holdingUtility()
	local ok, util = pcall(function()
		local fighter = ctx.fighter and ctx.fighter()
		local item = fighter and fighter.EquippedItem
		if not item then
			return false
		end
		if ctx.slotItem and ctx.slotItem(4) == item then
			return true
		end
		local info = rawget(item, "Info")
		local kind = info and rawget(info, "Type")
		return kind ~= nil and kind ~= "Gun" and kind ~= "Melee"
	end)
	return ok and util or false
end

local arriveAdaptive = nil
local function arriveTime()
	local fixed = opt("RageArrive", 0)
	if fixed and fixed > 0 then
		return math.max(fixed / 1000, (opt("RageArriveMin", 150) / 1000))
	end
	if not arriveAdaptive then
		local ping = 0.08
		pcall(function()
			ping = LocalPlayer:GetNetworkPing()
		end)
		arriveAdaptive = math.clamp(ping + 0.03, (opt("RageArriveMin", 150) / 1000), 0.35)
	end
	return arriveAdaptive
end
local function adaptArrive(hit)
	local fixed = opt("RageArrive", 0)
	if (fixed and fixed > 0) or not arriveAdaptive then
		return
	end
	arriveAdaptive = hit and math.max((opt("RageArriveMin", 150) / 1000), arriveAdaptive - 0.015) or math.min(0.5, arriveAdaptive + 0.025)
end

local autoSwapAt = 0
local function autoSwap(force)
	if not (force or opt("RageAutoSwap", true)) then
		return
	end
	if not (ctx.slotItem and ctx.equipSlot) then
		return
	end
	local now = os.clock()
	if now < autoSwapAt then
		return
	end
	local fighter = ctx.fighter and ctx.fighter()
	local item = fighter and fighter.EquippedItem
	local ammo = itemAmmo(item)
	local modes = cfg.RageModes or {}
	local meleeOk = (modes.Knife == true or modes.Melee == true) and ctx.slotItem(3) ~= nil
	if item ~= nil and item == ctx.slotItem(3) then
		if modes.Gun ~= false and opt("RageWeapon", "Primary") ~= "Melee" then
			if (itemAmmo(ctx.slotItem(1)) or 0) > 0 then
				autoSwapAt = now + 0.6
				ctx.equipSlot(1)
			elseif (itemAmmo(ctx.slotItem(2)) or 0) > 0 then
				autoSwapAt = now + 0.6
				ctx.equipSlot(2)
			end
		end
		return
	end
	if ammo == nil or ammo > 0 then
		return
	end
	local primary, secondary = ctx.slotItem(1), ctx.slotItem(2)
	if item == primary then
		local secAmmo = itemAmmo(secondary)
		if secAmmo and secAmmo > 0 then
			autoSwapAt = now + 0.5
			ctx.equipSlot(2)
		elseif meleeOk then
			autoSwapAt = now + 0.5
			ctx.equipSlot(3)
		elseif not isReloading(item) then
			autoSwapAt = now + 0.5
			reloadItem(fighter, item)
		end
	elseif item == secondary then
		if meleeOk and (itemAmmo(primary) or 0) <= 0 then
			autoSwapAt = now + 0.6
			ctx.equipSlot(3)
		elseif itemAmmo(primary) ~= nil then
			autoSwapAt = now + 0.6
			ctx.equipSlot(1)
		end
	end
end

local function shieldDir(char)
	if not opt("RageAvoidShield", true) or not char then
		return nil
	end
	local plr = Players:GetPlayerFromCharacter(char)
	if not plr then
		return nil
	end
	local fighter
	pcall(function()
		local fc = ctx.fighterController and ctx.fighterController()
		local map = fc and rawget(fc, "_player_to_fighter")
		fighter = type(map) == "table" and map[plr] or nil
	end)
	if not fighter and ctx.refreshFighters then
		fighter = ctx.refreshFighters()[plr]
	end
	if not fighter then
		return nil
	end
	local function isRiot(item)
		return type(item) == "table" and tostring(rawget(item, "Name") or ""):lower():find("riot shield", 1, true) ~= nil
	end
	if isRiot(rawget(fighter, "EquippedItem")) then
		local p = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		return p and p.CFrame.LookVector or nil, opt("RageShieldAngle", 80)
	end
	local carried = false
	pcall(function()
		for _, item in pairs(rawget(fighter, "Items") or {}) do
			if isRiot(item) then
				carried = true
				break
			end
		end
	end)
	if not carried then
		return nil
	end
	local p = char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
	return p and -p.CFrame.LookVector or nil, opt("RageBackShieldAngle", 60)
end

local function shieldBlocked(dir, themPos, mePos, angle)
	local d = mePos - themPos
	if d.Magnitude < 0.001 then
		return true
	end
	return dir:Dot(d.Unit) > math.cos(math.rad(angle or opt("RageShieldAngle", 80)))
end

local function meleeThreats()
	local out = {}
	if not opt("RageMeleeSafe", true) then
		return out
	end
	local map
	pcall(function()
		local fc = ctx.fighterController and ctx.fighterController()
		map = fc and rawget(fc, "_player_to_fighter")
	end)
	for _, plr in ipairs(ctx.playerList or {}) do
		local char = plr ~= LocalPlayer and plr.Character
		if char and ctx.isEnemy(plr, opt("SilentTeamCheck", true)) then
			local hum, root = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
			local fighter = type(map) == "table" and map[plr] or nil
			local item = fighter and rawget(fighter, "EquippedItem")
			local info = type(item) == "table" and rawget(item, "Info")
			if hum and hum.Health > 0 and root and info and rawget(info, "Type") == "Melee" then
				local head = ctx.findTargetPart(char, "Head") or root
				out[#out + 1] = { root = root.Position, head = head.Position }
			end
		end
	end
	return out
end

local function meleeNear(pos, threats)
	local dist, blk = opt("RageMeleeDist", 10), ctx.rageBlockers()
	for _, t in ipairs(threats) do
		if (pos - t.root).Magnitude < dist then
			local hit = Workspace:Raycast(t.head, pos - t.head, blk.params)
			if not hit or not (hit.Distance < (pos - t.head).Magnitude - 0.05) then
				return true
			end
		end
	end
	return false
end

local function hasLoS(from, to)
	return Workspace:Raycast(from, to - from, ctx.rageBlockers().params) == nil
end

local function safeOnlyBlocked()
	return hideSpot == nil and opt("RageSmart", true) and opt("RageSafeOnly", true)
end

local deflectAnims = { ["14761221711"] = true, ["14761223422"] = true, ["14761225204"] = true, ["14761232380"] = true, ["14761234917"] = true }
local function isDeflecting(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return false
	end
	local ok, tracks = pcall(function()
		return animator:GetPlayingAnimationTracks()
	end)
	if not ok then
		return false
	end
	for _, track in ipairs(tracks) do
		local id = track.Animation and tostring(track.Animation.AnimationId):match("(%d+)")
		if id and deflectAnims[id] then
			return true
		end
	end
	return false
end

local spawnAt = {}
local function spawnGrace(plr, char)
	if char:FindFirstChildOfClass("ForceField") then
		return true
	end
	if ctx.skipProtected and ctx.skipProtected(char) then
		return true
	end
	local at = spawnAt[plr]
	if not at then
		return false
	end
	local grace = opt("RageSpawnGrace", 3)
	if grace <= 0 then
		return false
	end
	return os.clock() - at < grace
end

local function leadHide()
	if not opt("RageLeadHide", true) then
		return nil
	end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	local myEnv, any, top = LocalPlayer:GetAttribute("EnvironmentID"), false, 0
	for _, plr in ipairs(ctx.playerList or {}) do
		if plr ~= LocalPlayer and ctx.isEnemy(plr, opt("SilentTeamCheck", true)) then
			local env = plr:GetAttribute("EnvironmentID")
			if myEnv == nil or env == nil or env == myEnv then
				local c = plr.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then
					any = true
					if h.Health > top then
						top = h.Health
					end
				end
			end
		end
	end
	if not any then
		return nil
	end
	if hum.Health >= top + opt("RageLeadMargin", 1) then
		return hum.Health, top
	end
	return nil
end

local SPOT_DIRS = {}
do
	for yi = 0, 7 do
		local yaw = yi * (math.pi * 2 / 8)
		for pi = -3, 3 do
			local pitch = math.rad(pi * 20)
			SPOT_DIRS[#SPOT_DIRS + 1] = Vector3.new(math.cos(pitch) * math.cos(yaw), math.sin(pitch), math.cos(pitch) * math.sin(yaw))
		end
	end
end

local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Exclude

local hugParams = RaycastParams.new()
hugParams.FilterType = Enum.RaycastFilterType.Include

local spotShieldDir, spotShieldAngle, spotMelee = nil, nil, {}

local function nearestEnemyHeads(char, pos)
	local heads = {}
	for _, plr in ipairs(ctx.playerList or {}) do
		local c = plr ~= LocalPlayer and plr.Character
		if c and c ~= char and ctx.isEnemy(plr, opt("SilentTeamCheck", true)) then
			local hum = c:FindFirstChildOfClass("Humanoid")
			local head = hum and hum.Health > 0 and (ctx.findTargetPart(c, "Head") or c:FindFirstChild("Head"))
			if head then
				heads[#heads + 1] = head.Position
			end
		end
	end
	table.sort(heads, function(a, b)
		return (a - pos).Magnitude < (b - pos).Magnitude
	end)
	while #heads > 4 do
		table.remove(heads)
	end
	return heads
end

local function scoreSpot(spot, targetPos, headPos, heads)
	if spotShieldDir and shieldBlocked(spotShieldDir, headPos, spot, spotShieldAngle) then
		return nil
	end
	if not hasLoS(spot, targetPos) then
		return nil
	end
	if not ctx.rageSpotSafe(spot) then
		return nil
	end
	if #spotMelee > 0 and meleeNear(spot, spotMelee) then
		return nil
	end
	local blk = ctx.rageBlockers()
	if opt("RageSafeOnly", true) and #heads > 0 then
		local minCover = opt("SafeMinCover", 75)
		if minCover > 0 then
			local covered = 0
			for _, head in ipairs(heads) do
				if Workspace:Raycast(head, spot - head, blk.params) ~= nil then
					covered += 1
				end
			end
			if covered / #heads * 100 < minCover then
				return nil
			end
		end
	end
	local score = 0
	for _, off in ipairs({ Vector3.zero, Vector3.new(0, 1.6, 0) }) do
		local probe = spot + off
		local hit = Workspace:Raycast(headPos, probe - headPos, blk.params)
		if hit and hit.Distance < (probe - headPos).Magnitude - 0.05 then
			score += 45
		end
	end
	for _, head in ipairs(heads) do
		if Workspace:Raycast(head, spot - head, blk.params) == nil then
			score -= 35
		end
	end
	if Workspace:Raycast(headPos, spot - headPos, worldParams) then
		score += 10
	end
	score -= (targetPos - spot).Magnitude * 1.2
	if spotShieldDir then
		local d = spot - headPos
		if d.Magnitude > 0.001 then
			score += -spotShieldDir:Dot(d.Unit) * 30
		end
	end
	return score
end

local function spotCandidates(part)
	if not opt("RageSmart", true) then
		return nil
	end
	local char, targetPos = part.Parent, part.Position
	local headPart = char and (ctx.findTargetPart(char, "Head") or char:FindFirstChild("Head"))
	local headPos = (headPart or part).Position
	local minD = opt("RageSpotMin", 3)
	local maxD = math.max(minD + 1, opt("RageSpotMax", 14))
	local blk = ctx.rageBlockers()
	local exclude = {}
	for _, plr in ipairs(ctx.playerList or {}) do
		if plr.Character then
			exclude[#exclude + 1] = plr.Character
		end
	end
	exclude[#exclude + 1] = Workspace.CurrentCamera
	worldParams.FilterDescendantsInstances = exclude
	local heads = nearestEnemyHeads(char, targetPos)
	local walls = opt("RageWalls", true)
	spotShieldDir, spotShieldAngle = shieldDir(char)
	spotMelee = meleeThreats()
	local out = {}
	local function add(pos, bonus)
		local s = scoreSpot(pos, targetPos, headPos, heads)
		if s then
			out[#out + 1] = { pos = pos, score = s + bonus }
		end
	end
	for _, dir in ipairs(SPOT_DIRS) do
		local hit = Workspace:Raycast(targetPos, dir * maxD, blk.params)
		local sz = hit and hit.Instance:IsA("BasePart") and hit.Instance.Size or nil
		local sizeOk = sz == nil or not opt("RageSafeOnly", true) or math.max(sz.X, sz.Y, sz.Z) <= opt("SafeMaxSize", 20)
		if hit and walls and sizeOk and hit.Distance >= 1 and hit.Instance.Name ~= "Barriers" then
			hugParams.FilterDescendantsInstances = { hit.Instance }
			local back = Workspace:Raycast(hit.Position + dir * 12, -dir * 12, hugParams)
			local thick = back and (back.Position - hit.Position).Magnitude or 12
			if thick >= 0.8 then
				add(hit.Position + dir * math.min(thick * 0.5, 2.5), 25)
			end
		end
		local reach = hit and math.min(hit.Distance - 1.5, maxD) or maxD
		if reach >= minD then
			add(targetPos + dir * rng:NextNumber(minD, reach), 0)
		end
	end
	return out
end

local visitedSpots = {}
local function noteVisited(pos)
	visitedSpots[#visitedSpots + 1] = { pos = pos, at = os.clock() }
	while #visitedSpots > 32 do
		table.remove(visitedSpots, 1)
	end
end
local function recentlyVisited(pos)
	local now = os.clock()
	for _, v in ipairs(visitedSpots) do
		if now - v.at < 2 and (v.pos - pos).Magnitude < 2 then
			return true
		end
	end
	return false
end

local function pickSpot(cands)
	if #cands == 0 then
		return nil
	end
	table.sort(cands, function(a, b)
		return a.score > b.score
	end)
	local fresh = {}
	for _, c in ipairs(cands) do
		if not recentlyVisited(c.pos) then
			fresh[#fresh + 1] = c
		end
	end
	if #fresh == 0 then
		fresh = cands
	end
	local best, top = fresh[1].score, {}
	for i = 1, math.min(#fresh, 5) do
		if fresh[i].score >= best - 25 then
			top[#top + 1] = fresh[i]
		end
	end
	return top[rng:NextInteger(1, #top)].pos
end

local function spotStillValid(spotPos, part, threats)
	if not hasLoS(spotPos, part.Position) then
		return false
	end
	local dir, angle = shieldDir(part.Parent)
	if dir and shieldBlocked(dir, part.Position, spotPos, angle) then
		return false
	end
	if #threats > 0 and meleeNear(spotPos, threats) then
		return false
	end
	return true
end

local spotCache, spotCacheTarget, spotCacheAt, spotEmptyAt = nil, nil, -1e9, -1e9
local function spotFor(part)
	local now = os.clock()
	if not (spotCache and spotCacheTarget == part and now - spotCacheAt < 0.5) then
		if spotCacheTarget == part and now - spotEmptyAt < 0.25 then
			return nil
		end
		spotCache, spotCacheTarget, spotCacheAt = spotCandidates(part), part, now
		if not spotCache or #spotCache == 0 then
			spotEmptyAt = now
			return nil
		end
	end
	local threats, valid = meleeThreats(), {}
	for _, c in ipairs(spotCache) do
		if spotStillValid(c.pos, part, threats) then
			valid[#valid + 1] = c
		end
	end
	local pos = pickSpot(valid)
	if not pos then
		spotCacheAt = -1e9
		return nil
	end
	noteVisited(pos)
	return CFrame.lookAt(pos, part.Position)
end

local hopAt = 0
local function hop(part, force, quick)
	local now = os.clock()
	if not force and hideSpot then
		local every = quick and 0 or opt("RageHopMs", 600)
		local due = every > 0 and now - hopAt >= every / 1000
		if not due and spotStillValid(hideSpot.Position, part, meleeThreats()) then
			return
		end
	end
	hideSpot, hopAt = spotFor(part), now
end

local function voidPoint()
	local lo = opt("RageVoidMin", 150) * 1e6
	local hi = lo + opt("RageVoidSpread", 2000) * 1e6
	return Vector3.new(rng:NextNumber(lo, hi), rng:NextNumber(lo, hi), rng:NextNumber(lo, hi))
end

local function attackPose(part)
	if ctx.meleeNow then
		local hrp = part.Parent and part.Parent:FindFirstChild("HumanoidRootPart")
		if hrp then
			local at = hrp.CFrame * CFrame.new(0, 0, opt("AlwaysBackstab", true) and 2.2 or -2.2)
			return CFrame.lookAt(at.Position, hrp.Position)
		end
	end
	if hideSpot then
		return CFrame.new(hideSpot.Position) * CFrame.Angles(0, rageSpin, 0)
	end
	return CFrame.new(part.Position + Vector3.new(0, opt("RageHeight", 12), 0)) * CFrame.Angles(0, rageSpin, 0)
end

local function applyPose(isFrame)
	if not (rageStartPos and rageMode) then
		return
	end
	local desync = desyncOn()
	if desync and not isFrame then
		return
	end
	local root = getRoot()
	if not root then
		return
	end
	if desync and not desyncSavedCF then
		local real = ctx.solixPendingReal and ctx.solixPendingReal() or nil
		desyncSavedCF, desyncSavedVel = real or root.CFrame, root.AssemblyLinearVelocity
	end
	local cf
	if rageMode == "attack" and attackTarget and attackTarget.Parent then
		cf = attackPose(attackTarget)
		if isFrame then
			arrivedFrames += 1
		end
	elseif rageMode == "void" then
		local drop = ctx.dropVisit
		local solix = ctx.solixHidePose and ctx.solixHidePose(desyncSavedCF or root.CFrame) or nil
		if drop and drop.part.Parent and os.clock() < drop.untilAt then
			cf = CFrame.new(drop.part.Position)
		else
			cf = (not opt("RageVoidHide", true)) and (desyncSavedCF or rageStartCF or root.CFrame) or solix or CFrame.new(voidPoint())
		end
	else
		return
	end
	if desync then
		root.CFrame = CFrame.new(cf.Position) * desyncSavedCF.Rotation
		return
	end
	root.CFrame = cf
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local lastRageTargetPlr = nil

ctx.attackerAt = {}
function ctx.flagged(c, myPos)
	if opt("RagePrioVoided", true) then
		local p = c.part.Position
		if p.Y < -5000 or math.abs(p.X) > 1e5 or math.abs(p.Y) > 1e5 or math.abs(p.Z) > 1e5 then
			return true
		end
	end
	if opt("RagePrioAttackers", true) then

		local now = os.clock()
		local head = c.char and c.char:FindFirstChild("Head")
		if head then
			local to = myPos - head.Position
			local dist = to.Magnitude
			if dist > 0.1 and dist < 400 and head.CFrame.LookVector:Dot(to / dist) > 0.985 and hasLoS(head.Position, myPos) then
				ctx.attackerAt[c.plr] = now
			end
		end
		local t = ctx.attackerAt[c.plr]
		if t and now - t < 3 then
			return true
		end
	end
	return false
end

function ctx.isMeleeItem(item)
	local ok, kind = pcall(function()
		local info = rawget(item, "Info")
		return info and rawget(info, "Type")
	end)
	return ok and kind == "Melee"
end
function ctx.meleeAllowed(item)
	local modes = cfg.RageModes or {}
	local name = ""
	pcall(function()
		local info = rawget(item, "Info")
		name = tostring((info and rawget(info, "Name")) or item.Name or "")
	end)
	if name:lower():find("knife", 1, true) then
		return modes.Knife == true
	end
	return modes.Melee == true
end
function ctx.rageSlot()
	local pref, modes = opt("RageWeapon", "Primary"), cfg.RageModes or {}
	local melee = modes.Knife == true or modes.Melee == true
	if melee and (pref == "Melee" or modes.Gun == false) then
		return 3
	end
	return pref == "Secondary" and 2 or 1
end
local function notifyRageTarget(plr)
	if not opt("RagePriorityNotify", false) then
		return
	end
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "nebula rage",
			Text = "target: " .. tostring(plr.Name or plr),
			Duration = 2,
		})
	end)
end

local function pickTarget()
	local root = getRoot()
	if not root then
		return nil
	end
	local myPos = root.Position
	local teamCheck, deadCheck, partName = opt("SilentTeamCheck", true), opt("SilentDeadCheck", true), opt("SilentTargetPart", "Head")
	local candidates = {}
	for _, plr in ipairs(ctx.targets() or {}) do
		if plr ~= LocalPlayer and not (type(plr) == "table" and plr.IsExplosive) then
			local char = plr.Character
			if char and typeof(char) == "Instance" then
				local hum = char:FindFirstChildOfClass("Humanoid")
				local helmet = type(plr) == "table" and plr.IsHelmet == true
				local part = ctx.findTargetPart(char, helmet and "Body" or partName)
				if part and hum and hum.Health > 0
					and ctx.isEnemy(plr, teamCheck) and ctx.isAlive(plr, deadCheck)
					and not isDeflecting(char) and not spawnGrace(plr, char) then
					local d = part.Position - myPos
					candidates[#candidates + 1] = { plr = plr, part = part, dd = d:Dot(d), hp = hum.Health, char = char }
				end
			end
		end
	end
	if #candidates == 0 then
		return nil
	end
	local function nearest()
		local best, bestD = candidates[1], candidates[1].dd
		for i = 2, #candidates do
			if candidates[i].dd < bestD then
				bestD, best = candidates[i].dd, candidates[i]
			end
		end
		return best
	end
	local chosen
	if opt("RageAutoPriority", true) or #candidates == 1 then

		local pool, poolD = nil, math.huge
		for _, c in ipairs(candidates) do
			if c.dd < poolD and ctx.flagged(c, myPos) then
				pool, poolD = c, c.dd
			end
		end
		chosen = pool or nearest()
	else
		local prio = opt("RagePriority", "Nearest")
		if prio == "Random" then
			chosen = candidates[math.random(1, #candidates)]
		elseif prio == "Lowest health" then
			local best, lowest = candidates[1], candidates[1].hp
			for i = 2, #candidates do
				if candidates[i].hp < lowest then
					lowest, best = candidates[i].hp, candidates[i]
				end
			end
			chosen = best
		elseif prio == "A to Z" or prio == "Z to A" then
			local az, best = prio == "A to Z", candidates[1]
			for i = 2, #candidates do
				local a, b = (candidates[i].plr.Name or ""):lower(), (best.plr.Name or ""):lower()
				if (az and a < b) or (not az and a > b) then
					best = candidates[i]
				end
			end
			chosen = best
		else
			chosen = nearest()
		end
	end
	if chosen.plr ~= lastRageTargetPlr then
		lastRageTargetPlr = chosen.plr
		notifyRageTarget(chosen.plr)
	end
	return chosen.part
end

local Utility, EnumLibrary, UseItemRemote = nil, nil, nil
local function realShot(fighter, part)
	if not (Utility and EnumLibrary and UseItemRemote) then
		pcall(function()
			Utility = Utility or require(ReplicatedStorage.Modules.Utility)
			EnumLibrary = EnumLibrary or require(ReplicatedStorage.Modules.EnumLibrary)
			UseItemRemote = UseItemRemote or ReplicatedStorage.Remotes.Replication.Fighter.UseItem
		end)
		if not (Utility and EnumLibrary and UseItemRemote) then
			return false
		end
	end
	local item = fighter.EquippedItem
	if not (item and part and part.Parent) then
		return false
	end
	local ammo = 0
	pcall(function()
		ammo = item:Get("Ammo") or 0
	end)
	if ammo <= 0 then
		return false
	end
	local objectId
	pcall(function()
		objectId = item:Get("ObjectID")
	end)
	if not objectId then
		return false
	end
	if not part.Name:find("Hitbox", 1, true) and ctx.findTargetPart then
		part = ctx.findTargetPart(part.Parent, part.Name:find("Head", 1, true) and "Head" or "Body") or part
	end
	local origin = hideSpot and hideSpot.Position or part.Position + Vector3.new(0, opt("RageHeight", 12), 0)

	local look = CFrame.lookAt(origin, part.Position)
	local sp = opt("NoSpread", false) and 0 or math.rad(0.02 + math.random() * math.random() * 0.3)
	local th = math.random() * math.pi * 2
	local look0 = opt("NoSpread", false) and look or ((look * CFrame.Angles(math.sin(th) * sp, math.cos(th) * sp, 0)) + (look.RightVector * 0.07 - look.UpVector * 0.07))
	local hitLocal
	do
		local cf, half = part.CFrame, part.Size / 2
		local o, d = cf:PointToObjectSpace(look.Position), cf:VectorToObjectSpace(look.LookVector)
		local tmin, tmax, nmin, ok = -math.huge, math.huge, nil, true
		for _, ax in ipairs({ "X", "Y", "Z" }) do
			local oa, da, ha = o[ax], d[ax], half[ax]
			if math.abs(da) < 1e-9 then
				if math.abs(oa) > ha then ok = false break end
			else
				local t1, t2, n = (-ha - oa) / da, (ha - oa) / da, -1
				if t1 > t2 then t1, t2, n = t2, t1, 1 end
				if t1 > tmin then
					tmin = t1
					nmin = Vector3.new(ax == "X" and n or 0, ax == "Y" and n or 0, ax == "Z" and n or 0)
				end
				if t2 < tmax then tmax = t2 end
				if tmin > tmax then ok = false break end
			end
		end
		if ok and nmin and tmin > 0 then
			local hit = cf:PointToWorldSpace(o + d * tmin)
			local normal = cf:VectorToWorldSpace(nmin)
			hitLocal = cf:ToObjectSpace(CFrame.lookAt(hit, hit + normal))
		else
			hitLocal = CFrame.new(0, 0, -half.Z)
		end
	end

	pcall(function()
		local cam = workspace.CurrentCamera
		local lv = look.LookVector
		if cam and lv:Dot(cam.CFrame.LookVector) < 0.99966 then
			local remote = ReplicatedStorage.Remotes.Replication.Fighter:FindFirstChild("UpdateCameraRotation")
			if remote then
				local p = math.round(math.deg(math.asin(math.clamp(lv.Y, -1, 1))) * 255 / 360)
				local y = math.round(math.deg(math.atan2(-lv.X, -lv.Z)) * 255 / 360)
				remote:FireServer(utf8.char(p % 256) .. utf8.char(y % 256))
			end
		end
	end)
	local payload = {}
	payload[utf8.char(1)] = {
		[utf8.char(0)] = Utility:EncodeCFrame(look0),
		[utf8.char(1)] = Utility:EncodeCFrame(look),
		[utf8.char(2)] = part,
		[utf8.char(3)] = Utility:EncodeCFrame(hitLocal),
	}
	payload[utf8.char(2)] = true
	return (pcall(function()
		UseItemRemote:FireServer(objectId, EnumLibrary:ToEnum("StartShooting"), payload, nil)
	end))
end

local function shootAt(part)
	local fighter = ctx.fighter and ctx.fighter()
	if fighter and part then
		return realShot(fighter, part)
	end
	return false
end

local function fire(part)
	local fighter = ctx.fighter and ctx.fighter()
	if not fighter then
		return false
	end
	if part and realShot(fighter, part) then
		return true
	end
	local ok = withIdentity2(function()
		fighter:Input("StartShooting")
	end)
	return ok
end

local pendingShot = nil
local function kiciaFire(part, now, dt)
	local ammo, item = ammoAndItem()
	if pendingShot and pendingShot.item ~= item then
		pendingShot = nil
	end
	if pendingShot then
		if ammo and pendingShot.ammo and ammo < pendingShot.ammo then
			local ping = 0.08
			pcall(function()
				ping = LocalPlayer:GetNetworkPing()
			end)
			lastShot, pendingShot = math.max(pendingShot.start, now - ping * 2), nil
			return true
		end
		if now - pendingShot.start > math.max(0.35, shootCooldown()) then
			lastShot, pendingShot = pendingShot.start, nil
			return false
		end
		shootAt(part)
		return true
	end
	local frames = math.clamp(math.floor(opt("RageShootFrames", 2)), 1, 5)
	if now - lastShot < shootCooldown() - frames * (dt or 0.016) then
		return false
	end
	pendingShot = { start = now, ammo = ammo, item = item }
	shootAt(part)
	return true
end

local function phaseReset()
	phase.phase = "void"
	phase.fired = 0
	phase.lingered = 0
	phase.confirm = nil
	phase.shielded = false
	phase.noSafe = false
end

local function phaseStep(part, now, dt, ready, swapping)
	local cd = shootCooldown()
	local left = math.max(0, cd - (now - lastShot))
	local reload = reloadRemaining()
	local wait = ready and left or math.max(left, reload or math.huge)
	local frames = math.clamp(math.floor(opt("RageShootFrames", 2)), 1, 5)
	local ammo = ammoAndItem()

	if phase.confirm then
		if ammo and phase.confirm.ammo and ammo < phase.confirm.ammo then
			phase.confirm = nil
		elseif now > phase.confirm.deadline then
			lastShot = now - cd
			phase.confirm = nil
		end
	end
	local hc = phase.hitCheck
	if hc then
		if hc.hum.Parent and hc.hum.Health < hc.hp then
			adaptArrive(true)
			phase.hitCheck = nil
		elseif now > hc.deadline then
			adaptArrive(false)
			phase.hitCheck = nil
		end
	end

	local arrive = arriveTime()
	if phase.phase ~= "void" and swapping then
		phase.phase = "void"
		hideSpot = nil
	end

	if phase.phase == "void" then
		if swapping then
			rageMode = "void"
		elseif now >= phase.nextAt and wait <= arrive then
			hop(part, true)
			local shielded = if hideSpot then false else shieldDir(part.Parent) ~= nil
			if shielded or safeOnlyBlocked() then
				rageMode, phase.shielded, phase.noSafe = "void", shielded, not shielded
			else
				phase.phase, phase.shielded, phase.noSafe = "arrive", false, false
				rageMode, attackTarget, arrivedFrames, attackStart = "attack", part, 0, now
			end
		else
			rageMode = "void"
		end
	end

	if phase.phase == "arrive" then
		attackTarget = part
		hop(part, false, true)
		if safeOnlyBlocked() then
			phase.phase, rageMode, phase.noSafe = "void", "void", true
		end
	end

	if phase.phase == "arrive" then
		local slack = (frames - 1) * (dt or 0.016)
		if arrivedFrames >= 1 and now - attackStart >= arrive and ready and left <= slack then
			phase.phase, phase.fired, lastShot = "fire", 0, now
			local ping = 0.08
			pcall(function()
				ping = LocalPlayer:GetNetworkPing()
			end)
			phase.confirm = { ammo = ammo, deadline = now + ping * 2 + 0.2 }
			local hum = part.Parent and part.Parent:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				phase.hitCheck = { hum = hum, hp = hum.Health, deadline = now + ping * 2 + 0.25 }
			end
		elseif now - attackStart > arrive + 0.08 then
			phase.phase, hideSpot, rageMode = "void", nil, "void"
			phase.nextAt = now + 0.1
		end
	end

	if phase.phase == "fire" then
		attackTarget = part
		shootAt(part)
		phase.fired += 1
		if phase.fired >= frames then
			phase.phase, phase.lingered = "linger", 0
		end
	elseif phase.phase == "linger" then
		phase.lingered += 1
		if phase.lingered >= opt("RageLinger", 1) then
			phase.phase, hideSpot, rageMode = "void", nil, "void"
			local jitter = opt("RageJitter", true) and opt("RageJitterMs", 40) / 1000 or 0
			phase.nextAt = now + rng:NextNumber(0, jitter)
		end
	end

	pcall(applyPose, false)
	return phase.phase
end

ctx.mobileCam = { state = {}, connections = {}, lookDelta = Vector2.zero }
do
	local function makeButton(parent, label, position, stateKey)
		local button = Instance.new("TextButton")
		button.Name = "Nebula_" .. stateKey
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = position
		button.Size = UDim2.fromOffset(52, 52)
		button.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
		button.BackgroundTransparency = 0.2
		button.BorderSizePixel = 0
		button.Text = label
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 20
		button.Font = Enum.Font.GothamBold
		button.AutoButtonColor = true
		button.Active = true
		button.Parent = parent
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				ctx.mobileCam.state[stateKey] = true
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				ctx.mobileCam.state[stateKey] = false
			end
		end)
		return button
	end

	ctx.mobileCam.start = function()
		if not ctx.isMobile() or ctx.mobileCam.gui then
			return
		end
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "NebulaMobileCamera"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 10000
		gui.Parent = playerGui

		local pad = Instance.new("Frame")
		pad.Name = "MovePad"
		pad.AnchorPoint = Vector2.new(0, 1)
		pad.Position = UDim2.new(0, 18, 1, -24)
		pad.Size = UDim2.fromOffset(164, 164)
		pad.BackgroundTransparency = 1
		pad.Parent = gui

		makeButton(pad, "W", UDim2.new(0.5, 0, 0.18, 0), "forward")
		makeButton(pad, "S", UDim2.new(0.5, 0, 0.82, 0), "back")
		makeButton(pad, "A", UDim2.new(0.18, 0, 0.5, 0), "left")
		makeButton(pad, "D", UDim2.new(0.82, 0, 0.5, 0), "right")

		local vertical = Instance.new("Frame")
		vertical.Name = "VerticalPad"
		vertical.AnchorPoint = Vector2.new(1, 1)
		vertical.Position = UDim2.new(1, -18, 1, -24)
		vertical.Size = UDim2.fromOffset(116, 58)
		vertical.BackgroundTransparency = 1
		vertical.Parent = gui
		makeButton(vertical, "+", UDim2.new(0.25, 0, 0.5, 0), "up")
		makeButton(vertical, "−", UDim2.new(0.75, 0, 0.5, 0), "down")

		ctx.mobileCam.gui = gui
		table.clear(ctx.mobileCam.state)
	end

	ctx.mobileCam.stop = function()
		if ctx.mobileCam.gui then
			ctx.mobileCam.gui:Destroy()
			ctx.mobileCam.gui = nil
		end
		table.clear(ctx.mobileCam.state)
		ctx.mobileCam.lookInput, ctx.mobileCam.lookLast, ctx.mobileCam.lookDelta = nil, nil, Vector2.zero
	end

	ctx.mobileCam.moveVector = function()
		local v = Vector3.zero
		if ctx.mobileCam.state.forward then v += Vector3.new(0, 0, -1) end
		if ctx.mobileCam.state.back then v += Vector3.new(0, 0, 1) end
		if ctx.mobileCam.state.left then v += Vector3.new(-1, 0, 0) end
		if ctx.mobileCam.state.right then v += Vector3.new(1, 0, 0) end
		return v
	end

	ctx.mobileCam.vertical = function()
		return (ctx.mobileCam.state.up and 1 or 0) - (ctx.mobileCam.state.down and 1 or 0)
	end

	ctx.mobileCam.consumeLookDelta = function()
		local delta = ctx.mobileCam.lookDelta
		ctx.mobileCam.lookDelta = Vector2.zero
		return delta
	end

	ctx.mobileCam.connections[#ctx.mobileCam.connections + 1] = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and ctx.mobileCam.gui and not ctx.menuOpen then
			local camera = Workspace.CurrentCamera
			local width = camera and camera.ViewportSize.X or 0
			local height = camera and camera.ViewportSize.Y or 0
			if input.Position.X >= width * 0.45 and input.Position.Y < height - 110 then
				ctx.mobileCam.lookInput = input
				ctx.mobileCam.lookLast = input.Position
			end
		end
	end)
	ctx.mobileCam.connections[#ctx.mobileCam.connections + 1] = UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and input == ctx.mobileCam.lookInput and ctx.mobileCam.lookLast then
			local current = input.Position
			ctx.mobileCam.lookDelta += current - ctx.mobileCam.lookLast
			ctx.mobileCam.lookLast = current
		end
	end)
	ctx.mobileCam.connections[#ctx.mobileCam.connections + 1] = UserInputService.InputEnded:Connect(function(input)
		if input == ctx.mobileCam.lookInput then
			ctx.mobileCam.lookInput, ctx.mobileCam.lookLast = nil, nil
		end
	end)
end

local rageCamOn, rageCamSavedType, rageCamSavedCF, rageCamYaw, rageCamPitch = false, nil, nil, 0, 0

local function wasdVector()
	local v = Vector3.zero
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		v += Vector3.new(0, 0, -1)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then
		v += Vector3.new(0, 0, 1)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		v += Vector3.new(-1, 0, 0)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		v += Vector3.new(1, 0, 0)
	end
	return v
end

local function rageCamStart()
	if rageCamOn or desyncOn() then
		return
	end
	rageCamOn = true
	ctx.mobileCam.start()
	pcall(function()
		local cam = Workspace.CurrentCamera
		rageCamSavedType, rageCamSavedCF = cam.CameraType, cam.CFrame
		local look = cam.CFrame.LookVector
		rageCamYaw = math.atan2(-look.X, -look.Z)
		rageCamPitch = math.asin(math.clamp(look.Y, -1, 1))
		if opt("RageHoldView", true) then
			cam.CameraType = Enum.CameraType.Scriptable
		end
	end)
	pcall(function()
		RunService:BindToRenderStep("\0NBRageCamera", Enum.RenderPriority.Camera.Value, function(dt)

			if not rageStartPos or not opt("RageHoldView", true) then
				return
			end
			dt = dt or 0.016
			local cam = Workspace.CurrentCamera
			local sens = opt("RageCamSens", 30) / 100
			local delta = ctx.isMobile() and ctx.mobileCam.consumeLookDelta() or UserInputService:GetMouseDelta()
			rageCamYaw -= delta.X * 0.004 * sens * 10
			rageCamPitch = math.clamp(rageCamPitch - delta.Y * 0.004 * sens * 10, math.rad(-88), math.rad(88))
			local rot = CFrame.Angles(0, rageCamYaw, 0) * CFrame.Angles(rageCamPitch, 0, 0)
			local move = wasdVector() + ctx.mobileCam.moveVector()
			local up = (UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0)
				- (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0) + ctx.mobileCam.vertical()
			local speed = opt("RageCamSpeed", 40)
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				speed *= 2.5
			end
			if move.Magnitude > 0 then
				rageStartPos += rot:VectorToWorldSpace(move) * speed * dt
			end
			if up ~= 0 then
				rageStartPos += Vector3.new(0, up, 0) * speed * dt
			end
			cam.CFrame = CFrame.new(rageStartPos) * rot
		end)
	end)
end

local function rageCamStop()
	if not rageCamOn then
		return
	end
	rageCamOn = false
	ctx.mobileCam.stop()
	pcall(function()
		RunService:UnbindFromRenderStep("\0NBRageCamera")
	end)
	pcall(function()
		local cam = Workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = rageCamSavedType or Enum.CameraType.Custom
			if rageCamSavedCF then
				cam.CFrame = rageCamSavedCF
			end
			if not cam.CameraSubject then
				local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					cam.CameraSubject = hum
				end
			end
		end
	end)
	rageCamSavedType, rageCamSavedCF = nil, nil
end

local rageCamRestoreType = nil
local function rageCamRestore()
	local cam = Workspace.CurrentCamera
	if ctx.rageActive and opt("RageHoldView", true) and not opt("RageDesync", true) then
		rageCamRestoreType = nil
		return
	end
	pcall(function()
		if cam.CameraType == Enum.CameraType.Scriptable then
			local t = rageCamRestoreType
			cam.CameraType = if t and t ~= Enum.CameraType.Scriptable then t else Enum.CameraType.Custom
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end)
	rageCamRestoreType = nil
end

local function rageStop()
	rageMode, attackDeadline, attackTarget, arrivedFrames, lastFired, attackItem, hideSpot = nil, 0, nil, 0, nil, nil, nil
	phaseReset()
	rageCamStop()
	ctx.rageActive = false
	noTargetSince = nil
	pcall(function()
		ctx.Fire.syncRate()
	end)
	if ctx.SILENT then
		ctx.SILENT.targetPart, ctx.SILENT.canShoot, ctx.SILENT.currentTarget = nil, false, nil
	end
	local root = getRoot()
	if desyncSavedCF then
		if root then
			pcall(function()
				root.CFrame = desyncSavedCF
			end)
		end
		desyncSavedCF, desyncSavedVel, rageStartCF = nil, nil, nil
	elseif desyncOn() then
		rageStartCF = nil
	end
	if rageStartCF and root then
		pcall(function()
			root.CFrame = rageStartCF
			root.AssemblyLinearVelocity = Vector3.zero
		end)
	end
	rageStartCF, rageStartPos, rageStatus = nil, nil, "off"
end
ctx.rageStop = rageStop
ctx.rageNote = function()
	return rageStatus
end

local function clearSilent()
	if ctx.SILENT then
		ctx.SILENT.targetPart, ctx.SILENT.canShoot, ctx.SILENT.currentTarget = nil, false, nil
	end
end

local function engage(root)
	rageStartCF = root.CFrame
	rageStartPos, rageSpin = root.Position, 0
	ctx.rageActive = true
	rageCamStart()
end

ctx.rapid = { hide = false, untilAt = 0, fresh = true }
function ctx.rapidGap()
	local r = math.clamp(opt("FireRate", 100), 0, 100) / 100
	local ok, cd = pcall(function()
		return ctx.fighter().EquippedItem.Info.ShootCooldown
	end)
	local base = ok and type(cd) == "number" and cd > 0 and cd or 0.12
	return 0.0005 + base * (1 - r)
end

function ctx.rapidTick(target, voidOn, name, dt)
	local R = ctx.rapid
	local now = os.clock()
	rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
	if voidOn and opt("RageVoidHide", true) then
		if now >= R.untilAt then
			R.hide = not R.hide
			R.untilAt = now + (R.hide and opt("RageHideTime", 0.25) or opt("RageAttackWindow", 0.15))
			if not R.hide then
				R.fresh = true
			end
		end
	else
		R.hide = false
	end
	local item
	pcall(function()
		item = ctx.fighter().EquippedItem
	end)
	local equipping = false
	pcall(function()
		equipping = item ~= nil and item:IsEquipping() == true
	end)
	local swapping = equipping or (ctx.equipBusy and ctx.equipBusy())
	local function park(msg)
		rageMode = voidOn and "void" or nil
		if rageMode then
			attackTarget = nil
			hideSpot = nil
			applyPose(true)
		end
		rageStatus = voidOn and msg .. " - in the void" or msg
	end
	if R.hide then
		return park("hiding")
	end
	if swapping then
		return park("swapping weapon")
	end
	if not readyToFire() then
		return park("reloading")
	end
	hop(target, R.fresh)
	R.fresh = false
	if not hideSpot and (shieldDir(target.Parent) ~= nil or safeOnlyBlocked()) then
		R.fresh = true
		return park(("%s: shield / no safe spot"):format(name))
	end
	if rageMode ~= "attack" or attackTarget ~= target then
		arrivedFrames, attackStart = 0, now
	end
	rageMode, attackTarget = "attack", target
	applyPose(true)
	if now - lastShot >= (opt("FullAuto", false) and 0.0005 or ctx.rapidGap()) then
		lastShot = now
		for _ = 1, math.clamp(math.floor(opt("RageShootFrames", 2)), 1, 5) do
			shootAt(target)
		end
	end
	rageStatus = ("shooting %s"):format(name)
end

local function rageTick(dt)
	dt = dt or 0.016
	if not opt("RageOn", false) then
		rageStarted = false
		if rageStartPos then
			rageStop()
		end
		return
	end

	local blockedBy = ctx.rageBlocked and ctx.rageBlocked()
	if blockedBy then
		rageStarted = false
		if rageStartPos then
			rageStop()
		end
		rageStatus = blockedBy
		return
	end
	if ctx.keyBound("RageKey") and not keyHeld("RageKey") then
		rageStarted = false
		if rageStartPos then
			rageStop()
		end
		local bind = cfg.RageKey
		local key = type(bind) == "table" and bind.Key or "?"
		rageStatus = "hold " .. (tostring(key):gsub("^Enum%.KeyCode%.", "")) .. " to run"
		return
	end
	if ctx.counterOn and ctx.counterOn() and ctx.counterStop then
		pcall(ctx.counterStop, true)
	end
	if not rageStarted then
		rageStarted = true
		if opt("RageAutoEquip", true) and ctx.equipSlot then
			ctx.equipSlot(ctx.rageSlot())
		end
	end
	pcall(autoSwap)

	local root = getRoot()
	if not root then
		if rageStartPos then
			rageStop()
		end
		rageStatus = "no character"
		return
	end

	local target, voidOn = pickTarget(), opt("RageVoid", true)
	if not target then
		if voidOn then
			noTargetSince = nil
			if not rageStartPos then
				engage(root)
			end
			clearSilent()
			rageMode, attackDeadline, hideSpot = "void", 0, nil
			phaseReset()
			pcall(applyPose, false)
			rageStatus = "nobody in range - in the void"
			return
		end
		rageMode = nil
		if rageStartPos then
			noTargetSince = noTargetSince or os.clock()
			if os.clock() - noTargetSince > 0.5 then
				rageStop()
				rageStatus = "nobody left"
				return
			end
			if not desyncOn() then
				pcall(function()
					root.AssemblyLinearVelocity = Vector3.zero
				end)
			end
			rageStatus = "holding, nobody in range"
			return
		end
		rageStatus = "nobody in range"
		return
	end

	noTargetSince = nil
	if not rageStartPos then
		engage(root)
		pcall(function()
			ctx.Fire.syncRate()
		end)
	end
	if ctx.SILENT then
		ctx.SILENT.targetPart = target
		ctx.SILENT.canShoot = true
		ctx.SILENT.currentTarget = ctx.getPlayerFromPart and ctx.getPlayerFromPart(target) or nil
	end
	local name = (target.Parent and target.Parent.Name or "target"):sub(1, 14)

	local myHp, topHp = leadHide()
	if holdingUtility() or myHp then
		hideSpot, attackTarget = nil, nil
		phaseReset()
		clearSilent()
		rageMode = voidOn and "void" or nil
		pcall(applyPose, false)
		local msg = myHp and ("ahead %d vs %d HP - securing the round"):format(math.floor(myHp), math.floor(topHp)) or "holding a utility"
		rageStatus = voidOn and msg .. " - in the void" or msg
		return
	end

	do
		local held
		pcall(function()
			held = ctx.fighter().EquippedItem
		end)
		local isMelee = held ~= nil and ctx.isMeleeItem(held)
		ctx.meleeNow = isMelee
		local modes = cfg.RageModes or {}
		if (isMelee and not ctx.meleeAllowed(held)) or (not isMelee and held ~= nil and modes.Gun == false and not holdingUtility()) then
			rageMode, hideSpot = voidOn and "void" or nil, nil
			pcall(applyPose, false)
			rageStatus = "attack mode off for this weapon"
			return
		end
		if isMelee then
			local now = os.clock()
			local equipping = false
			pcall(function()
				equipping = held:IsEquipping() == true
			end)
			if equipping or (ctx.equipBusy and ctx.equipBusy()) then
				rageMode, hideSpot = voidOn and "void" or nil, nil
				pcall(applyPose, false)
				rageStatus = "swapping weapon"
				return
			end
			rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
			if attackTarget ~= target or rageMode ~= "attack" then
				attackStart, arrivedFrames = now, 0
			end
			hideSpot = nil
			rageMode, attackTarget = "attack", target
			applyPose(true)
			if now - lastShot >= (opt("FullAuto", false) and 0.0005 or ctx.rapidGap()) then
				lastShot = now
				fire(nil)
			end
			rageStatus = ("%s %s"):format(opt("AlwaysBackstab", true) and "backstabbing" or "meleeing", name)
			return
		end
	end

	if opt("RageRapid", true) then
		return ctx.rapidTick(target, voidOn, name, dt)
	end

	if voidOn then
		local now = os.clock()
		rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
		local ready = readyToFire()
		local cdOk = now - lastShot >= shootCooldown() and cooldownElapsed()
		local item
		pcall(function()
			item = ctx.fighter and ctx.fighter().EquippedItem
		end)
		local equipping = false
		pcall(function()
			equipping = item ~= nil and item:IsEquipping() == true
		end)
		local busy = equipping or ctx.equipBusy and ctx.equipBusy()
		local swapping = busy or rageMode == "attack" and attackItem ~= nil and item ~= attackItem
		local kicia = opt("RageKiciaFire", true)
		local arrive = arriveTime()
		local reload = kicia and not ready and reloadRemaining() or nil
		local reloadSoon = reload ~= nil and reload <= arrive
		local between = opt("RageVoidMode", "Between every shot") == "Between every shot" and not opt("FullAuto", false)

		if kicia and between then
			local ph = phaseStep(target, now, dt, ready, swapping)
			if ph == "void" then
				rageStatus = swapping and "swapping weapon - in the void"
					or phase.shielded and ("%s has a shield up - waiting in the void"):format(name)
					or phase.noSafe and "no safe spot (melee in reach) - waiting in the void"
					or ("in the void, next shot in %.2fs (arrive %dms)"):format(math.max(0, shootCooldown() - (now - lastShot)), math.floor(arriveTime() * 1000))
			elseif ph == "arrive" then
				rageStatus = ("arriving at %s%s"):format(name, hideSpot and "" or " (above)")
			else
				rageStatus = ("shooting %s"):format(name)
			end
			return
		end

		if phase.phase ~= "void" then
			phaseReset()
		end
		local wantShot = rageMode ~= "attack" and (ready or reloadSoon)
		if wantShot and (cdOk or kicia) and not swapping then
			hop(target, true)
		end
		local blocked = rageMode ~= "attack" and not hideSpot and (shieldDir(target.Parent) ~= nil or safeOnlyBlocked())
		if wantShot and (cdOk or kicia) and not swapping and not blocked then
			rageMode, attackTarget, arrivedFrames, attackItem, lastFired, attackStart = "attack", target, 0, item, nil, now
			attackDeadline = now + arrive * 2 + opt("RageAttackWindow", 1)
		end
		if rageMode == "attack" then
			hop(target, false)
			if safeOnlyBlocked() then
				rageMode, lastFired, attackItem = "void", nil, nil
			end
		end
		if rageMode == "attack" then
			attackTarget = target
			pcall(applyPose, false)
			if arrivedFrames >= 1 and now - attackStart >= arrive and ready then
				if kicia then
					if kiciaFire(target, now, dt) then
						lastFired = now
					end
				elseif cdOk then
					lastShot = now
					fire(target)
					lastFired = now
				end
			end
			local left = shootCooldown() - (now - lastShot)
			local done = between and lastFired and now - lastFired >= arrive and left > arrive
			if not between and lastFired then
				attackDeadline = now + 5
			end
			local bail = (between and not ready or magEmpty()) and not reloadSoon
			if done or bail or swapping or now >= attackDeadline then
				rageMode, lastFired, attackItem, hideSpot = "void", nil, nil, nil
				pcall(applyPose, false)
			end
			rageStatus = ("shooting %s"):format(name)
		else
			rageMode = "void"
			pcall(applyPose, false)
			rageStatus = swapping and "swapping weapon - in the void"
				or ready and ("in the void, next shot in %.2fs"):format(math.max(0, shootCooldown() - (now - lastShot)))
				or "reloading - in the void"
		end
		return
	end

	local prevMode = rageMode
	rageMode = nil
	if desyncOn() then
		local now = os.clock()
		rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
		if not readyToFire() then
			rageStatus = "reloading - with you on the ground"
			return
		end
		if attackTarget ~= target or prevMode ~= "attack" then
			attackStart, arrivedFrames = now, 0
			hop(target, true)
		else
			hop(target, false)
		end
		if safeOnlyBlocked() then
			rageStatus = "no safe spot - not attacking"
			return
		end
		rageMode, attackTarget = "attack", target
		if arrivedFrames >= 1 and now - attackStart >= arriveTime() then
			if opt("RageKiciaFire", true) then
				kiciaFire(target, now, dt)
			elseif now - lastShot >= shootCooldown() and cooldownElapsed() then
				lastShot = now
				fire(target)
			end
		end
		rageStatus = ("over %s, %dst up (desync)"):format(name, math.floor(opt("RageHeight", 12)))
		return
	end
	if os.clock() - lastShot >= shootCooldown() and cooldownElapsed() and readyToFire() then
		lastShot = os.clock()
		fire(target)
	end
	if not readyToFire() then
		pcall(function()
			root.CFrame = rageStartCF
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		rageStatus = "reloading - back on the ground"
		return
	end
	rageSpin = (rageSpin + math.rad(opt("RageSpinSpeed", 360)) * dt) % (math.pi * 2)
	local pos = target.Position + Vector3.new(0, opt("RageHeight", 12), 0)
	pcall(function()
		root.CFrame = CFrame.new(pos) * CFrame.Angles(0, rageSpin, 0)
		root.AssemblyLinearVelocity = Vector3.zero
	end)
	rageStatus = ("over %s, %dst up"):format(name, math.floor(opt("RageHeight", 12)))
end

local ctrRunning = false
local ctrStatus = "off"
local ctrMode = nil
local ctrStartedAt = 0
local ctrStartCF, ctrStartCF2 = nil, nil
local ctrVoidPhase = 1
local ctrPhaseAt = 0
local ctrHopAt = 0
local ctrLegitArmBase = 0
local ctrEnemyCount = 0
local ctrTarget = nil
local ctrTargetKind = "waiting"
local legitStayAt, legitStayOn = 0, false
local botStayAt, botStayOn = 0, false
local autoshoot = { hooked = false, running = false, fighter = nil }

local tracks = {}

local function sanePos(p)
	return p.Y > -5000 and math.abs(p.X) < 1e5 and math.abs(p.Y) < 1e5 and math.abs(p.Z) < 1e5
end
local function seedCentre(plr)
	local t = tracks[plr]
	if not t then
		t = { normalAt = os.clock() }
		tracks[plr] = t
	end
	if t.centre then
		return t
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and sanePos(root.Position) then
		t.centre = root.Position
	end
	return t
end

local function underMap(pos)
	return pos.Y < -5000
end

local function classifyPlayer(plr, now)
	if type(plr) == "table" and plr.IsZombie then
		return "Legit"
	end
	local t = seedCentre(plr)
	if not t.centre then
		return "waiting"
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return "unknown"
	end
	local d = root.Position - t.centre
	if math.abs(d.X) > 250 or math.abs(d.Y) > 250 or math.abs(d.Z) > 250 then
		t.status = "RAGEBOT"
		t.normalAt = now
	elseif t.status ~= "Legit" then
		if now - t.normalAt >= 0.6 then
			t.status = "Legit"
		end
	else
		t.normalAt = now
	end
	return t.status
end

local function classifyAll(now)
	local teamCheck, deadCheck = opt("CtrTeamCheck", true), opt("CtrDeadCheck", true)
	local legits, bots, count = {}, {}, 0
	for _, plr in ipairs(ctx.targets() or {}) do
		if plr ~= LocalPlayer and ctx.isEnemy(plr, teamCheck) and ctx.isAlive(plr, deadCheck) then
			local char = plr.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and not underMap(root.Position) and not (ctx.skipProtected and ctx.skipProtected(char)) then
				count += 1
				local kind = classifyPlayer(plr, now)
				if kind == "Legit" then
					legits[#legits + 1] = plr
				elseif kind == "RAGEBOT" then
					bots[#bots + 1] = plr
				end
			end
		end
	end
	return legits, bots, count
end

local function pickLegit(list)
	local n = #list
	if n == 0 then
		return nil, 0
	end
	if n > math.floor(opt("CtrMaxLegits", 1)) then
		return nil, n
	end
	if n == 1 then
		return list[1], n
	end
	local prio = opt("CtrPriority", "Lowest health")
	if prio == "Random" then
		return list[math.random(1, n)], n
	end
	if prio == "A to Z" or prio == "Z to A" then
		local az, best = prio == "A to Z", list[1]
		for i = 2, n do
			local a, b = list[i].Name:lower(), best.Name:lower()
			if (az and a < b) or (not az and a > b) then
				best = list[i]
			end
		end
		return best, n
	end
	local lowest, best = math.huge, nil
	for i = 1, n do
		local hum = list[i].Character and list[i].Character:FindFirstChildOfClass("Humanoid")
		local hp = hum and hum.Health or math.huge
		if hp < lowest then
			lowest, best = hp, list[i]
		end
	end
	return best or list[1], n
end

local function park(root)
	root.CFrame = CFrame.new(root.Position.X, 10000, root.Position.Z) * CFrame.Angles(-math.pi / 2, 0, 0)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function noclipChar(char)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.CanCollide then
			ctx.noCollide(d)
		end
	end
end

local function ueEngage(now, dt, target, isLegit)
	local root = getHRP()
	local char = getCharacter()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return
	end
	noclipChar(char)
	pcall(function()
		hum.PlatformStand = true
		hum.WalkSpeed = 0
	end)

	if target then
		local tRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		if tRoot then
			local stay = (isLegit and opt("CtrLegitStay", 35) or opt("CtrBotStay", 35)) / 100
			local gap = (isLegit and opt("CtrLegitGap", 50) or opt("CtrBotGap", 50)) / 100
			local lead = isLegit and opt("CtrLegitLead", 6) or opt("CtrBotLead", 6)
			local at, on
			if isLegit then
				at, on = legitStayAt, legitStayOn
			else
				at, on = botStayAt, botStayOn
			end
			if on then
				if now - at >= stay then
					pcall(park, root)
					on, at = false, now
				end
			elseif now - at >= gap then
				on, at = true, now
			end
			if isLegit then
				legitStayOn, legitStayAt = on, at
			else
				botStayOn, botStayAt = on, at
			end
			if on then
				local pos = tRoot.Position
				local vel = tRoot.AssemblyLinearVelocity
				if vel.Magnitude > 0.5 then
					pos += vel.Unit * lead
				end
				if underMap(pos) then
					pcall(park, root)
					ctrStatus = "target went under the map"
					return
				end
				pcall(function()
					root.CFrame = CFrame.new(pos + Vector3.new(0, 0, 1), pos + tRoot.CFrame.LookVector) * CFrame.Angles(-math.pi / 2, 0, 0)
					root.AssemblyLinearVelocity = Vector3.zero
				end)
				ctrStatus = ("on %s"):format(target.Name:sub(1, 14))
				return
			end
			pcall(park, root)
			ctrStatus = ("waiting on %s"):format(target.Name:sub(1, 14))
			return
		end
	end

	local elapsed = now - ctrPhaseAt
	if ctrVoidPhase == 1 then
		if elapsed >= 15 then
			ctrVoidPhase, ctrPhaseAt = 2, now
		else
			pcall(function()
				root.AssemblyLinearVelocity = Vector3.new(0, opt("CtrVoidSpeed", 3000), 0)
			end)
			if now - ctrHopAt >= 10 then
				ctrHopAt = now
				pcall(function()
					root.CFrame = CFrame.new(root.Position + Vector3.new(math.random(-2500, 2500), math.random(500, 1200), math.random(-2500, 2500))) * CFrame.Angles(-math.pi / 2, 0, 0)
				end)
			end
		end
	else
		local floorY = root.Position.Y - 1000
		if target and tracks[target] and tracks[target].centre then
			floorY = tracks[target].centre.Y
		end
		local y = root.Position.Y
		pcall(function()
			root.CFrame = CFrame.new(root.Position.X, y - (y - floorY) * 0.5, root.Position.Z) * CFrame.Angles(-math.pi / 2, 0, 0)
		end)
		ctrVoidPhase, ctrPhaseAt, ctrHopAt = 1, now, now
	end
	ctrStatus = "in the void"
end

local meleeAt = 0
local function meleeTick(now)
	if not opt("CtrMelee", true) then
		return
	end
	if now - meleeAt < opt("CtrMeleeEvery", 30) / 100 then
		return
	end
	meleeAt = now
	if ctx.equipSlot and ctx.isEquipped then
		if not ctx.isEquipped(3) then
			ctx.equipSlot(3)
		end
		return
	end
	if ctx.menuOpen then
		return
	end
	task.spawn(function()
		keyTap(3)
	end)
end

local function autoshootTick()
	if not autoshoot.running then
		return
	end
	local fighter = autoshoot.fighter
	if not fighter then
		fighter = ctx.fighter and ctx.fighter()
		if not fighter then
			return
		end
		autoshoot.fighter = fighter
	end
	if not fighter.EquippedItem then
		return
	end
	local ok = withIdentity2(function()
		fighter:Input("StartShooting")
	end)
	if not ok then
		autoshoot.fighter = nil
	end
end

local function counterBase(root)
	if typeof(ctx.counterBase) == "Vector3" then
		return ctx.counterBase
	end
	if LocalPlayer.RespawnLocation then
		return LocalPlayer.RespawnLocation.Position
	end
	local spawn = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then
		return spawn.Position
	end
	return root and root.Position or Vector3.new(0, 10, 0)
end

local function ksTiming()
	local cycle = math.max(opt("CtrKiciaCycleMs", 50), 5) / 1000
	return cycle, math.min(opt("CtrKiciaFlyMs", 25) / 1000, cycle * 0.95)
end

local solix = { last = nil, list = {}, spawn = nil }
local function solixBuild(spawn)
	solix.spawn = spawn
	solix.list = {}
	local blk = ctx.rageBlockers and ctx.rageBlockers()
	local params = blk and blk.params
	if not params then
		return
	end
	local depth, radius, r = opt("CtrKiciaDepth", 6), opt("CtrKiciaRadius", 30), Random.new()
	for _ = 1, 60 do
		if #solix.list >= 16 then
			break
		end
		local ang, dist = r:NextNumber(0, math.pi * 2), r:NextNumber(4, math.max(radius, 5))
		local from = spawn + Vector3.new(math.cos(ang) * dist, 8, math.sin(ang) * dist)
		local ok, hit = pcall(function()
			return Workspace:Raycast(from, Vector3.new(0, -30, 0), params)
		end)
		if ok and hit and hit.Normal.Y > 0.7 then
			local pos = hit.Position - Vector3.new(0, depth, 0)
			if not ctx.rageSpotSafe or ctx.rageSpotSafe(pos) then
				solix.list[#solix.list + 1] = pos
			end
		end
	end
end

local function stopSpot(spawn)
	local kicia = spawn - Vector3.new(0, opt("CtrKiciaDepth", 6), 0)
	if ctrMode ~= "Solix counter" then
		return kicia
	end
	if solix.spawn ~= spawn then
		solixBuild(spawn)
	end
	local n = #solix.list
	if n == 0 then
		return kicia
	end
	local i = math.random(1, n)
	if n > 1 and i == solix.last then
		i = i % n + 1
	end
	solix.last = i
	return solix.list[i]
end

local ks = { t0 = 0, boostAt = 0, fly = Vector3.zero, spawn = Vector3.zero, stopIdx = nil, stop = nil }
local function ksInit(root, now)
	ks.t0 = now
	ks.boostAt = now
	ks.fly = root.Position
	ks.spawn = counterBase(root)
	ks.stopIdx = nil
	ks.stop = nil
	local char = getCharacter()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.AutoRotate = false
	end
end

local function ksTick(dt)
	if not ctrRunning or (ctrMode ~= "Kicia counter" and ctrMode ~= "Solix counter") then
		return
	end
	local root = getHRP()
	if not root then
		return
	end
	local now = os.clock()
	local t = now - ks.t0
	local cycle, fly = ksTiming()
	local flying = t % cycle < fly
	if now >= ks.boostAt then
		if flying then
			ks.fly = ks.fly + Vector3.new(0, opt("CtrKiciaBoost", 100000), 0)
		end
		ks.boostAt = now + opt("CtrKiciaBoostMs", 600) / 1000
	end
	if flying then
		local zig = math.cos(t * opt("CtrKiciaZigFreq", 8)) * opt("CtrKiciaZigAmp", 400) * dt
		ks.fly = ks.fly + Vector3.new(zig, opt("CtrKiciaFlySpeed", 15000) * dt, 0)
		root.CFrame = CFrame.new(ks.fly) * CFrame.Angles(-math.pi / 2, 0, 0)
	else
		local idx = math.floor(t / cycle)
		if idx ~= ks.stopIdx or not ks.stop then
			ks.stopIdx, ks.stop = idx, stopSpot(ks.spawn)
		end
		root.CFrame = CFrame.new(ks.stop) * CFrame.Angles(math.pi / 2, 0, 0)
	end
	root.AssemblyLinearVelocity = Vector3.zero
end

local function ksStatus()
	local root = getHRP()
	local y = root and root.Position.Y or 0
	ctrStatus = ("height %s"):format(y >= 1e6 and ("%.1fM"):format(y / 1e6) or ("%d"):format(y))
end

local ctrCamOn, ctrCamSavedType, ctrCamCF = false, nil, nil
local ctrCamRot = { pitch = 0, yaw = 0 }
local function ctrCamStart()
	if ctrCamOn then
		return
	end
	ctrCamOn = true
	ctx.mobileCam.start()
	pcall(function()
		local cam = Workspace.CurrentCamera
		ctrCamSavedType = cam.CameraType
		ctrCamCF = ctrCamCF or cam.CFrame
		local pitch, yaw = cam.CFrame:ToOrientation()
		ctrCamRot.pitch, ctrCamRot.yaw = pitch, yaw
		cam.CameraType = Enum.CameraType.Scriptable
	end)
	pcall(function()
		RunService:BindToRenderStep("\0NBCounterCam", Enum.RenderPriority.Camera.Value + 10, function(dt)
			if not ctrCamCF then
				return
			end
			dt = dt or 0.016
			local cam = Workspace.CurrentCamera
			if not ctx.isMobile() then
				if ctx.menuOpen then
					if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
						UserInputService.MouseBehavior = Enum.MouseBehavior.Default
					end
				else
					if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
						UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
					end
					local delta = UserInputService:GetMouseDelta()
					local sens = 0.004 * opt("CtrCamSens", 1)
					ctrCamRot.yaw -= delta.X * sens
					ctrCamRot.pitch = math.clamp(ctrCamRot.pitch - delta.Y * sens, -1.55, 1.55)
				end
			elseif not ctx.menuOpen then
				local delta = ctx.mobileCam.consumeLookDelta()
				local sens = 0.004 * opt("CtrCamSens", 1)
				ctrCamRot.yaw -= delta.X * sens
				ctrCamRot.pitch = math.clamp(ctrCamRot.pitch - delta.Y * sens, -1.55, 1.55)
			end
			local rot = CFrame.fromOrientation(ctrCamRot.pitch, ctrCamRot.yaw, 0)
			local K = Enum.KeyCode
			local move = Vector3.zero
			if not ctx.menuOpen then
				move += ctx.mobileCam.moveVector()
				if UserInputService:IsKeyDown(K.W) or UserInputService:IsKeyDown(K.Z) then
					move += Vector3.new(0, 0, -1)
				end
				if UserInputService:IsKeyDown(K.S) then
					move += Vector3.new(0, 0, 1)
				end
				if UserInputService:IsKeyDown(K.A) or UserInputService:IsKeyDown(K.Q) then
					move += Vector3.new(-1, 0, 0)
				end
				if UserInputService:IsKeyDown(K.D) then
					move += Vector3.new(1, 0, 0)
				end
			end
			local dir = move.Magnitude > 0 and rot:VectorToWorldSpace(move.Unit) or Vector3.zero
			if not ctx.menuOpen then
				if UserInputService:IsKeyDown(K.Space) then
					dir += Vector3.yAxis
				end
				if UserInputService:IsKeyDown(K.LeftControl) then
					dir -= Vector3.yAxis
				end
				dir += Vector3.yAxis * ctx.mobileCam.vertical()
			end
			local pos = ctrCamCF.Position
			if dir.Magnitude > 0 then
				local speed = opt("CtrCamSpeed", 50)
				if UserInputService:IsKeyDown(K.LeftShift) then
					speed *= 3
				end
				pos += dir.Unit * speed * dt
			end
			ctrCamCF = CFrame.new(pos) * rot
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			cam.CFrame = ctrCamCF
		end)
	end)
end

local function ctrCamStop()
	if not ctrCamOn then
		return
	end
	ctrCamOn = false
	ctx.mobileCam.stop()
	pcall(function()
		RunService:UnbindFromRenderStep("\0NBCounterCam")
	end)
	pcall(function()
		local cam = Workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = ctrCamSavedType or Enum.CameraType.Custom
			local char = getCharacter()
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end)
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end)
	ctrCamCF = nil
end

local hudTitle, hudTarget, hudLine
local function hudEnsure()
	if hudTitle or typeof(Drawing) ~= "table" then
		return hudTitle ~= nil
	end
	local function mk(size)
		local t = Drawing.new("Text")
		t.Size = size
		t.Center = true
		t.Outline = true
		t.Font = 2
		t.Visible = false
		return t
	end
	hudTitle, hudTarget, hudLine = mk(24), mk(18), mk(18)
	return true
end
local function hudTick()
	if not hudEnsure() then
		return
	end
	if not (ctrRunning and opt("CtrHud", true)) then
		hudTitle.Visible, hudTarget.Visible, hudLine.Visible = false, false, false
		return
	end
	local cam = Workspace.CurrentCamera
	local now = os.clock()
	local ph = now * 1.5 % 4
	local colour
	if ph < 1 then
		colour = Color3.fromRGB(140, 0, 255):Lerp(Color3.fromRGB(0, 120, 255), ph)
	elseif ph < 2 then
		colour = Color3.fromRGB(0, 120, 255):Lerp(Color3.fromRGB(255, 255, 255), ph - 1)
	elseif ph < 3 then
		colour = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(15, 15, 15), ph - 2)
	else
		colour = Color3.fromRGB(15, 15, 15):Lerp(Color3.fromRGB(140, 0, 255), ph - 3)
	end
	local tag = ctrMode == "Kicia counter" and "KICIA" or ctrMode == "Solix counter" and "SOLIX" or "UE"
	hudTitle.Text = ("NEBULA COUNTER [%s]"):format(tag)
	hudTitle.Position = Vector2.new(cam.ViewportSize.X / 2, 125)
	hudTitle.Color = colour
	hudTitle.Visible = true
	local t = ctrTarget
	if t and t.Parent ~= nil then
		hudTarget.Text = ("Target: %s  |  %s  |  Enemies: %d"):format(tostring(t.DisplayName or t.Name), ctrTargetKind, ctrEnemyCount)
		hudTarget.Color = ctrTargetKind == "Legit" and Color3.new(0.2, 1, 0.2) or Color3.new(1, 0.35, 0.35)
		hudTarget.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y - 150)
		hudTarget.Visible = true
	else
		hudTarget.Visible = false
	end
	if t then
		hudLine.Text = ("attempt to hit %s"):format(tostring(t.DisplayName or t.Name))
	else
		hudLine.Text = "counter" .. ("."):rep(math.floor(now * 2.5 % 3) + 1)
	end
	hudLine.Color = colour
	hudLine.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y - 120)
	hudLine.Visible = true
end

local marker = { hl = nil, bb = nil, txt = nil }
local function markersOff()
	if marker.hl then
		marker.hl.Enabled = false
	end
	if marker.bb then
		marker.bb.Enabled = false
	end
end
local function markersTick()
	local char, root = getCharacter(), getHRP()
	if not (char and root and opt("CtrMarker", true)) then
		markersOff()
		return
	end
	if not (marker.hl and marker.hl.Parent) then
		local hl = Instance.new("Highlight")
		hl.Name = "\0"
		hl.FillColor = Color3.fromRGB(150, 60, 255)
		hl.FillTransparency = 0.45
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = Workspace.CurrentCamera
		marker.hl = hl
	end
	if not (marker.bb and marker.bb.Parent) then
		local bb = Instance.new("BillboardGui")
		bb.Name = "\0"
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.ResetOnSpawn = false
		bb.Size = UDim2.fromOffset(160, 36)
		bb.StudsOffset = Vector3.new(0, 4, 0)
		local txt = Instance.new("TextLabel")
		txt.BackgroundTransparency = 1
		txt.Size = UDim2.fromScale(1, 1)
		txt.Font = Enum.Font.GothamBold
		txt.TextSize = 15
		txt.TextColor3 = Color3.fromRGB(235, 215, 255)
		txt.TextStrokeTransparency = 0
		txt.Parent = bb
		bb.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		marker.bb, marker.txt = bb, txt
	end
	if marker.hl.Adornee ~= char then
		marker.hl.Adornee = char
	end
	if marker.bb.Adornee ~= root then
		marker.bb.Adornee = root
	end
	marker.hl.Enabled, marker.bb.Enabled = true, true
	local d = (Workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
	marker.txt.Text = d < 10000 and ("YOU  %d"):format(d) or d < 1e6 and ("YOU  %.1fk"):format(d / 1000) or ("YOU  %.1fM"):format(d / 1e6)
end

local function counterStop(keepPos)
	if not ctrRunning then
		return
	end
	ctrRunning = false
	autoshoot.running = false
	ctrCamStop()
	local char = getCharacter()
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum.PlatformStand = false
				hum.WalkSpeed = 16
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
		end
		if not opt("NoclipOn", false) then
			ctx.restoreCollide()
		end
		local cf = keepPos and (ctrStartCF or ctrStartCF2) or (ctrStartCF2 or ctrStartCF)
		if cf then
			local _, yaw = cf:ToOrientation()
			pcall(function()
				char:PivotTo(CFrame.new(cf.Position) * CFrame.fromOrientation(0, yaw, 0))
			end)
		end
		if hum then
			pcall(function()
				hum.AutoRotate = true
			end)
		end
		local root = getHRP()
		if root then
			pcall(function()
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end)
		end
	end
	ctrStartCF, ctrStartCF2, ctrMode, legitStayOn, botStayOn = nil, nil, nil, false, false
	markersOff()
	ctrStatus = "off"
end
ctx.counterStop = counterStop
ctx.counterOn = function()
	return ctrRunning
end
ctx.counterTarget = function()
	return ctrRunning and ctrTarget or nil
end

local function counterTick(dt)
	pcall(hudTick)
	local now = os.clock()
	local on = opt("CtrOn", false)
	local ragePaused = ctx.rageActive or (ctx.rageWanted and ctx.rageWanted())
	if on and ragePaused then
		if ctrRunning then
			counterStop(true)
		end
		ctrStatus = "paused - ragebot is on"
		ctx.say(ctx.ui.CounterStatus, ctrStatus)
		return
	end
	if not on then
		if ctrRunning then
			counterStop()
		end
		ctx.say(ctx.ui.CounterStatus, "off")
		return
	end

	local blockedBy = ctx.counterBlocked and ctx.counterBlocked()
	if blockedBy then
		if ctrRunning then
			counterStop()
		end
		ctrStatus = blockedBy
		ctx.say(ctx.ui.CounterStatus, blockedBy)
		return
	end
	local mode = opt("CtrMode", "ue counter")
	if ctrRunning and ctrMode and mode ~= ctrMode then
		ctrStatus = ("restart to switch to %s"):format(mode)
		ctx.say(ctx.ui.CounterStatus, ctrStatus)
		mode = ctrMode
	end
	local root = getHRP()
	if not root then
		ctx.say(ctx.ui.CounterStatus, "no character")
		return
	end
	if not ctrRunning then
		ctrRunning, ctrMode, ctrStartedAt = true, mode, now
		ctrStartCF = root.CFrame
		ctrStartCF2, ctrVoidPhase, ctrPhaseAt, ctrHopAt = root.CFrame, 1, now, now
		if ctrMode == "Kicia counter" or ctrMode == "Solix counter" then
			ksInit(root, now)
		end
		autoshoot.running = opt("CtrAutoShoot", true)
		ctrCamStart()
		if ctrMode == "ue counter" then
			pcall(noclipChar, root.Parent)
		end
	end
	if not ragePaused then
		if autoshoot.running then
			pcall(autoshootTick)
		end
		pcall(meleeTick, now)
	end
	if ctrMode == "Kicia counter" or ctrMode == "Solix counter" then
		pcall(ksStatus)
	else
		local legits, bots, count = classifyAll(now)
		local delay, base = opt("CtrLegitDelay", 3), math.max(ctrStartedAt, ctrLegitArmBase)
		local armed = delay <= 0 or now - base >= delay
		ctrEnemyCount = count
		local target, isLegit = nil, false
		if opt("CtrLegits", true) and armed then
			local pick, n = pickLegit(legits)
			if pick then
				target, isLegit = pick, true
			elseif n > math.floor(opt("CtrMaxLegits", 1)) then
				ctrStatus = ("%d legits, over the cap"):format(n)
			end
		end
		if not target and opt("CtrBots", true) and #bots > 0 then
			target, isLegit = bots[1], false
		end
		ctrTarget = target
		ctrTargetKind = target and (isLegit and "Legit" or "RAGEBOT") or "waiting"
		pcall(ueEngage, now, dt, target, isLegit)
		if not armed and ctrStatus == "in the void" then
			ctrStatus = ("legits arm in %.1fs"):format(delay - (now - base))
		end
		if count == 0 then
			ctrStatus = "nobody in the server"
		end
	end
	pcall(markersTick)
	ctx.say(ctx.ui.CounterStatus, ("%s - %s"):format(ctrMode or "?", ctrStatus))
end

local function watchPlayer(plr)
	plr.CharacterAdded:Connect(function(char)
		spawnAt[plr] = os.clock()
		tracks[plr] = nil
		task.defer(function()
			local root = char:WaitForChild("HumanoidRootPart", 5)
			if root then
				task.wait(0.1)
				seedCentre(plr)
			end
		end)
	end)
	plr.CharacterRemoving:Connect(function()
		protectedCache[plr.Character] = nil
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do
	watchPlayer(plr)
end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(plr)
	spawnAt[plr], tracks[plr], enemyCacheAt[plr], enemyCacheVal[plr] = nil, nil, nil, nil
end)

local connections = {}

connections[#connections + 1] = RunService.Heartbeat:Connect(function(dt)
	ctx.playerList = Players:GetPlayers()
	pcall(rageTick, dt)
	pcall(applyPose, true)
	pcall(counterTick, dt)
	pcall(ksTick, dt)
	ctx.say(ctx.ui.RageStatus, rageStatus)
end)

connections[#connections + 1] = RunService.RenderStepped:Connect(function()
	if ctx.rageActive and desyncOn() and desyncSavedCF then
		local root = getRoot()
		if root then
			root.CFrame = desyncSavedCF
			root.AssemblyLinearVelocity = desyncSavedVel or Vector3.zero
		end
		rageCamRestore()
	end
end)

local api = {
	cfg = cfg,
	ctx = ctx,
	rageStop = rageStop,
	counterStop = counterStop,
	status = function()
		return rageStatus, ctrStatus
	end,
	unload = function()
		cfg.RageOn, cfg.CtrOn = false, false
		pcall(rageStop)
		pcall(counterStop)
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		for _, c in ipairs(ctx.mobileCam.connections) do
			c:Disconnect()
		end
		ctx.mobileCam.stop()
		if hudTitle then
			hudTitle:Remove()
			hudTarget:Remove()
			hudLine:Remove()
		end
		if marker.hl then
			marker.hl:Destroy()
		end
		if marker.bb then
			marker.bb:Destroy()
		end
	end,
}
if getgenv then
	getgenv().NebulaRC = api
end

local function buildUI()
	local Repo = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/main/"
	local Library = loadstring(game:HttpGet(Repo .. "Library.lua"))()
	local ThemeManager = loadstring(game:HttpGet(Repo .. "addons/ThemeManager.lua"))()
	local SaveManager = loadstring(game:HttpGet(Repo .. "addons/SaveManager.lua"))()
	local Options, Toggles = Library.Options, Library.Toggles

	Library.ShowToggleFrameInKeybinds = true
	Library.ShowCustomCursor = true
	Library.NotifySide = "Right"

	local Window = Library:CreateWindow({
		Title = "Nebula  |  Ragebot",
		Center = true,
		AutoShow = true,
		Resizable = true,
		ShowCustomCursor = true,
		NotifySide = "Right",
		TabPadding = 8,
		MenuFadeTime = 0.2,
	})

	local Tabs = {
		Ragebot = Window:AddTab("Ragebot"),
		Priority = Window:AddTab("Priority"),
		Weapons = Window:AddTab("Weapons"),
		Position = Window:AddTab("Position"),
		Safety = Window:AddTab("Safety"),
		["UI Settings"] = Window:AddTab("UI Settings"),
	}

	local function tog(box, idx, text, key, tip)
		local t = box:AddToggle(idx, { Text = text, Default = cfg[key] and true or false, Tooltip = tip })
		Toggles[idx]:OnChanged(function()
			cfg[key] = Toggles[idx].Value
		end)
		return t
	end
	local function sld(box, idx, text, key, min, max, round, suffix, tip)
		box:AddSlider(idx, {
			Text = text, Default = cfg[key], Min = min, Max = max, Rounding = round,
			Suffix = suffix or "", Tooltip = tip,
		})
		Options[idx]:OnChanged(function()
			cfg[key] = Options[idx].Value
		end)
	end
	local function ddl(box, idx, text, key, values, tip)
		box:AddDropdown(idx, { Text = text, Values = values, Default = cfg[key], Multi = false, Tooltip = tip })
		Options[idx]:OnChanged(function()
			cfg[key] = Options[idx].Value
		end)
	end

	local rb = Tabs.Ragebot:AddLeftGroupbox("Ragebot")
	tog(rb, "RageOn", "Ragebot", "RageOn", "Master switch"):AddKeyPicker("RageKeybind", {
		Default = "None", SyncToggleState = true, Mode = "Toggle", Text = "Ragebot", NoUI = false,
	})
	tog(rb, "RageVoid", "Void spam", "RageVoid", "Park the real body in the void between shots")
	tog(rb, "RageVoidHide", "Void hide", "RageVoidHide", "Off = idle/reloading in place instead of the void")
	sld(rb, "RageAttackWindow", "Void attack (s)", "RageAttackWindow", 0.05, 1.00, 2, " s", "Rapid-fire time out of the void before it hides again (see hide duration)")
	sld(rb, "RageHideTime", "Void hide duration", "RageHideTime", 0.05, 2, 2, " s", "How long it stays hidden between attack windows")
	sld(rb, "RageShootFrames", "Shoot attempts", "RageShootFrames", 1, 5, 0, "", "Max attempts per attack (5 max)")
	local StatusLabel = rb:AddLabel("status: off", true)

	local rm = Tabs.Ragebot:AddRightGroupbox("Attack mode")
	rm:AddDropdown("RageModes", {
		Text = "Attack mode", Values = { "Gun", "Knife", "Melee" }, Default = 1, Multi = true,
		Tooltip = "Which weapon classes the ragebot may attack with",
	})
	Options.RageModes:SetValue({ Gun = true, Knife = true, Melee = true })
	Options.RageModes:OnChanged(function()
		local v = {}
		for k, on in pairs(Options.RageModes.Value) do
			v[k] = on and true or nil
		end
		cfg.RageModes = v
	end)
	ddl(rm, "RageWeapon", "Preferred weapon", "RageWeapon", { "Primary", "Secondary", "Melee" }, "Equipped first when the ragebot starts")
	tog(rm, "RageAutoEquip", "Auto equip preferred", "RageAutoEquip")

	local rs = Tabs.Ragebot:AddRightGroupbox("Settings")
	tog(rs, "RageAutoSwap", "Swap when weapon empty", "RageAutoSwap", "Primary > secondary > melee, else reload")

	local sr = Tabs.Ragebot:AddRightGroupbox("Secure the round")
	tog(sr, "RageLeadHide", "Secure the round", "RageLeadHide", "ON: when your HP is ahead of every enemy you stop attacking and sit in the void. OFF: always attack.")
	sld(sr, "RageLeadMargin", "Lead margin", "RageLeadMargin", 0, 100, 0, " HP", "How many HP ahead before it starts securing")

	local pr = Tabs.Priority:AddLeftGroupbox("Priority")
	tog(pr, "RageAutoPriority", "Auto prioritize", "RageAutoPriority", "On: flagged targets first, else nearest. Off: use the order below")
	tog(pr, "RagePriorityNotify", "Send notification", "RagePriorityNotify", "Toast whenever the target changes")
	ddl(pr, "RagePriority", "Manual order (auto off)", "RagePriority", { "Nearest", "Lowest health", "Random", "A to Z", "Z to A" })

	local ps = Tabs.Priority:AddRightGroupbox("Auto priority setting")
	ps:AddDropdown("RagePrioSet", {
		Text = "Prioritize", Values = { "Attackers", "Voided player" }, Default = 1, Multi = true,
		Tooltip = "Attackers: enemies aiming at you with a clear line. Voided player: enemies parked far out of the map.",
	})
	Options.RagePrioSet:SetValue({ Attackers = true, ["Voided player"] = true })
	Options.RagePrioSet:OnChanged(function()
		local v = Options.RagePrioSet.Value
		cfg.RagePrioAttackers = v.Attackers and true or false
		cfg.RagePrioVoided = v["Voided player"] and true or false
	end)

	local wp = Tabs.Weapons:AddLeftGroupbox("Weapons")
	tog(wp, "NoSpread", "No spread", "NoSpread", "Sends the aim ray with no random cone")
	tog(wp, "FullAuto", "Full auto", "FullAuto", "Keep attacking and firing until the mag is empty")
	tog(wp, "AlwaysBackstab", "Always backstab", "AlwaysBackstab", "Melee: strike from behind the target")
	sld(wp, "FireRate", "Fire rate", "FireRate", 0, 100, 0, "", "100 = shoots every frame, lower = slower")

	local pa = Tabs.Position:AddLeftGroupbox("Attack position")
	sld(pa, "RageHeight", "Attack height", "RageHeight", 0, 50, 0, " st")
	sld(pa, "RageSpinSpeed", "Spin speed", "RageSpinSpeed", 0, 1440, 0, " deg/s")
	sld(pa, "RageHopMs", "Hide-spot refresh rate", "RageHopMs", 0, 3000, 0, " ms")

	local ph = Tabs.Position:AddLeftGroupbox("Hide spots")
	tog(ph, "RageSmart", "Smart hide spots", "RageSmart", "Score cover near the target")
	tog(ph, "RageSafeOnly", "Safe spots only", "RageSafeOnly")
	tog(ph, "RageWalls", "Wall cover", "RageWalls")
	sld(ph, "RageSpotMin", "Min distance", "RageSpotMin", 1, 30, 0, " st")
	sld(ph, "RageSpotMax", "Max distance", "RageSpotMax", 2, 60, 0, " st")
	sld(ph, "SafeMaxSize", "Cover size (max part)", "SafeMaxSize", 1, 100, 0, " st")
	sld(ph, "SafeMinCover", "Coverage", "SafeMinCover", 0, 100, 0, " %")

	local pd = Tabs.Position:AddRightGroupbox("Desync & camera")
	tog(pd, "RageDesync", "Desync", "RageDesync", "Real body stays put locally; the replicated body sits in the pose")
	tog(pd, "RageHoldView", "Hold camera view", "RageHoldView")
	sld(pd, "RageCamSpeed", "Camera speed", "RageCamSpeed", 1, 200, 0)
	sld(pd, "RageCamSens", "Camera sensitivity", "RageCamSens", 1, 100, 0)

	local sh = Tabs.Safety:AddLeftGroupbox("Shields & melee")
	tog(sh, "RageAvoidShield", "Avoid riot shields", "RageAvoidShield")
	sld(sh, "RageShieldAngle", "Shield front angle", "RageShieldAngle", 0, 180, 0, " deg")
	sld(sh, "RageBackShieldAngle", "Shield back angle", "RageBackShieldAngle", 0, 180, 0, " deg")
	tog(sh, "RageMeleeSafe", "Avoid melee threats", "RageMeleeSafe")
	sld(sh, "RageMeleeDist", "Melee threat distance", "RageMeleeDist", 1, 50, 0, " st")

	local ck = Tabs.Safety:AddRightGroupbox("Checks")
	tog(ck, "SilentTeamCheck", "Team check", "SilentTeamCheck")
	tog(ck, "SilentDeadCheck", "Dead check", "SilentDeadCheck")
	ddl(ck, "SilentTargetPart", "Target part", "SilentTargetPart", { "Head", "Body" })
	tog(ck, "SkipProtected", "Skip protected players", "SkipProtected")

	local alive = true
	local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")
	MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
	MenuGroup:AddButton("Unload", function()
		Library:Unload()
	end)
	Library.ToggleKeybind = Options.MenuKeybind
	Library:OnUnload(function()
		alive = false
		pcall(api.unload)
	end)

	ThemeManager:SetLibrary(Library)
	SaveManager:SetLibrary(Library)
	SaveManager:IgnoreThemeSettings()
	SaveManager:SetIgnoreIndexes({ "MenuKeybind", "RageOn", "RageKeybind" })
	ThemeManager:SetFolder("NebulaRage")
	SaveManager:SetFolder("NebulaRage/rivals")
	SaveManager:BuildConfigSection(Tabs["UI Settings"])
	ThemeManager:ApplyToTab(Tabs["UI Settings"])
	SaveManager:LoadAutoloadConfig()

	local function glass()
		Library.FontColor = Color3.fromRGB(235, 242, 255)
		Library.MainColor = Color3.fromRGB(22, 30, 48)
		Library.BackgroundColor = Color3.fromRGB(12, 17, 30)
		Library.AccentColor = Color3.fromRGB(120, 190, 255)
		Library.OutlineColor = Color3.fromRGB(70, 92, 130)
		pcall(function()
			Library:UpdateColorsUsingRegistry()
		end)
		for _, e in ipairs(Library.Registry) do
			local inst, props = e.Instance, e.Properties
			if inst and inst.Parent and props and inst:IsA("GuiObject") then
				if props.BackgroundColor3 == "MainColor" then
					inst.BackgroundTransparency = 0.42
				elseif props.BackgroundColor3 == "BackgroundColor" then
					inst.BackgroundTransparency = 0.55
				end
			end
		end
	end
	glass()
	task.delay(0.5, glass)

	task.spawn(function()
		while alive do
			ctx.menuOpen = Library.Toggled == true
			local r = api.status()
			pcall(function()
				StatusLabel:SetText("status: " .. tostring(r))
			end)
			task.wait(0.25)
		end
	end)

	Library:Notify("Nebula rage loaded", 3)
	return Library
end

local okUI, uiErr = pcall(buildUI)
if not okUI then
	warn("[nebula_rc] UI failed: " .. tostring(uiErr))
end

return api
