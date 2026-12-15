if game.PlaceId ~= 75616037906915 then
	game:GetService("Players").LocalPlayer:Kick("ไม่ใช่แมพนี้นะ งื้อๆ")
	return
end

local genv = (getgenv and getgenv() or _G) :: any
if genv.__PR_AUTOFARM then
	pcall(function() genv.__PR_AUTOFARM.Destroy() end)
end

--------------------------------------------------------------------
-- Services
--------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Enemies = workspace:WaitForChild("Enemies", 15)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local QuestRemote: any = Remotes and Remotes:FindFirstChild("QuestRequest")

--------------------------------------------------------------------
-- Config / ตั้งค่าชื่อ hub + พื้นหลัง + ระบบสิทธิ์/แอดมิน
--------------------------------------------------------------------
local Config = {
	HubName = "kaimook exe",
	ScriptTitle = "kaimook exe - Auto Farm",

	-- ใส่ลิงก์รูปตรง (http/https), ลิงก์ Pinterest, rbxassetid:// หรือเลข ID รูปของ Roblox
	-- หมายเหตุ: ลิงก์หน้าเว็บ create.roblox.com/store/asset/... ใช้ตรงไม่ได้ ต้องใช้ rbxassetid:// หรือลิงก์ไฟล์รูปโดยตรง
	BackgroundSource = "rbxassetid://6023426923",
	FallbackAssetId = "rbxassetid://6023426923",
	BackgroundTransparency = 0.08,
	OverlayTransparency = 0.35,

	-- ระบบเช็คเวลา 3 วัน + Admin Panel (ต้องเชื่อม Backend/API กลางสำหรับข้อมูลข้ามเครื่อง)
	ApiBaseUrl = "https://YOUR-API-ENDPOINT.example.com",
	TrialDays = 3,
	KickMessage = "อ้อนแอดมินสิ ;-;",
	AdminNames = {
		["Epic_6gKUm"] = true,
		["aoyuiop_yui"] = true,
	} :: { [string]: boolean },
	HeartbeatInterval = 15,
	AdminRefreshInterval = 5,

	AttackHeight = 8,
	MinAttackHeight = 2,
	MaxAttackHeight = 25,
	QuestRefresh = 1,
	FruitScanDelay = 0.1,
	SwapTool = true,
	Burst = 2,
	SwapEvery = 1,
	AttackDelay = 0,
	SaberBossName = "Saber Expert",
	SaberBossSpawn = Vector3.new(-1484, 23, -86),
	AutoDiscover = false,
	MissingTimeout = 25,
	ProbeInterval = 15,
	SecondaryRadius = 300,
	BlacklistTime = 60,
	DefaultSlot = 1,
	AntiFall = true,
}

local function isAdmin(): boolean
	return Config.AdminNames[LocalPlayer.Name] == true
end

local function getAvatarUrl(userId: number): string
	return string.format(
		"https://www.roblox.com/headshot-thumbnail/image?userId=%d&width=150&height=150&format=png",
		userId
	)
end

local function formatRemaining(secondsLeft: number): string
	if secondsLeft <= 0 then
		return "หมดเวลาแล้ว"
	end
	local total = math.floor(secondsLeft)
	local days = math.floor(total / 86400)
	local hours = math.floor((total % 86400) / 3600)
	local mins = math.floor((total % 3600) / 60)
	local secs = total % 60
	if days > 0 then
		return string.format("%dd %02dh %02dm %02ds", days, hours, mins, secs)
	end
	return string.format("%02dh %02dm %02ds", hours, mins, secs)
end

local function apiRequest(method: string, path: string, bodyTable: any?): (boolean, any)
	if string.find(Config.ApiBaseUrl, "YOUR%-API%-ENDPOINT", 1, false) then
		return false, "no_api"
	end
	local url = Config.ApiBaseUrl .. path
	local encoded = bodyTable and HttpService:JSONEncode(bodyTable) or nil

	local ok, res = pcall(function()
		local reqFn = (syn and syn.request) or (http and http.request) or request
		if reqFn then
			return reqFn({
				Url = url,
				Method = method,
				Headers = {
					["Content-Type"] = "application/json",
					["X-Player-Id"] = tostring(LocalPlayer.UserId),
					["X-Player-Name"] = LocalPlayer.Name,
				},
				Body = encoded,
			})
		elseif method == "GET" then
			return { StatusCode = 200, Body = game:HttpGet(url) }
		else
			return { StatusCode = 200, Body = HttpService:PostAsync(url, encoded or "{}", Enum.HttpContentType.ApplicationJson) }
		end
	end)

	if not ok or typeof(res) ~= "table" then
		return false, res
	end
	local code = tonumber(res.StatusCode) or 200
	if code < 200 or code >= 300 then
		return false, "HTTP " .. tostring(code)
	end
	if typeof(res.Body) == "string" and res.Body ~= "" then
		local decOk, decoded = pcall(function() return HttpService:JSONDecode(res.Body) end)
		return true, decOk and decoded or res.Body
	end
	return true, nil
end

--------------------------------------------------------------------
-- Config / ข้อมูลเกาะและมอน (รวม FishmanQuest 1, 2, 3)
--------------------------------------------------------------------
type Mob = {
	Name: string,
	Level: number,
	Boss: boolean,
	Number: number,
	Spawn: Vector3,
}
type Island = { Quest: string?, Mobs: { Mob } }

local function V(x: number, y: number, z: number)
	return Vector3.new(x, y, z)
end

local Islands: { Island } = {
	{ Quest = "BanditQuest1", Mobs = {
		{ Name = "Bandit", Level = 5, Boss = false, Number = 1, Spawn = V(1205, 17, 1579) },
	} },
	{ Quest = "JungleQuest", Mobs = {
		{ Name = "Monkey", Level = 14, Boss = false, Number = 1, Spawn = V(-1365, 14, 156) },
		{ Name = "Gorilla", Level = 20, Boss = false, Number = 2, Spawn = V(-1262, 9, -536) },
		{ Name = "The Gorilla King", Level = 25, Boss = true, Number = 3, Spawn = V(-1089, 6, -489) },
	} },
	{ Quest = "BuggyQuest1", Mobs = {
		{ Name = "Pirate", Level = 35, Boss = false, Number = 1, Spawn = V(-1137, 6, 3941) },
		{ Name = "Brute", Level = 45, Boss = false, Number = 2, Spawn = V(-1086, 14, 4235) },
		{ Name = "Bobby", Level = 55, Boss = true, Number = 3, Spawn = V(-1133, 31, 4105) },
	} },
	{ Quest = "DesertQuest", Mobs = {
		{ Name = "Desert Bandit", Level = 60, Boss = false, Number = 1, Spawn = V(932, 5, 4485) },
		{ Name = "Desert Officer", Level = 70, Boss = false, Number = 2, Spawn = V(1632, 6, 4369) },
	} },
	{ Quest = "SnowQuest", Mobs = {
		{ Name = "Snow Bandit", Level = 90, Boss = false, Number = 1, Spawn = V(1368, 86, -1394) },
		{ Name = "Snowman", Level = 100, Boss = false, Number = 2, Spawn = V(1160, 104, -1507) },
		{ Name = "Yeti", Level = 110, Boss = true, Number = 3, Spawn = V(1118, 105, -1390) },
	} },
	{ Quest = "MarineQuest2", Mobs = {
		{ Name = "Chief Petty Officer", Level = 120, Boss = false, Number = 1, Spawn = V(-4823, 20, 4282) },
	} },
	{ Quest = "SkyQuest", Mobs = {
		{ Name = "Sky Bandit", Level = 150, Boss = false, Number = 1, Spawn = V(-5002, 277, -2860) },
		{ Name = "Dark Master", Level = 175, Boss = false, Number = 2, Spawn = V(-5171, 387, -2243) },
	} },
	{ Quest = "ImpelQuest", Mobs = {
		{ Name = "Warden", Level = 220, Boss = true, Number = 1, Spawn = V(5261, 3, 968) },
		{ Name = "Chief Warden", Level = 230, Boss = true, Number = 2, Spawn = V(5208, 3, 814) },
		{ Name = "Swan", Level = 240, Boss = true, Number = 3, Spawn = V(5048, 3, 691) },
	} },
	{ Quest = "ColosseumQuest", Mobs = {
		{ Name = "Toga Warrior", Level = 250, Boss = false, Number = 1, Spawn = V(-1953, 6, -2750) },
		{ Name = "Gladiator", Level = 275, Boss = false, Number = 2, Spawn = V(-1302, 6, -3224) },
	} },
	{ Quest = "MagmaQuest", Mobs = {
		{ Name = "Military Soldier", Level = 300, Boss = false, Number = 1, Spawn = V(-5490, 7, 8441) },
		{ Name = "Military Spy", Level = 325, Boss = false, Number = 2, Spawn = V(-5837, 76, 8800) },
		{ Name = "Magma Admiral", Level = 350, Boss = true, Number = 3, Spawn = V(-5522, 17, 8754) },
	} },
	{ Quest = "FishmanQuest", Mobs = {
		{ Name = "Fishman Raider", Level = 375, Boss = false, Number = 1, Spawn = V(-10560, 331, -8460) },
		{ Name = "Fishman Captain", Level = 400, Boss = false, Number = 2, Spawn = V(-10994, 331, -8940) },
		{ Name = "Fishman Lord", Level = 425, Boss = true, Number = 3, Spawn = V(-10620, 331, -9080) },
	} },
	{ Quest = "SkyExp1Quest", Mobs = {
		{ Name = "God's Guard", Level = 450, Boss = false, Number = 1, Spawn = V(-4721, 842, -1985) },
		{ Name = "Shanda", Level = 475, Boss = false, Number = 2, Spawn = V(-7684, 5544, -499) },
		{ Name = "Wysper", Level = 500, Boss = true, Number = 3, Spawn = V(-7920, 5545, -713) },
	} },
	{ Quest = "SkyExp2Quest", Mobs = {
		{ Name = "Royal Squad", Level = 525, Boss = false, Number = 1, Spawn = V(-7686, 5606, -1471) },
		{ Name = "Royal Soldier", Level = 550, Boss = false, Number = 2, Spawn = V(-7825, 5606, -2028) },
		{ Name = "Thunder God", Level = 575, Boss = true, Number = 3, Spawn = V(-7779, 5607, -2422) },
	} },
	{ Quest = "FountainQuest", Mobs = {
		{ Name = "Galley Pirate", Level = 625, Boss = false, Number = 1, Spawn = V(5620, 37, 3943) },
		{ Name = "Galley Captain", Level = 650, Boss = false, Number = 2, Spawn = V(5722, 46, 4855) },
		{ Name = "Cyborg", Level = 675, Boss = true, Number = 3, Spawn = V(6217, 7, 3990) },
	} },
}

--------------------------------------------------------------------
-- บันทึกการตั้งค่าแยกต่อไอดี (ค่าเริ่มต้น = ปิดหมดทุกอย่าง)
--------------------------------------------------------------------
type SavedSettings = {
	Enabled: boolean,
	AutoFruit: boolean,
	AutoQuest: boolean,
	AutoFarm: boolean,
	WaterWalk: boolean,
	AutoSaber: boolean,
	AntiFall: boolean,
	Burst: number,
	AttackHeight: number,
	SelectedTool: string,
	TrialExpireAt: number?,
}

local SAVE_DIR = "PR_AutoFarm_Configs"
local BG_DIR = SAVE_DIR .. "/backgrounds"
local SAVE_FILE = SAVE_DIR .. "/user_" .. tostring(LocalPlayer.UserId) .. ".json"
genv.__PR_SAVED_CONFIGS = genv.__PR_SAVED_CONFIGS or {}

local function defaultSettings(): SavedSettings
	return {
		Enabled = false,
		AutoFruit = false,
		AutoQuest = false,
		AutoFarm = false,
		WaterWalk = false,
		AutoSaber = false,
		AntiFall = false,
		Burst = 1,
		AttackHeight = 6,
		SelectedTool = "",
		TrialExpireAt = nil,
	}
end

local function loadSettings(): SavedSettings
	local base = defaultSettings()
	local raw: string? = nil

	pcall(function()
		if isfile and readfile and isfile(SAVE_FILE) then
			raw = readfile(SAVE_FILE)
		end
	end)

	if not raw and genv.__PR_SAVED_CONFIGS[LocalPlayer.UserId] then
		local mem = genv.__PR_SAVED_CONFIGS[LocalPlayer.UserId]
		for k, v in pairs(mem) do
			(base :: any)[k] = v
		end
		return base
	end

	if raw then
		local ok, decoded = pcall(function() return HttpService:JSONDecode(raw :: string) end)
		if ok and typeof(decoded) == "table" then
			for k, v in pairs(decoded) do
				if (base :: any)[k] ~= nil and typeof((base :: any)[k]) == typeof(v) then
					(base :: any)[k] = v
				end
			end
		end
	end
	return base
end

local saved = loadSettings()
Config.Burst = saved.Burst
Config.AntiFall = saved.AntiFall
Config.AttackHeight = math.clamp(saved.AttackHeight, Config.MinAttackHeight, Config.MaxAttackHeight)

local State = {
	Enabled = saved.Enabled,
	AutoFruit = saved.AutoFruit,
	AutoQuest = saved.AutoQuest,
	AutoFarm = saved.AutoFarm,
	WaterWalk = saved.WaterWalk,
	AutoSaber = saved.AutoSaber,
	SelectedTool = saved.SelectedTool,
	TrialExpireAt = saved.TrialExpireAt,
	Status = saved.Enabled and "กำลังทำงาน" or "ปิดอยู่",
	Target = nil :: Mob?,
	TargetIsland = nil :: Island?,
	FruitBusy = false,
	ActiveQuestKey = "",
	LastQuestTime = 0,
	QuestBusy = false,
	HoldPosition = nil :: Vector3?,
}

local function saveSettings()
	local payload: SavedSettings = {
		Enabled = State.Enabled,
		AutoFruit = State.AutoFruit,
		AutoQuest = State.AutoQuest,
		AutoFarm = State.AutoFarm,
		WaterWalk = State.WaterWalk,
		AutoSaber = State.AutoSaber,
		AntiFall = Config.AntiFall,
		Burst = Config.Burst,
		AttackHeight = Config.AttackHeight,
		SelectedTool = State.SelectedTool,
		TrialExpireAt = State.TrialExpireAt,
	}
	genv.__PR_SAVED_CONFIGS[LocalPlayer.UserId] = table.clone(payload)
	pcall(function()
		if writefile then
			if makefolder then
				if not isfolder or not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
				if not isfolder or not isfolder(BG_DIR) then makefolder(BG_DIR) end
			end
			writefile(SAVE_FILE, HttpService:JSONEncode(payload))
		end
	end)
end

local connections: { RBXScriptConnection } = {}
local alive = true

--------------------------------------------------------------------
-- ระบบเช็คเวลา 3 วันนับต่อเนื่อง (ออฟไลน์)
--------------------------------------------------------------------
local function ensureTrialAndCheck(): boolean
	if isAdmin() then
		return true
	end
	if typeof(State.TrialExpireAt) ~= "number" then
		State.TrialExpireAt = os.time() + (Config.TrialDays * 86400)
		saveSettings()
	end
	local exp = State.TrialExpireAt :: number
	if os.time() >= exp then
		alive = false
		State.Enabled = false
		pcall(function()
			LocalPlayer:Kick(Config.KickMessage)
		end)
		return false
	end
	return true
end

if not ensureTrialAndCheck() then
	return
end

--------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------
local function getChar(): (Model?, BasePart?, Humanoid?)
	local ch = LocalPlayer.Character
	if not ch then return nil, nil, nil end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hrp and hrp:IsA("BasePart") and hum and hum.Health > 0 then
		return ch, hrp, hum
	end
	return nil, nil, nil
end

local function getLevel(): number
	local v = LocalPlayer:FindFirstChild("Level")
	if v and v:IsA("IntValue") then return v.Value end
	local d = LocalPlayer:FindFirstChild("Data")
	local l = d and d:FindFirstChild("Level")
	if l and l:IsA("IntValue") then return l.Value end
	return 1
end

local function setStatus(s: string)
	State.Status = s
end

--------------------------------------------------------------------
-- ระบบล็อกตัวไม่ให้ร่วงตกแมพ/ตายตอนมอนตายหรือเปลี่ยนเป้า
--------------------------------------------------------------------
local anchorPart = Instance.new("Part")
anchorPart.Name = "PR_AntiFallAnchor"
anchorPart.Size = Vector3.new(12, 1, 12)
anchorPart.Anchored = true
anchorPart.CanCollide = true
anchorPart.Transparency = 1
anchorPart.CanQuery = false
anchorPart.CanTouch = false

local function updateAntiFall()
	local ch, hrp, hum = getChar()
	if not ch or not hrp or not hum or not State.Enabled or not Config.AntiFall then
		anchorPart.Parent = nil
		State.HoldPosition = nil
		return
	end

	local vel = hrp.AssemblyLinearVelocity
	if vel.Y < -2 then
		hrp.AssemblyLinearVelocity = Vector3.new(vel.X * 0.2, 0, vel.Z * 0.2)
	end

	local hasActiveEnemy = false
	if State.AutoFarm and not State.FruitBusy then
		local cur = rawget(_G, "__PR_CUR_ENEMY") :: Model?
		if cur and cur.Parent then
			local eh = cur:FindFirstChildOfClass("Humanoid")
			local er = cur:FindFirstChild("HumanoidRootPart")
			if eh and eh.Health > 0 and er and er:IsA("BasePart") then
				hasActiveEnemy = true
			end
		end
	end

	if not hasActiveEnemy and not State.FruitBusy then
		if not State.HoldPosition then
			State.HoldPosition = hrp.Position
		end
		local hold = State.HoldPosition
		if hold.Y < 2 then
			hold = Vector3.new(hold.X, 12, hold.Z)
			State.HoldPosition = hold
		end
		anchorPart.CFrame = CFrame.new(hold.X, hold.Y - 3.6, hold.Z)
		anchorPart.Parent = workspace
		if (hrp.Position - hold).Magnitude > 1.5 then
			hrp.CFrame = CFrame.new(hold)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	else
		State.HoldPosition = nil
		anchorPart.Parent = nil
	end
end

--------------------------------------------------------------------
-- เลือกเป้าหมายหลักแบบยึดตัวเดิมเป็นหลัก + ลดระดับเมื่อบอสไม่เกิด
--------------------------------------------------------------------
local function allMobsSorted(): { { Mob: Mob, Island: Island } }
	local list = {}
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			if m.Name ~= Config.SaberBossName then
				table.insert(list, { Mob = m, Island = isl })
			end
		end
	end
	table.sort(list, function(a, b) return a.Mob.Level < b.Mob.Level end)
	return list
end

local SortedMobs = allMobsSorted()
local Blacklist: { [string]: number } = {}
local missingSince: { [string]: number } = {}

local Discovered: Island = { Quest = nil, Mobs = {} }
table.insert(Islands, Discovered)

local function findMobByName(name: string): Mob?
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			if m.Name == name then return m end
		end
	end
	return nil
end

local function scanWorld()
	local found: { [string]: { pos: Vector3, lv: number, boss: boolean } } = {}
	local function consider(label: string, pos: Vector3?)
		if not pos then return end
		local name, lv = string.match(label, "^(.-)%s*%[Lv%.%s*(%d+)%]")
		if name and lv then
			found[name] = { pos = pos, lv = tonumber(lv) :: number, boss = string.find(label, "%[Boss%]") ~= nil }
		end
	end
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local es = wo and wo:FindFirstChild("EnemySpawns")
	if es then
		for _, d in ipairs(es:GetDescendants()) do
			if d:IsA("BasePart") then consider(d.Name, d.Position) end
		end
	end
	if Enemies then
		for _, e in ipairs(Enemies:GetChildren()) do
			local lbl = e:GetAttribute("SpawnPartName")
			if typeof(lbl) == "string" and e:IsA("Model") then consider(lbl, e:GetPivot().Position) end
		end
	end
	local added = false
	for name, info in pairs(found) do
		local m = findMobByName(name)
		if m then
			if (m.Spawn - info.pos).Magnitude > 5 then m.Spawn = info.pos end
		elseif Config.AutoDiscover then
			table.insert(Discovered.Mobs, { Name = name, Level = info.lv, Boss = info.boss, Number = 0, Spawn = info.pos })
			added = true
		end
	end
	if added then SortedMobs = allMobsSorted() end
end

local function findAliveEnemy(name: string): Model?
	if not Enemies then return nil end
	local _, hrp = getChar()
	local best: Model? = nil
	local bestD = math.huge
	for _, e in ipairs(Enemies:GetChildren()) do
		if e:IsA("Model") and e:GetAttribute("SpawnName") == name then
			local eh = e:FindFirstChildOfClass("Humanoid")
			local er = e:FindFirstChild("HumanoidRootPart")
			if eh and er and eh.Health > 0 and er:IsA("BasePart") then
				local d = hrp and (er.Position - hrp.Position).Magnitude or 0
				if d < bestD then bestD = d; best = e end
			end
		end
	end
	return best
end

local bossCache: { [string]: { alive: boolean, t: number } } = {}
local lastProbe = 0
local function bossAlive(mob: Mob): boolean
	if findAliveEnemy(mob.Name) then
		bossCache[mob.Name] = { alive = true, t = os.clock() }
		return true
	end
	local c = bossCache[mob.Name]
	if c and os.clock() - c.t < 45 then return c.alive end
	if os.clock() - lastProbe < Config.ProbeInterval then
		return c ~= nil and c.alive
	end
	lastProbe = os.clock()

	setStatus("เช็คบอส " .. mob.Name .. " ...")
	local okStream = pcall(function() LocalPlayer:RequestStreamAroundAsync(mob.Spawn, 3) end)
	if not okStream then
		local _, hrp = getChar()
		if hrp then
			hrp.CFrame = CFrame.new(mob.Spawn + Vector3.new(0, 25, 0))
			State.HoldPosition = hrp.Position
			task.wait(1.2)
		end
	else
		task.wait(0.3)
	end
	local isAlive = findAliveEnemy(mob.Name) ~= nil
	bossCache[mob.Name] = { alive = isAlive, t = os.clock() }
	return isAlive
end

local function pickTarget(): (Mob?, Island?)
	local lv = getLevel()

	if State.Target and State.TargetIsland then
		local curMob = State.Target
		local bl = Blacklist[curMob.Name]
		local notBlacklisted = not bl or os.clock() >= bl
		if notBlacklisted and curMob.Level <= lv then
			local higherAvailable = false
			for _, e in ipairs(SortedMobs) do
				if e.Mob.Level > curMob.Level and e.Mob.Level <= lv then
					local eBl = Blacklist[e.Mob.Name]
					if not (eBl and os.clock() < eBl) then
						if not e.Mob.Boss or bossAlive(e.Mob) then
							higherAvailable = true
							break
						end
					end
				end
			end
			if not higherAvailable then
				if curMob.Boss and not bossAlive(curMob) then
					local lowerInIsland: { Mob } = {}
					for _, m in ipairs(State.TargetIsland.Mobs) do
						if m.Number < curMob.Number and m.Level <= lv then
							table.insert(lowerInIsland, m)
						end
					end
					table.sort(lowerInIsland, function(x, y) return x.Number > y.Number end)
					for _, m in ipairs(lowerInIsland) do
						if not m.Boss or bossAlive(m) then
							return m, State.TargetIsland
						end
					end
				end
				return curMob, State.TargetIsland
			end
		end
	end

	local chosen: { Mob: Mob, Island: Island }? = nil
	for _, e in ipairs(SortedMobs) do
		local bl = Blacklist[e.Mob.Name]
		if bl and os.clock() < bl then continue end
		if e.Mob.Level <= lv then chosen = e end
	end
	if not chosen then chosen = SortedMobs[1] end
	if not chosen then return nil, nil end

	local mob, isl = chosen.Mob, chosen.Island
	if mob.Boss then
		if bossAlive(mob) then
			return mob, isl
		end
		local lowerInIsland: { Mob } = {}
		for _, m in ipairs(isl.Mobs) do
			if m.Number < mob.Number and m.Level <= lv then
				table.insert(lowerInIsland, m)
			end
		end
		table.sort(lowerInIsland, function(x, y) return x.Number > y.Number end)
		for _, m in ipairs(lowerInIsland) do
			if not m.Boss or bossAlive(m) then
				return m, isl
			end
		end
		local idx = table.find(SortedMobs, chosen) or 1
		for i = idx - 1, 1, -1 do
			local c = SortedMobs[i]
			local bl = Blacklist[c.Mob.Name]
			if not (bl and os.clock() < bl) then
				if not c.Mob.Boss or bossAlive(c.Mob) then
					return c.Mob, c.Island
				end
			end
		end
	end
	return mob, isl
end

--------------------------------------------------------------------
-- เควส
--------------------------------------------------------------------
local function isQuestActive(): boolean?
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local q = main and main:FindFirstChild("Quest")
	if q and q:IsA("GuiObject") then return q.Visible end
	return nil
end

local function ensureQuestForPrimary(mob: Mob, isl: Island)
	if not State.AutoQuest or not QuestRemote or not isl.Quest or mob.Number <= 0 then return end
	if State.QuestBusy then return end
	local questKey = tostring(isl.Quest) .. ":" .. tostring(mob.Number)
	local active = isQuestActive()
	if active == true and State.ActiveQuestKey == questKey then return end
	if active == nil and os.clock() - State.LastQuestTime < Config.QuestRefresh * 3 and State.ActiveQuestKey == questKey then return end
	if os.clock() - State.LastQuestTime < 1.5 then return end

	State.QuestBusy = true
	task.spawn(function()
		setStatus(("รับเควส %s #%d (%s)"):format(tostring(isl.Quest), mob.Number, mob.Name))
		pcall(function()
			(QuestRemote :: any):InvokeServer("StartQuest", { Number = mob.Number, Table = isl.Quest :: string })
		end)
		State.ActiveQuestKey = questKey
		State.LastQuestTime = os.clock()
		State.QuestBusy = false
	end)
end

--------------------------------------------------------------------
-- ผลไม้ / ไอเทมตก
--------------------------------------------------------------------
local fruitTried: { [Instance]: boolean } = {}

local function isFreeFruit(o: Instance): boolean
	if not o:IsA("Tool") or fruitTried[o] then return false end
	if not (o:GetAttribute("WorldFruit") or o:GetAttribute("PhysicalFruit")) then return false end
	if not o:FindFirstChild("Handle") then return false end
	if o:FindFirstAncestorOfClass("Backpack") or o:FindFirstAncestorOfClass("Humanoid") then return false end
	local m = o:FindFirstAncestorOfClass("Model")
	if m and (m:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(m)) then return false end
	return true
end

local function findDroppedFruit(): Tool?
	for _, o in ipairs(workspace:GetChildren()) do
		if isFreeFruit(o) then return o :: Tool end
	end
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local fs = wo and wo:FindFirstChild("FruitSpawns")
	if fs then
		for _, o in ipairs(fs:GetDescendants()) do
			if isFreeFruit(o) then return o :: Tool end
		end
	end
	return nil
end

local function collectFruit(fruit: Tool)
	State.FruitBusy = true
	State.HoldPosition = nil
	fruitTried[fruit] = true
	local _, hrp = getChar()
	local handle = fruit:FindFirstChild("Handle")
	if hrp and handle and handle:IsA("BasePart") then
		setStatus("เก็บผลไม้: " .. tostring(fruit:GetAttribute("FruitName") or fruit.Name))
		hrp.CFrame = handle.CFrame + Vector3.new(0, 2, 0)
		local startedAt = os.clock()
		while alive and State.Enabled and fruit.Parent and os.clock() - startedAt < 4 do
			local picked = fruit:FindFirstAncestorOfClass("Backpack") ~= nil or fruit:FindFirstAncestorOfClass("Humanoid") ~= nil
				or (fruit.Parent == LocalPlayer.Character)
			if picked then break end
			pcall(function()
				local fti = (firetouchinterest :: any)
				if fti and handle.Parent then fti(hrp, handle, 0); fti(hrp, handle, 1) end
				local fpp = (fireproximityprompt :: any)
				if fpp then
					for _, d in ipairs(fruit:GetDescendants()) do
						if d:IsA("ProximityPrompt") then fpp(d) end
					end
				end
			end)
			task.wait(0.2)
		end
	end
	task.wait(0.3)
	State.FruitBusy = false
end

--------------------------------------------------------------------
-- กันน้ำ
--------------------------------------------------------------------
local waterPart = Instance.new("Part")
waterPart.Name = "WaterShield"
waterPart.Size = Vector3.new(30, 1, 30)
waterPart.Anchored = true
waterPart.CanCollide = true
waterPart.Transparency = 1
waterPart.CanQuery = false
waterPart.CanTouch = false

local rayParams = RaycastParams.new()
rayParams.IgnoreWater = false
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function updateWater()
	local ch, hrp, hum = getChar()
	if not ch or not hrp or not hum or not State.WaterWalk then
		waterPart.Parent = nil
		return
	end
	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
	end)
	rayParams.FilterDescendantsInstances = { ch, waterPart, anchorPart, Enemies :: any }
	local res = workspace:Raycast(hrp.Position + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), rayParams)
	if res and res.Material == Enum.Material.Water then
		waterPart.CFrame = CFrame.new(res.Position.X, res.Position.Y - 0.5, res.Position.Z)
		waterPart.Parent = workspace
	else
		local inWater = false
		pcall(function()
			local region = Region3.new(hrp.Position - Vector3.new(2, 3, 2), hrp.Position + Vector3.new(2, 1, 2)):ExpandToGrid(4)
			local mats = workspace.Terrain:ReadVoxels(region, 4)
			local size = mats.Size
			for x = 1, size.X do
				for y = 1, size.Y do
					for z = 1, size.Z do
						if mats[x][y][z] == Enum.Material.Water then inWater = true end
					end
				end
			end
		end)
		if inWater then
			waterPart.CFrame = CFrame.new(hrp.Position.X, hrp.Position.Y - 3.2, hrp.Position.Z)
			waterPart.Parent = workspace
		else
			waterPart.Parent = nil
		end
	end
end

--------------------------------------------------------------------
-- สแกนของในตัว/กระเป๋า + เลือกอาวุธที่จะใช้ฟาม
--------------------------------------------------------------------
local selfEquip = false
local lastTool: Tool? = nil

local function hookCharacter(ch: Model)
	table.insert(connections, ch.ChildAdded:Connect(function(c)
		if c:IsA("Tool") and not selfEquip then lastTool = c end
	end))
end
if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
table.insert(connections, LocalPlayer.CharacterAdded:Connect(hookCharacter))

local function allTools(): { Tool }
	local list: { Tool } = {}
	local seen: { [string]: boolean } = {}
	local ch = LocalPlayer.Character
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, holder in ipairs({ ch, bp }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and not seen[t.Name] then
					seen[t.Name] = true
					table.insert(list, t)
				end
			end
		end
	end
	table.sort(list, function(a, b)
		local oa = a:GetAttribute("ToolGiverOrder") or 99
		local ob = b:GetAttribute("ToolGiverOrder") or 99
		if oa ~= ob then return oa < ob end
		return a.Name:lower() < b.Name:lower()
	end)
	return list
end

local function getAttackTool(): Tool?
	local list = allTools()
	if State.SelectedTool ~= "" then
		for _, t in ipairs(list) do
			if t.Name == State.SelectedTool then
				return t
			end
		end
	end
	if lastTool and lastTool.Parent and (lastTool.Parent == LocalPlayer.Character or lastTool.Parent == LocalPlayer:FindFirstChildOfClass("Backpack")) then
		return lastTool
	end
	return list[Config.DefaultSlot] or list[1]
end

--------------------------------------------------------------------
-- Loops
--------------------------------------------------------------------
local currentEnemy: Model? = nil

local function setEnemyRef(m: Model?)
	currentEnemy = m
	rawset(_G, "__PR_CUR_ENEMY", m)
end

local function findSecondary(center: Vector3, lv: number, primaryName: string): Model?
	if not Enemies then return nil end
	local best: Model? = nil
	local bestD = Config.SecondaryRadius
	for _, e in ipairs(Enemies:GetChildren()) do
		if e:IsA("Model") and not e:GetAttribute("IsBoss") then
			local sn = e:GetAttribute("SpawnName")
			local lbl = e:GetAttribute("SpawnPartName")
			local elv = typeof(lbl) == "string" and tonumber(string.match(lbl, "%[Lv%.%s*(%d+)%]")) or nil
			local eh = e:FindFirstChildOfClass("Humanoid")
			local er = e:FindFirstChild("HumanoidRootPart")
			if sn ~= Config.SaberBossName and sn ~= primaryName and elv and elv <= lv and eh and eh.Health > 0 and er and er:IsA("BasePart") then
				local d = (er.Position - center).Magnitude
				if d < bestD then bestD = d; best = e end
			end
		end
	end
	return best
end

local function priorityLoop()
	while alive do
		if State.Enabled then
			local ok, err = pcall(function()
				local _, hrp = getChar()
				if not hrp then
					setEnemyRef(nil)
					setStatus("รอตัวละคร...")
					return
				end

				if State.AutoFruit then
					local fruit = findDroppedFruit()
					if fruit then
						setEnemyRef(nil)
						collectFruit(fruit)
						return
					end
				end

				if State.AutoSaber then
					local boss = findAliveEnemy(Config.SaberBossName)
					if not boss then
						setStatus("Auto Saber: ไปหา " .. Config.SaberBossName)
						pcall(function() LocalPlayer:RequestStreamAroundAsync(Config.SaberBossSpawn, 3) end)
						local targetPos = Config.SaberBossSpawn + Vector3.new(0, 25, 0)
						hrp.CFrame = CFrame.new(targetPos)
						State.HoldPosition = targetPos
						task.wait(1.2)
						boss = findAliveEnemy(Config.SaberBossName)
					end
					if boss then
						setEnemyRef(boss)
						setStatus("Auto Saber: ตี " .. Config.SaberBossName)
						return
					end
					setStatus("Auto Saber: บอสยังไม่เกิด")
				end

				if not State.AutoFarm then
					setEnemyRef(nil)
					setStatus("เปิดระบบหลัก (ปิดฟามเลเวล)")
					return
				end

				local mob, isl = pickTarget()
				if not mob or not isl then
					setEnemyRef(nil)
					setStatus("ไม่พบเป้าหมาย")
					return
				end
				State.Target = mob
				State.TargetIsland = isl

				ensureQuestForPrimary(mob, isl)

				local primary = findAliveEnemy(mob.Name)
				if primary then
					setEnemyRef(primary)
					missingSince[mob.Name] = nil
					setStatus(("ฟามหลัก %s Lv.%d [%s #%d]"):format(mob.Name, mob.Level, tostring(isl.Quest or "ไม่มีเควส"), mob.Number))
				else
					local since = missingSince[mob.Name]
					if not since then
						missingSince[mob.Name] = os.clock()
						since = os.clock()
						pcall(function() LocalPlayer:RequestStreamAroundAsync(mob.Spawn, 3) end)
						local spawnWaitPos = mob.Spawn + Vector3.new(0, 20, 0)
						hrp.CFrame = CFrame.new(spawnWaitPos)
						State.HoldPosition = spawnWaitPos
					end

					local sec = findSecondary(mob.Spawn, getLevel(), mob.Name)
					if sec then
						setEnemyRef(sec)
						setStatus(("รอมอนหลัก %s | ตีมอนใกล้ %s (ไม่เปลี่ยนเควส)"):format(mob.Name, tostring(sec:GetAttribute("SpawnName"))))
					else
						setEnemyRef(nil)
						setStatus(("รอ %s เกิดที่จุดเกิด..."):format(mob.Name))
						if os.clock() - since > Config.MissingTimeout then
							Blacklist[mob.Name] = os.clock() + Config.BlacklistTime
							missingSince[mob.Name] = nil
							State.Target = nil
							State.TargetIsland = nil
						end
					end
				end
			end)
			if not ok then warn("[AutoFarm:priority]", err) end
		else
			setEnemyRef(nil)
			State.HoldPosition = nil
		end
		task.wait(Config.FruitScanDelay)
	end
end

local function attackLoop()
	local n = 0
	while alive do
		if State.Enabled and State.AutoFarm and not State.FruitBusy then
			local ok, err = pcall(function()
				local enemy = currentEnemy
				if not enemy or not enemy.Parent then return end
				local eh = enemy:FindFirstChildOfClass("Humanoid")
				if not eh or eh.Health <= 0 then return end
				local tool = getAttackTool()
				local ch, ahrp, hum = getChar()
				if not tool or not ch or not hum or not ahrp then return end
				local aer = enemy:FindFirstChild("HumanoidRootPart")
				if not aer or not aer:IsA("BasePart") or (ahrp.Position - aer.Position).Magnitude > 25 then return end

				local m1 = tool:FindFirstChild("M1Remote")
				if not (m1 and m1:IsA("RemoteEvent")) then
					m1 = ReplicatedStorage:FindFirstChild("M1Remote", true)
				end
				for _ = 1, math.max(1, Config.Burst) do
					selfEquip = true
					if tool.Parent ~= ch then hum:EquipTool(tool) end
					n += 1
					if Config.SwapTool and n % math.max(1, Config.SwapEvery) == 0 then
						hum:UnequipTools()
						hum:EquipTool(tool)
					end
					selfEquip = false
					if m1 and m1:IsA("RemoteEvent") then
						m1:FireServer(1)
						m1:FireServer(2)
						m1:FireServer(3)
						m1:FireServer(4)
					end
				end
			end)
			selfEquip = false
			if not ok then warn("[AutoFarm:attack]", err) end
		end
		task.wait(Config.AttackDelay)
	end
end

local noclipParts: { BasePart } = {}
local lastNoclip = 0

local function moveStep()
	if not State.Enabled then return end
	local ch, hrp = getChar()
	if not ch or not hrp then return end

	if os.clock() - lastNoclip > 0.5 then
		lastNoclip = os.clock()
		noclipParts = {}
		for _, p in ipairs(ch:GetDescendants()) do
			if p:IsA("BasePart") and p ~= anchorPart and p ~= waterPart then
				table.insert(noclipParts, p)
			end
		end
	end
	for _, p in ipairs(noclipParts) do
		if p.CanCollide then p.CanCollide = false end
	end

	if not State.AutoFarm or State.FruitBusy then return end
	local enemy = currentEnemy
	if not enemy or not enemy.Parent then
		if Config.AntiFall and not State.HoldPosition then
			State.HoldPosition = hrp.Position
		end
		return
	end
	local er = enemy:FindFirstChild("HumanoidRootPart")
	local eh = enemy:FindFirstChildOfClass("Humanoid")
	if not er or not er:IsA("BasePart") or not eh or eh.Health <= 0 then
		if Config.AntiFall and not State.HoldPosition then
			State.HoldPosition = hrp.Position
		end
		return
	end

	State.HoldPosition = nil
	anchorPart.Parent = nil
	local pos = er.Position + Vector3.new(0, Config.AttackHeight, 0)
	hrp.CFrame = CFrame.lookAt(pos, er.Position)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end

--------------------------------------------------------------------
-- ตัวโหลดพื้นหลัง (แสดงทันทีตั้งแต่แรก + ใช้ร่วมกับทุก UI)
--------------------------------------------------------------------
local function resolveBackgroundImage(): string
	local src = Config.BackgroundSource:gsub("^%s+", ""):gsub("%s+$", "")
	if src == "" then
		return Config.FallbackAssetId
	end
	if string.match(src, "^%d+$") then
		return "rbxassetid://" .. src
	end
	if string.find(src, "^rbxassetid://") or string.find(src, "^rbxthumb://") then
		return src
	end
	if string.match(src, "^https?://") and not string.find(src, "create%.roblox%.com/store/asset/") then
		local targetUrl = src
		if string.find(src:lower(), "pinterest%.") and not string.find(src:lower(), "i%.pinimg%.com") then
			local okPage, html = pcall(function()
				local reqFn = (syn and syn.request) or (http and http.request) or request
				if reqFn then
					return reqFn({ Url = src, Method = "GET" }).Body
				end
				return game:HttpGet(src)
			end)
			if okPage and typeof(html) == "string" then
				local ogImg = string.match(html, 'property="og:image"%s+content="([^"]+)"')
					or string.match(html, 'content="(https://i%.pinimg%.com/[^"]+)"')
					or string.match(html, "(https://i%.pinimg%.com/[%w%./_-]+)")
				if ogImg then
					targetUrl = ogImg:gsub("&amp;", "&")
				end
			end
		end

		local okImg, bytes = pcall(function()
			local reqFn = (syn and syn.request) or (http and http.request) or request
			if reqFn then
				return reqFn({ Url = targetUrl, Method = "GET" }).Body
			end
			return game:HttpGet(targetUrl)
		end)

		if okImg and typeof(bytes) == "string" and #bytes > 0 then
			local gca = (getcustomasset :: any) or (getsynasset :: any)
			if writefile and gca then
				local ext = ".png"
				if string.find(targetUrl:lower(), "%.jpe?g") then ext = ".jpg"
				elseif string.find(targetUrl:lower(), "%.webp") then ext = ".webp" end
				local path = BG_DIR .. "/ui_bg" .. ext
				pcall(function()
					if makefolder then
						if not isfolder or not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
						if not isfolder or not isfolder(BG_DIR) then makefolder(BG_DIR) end
					end
					writefile(path, bytes)
				end)
				local okAsset, customId = pcall(function() return gca(path) end)
				if okAsset and typeof(customId) == "string" and customId ~= "" then
					return customId
				end
			end
		end
	end
	return Config.FallbackAssetId
end

local resolvedBgId = Config.FallbackAssetId
do
	local clean = Config.BackgroundSource:gsub("^%s+", ""):gsub("%s+$", "")
	if string.match(clean, "^%d+$") then
		resolvedBgId = "rbxassetid://" .. clean
	elseif string.find(clean, "^rbxassetid://") or string.find(clean, "^rbxthumb://") then
		resolvedBgId = clean
	end
end

local allBgImages: { ImageLabel } = {}

local function attachSharedBackground(target: GuiObject): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = "SharedBg"
	img.Size = UDim2.fromScale(1, 1)
	img.Position = UDim2.fromScale(0, 0)
	img.BackgroundTransparency = 1
	img.Image = resolvedBgId
	img.ImageTransparency = Config.BackgroundTransparency
	img.ScaleType = Enum.ScaleType.Crop
	img.ZIndex = 0
	img.Parent = target
	Instance.new("UICorner", img).CornerRadius = UDim.new(0, 10)

	local dimmer = Instance.new("Frame")
	dimmer.Name = "SharedDimmer"
	dimmer.Size = UDim2.fromScale(1, 1)
	dimmer.Position = UDim2.fromScale(0, 0)
	dimmer.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
	dimmer.BackgroundTransparency = Config.OverlayTransparency
	dimmer.BorderSizePixel = 0
	dimmer.ZIndex = 1
	dimmer.Parent = target
	Instance.new("UICorner", dimmer).CornerRadius = UDim.new(0, 10)

	table.insert(allBgImages, img)
	return img
end

-- ขอบสีรุ้งหมุนรอบกรอบ UI ตามภาพขวา
local rainbowGradients: { UIGradient } = {}
local function attachRainbowBorder(target: GuiObject, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Transparency = 0
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Parent = target

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 75, 130)),
		ColorSequenceKeypoint.new(0.20, Color3.fromRGB(255, 190, 60)),
		ColorSequenceKeypoint.new(0.40, Color3.fromRGB(80, 255, 155)),
		ColorSequenceKeypoint.new(0.60, Color3.fromRGB(70, 190, 255)),
		ColorSequenceKeypoint.new(0.80, Color3.fromRGB(175, 95, 255)),
		ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 75, 130)),
	})
	grad.Parent = stroke
	table.insert(rainbowGradients, grad)
end

--------------------------------------------------------------------
-- UI หลัก (ตามภาพขวา: เลื่อนได้ + ขอบสีรุ้งหมุน + พื้นหลังชัด)
--------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "PR_AutoFarmUI"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local PANEL_W, PANEL_H = 282, 450
local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
frame.Position = UDim2.fromOffset(60, 95)
frame.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
frame.BorderSizePixel = 0
frame.Active = true
frame.ClipsDescendants = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
attachRainbowBorder(frame, 1.8)
attachSharedBackground(frame)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 32)
topBar.BackgroundColor3 = Color3.fromRGB(26, 28, 42)
topBar.BackgroundTransparency = 0.25
topBar.BorderSizePixel = 0
topBar.ZIndex = 3
topBar.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -38, 1, 0)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = Config.ScriptTitle
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 4
title.Parent = topBar

local body = Instance.new("ScrollingFrame")
body.Size = UDim2.new(1, -14, 1, -40)
body.Position = UDim2.fromOffset(7, 36)
body.BackgroundTransparency = 1
body.ScrollBarThickness = 4
body.CanvasSize = UDim2.fromOffset(0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.ZIndex = 3
body.Parent = frame

local layout = Instance.new("UIListLayout", body)
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local orderIdx = 0
local function nextOrder(): number
	orderIdx += 1
	return orderIdx
end

local function mkButton(text: string, onClick: (TextButton) -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -6, 0, 30)
	b.LayoutOrder = nextOrder()
	b.BackgroundColor3 = Color3.fromRGB(36, 40, 56)
	b.BackgroundTransparency = 0.22
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 12
	b.Text = text
	b.ZIndex = 4
	b.Parent = body
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)

	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(150, 175, 255)
	s.Thickness = 0.8
	s.Transparency = 0.6
	s.Parent = b

	b.MouseButton1Click:Connect(function() onClick(b) end)
	return b
end

local toggleButtons: { { label: string, getter: () -> boolean, btn: TextButton } } = {}

local function syncToggleVisual(entry: { label: string, getter: () -> boolean, btn: TextButton })
	local on = entry.getter()
	entry.btn.Text = entry.label .. ": " .. (on and "เปิด" or "ปิด")
	entry.btn.BackgroundColor3 = on and Color3.fromRGB(32, 132, 82) or Color3.fromRGB(36, 40, 56)
end

local function refreshAllToggleVisuals()
	for _, entry in ipairs(toggleButtons) do
		syncToggleVisual(entry)
	end
end

local function mkToggle(label: string, getter: () -> boolean, setter: (boolean) -> ())
	local btn = mkButton(label, function()
		setter(not getter())
		refreshAllToggleVisuals()
		saveSettings()
	end)
	local entry = { label = label, getter = getter, btn = btn }
	table.insert(toggleButtons, entry)
	syncToggleVisual(entry)
end

mkToggle("ระบบฟาร์มหลัก", function() return State.Enabled end, function(v)
	State.Enabled = v
	if not v then
		setStatus("ปิดอยู่")
		State.HoldPosition = nil
		anchorPart.Parent = nil
	end
end)
mkToggle("กันตกแมพ / ล็อกตัว", function() return Config.AntiFall end, function(v)
	Config.AntiFall = v
	if not v then
		State.HoldPosition = nil
		anchorPart.Parent = nil
	end
end)
mkToggle("เก็บผลไม้ (ที่ 1)", function() return State.AutoFruit end, function(v) State.AutoFruit = v end)
mkToggle("รับเควสอัตโนมัติ", function() return State.AutoQuest end, function(v) State.AutoQuest = v end)
mkToggle("ฟามเลเวล", function() return State.AutoFarm end, function(v) State.AutoFarm = v end)
mkToggle("Auto Saber (บอสแชงค์)", function() return State.AutoSaber end, function(v) State.AutoSaber = v end)
mkToggle("กันน้ำ", function() return State.WaterWalk end, function(v) State.WaterWalk = v end)

--------------------------------------------------------------------
-- Slider ปรับความสูงตอนฟาม (Real-time)
--------------------------------------------------------------------
local draggingSlider = false

local sliderBox = Instance.new("Frame")
sliderBox.Size = UDim2.new(1, -6, 0, 44)
sliderBox.LayoutOrder = nextOrder()
sliderBox.BackgroundColor3 = Color3.fromRGB(30, 34, 48)
sliderBox.BackgroundTransparency = 0.25
sliderBox.ZIndex = 4
sliderBox.Parent = body
Instance.new("UICorner", sliderBox).CornerRadius = UDim.new(0, 7)

local sliderLabel = Instance.new("TextLabel")
sliderLabel.Size = UDim2.new(1, -12, 0, 18)
sliderLabel.Position = UDim2.fromOffset(8, 3)
sliderLabel.BackgroundTransparency = 1
sliderLabel.TextColor3 = Color3.fromRGB(165, 225, 255)
sliderLabel.Font = Enum.Font.GothamBold
sliderLabel.TextSize = 12
sliderLabel.TextXAlignment = Enum.TextXAlignment.Left
sliderLabel.Text = ("ความสูงตอนฟาม: %.1f studs"):format(Config.AttackHeight)
sliderLabel.ZIndex = 5
sliderLabel.Parent = sliderBox

local track = Instance.new("TextButton")
track.Size = UDim2.new(1, -16, 0, 12)
track.Position = UDim2.fromOffset(8, 24)
track.BackgroundColor3 = Color3.fromRGB(55, 60, 78)
track.Text = ""
track.AutoButtonColor = false
track.ZIndex = 5
track.Parent = sliderBox
Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

local fill = Instance.new("Frame")
fill.Size = UDim2.new(0, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(70, 165, 255)
fill.BorderSizePixel = 0
fill.ZIndex = 6
fill.Parent = track
Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

local knob = Instance.new("Frame")
knob.Size = UDim2.fromOffset(16, 16)
knob.AnchorPoint = Vector2.new(0.5, 0.5)
knob.Position = UDim2.new(0, 0, 0.5, 0)
knob.BackgroundColor3 = Color3.new(1, 1, 1)
knob.BorderSizePixel = 0
knob.ZIndex = 7
knob.Parent = track
Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

local function applyHeightFromAlpha(alpha: number, shouldSave: boolean)
	local clamped = math.clamp(alpha, 0, 1)
	local rawVal = Config.MinAttackHeight + (Config.MaxAttackHeight - Config.MinAttackHeight) * clamped
	local stepped = math.floor(rawVal * 2 + 0.5) / 2
	Config.AttackHeight = math.clamp(stepped, Config.MinAttackHeight, Config.MaxAttackHeight)

	local ratio = (Config.AttackHeight - Config.MinAttackHeight) / (Config.MaxAttackHeight - Config.MinAttackHeight)
	fill.Size = UDim2.new(ratio, 0, 1, 0)
	knob.Position = UDim2.new(ratio, 0, 0.5, 0)
	sliderLabel.Text = ("ความสูงตอนฟาม: %.1f studs"):format(Config.AttackHeight)

	if State.Enabled and State.AutoFarm and not State.FruitBusy then
		local enemy = currentEnemy
		local ch, hrp = getChar()
		if enemy and enemy.Parent and ch and hrp then
			local er = enemy:FindFirstChild("HumanoidRootPart")
			local eh = enemy:FindFirstChildOfClass("Humanoid")
			if er and er:IsA("BasePart") and eh and eh.Health > 0 then
				local targetPos = er.Position + Vector3.new(0, Config.AttackHeight, 0)
				hrp.CFrame = CFrame.lookAt(targetPos, er.Position)
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end

	if shouldSave then
		saveSettings()
	end
end

applyHeightFromAlpha(
	(Config.AttackHeight - Config.MinAttackHeight) / (Config.MaxAttackHeight - Config.MinAttackHeight),
	false
)

local function updateSliderByInputX(xPos: number, shouldSave: boolean)
	local absPos = track.AbsolutePosition.X
	local absSize = math.max(1, track.AbsoluteSize.X)
	applyHeightFromAlpha((xPos - absPos) / absSize, shouldSave)
end

table.insert(connections, track.InputBegan:Connect(function(i: InputObject)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		draggingSlider = true
		updateSliderByInputX(i.Position.X, false)
	end
end))

table.insert(connections, UserInputService.InputChanged:Connect(function(i: InputObject)
	if draggingSlider and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		updateSliderByInputX(i.Position.X, false)
	end
end))

table.insert(connections, UserInputService.InputEnded:Connect(function(i: InputObject)
	if draggingSlider and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
		draggingSlider = false
		updateSliderByInputX(i.Position.X, true)
	end
end))

do
	local levels = { 1, 3, 6 }
	local names = { [1] = "ปกติ", [3] = "เร็ว", [6] = "สุด" }
	local sb = mkButton("", function(b)
		local idx = table.find(levels, Config.Burst) or 1
		Config.Burst = levels[idx % #levels + 1]
		b.Text = "ความเร็วตี: " .. names[Config.Burst] .. " (x" .. Config.Burst .. ")"
		saveSettings()
	end)
	sb.Text = "ความเร็วตี: " .. (names[Config.Burst] or "?") .. " (x" .. Config.Burst .. ")"
end

--------------------------------------------------------------------
-- ปุ่มกดเปิด/ปิดลิสต์เลือกอาวุธในตัว (ไม่ต้องพิมพ์)
--------------------------------------------------------------------
local toolPickerOpen = false

local resultsFrame = Instance.new("Frame")
resultsFrame.Size = UDim2.new(1, -6, 0, 0)
resultsFrame.AutomaticSize = Enum.AutomaticSize.Y
resultsFrame.LayoutOrder = nextOrder()
resultsFrame.BackgroundTransparency = 1
resultsFrame.Visible = false
resultsFrame.ZIndex = 4
resultsFrame.Parent = body

local resultsLayout = Instance.new("UIListLayout", resultsFrame)
resultsLayout.Padding = UDim.new(0, 3)

local function getToolPickerLabel(): string
	local chosen = State.SelectedTool ~= "" and State.SelectedTool or "อัตโนมัติ"
	return "อาวุธฟาม: " .. chosen .. (toolPickerOpen and " ▲" or " ▼")
end

local toolPickerBtn: TextButton

local function rebuildToolButtons()
	for _, child in ipairs(resultsFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	if toolPickerBtn then
		toolPickerBtn.Text = getToolPickerLabel()
	end

	if not toolPickerOpen then
		resultsFrame.Visible = false
		return
	end

	resultsFrame.Visible = true

	local autoItem = Instance.new("TextButton")
	autoItem.Size = UDim2.new(1, 0, 0, 26)
	local isAuto = (State.SelectedTool == "")
	autoItem.BackgroundColor3 = isAuto and Color3.fromRGB(50, 120, 180) or Color3.fromRGB(42, 42, 54)
	autoItem.TextColor3 = Color3.new(1, 1, 1)
	autoItem.Font = Enum.Font.GothamBold
	autoItem.TextSize = 12
	autoItem.Text = (isAuto and "✓ " or "") .. "อัตโนมัติ (ตามที่ถือ/ช่องแรก)"
	autoItem.ZIndex = 5
	autoItem.Parent = resultsFrame
	Instance.new("UICorner", autoItem).CornerRadius = UDim.new(0, 5)
	autoItem.MouseButton1Click:Connect(function()
		State.SelectedTool = ""
		toolPickerOpen = false
		rebuildToolButtons()
		saveSettings()
	end)

	for _, t in ipairs(allTools()) do
		local item = Instance.new("TextButton")
		item.Size = UDim2.new(1, 0, 0, 26)
		local isSelected = (State.SelectedTool == t.Name)
		item.BackgroundColor3 = isSelected and Color3.fromRGB(50, 120, 180) or Color3.fromRGB(42, 42, 54)
		item.TextColor3 = Color3.new(1, 1, 1)
		item.Font = Enum.Font.Gotham
		item.TextSize = 12
		item.Text = (isSelected and "✓ " or "") .. t.Name
		item.ZIndex = 5
		item.Parent = resultsFrame
		Instance.new("UICorner", item).CornerRadius = UDim.new(0, 5)
		item.MouseButton1Click:Connect(function()
			State.SelectedTool = t.Name
			toolPickerOpen = false
			rebuildToolButtons()
			saveSettings()
		end)
	end
end

local pickerOrder = resultsFrame.LayoutOrder - 1
orderIdx = pickerOrder - 1
toolPickerBtn = mkButton(getToolPickerLabel(), function()
	toolPickerOpen = not toolPickerOpen
	rebuildToolButtons()
end)
toolPickerBtn.BackgroundColor3 = Color3.fromRGB(64, 56, 36)
toolPickerBtn.TextColor3 = Color3.fromRGB(255, 225, 130)
orderIdx = resultsFrame.LayoutOrder

local function bindBackpackWatcher()
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	if bp then
		table.insert(connections, bp.ChildAdded:Connect(function()
			if alive and toolPickerOpen then rebuildToolButtons() end
		end))
		table.insert(connections, bp.ChildRemoved:Connect(function()
			if alive and toolPickerOpen then rebuildToolButtons() end
		end))
	end
	if LocalPlayer.Character then
		table.insert(connections, LocalPlayer.Character.ChildAdded:Connect(function(c)
			if alive and c:IsA("Tool") and toolPickerOpen then rebuildToolButtons() end
		end))
		table.insert(connections, LocalPlayer.Character.ChildRemoved:Connect(function(c)
			if alive and c:IsA("Tool") and toolPickerOpen then rebuildToolButtons() end
		end))
	end
end
bindBackpackWatcher()
table.insert(connections, LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.2)
	if alive then
		bindBackpackWatcher()
		if toolPickerOpen then rebuildToolButtons() end
	end
end))

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -6, 0, 56)
statusLabel.LayoutOrder = nextOrder()
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(190, 230, 255)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Text = ("สถานะ: %s\nเลเวล: %d"):format(State.Status, getLevel())
statusLabel.ZIndex = 4
statusLabel.Parent = body

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(24, 24)
close.Position = UDim2.new(1, -28, 0, 4)
close.Text = "-"
close.BackgroundColor3 = Color3.fromRGB(48, 54, 74)
close.TextColor3 = Color3.new(1, 1, 1)
close.ZIndex = 5
close.Parent = topBar
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)

local mainVisible = true
local function setMainVisible(vis: boolean)
	mainVisible = vis
	frame.Visible = vis
end

close.MouseButton1Click:Connect(function()
	setMainVisible(false)
end)

--------------------------------------------------------------------
-- ปุ่มเปิด-ปิด UI แยก ที่มีชื่อ hub อยู่ในปุ่ม + พื้นหลังเดียวกัน
--------------------------------------------------------------------
local miniGui = Instance.new("ScreenGui")
miniGui.Name = "PR_ToggleMiniUI"
miniGui.ResetOnSpawn = false
pcall(function() miniGui.Parent = (gethui and gethui()) or CoreGui end)
if not miniGui.Parent then miniGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local miniFrame = Instance.new("Frame")
miniFrame.Size = UDim2.fromOffset(156, 44)
miniFrame.Position = UDim2.fromOffset(355, 95)
miniFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
miniFrame.BorderSizePixel = 0
miniFrame.Active = true
miniFrame.ClipsDescendants = true
miniFrame.Parent = miniGui
Instance.new("UICorner", miniFrame).CornerRadius = UDim.new(0, 10)
attachRainbowBorder(miniFrame, 1.6)
attachSharedBackground(miniFrame)

local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.new(1, -8, 1, -8)
miniBtn.Position = UDim2.fromOffset(4, 4)
miniBtn.BackgroundColor3 = Color3.fromRGB(28, 32, 46)
miniBtn.BackgroundTransparency = 0.35
miniBtn.Font = Enum.Font.GothamBold
miniBtn.TextSize = 12
miniBtn.TextColor3 = Color3.new(1, 1, 1)
miniBtn.ZIndex = 4
miniBtn.Parent = miniFrame
Instance.new("UICorner", miniBtn).CornerRadius = UDim.new(0, 7)

local function syncMiniButton()
	miniBtn.Text = Config.HubName .. (mainVisible and " [เปิด]" or " [ปิด]")
end
syncMiniButton()

miniBtn.MouseButton1Click:Connect(function()
	setMainVisible(not mainVisible)
	syncMiniButton()
end)

--------------------------------------------------------------------
-- Admin Panel (เฉพาะ Epic_6gKUm และ aoyuiop_yui) + พื้นหลังเดียวกัน
--------------------------------------------------------------------
type AdminUserEntry = {
	userId: number,
	username: string,
	expireAt: number,
	online: boolean,
}

local function mountAdminPanel()
	local adminGui = Instance.new("ScreenGui")
	adminGui.Name = "PR_AdminPanelUI"
	adminGui.ResetOnSpawn = false
	pcall(function() adminGui.Parent = (gethui and gethui()) or CoreGui end)
	if not adminGui.Parent then adminGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

	local adminFrame = Instance.new("Frame")
	adminFrame.Size = UDim2.fromOffset(420, 385)
	adminFrame.Position = UDim2.fromOffset(355, 150)
	adminFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
	adminFrame.BorderSizePixel = 0
	adminFrame.Active = true
	adminFrame.ClipsDescendants = true
	adminFrame.Parent = adminGui
	Instance.new("UICorner", adminFrame).CornerRadius = UDim.new(0, 10)
	attachRainbowBorder(adminFrame, 1.8)
	attachSharedBackground(adminFrame)

	local aHeader = Instance.new("TextLabel")
	aHeader.Size = UDim2.new(1, -16, 0, 28)
	aHeader.Position = UDim2.fromOffset(10, 6)
	aHeader.BackgroundTransparency = 1
	aHeader.Text = Config.HubName .. " | Admin Panel (" .. LocalPlayer.Name .. ")"
	aHeader.TextColor3 = Color3.fromRGB(255, 225, 125)
	aHeader.Font = Enum.Font.GothamBold
	aHeader.TextSize = 13
	aHeader.TextXAlignment = Enum.TextXAlignment.Left
	aHeader.ZIndex = 4
	aHeader.Parent = adminFrame

	local searchBox = Instance.new("TextBox")
	searchBox.Size = UDim2.new(1, -20, 0, 28)
	searchBox.Position = UDim2.fromOffset(10, 38)
	searchBox.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
	searchBox.BackgroundTransparency = 0.2
	searchBox.TextColor3 = Color3.new(1, 1, 1)
	searchBox.PlaceholderText = "ค้นหาชื่อ Roblox หรือ UserId..."
	searchBox.PlaceholderColor3 = Color3.fromRGB(165, 175, 200)
	searchBox.Font = Enum.Font.Gotham
	searchBox.TextSize = 12
	searchBox.ClearTextOnFocus = false
	searchBox.Text = ""
	searchBox.ZIndex = 4
	searchBox.Parent = adminFrame
	Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Size = UDim2.new(1, -20, 1, -76)
	listScroll.Position = UDim2.fromOffset(10, 70)
	listScroll.BackgroundTransparency = 1
	listScroll.ScrollBarThickness = 4
	listScroll.CanvasSize = UDim2.fromOffset(0, 0)
	listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listScroll.ZIndex = 4
	listScroll.Parent = adminFrame

	local listLayout = Instance.new("UIListLayout", listScroll)
	listLayout.Padding = UDim.new(0, 6)

	local users: { AdminUserEntry } = {}
	local rowRefs: { [number]: { timeLbl: TextLabel, statusLbl: TextLabel, daysBox: TextBox } } = {}

	local function addDays(targetUserId: number, days: number)
		if days <= 0 then return end
		local ok, res = apiRequest("POST", "/api/admin/add-days", {
			adminName = LocalPlayer.Name,
			adminUserId = LocalPlayer.UserId,
			targetUserId = targetUserId,
			days = days,
		})
		if ok and typeof(res) == "table" and typeof(res.expireAt) == "number" then
			for _, u in ipairs(users) do
				if u.userId == targetUserId then
					u.expireAt = res.expireAt
				end
			end
		else
			for _, u in ipairs(users) do
				if u.userId == targetUserId then
					local base = math.max(u.expireAt, os.time())
					u.expireAt = base + (days * 86400)
				end
			end
		end
	end

	local function rebuildAdminList()
		local q = string.lower(searchBox.Text:gsub("^%s+", ""):gsub("%s+$", ""))
		for _, ch in ipairs(listScroll:GetChildren()) do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		table.clear(rowRefs)

		for _, u in ipairs(users) do
			local matchName = string.find(string.lower(u.username), q, 1, true) ~= nil
			local matchId = string.find(tostring(u.userId), q, 1, true) ~= nil
			if q == "" or matchName or matchId then
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -6, 0, 56)
				row.BackgroundColor3 = Color3.fromRGB(28, 32, 46)
				row.BackgroundTransparency = 0.22
				row.BorderSizePixel = 0
				row.ZIndex = 5
				row.Parent = listScroll
				Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

				local avatar = Instance.new("ImageLabel")
				avatar.Size = UDim2.fromOffset(42, 42)
				avatar.Position = UDim2.fromOffset(7, 7)
				avatar.BackgroundColor3 = Color3.fromRGB(45, 50, 68)
				avatar.Image = getAvatarUrl(u.userId)
				avatar.ZIndex = 6
				avatar.Parent = row
				Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)

				local nameLbl = Instance.new("TextLabel")
				nameLbl.Size = UDim2.new(0, 170, 0, 20)
				nameLbl.Position = UDim2.fromOffset(56, 6)
				nameLbl.BackgroundTransparency = 1
				nameLbl.Text = string.format("%s (%d)", u.username, u.userId)
				nameLbl.TextColor3 = Color3.new(1, 1, 1)
				nameLbl.Font = Enum.Font.GothamBold
				nameLbl.TextSize = 12
				nameLbl.TextXAlignment = Enum.TextXAlignment.Left
				nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
				nameLbl.ZIndex = 6
				nameLbl.Parent = row

				local statusLbl = Instance.new("TextLabel")
				statusLbl.Size = UDim2.new(0, 170, 0, 18)
				statusLbl.Position = UDim2.fromOffset(56, 28)
				statusLbl.BackgroundTransparency = 1
				statusLbl.Text = u.online and "● กำลังรันสคริปต์ (Online)" or "○ ไม่ได้รันสคริปต์"
				statusLbl.TextColor3 = u.online and Color3.fromRGB(90, 235, 130) or Color3.fromRGB(175, 180, 195)
				statusLbl.Font = Enum.Font.Gotham
				statusLbl.TextSize = 11
				statusLbl.TextXAlignment = Enum.TextXAlignment.Left
				statusLbl.ZIndex = 6
				statusLbl.Parent = row

				local timeLbl = Instance.new("TextLabel")
				timeLbl.Size = UDim2.new(0, 102, 0, 18)
				timeLbl.Position = UDim2.new(1, -178, 0, 8)
				timeLbl.BackgroundTransparency = 1
				timeLbl.Text = formatRemaining(u.expireAt - os.time())
				timeLbl.TextColor3 = Color3.fromRGB(150, 225, 255)
				timeLbl.Font = Enum.Font.GothamBold
				timeLbl.TextSize = 11
				timeLbl.TextXAlignment = Enum.TextXAlignment.Right
				timeLbl.ZIndex = 6
				timeLbl.Parent = row

				local daysBox = Instance.new("TextBox")
				daysBox.Size = UDim2.fromOffset(32, 24)
				daysBox.Position = UDim2.new(1, -72, 0, 16)
				daysBox.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
				daysBox.TextColor3 = Color3.new(1, 1, 1)
				daysBox.PlaceholderText = "1"
				daysBox.Text = "1"
				daysBox.Font = Enum.Font.GothamBold
				daysBox.TextSize = 12
				daysBox.ClearTextOnFocus = false
				daysBox.ZIndex = 6
				daysBox.Parent = row
				Instance.new("UICorner", daysBox).CornerRadius = UDim.new(0, 5)

				local addBtn = Instance.new("TextButton")
				addBtn.Size = UDim2.fromOffset(34, 24)
				addBtn.Position = UDim2.new(1, -37, 0, 16)
				addBtn.BackgroundColor3 = Color3.fromRGB(40, 145, 85)
				addBtn.TextColor3 = Color3.new(1, 1, 1)
				addBtn.Text = "Add"
				addBtn.Font = Enum.Font.GothamBold
				addBtn.TextSize = 11
				addBtn.ZIndex = 6
				addBtn.Parent = row
				Instance.new("UICorner", addBtn).CornerRadius = UDim.new(0, 5)

				addBtn.MouseButton1Click:Connect(function()
					local d = tonumber(daysBox.Text)
					if d and d > 0 then
						addDays(u.userId, d)
					end
				end)

				rowRefs[u.userId] = {
					timeLbl = timeLbl,
					statusLbl = statusLbl,
					daysBox = daysBox,
				}
			end
		end
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(rebuildAdminList)

	local function makeAdminDraggable()
		local dragging, dragStart, startPos = false, Vector2.zero, adminFrame.Position
		table.insert(connections, adminFrame.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = Vector2.new(i.Position.X, i.Position.Y)
				startPos = adminFrame.Position
			end
		end))
		table.insert(connections, UserInputService.InputChanged:Connect(function(i: InputObject)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = Vector2.new(i.Position.X, i.Position.Y) - dragStart
				adminFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end))
		table.insert(connections, UserInputService.InputEnded:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
	end
	makeAdminDraggable()

	task.spawn(function()
		while alive do
			local now = os.time()
			for _, u in ipairs(users) do
				local refs = rowRefs[u.userId]
				if refs then
					refs.timeLbl.Text = formatRemaining(u.expireAt - now)
					refs.statusLbl.Text = u.online and "● กำลังรันสคริปต์ (Online)" or "○ ไม่ได้รันสคริปต์"
					refs.statusLbl.TextColor3 = u.online and Color3.fromRGB(90, 235, 130) or Color3.fromRGB(175, 180, 195)
				end
			end
			task.wait(1)
		end
	end)

	task.spawn(function()
		while alive do
			local ok, list = apiRequest("GET", "/api/admin/users", nil)
			if ok and typeof(list) == "table" then
				users = list
				rebuildAdminList()
			end
			task.wait(Config.AdminRefreshInterval)
		end
	end)

	table.insert(connections, LocalPlayer.AncestryChanged:Connect(function()
		if not adminGui.Parent then return end
	end))
	pcall(function()
		table.insert(connections, (nil :: any))
	end)
	genv.__PR_ADMIN_GUI = adminGui
end

if isAdmin() then
	mountAdminPanel()
end

-- โหลดรูปพื้นหลังให้แสดงทันทีตั้งแต่แรกและอัปเดตทุก UI
task.spawn(function()
	local finalImg = resolveBackgroundImage()
	if alive then
		resolvedBgId = finalImg
		for _, img in ipairs(allBgImages) do
			img.Image = finalImg
		end
	end
end)

-- หมุนขอบสีรุ้งเรื่อยๆ ตามภาพขวา
table.insert(connections, RunService.RenderStepped:Connect(function(dt: number)
	for _, g in ipairs(rainbowGradients) do
		g.Rotation = (g.Rotation + dt * 95) % 360
	end
end))

-- ลากย้าย UI หลัก และ UI เล็กแยกกันได้อย่างอิสระ
local function makeDraggable(targetFrame: Frame, ignoreSlider: boolean)
	local dragging, dragStart, startPos = false, Vector2.zero, targetFrame.Position
	table.insert(connections, targetFrame.InputBegan:Connect(function(i: InputObject)
		if ignoreSlider and draggingSlider then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(i.Position.X, i.Position.Y)
			startPos = targetFrame.Position
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(i: InputObject)
		if dragging and not (ignoreSlider and draggingSlider) and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = Vector2.new(i.Position.X, i.Position.Y) - dragStart
			targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

makeDraggable(frame, true)
makeDraggable(miniFrame, false)

-- เช็คเวลาหมดอายุ + ส่งสถานะออนไลน์ให้เซิร์ฟเวอร์กลาง + อัปเดตหน้าจอ
task.spawn(function()
	while alive do
		if not ensureTrialAndCheck() then break end
		if not isAdmin() then
			local ok, data = apiRequest("POST", "/api/session", {
				userId = LocalPlayer.UserId,
				username = LocalPlayer.Name,
				avatarUrl = getAvatarUrl(LocalPlayer.UserId),
				trialDays = Config.TrialDays,
			})
			if ok and typeof(data) == "table" and typeof(data.expireAt) == "number" then
				State.TrialExpireAt = data.expireAt
				saveSettings()
				ensureTrialAndCheck()
			end
		end
		task.wait(Config.HeartbeatInterval)
	end
end)

task.spawn(function()
	while alive do
		pcall(function()
			local extra = ""
			if not isAdmin() and typeof(State.TrialExpireAt) == "number" then
				extra = "\nเวลาคงเหลือ: " .. formatRemaining((State.TrialExpireAt :: number) - os.time())
			end
			statusLabel.Text = ("สถานะ: %s\nเลเวล: %d%s"):format(State.Status, getLevel(), extra)
			syncMiniButton()
		end)
		task.wait(0.3)
	end
end)

--------------------------------------------------------------------
-- เชื่อม Loop
--------------------------------------------------------------------
task.spawn(function()
	while alive do
		pcall(scanWorld)
		task.wait(20)
	end
end)

if Enemies then
	table.insert(connections, Enemies.ChildAdded:Connect(function(c)
		task.spawn(function()
			local t0 = os.clock()
			while c.Parent and not c:GetAttribute("SpawnName") and os.clock() - t0 < 2 do task.wait() end
			local nm = c:GetAttribute("SpawnName")
			local tgt = State.Target
			local want = (tgt and nm == tgt.Name) or (State.AutoSaber and nm == Config.SaberBossName)
			if not want or not State.Enabled then return end
			local er = c:WaitForChild("HumanoidRootPart", 3)
			local eh = c:FindFirstChildOfClass("Humanoid")
			if er and eh and eh.Health > 0 then setEnemyRef(c) end
		end)
	end))
end

pcall(function()
	local vu = game:GetService("VirtualUser")
	table.insert(connections, LocalPlayer.Idled:Connect(function()
		vu:CaptureController()
		vu:ClickButton2(Vector2.new())
	end))
end)

task.spawn(priorityLoop)
task.spawn(attackLoop)

table.insert(connections, RunService.Heartbeat:Connect(function()
	local ok, err = pcall(function()
		moveStep()
		updateWater()
		updateAntiFall()
	end)
	if not ok then warn("[AutoFarm:heartbeat]", err) end
end))

genv.__PR_AUTOFARM = {
	Destroy = function()
		alive = false
		State.Enabled = false
		State.HoldPosition = nil
		for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
		pcall(function() gui:Destroy() end)
		pcall(function() miniGui:Destroy() end)
		pcall(function()
			if genv.__PR_ADMIN_GUI then genv.__PR_ADMIN_GUI:Destroy() end
		end)
		pcall(function() waterPart:Destroy() end)
		pcall(function() anchorPart:Destroy() end)
	end,
}
