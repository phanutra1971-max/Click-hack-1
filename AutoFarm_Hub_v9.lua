if game.PlaceId ~= 75616037906915 then
	game:GetService("Players").LocalPlayer:Kick("ไม่ใช่แมพนี้นะ งื้อๆ")
	return
end

-- =====================================================================
-- ตัวแปรที่แก้ง่าย (แก้ตรงนี้ที่เดียว)
-- =====================================================================
local USER_BG_URL = ""   -- ลิงก์รูปพื้นหลังแบบตรงๆ (.png/.jpg) ถ้าใส่ จะใช้ก่อน
local USER_BG_B64 = ""   -- หรือวาง base64 ของรูปตรงนี้ (จะมี data:image/...;base64, นำหน้าหรือขึ้นบรรทัดใหม่ก็ได้)
-- ถ้าเว้นว่างทั้งสองอย่าง จะใช้รูปเริ่มต้นที่ฝังไว้
local LOW_LAG_ON_RUN = true -- ลดแลคแบบเบาๆ ตอนรัน (ปิดเงา/เอฟเฟกต์หน้าจอ) ตั้ง false ถ้าไม่ต้องการ
-- =====================================================================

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
-- Config / ตั้งค่าชื่อ UI + รูปพื้นหลัง (แก้ตรงนี้ได้เลย ผู้เล่นแก้ไม่ได้)
--------------------------------------------------------------------
local Config = {
	HubName = "kaimook .exe",
	BackgroundSource = "",
	LicenseUrl = "https://kaimook-license.xanda7621.workers.dev/",
	TrialDays = 3,
	PingInterval = 30,
	AdminNames = { "Epic_6gKUm", "aoyuiop_yui" },
	KickMessage = "หมดเวลาทดลองใช้ 3 วันแล้ว — อ้อนแอดมินสิ ;-;",
	BusoDelayAfterSpawn = 2,
	ExpBuyInterval = 0.3,

	AttackHeight = 8,
	MinAttackHeight = -10,
	MaxAttackHeight = 20,
	QuestRefresh = 1,
	FruitScanDelay = 0.08,
	SwapTool = false,       -- เลิกใช้ (ตอนนี้ถือของที่เลือกไว้ค้างไว้)
	Burst = 4,              -- ระดับความเร็ว 1-5 (อ้างอิง SpeedTable)
	YieldBetweenSteps = false, -- true = เว้น 1 เฟรมระหว่าง ถือ>ยิง>วาง (ช้าลงแต่ชัวร์ขึ้นถ้าดาเมจไม่เข้า)
	SwapEvery = 1,          -- สลับ ถือ/เก็บ ทุกรอบยิง
	SpeedTable = {          -- ความเร็วตี x1..x5: wait = หน่วงต่อรอบ (วินาที), n = ยิง M1Remote(1) กี่ครั้งต่อรอบ
		{ wait = 0.1,  n = 1 },
		{ wait = 0.03, n = 1 },
		{ wait = 0.01, n = 1 },
		{ wait = 0,    n = 1 }, -- ทุกเฟรม (เหมือนสคริปต์ PureM1)
		{ wait = 0,    n = 3 }, -- สูงสุด: ทุกเฟรม x3
	},
	StatInterval = 0.01,
	-- Saber เควส (พิกัดจากดัมพ์ ใช้ตอนของยังไม่โหลด)
	SaberPlatePos = {
		Vector3.new(-1181.0, 21.0, 187.7), Vector3.new(-1421.2, 44.5, 21.6), Vector3.new(-1648.5, 19.5, 437.8),
		Vector3.new(-1324.1, 31.5, -461.4), Vector3.new(-1152.2, -1.2, -700.4),
	},
	SaberRiddle1Pos = Vector3.new(-1604.9, 11.2, 161.5),
	SaberDoorPos = Vector3.new(-1406.0, 31.9, 2.3),
	SaberBurnPos = Vector3.new(1114.5, 5.5, 4353.3),
	SaberRiddle2Pos = Vector3.new(1101.7, 4.6, 4365.3),
	SaberIcePos = Vector3.new(915.0, -8.6, -1370.1),
	CandyMaxOver = 150,      -- Auto Candy: ข้ามมอนที่เลเวลสูงกว่าเราเกินนี้
	CandyAllowBosses = true, -- Auto Candy: ตีบอสด้วย
	PvPSwitch = 10,          -- PvP: ตีคนเดิมกี่วินาทีแล้วเปลี่ยนเป้า
	AimRange = 600,
	RunSpeed = 60,
	CandyFruitInterval = 0.3,
	BFRandomInterval = 10,
	AttackDelay = 0,
	SaberBossName = "Saber Expert",
	SaberBossSpawn = Vector3.new(-1484, 23, -86),
	AutoDiscover = false,
	MissingTimeout = 10,
	ProbeInterval = 5,
	SecondaryRadius = 350,
	BlacklistTime = 30,
	DefaultSlot = 1,
	AntiFall = true,

	-- เงื่อนไขเร่งเลเวลตามที่คุณกำหนด
	WaitMobLevel = 175,
	FishmanLordQuestMinLevel = 425, -- รับเควสบอสตัวสุดท้ายของเกาะ Fishman เมื่อเลเวลถึงจุดนี้ขึ้นไป
	Sky2BossMinLevel = 575,
}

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
	{ Quest = "FishmanQuest", Mobs = {
		{ Name = "Fishman Warrior", Level = 375, Boss = false, Number = 1, Spawn = V(60885, 17, 1457) },
		{ Name = "Fishman Commando", Level = 400, Boss = false, Number = 2, Spawn = V(61852, 17, 1558) },
		{ Name = "Fishman Lord", Level = 425, Boss = true, Number = 3, Spawn = V(61547, 30, 1059) },
	} },
	{ Quest = "FountainQuest", Mobs = {
		{ Name = "Galley Pirate", Level = 625, Boss = false, Number = 1, Spawn = V(5620, 37, 3943) },
		{ Name = "Galley Captain", Level = 650, Boss = false, Number = 2, Spawn = V(5722, 46, 4855) },
		{ Name = "Cyborg", Level = 675, Boss = true, Number = 3, Spawn = V(6217, 7, 3990) },
	} },
}

--------------------------------------------------------------------
-- บันทึกการตั้งค่าแยกต่อไอดี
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
	AutoBuso: boolean,
	AutoExp: boolean,
}

local SAVE_DIR = "PR_AutoFarm_Configs"
local BG_DIR = SAVE_DIR .. "/backgrounds"
local SAVE_FILE = SAVE_DIR .. "/user_" .. tostring(LocalPlayer.UserId) .. ".json"
genv.__PR_SAVED_CONFIGS = genv.__PR_SAVED_CONFIGS or {}

local function defaultSettings(): SavedSettings
	return {
		Enabled = true,
		AutoFruit = false,
		AutoQuest = true,
		AutoFarm = true,
		WaterWalk = true,
		AutoSaber = false,
		AntiFall = true,
		Burst = Config.Burst,
		AttackHeight = Config.AttackHeight,
		SelectedTool = "",
		AutoBuso = true,
		AutoExp = false,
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
Config.Burst = math.clamp(math.floor(saved.Burst), 1, 5)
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
	AutoBuso = saved.AutoBuso,
	AutoExp = saved.AutoExp,
	AutoCandyFruit = false,
	AutoCandy = false,
	PvPHunt = false,
	ESP = false,
	AimLock = false,
	SpeedRun = false,
	AutoBFRandom = false,
	AutoStat = false,
	StatChoice = "Melee",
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
		AutoBuso = State.AutoBuso,
		AutoExp = State.AutoExp,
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
-- ระบบล็อกตัวไม่ให้ร่วงตกแมพ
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
-- ค้นหามอน / บอส + กลยุทธ์เร่งเลเวลไว
--------------------------------------------------------------------
local Discovered: Island = { Quest = nil, Mobs = {} }
table.insert(Islands, Discovered)

local function findMobByName(name: string): (Mob?, Island?)
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			if m.Name == name then return m, isl end
		end
	end
	return nil, nil
end

local function allMobsSorted(): { { Mob: Mob, Island: Island } }
	local list = {}
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			if m.Name ~= Config.SaberBossName then
				table.insert(list, { Mob = m, Island = isl })
			end
		end
	end
	table.sort(list, function(a, b)
		if a.Mob.Level ~= b.Mob.Level then return a.Mob.Level < b.Mob.Level end
		return a.Mob.Number < b.Mob.Number
	end)
	return list
end

local SortedMobs = allMobsSorted()
local Blacklist: { [string]: number } = {}
local missingSince: { [string]: number } = {}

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

-- เช็คบอสจากโฟลเดอร์ workspace.Enemies อย่างเดียว: ไม่วาป ไม่ขอ stream ไม่รอ (ตัดสินใจทันที)
local function bossAlive(mob: Mob): boolean
	local isAlive = findAliveEnemy(mob.Name) ~= nil
	bossCache[mob.Name] = { alive = isAlive, t = os.clock() }
	return isAlive
end

-- บอสที่วนกลับมาตีเมื่อเลเวลถึงและบอสเกิด (เริ่มตั้งแต่ ImpelQuest ขึ้นไปเมื่อ Lv >= 175)
local function isCycleBoss(mob: Mob): boolean
	return mob.Boss == true and mob.Level >= 220
end

local function findAvailableCycleBoss(lv: number): (Mob?, Island?)
	if lv < Config.WaitMobLevel then return nil, nil end
	-- เรียงจากบอสเวลสูงไปต่ำ เพื่อให้เก็บตัวใหญ่/เวลสูงก่อน (เช่น Cyborg, Thunder God, Swan, Chief Warden, Warden)
	for i = #SortedMobs, 1, -1 do
		local entry = SortedMobs[i]
		local m = entry.Mob
		if isCycleBoss(m) and m.Level <= lv then
			if m.Name == "Thunder God" and lv < Config.Sky2BossMinLevel then
				continue
			end
			local bl = Blacklist[m.Name]
			if not (bl and os.clock() < bl) and bossAlive(m) then
				return m, entry.Island
			end
		end
	end
	return nil, nil
end

-- ฟามหลัก = มอน "ไม่ใช่บอสล่า" ที่เลเวลสูงสุดซึ่ง <= เลเวลเรา (เกาะไหนก็ตามที่เลเวลถึงล่าสุด)
-- ไม่ย้อนไปมอนเกาะเก่า: ถ้ามอนตัวนั้นยังไม่เกิด จะเลือกตัวที่ต่ำกว่า "ในเกาะเดียวกัน" เท่านั้น
-- (บอสล่า = ตัวเกาะคุกขึ้นไป ไปตีเฉพาะตอนมันเกิด แยกอยู่ใน findAvailableCycleBoss)
local function getLevelPrimaryMob(lv: number): (Mob?, Island?)
	local home: { Mob: Mob, Island: Island }? = nil
	for _, e in ipairs(SortedMobs) do
		if not isCycleBoss(e.Mob) and e.Mob.Level <= lv then home = e end
	end
	if not home then home = SortedMobs[1] end
	if not home then return nil, nil end

	local isl = home.Island
	local cands: { Mob } = {}
	for _, m in ipairs(isl.Mobs) do
		if m.Name ~= Config.SaberBossName and not isCycleBoss(m) and m.Level <= math.max(lv, home.Mob.Level) then
			table.insert(cands, m)
		end
	end
	table.sort(cands, function(a, b) return a.Level > b.Level end)
	for _, m in ipairs(cands) do
		local bl = Blacklist[m.Name]
		if not (bl and os.clock() < bl) and (not m.Boss or bossAlive(m)) then
			return m, isl
		end
	end
	return home.Mob, isl -- ทุกตัวในเกาะถูกพักไว้: รอที่เกาะเดิม ไม่ข้ามไปเกาะอื่น
end

-- ตัดสินใจ: 1) บอสล่าที่เลเวลถึงและเกิดอยู่ -> ไปตี  2) ไม่งั้นฟามหลักในเกาะปัจจุบัน
local function pickTarget(): (Mob?, Island?, string?)
	local lv = getLevel()
	if lv >= Config.WaitMobLevel then
		local cBoss, cIsl = findAvailableCycleBoss(lv)
		if cBoss and cIsl then
			return cBoss, cIsl, "BOSS"
		end
	end
	local primary, pIsl = getLevelPrimaryMob(lv)
	if primary and pIsl then return primary, pIsl, "MAIN" end
	return nil, nil, nil
end

--------------------------------------------------------------------
-- เควส (รองรับเงื่อนไขรับเควสบอสเกาะ Fishman เฉพาะตอนเลเวลถึง)
--------------------------------------------------------------------
local function isQuestActive(): boolean?
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local q = main and main:FindFirstChild("Quest")
	if q and q:IsA("GuiObject") then return q.Visible end
	return nil
end

local function canTakeQuestForMob(mob: Mob, isl: Island, lv: number): boolean
	if not isl.Quest or mob.Number <= 0 then return false end
	-- บอสตัวสุดท้ายของเกาะ Fishman (Fishman Lord): รับเควสเฉพาะเมื่อเลเวลถึงตามที่กำหนด
	if mob.Name == "Fishman Lord" and lv < Config.FishmanLordQuestMinLevel then
		return false
	end
	return true
end

local function ensureQuestForTarget(mob: Mob, isl: Island)
	if not State.AutoQuest or not QuestRemote then return end
	local lv = getLevel()
	if not canTakeQuestForMob(mob, isl, lv) then return end
	if State.QuestBusy then return end

	local questKey = tostring(isl.Quest) .. ":" .. tostring(mob.Number)
	local active = isQuestActive()
	if active == true and State.ActiveQuestKey == questKey then return end
	if active == nil and os.clock() - State.LastQuestTime < Config.QuestRefresh * 2 and State.ActiveQuestKey == questKey then return end
	if os.clock() - State.LastQuestTime < 0.8 then return end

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
		while alive and State.Enabled and fruit.Parent and os.clock() - startedAt < 3 do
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
			task.wait(0.15)
		end
	end
	State.FruitBusy = false
end

--------------------------------------------------------------------
-- กันน้ำ (เบาเครื่อง ไม่สแกน Region3 ทุกเฟรม)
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
local lastWaterCheck = 0

-- กันน้ำ: ยิงเรย์ลงหาผิวน้ำ (น้ำ Terrain หรือพาร์ทชื่อมี water) แล้วสร้างแผ่นใต้เท้าที่ผิวน้ำ
local function isWaterHit(res: RaycastResult): boolean
	if res.Material == Enum.Material.Water then return true end
	local inst = res.Instance
	return inst ~= nil and inst:IsA("BasePart") and (inst.Name:lower():find("water", 1, true) ~= nil or inst.Material == Enum.Material.Water)
end

local function updateWater()
	local ch, hrp, hum = getChar()
	if not ch or not hrp or not hum or not State.WaterWalk then
		waterPart.Parent = nil
		return
	end
	if os.clock() - lastWaterCheck < 0.05 then return end
	lastWaterCheck = os.clock()

	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false) end)
	rayParams.FilterDescendantsInstances = { ch, waterPart, anchorPart, Enemies :: any }
	rayParams.IgnoreWater = false

	-- 1) จากเหนือหัวลงมา (กรณีตัวอยู่ใต้ผิวน้ำก็เจอผิวน้ำ)  2) จากตัวลงมา
	local surfaceY: number? = nil
	local res = workspace:Raycast(hrp.Position + Vector3.new(0, 60, 0), Vector3.new(0, -140, 0), rayParams)
	if res and isWaterHit(res) then surfaceY = res.Position.Y end
	if not surfaceY then
		local res2 = workspace:Raycast(hrp.Position + Vector3.new(0, 3, 0), Vector3.new(0, -30, 0), rayParams)
		if res2 and isWaterHit(res2) then surfaceY = res2.Position.Y end
	end

	if surfaceY then
		waterPart.Size = Vector3.new(40, 1, 40)
		waterPart.CFrame = CFrame.new(hrp.Position.X, surfaceY - 0.5, hrp.Position.Z)
		waterPart.Parent = workspace
		if hrp.Position.Y < surfaceY - 1 and not State.AutoFarm then
			hrp.CFrame = hrp.CFrame + Vector3.new(0, (surfaceY + 4) - hrp.Position.Y, 0)
		end
	else
		waterPart.Parent = nil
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

--------------------------------------------------------------------
-- ตัวช่วย: โหลดแมพ / หาของ / จิ้มของ (ใช้กับเควส Saber)
--------------------------------------------------------------------
local function streamTo(pos: Vector3)
	pcall(function() LocalPlayer:RequestStreamAroundAsync(pos, 3) end)
end

local function inventoryHas(sub: string): Tool?
	sub = sub:lower()
	local holders = { LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }
	for _, h in ipairs(holders) do
		if h then
			for _, t in ipairs(h:GetChildren()) do
				if t:IsA("Tool") and t.Name:lower():find(sub, 1, true) then return t end
			end
		end
	end
	return nil
end

local function partsOf(inst: Instance): { BasePart }
	local list: { BasePart } = {}
	if inst:IsA("BasePart") then table.insert(list, inst) end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(list, d) end
	end
	return list
end

local function ownerPart(i: Instance): BasePart?
	local p: Instance? = i
	while p and not p:IsA("BasePart") do p = p.Parent end
	return p :: BasePart?
end

-- เลือก "ชิ้นที่ต้องจิ้มจริง": ชิ้นที่มี Prompt/ClickDetector/TouchInterest ก่อน
-- ไม่ใช้ศูนย์กลางโมเดล (ศูนย์กลางมักไม่ตรงกับตัวแก้ว) ถ้าไม่มี ใช้ชิ้นใหญ่สุด (MeshPart ได้แต้มเพิ่ม)
local function targetPart(inst: Instance): BasePart?
	if inst:IsA("BasePart") then return inst end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("TouchTransmitter") then
			local p = ownerPart(d)
			if p then return p end
		end
	end
	local best: BasePart? = nil
	local bestV = -1
	for _, p in ipairs(partsOf(inst)) do
		local v = p.Size.X * p.Size.Y * p.Size.Z
		if p:IsA("MeshPart") then v *= 2 end
		if v > bestV then bestV = v best = p end
	end
	return best
end

local function mapFind(name: string, under: string?): Instance?
	local map = workspace:FindFirstChild("Map")
	if not map then return nil end
	local root: Instance? = map
	if under then root = map:FindFirstChild(under) end
	if not root then return nil end
	return root:FindFirstChild(name, true)
end

local function visit(pos: Vector3, stay: number?)
	local _, hrp = getChar()
	if not hrp then return end
	streamTo(pos)
	local at = pos + Vector3.new(0, 4, 0)
	hrp.CFrame = CFrame.new(at)
	hrp.AssemblyLinearVelocity = Vector3.zero
	State.HoldPosition = at
	task.wait(stay or 0.4)
end

-- วาปไปที่ชิ้นจริง แล้วจิ้มด้วยทุกวิธี: ProximityPrompt / ClickDetector / ชนด้วยตัว+ของที่ถือ
local function interact(inst: Instance, stay: number?): boolean
	local ch, hrp = getChar()
	if not ch or not hrp then return false end
	local tp = targetPart(inst)
	if not tp then return false end
	local at = tp.Position + Vector3.new(0, tp.Size.Y / 2 + 3, 0)
	hrp.CFrame = CFrame.new(at)
	hrp.AssemblyLinearVelocity = Vector3.zero
	State.HoldPosition = at
	task.wait(0.2)

	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			pcall(function() d.HoldDuration = 0 end)
			if fireproximityprompt then pcall(fireproximityprompt, d) end
		elseif d:IsA("ClickDetector") then
			if fireclickdetector then pcall(fireclickdetector, d) end
		end
	end
	if inst:IsA("ProximityPrompt") and fireproximityprompt then pcall(fireproximityprompt, inst) end

	if firetouchinterest then
		local handle: BasePart? = nil
		for _, t in ipairs(ch:GetChildren()) do
			if t:IsA("Tool") then
				local h = t:FindFirstChild("Handle")
				if h and h:IsA("BasePart") then handle = h end
			end
		end
		for i, p in ipairs(partsOf(inst)) do
			if i > 40 then break end
			pcall(function()
				firetouchinterest(hrp, p, 0)
				if handle then firetouchinterest(handle, p, 0) end
				firetouchinterest(hrp, p, 1)
				if handle then firetouchinterest(handle, p, 1) end
			end)
		end
	end
	task.wait(stay or 0.5)
	return true
end

local function equipByName(sub: string)
	local t = inventoryHas(sub)
	local ch, _, hum = getChar()
	if t and ch and hum and t.Parent ~= ch then
		selfEquip = true
		pcall(function() hum:EquipTool(t) end)
		selfEquip = false
	end
end

--------------------------------------------------------------------
-- เควสหา Saber (ทำก่อนตี Saber Expert)
-- ประตูทางเข้า = Map.Jungle.Final.Invis : Transparency == 1 แปลว่าเปิดแล้ว (ไม่ต้องทำเควส)
-- ขั้น: 1 เหยียบแผ่น 1-5 > 2 เอาคบเพลิง > 3 เผาไฟทะเลทราย > 4 เอาแก้ว > 5 รองหยดน้ำ > 6 คุยลุง/คนรวย > ตรวจประตู
--------------------------------------------------------------------
local SQ = { step = 1, tries = 0, rounds = 0 }

local function saberDoorOpen(): boolean?
	local final = mapFind("Final", "Jungle")
	local invis = final and final:FindFirstChild("Invis")
	if invis and invis:IsA("BasePart") then return invis.Transparency >= 1 end
	return nil
end

local function saberReady(): boolean
	local d = saberDoorOpen()
	if d == nil then
		streamTo(Config.SaberDoorPos)
		task.wait(0.3)
		d = saberDoorOpen()
	end
	if d == true then return true end
	if d == nil and LocalPlayer:GetAttribute("ShanksPuzzleComplete") == true then return true end
	return false
end

local function saberStep(): boolean
	if saberReady() then
		State.HoldPosition = nil
		return true
	end
	local ch, hrp = getChar()
	if not ch or not hrp then return false end
	local step = SQ.step

	if step == 1 then
		setStatus("Saber เควส 1/6: เหยียบแผ่น 1-5")
		local plates = mapFind("QuestPlates", "Jungle")
		for i = 1, 5 do
			local pl = plates and plates:FindFirstChild("Plate" .. i)
			if not pl then
				visit(Config.SaberPlatePos[i], 0.5)
				plates = plates or mapFind("QuestPlates", "Jungle")
				pl = plates and plates:FindFirstChild("Plate" .. i)
			end
			if pl then interact(pl, 0.6) end
		end
		SQ.step = 2
		SQ.tries = 0

	elseif step == 2 then
		if inventoryHas("torch") then SQ.step = 3 SQ.tries = 0 return false end
		setStatus("Saber เควส 2/6: เอาคบเพลิง")
		visit(Config.SaberRiddle1Pos, 0.4)
		local torch = mapFind("Torch", "Jungle") or mapFind("Torch")
		if torch then interact(torch, 0.8) end
		SQ.tries += 1
		if inventoryHas("torch") or SQ.tries >= 4 then SQ.step = 3 SQ.tries = 0 end

	elseif step == 3 then
		setStatus("Saber เควส 3/6: เผาไฟทะเลทราย")
		equipByName("torch")
		visit(Config.SaberBurnPos, 0.4)
		local burn = mapFind("Burn", "Desert")
		local fire = burn and (burn:FindFirstChild("Fire") or burn)
		if fire then interact(fire, 1.2) end
		SQ.tries += 1
		if SQ.tries >= 2 then SQ.step = 4 SQ.tries = 0 end

	elseif step == 4 then
		if inventoryHas("cup") then SQ.step = 5 SQ.tries = 0 return false end
		setStatus("Saber เควส 4/6: เอาแก้ว")
		visit(Config.SaberRiddle2Pos, 0.4)
		local cup = mapFind("Cup", "Desert")
		if cup then interact(cup, 0.8) end
		SQ.tries += 1
		if inventoryHas("cup") or SQ.tries >= 4 then SQ.step = 5 SQ.tries = 0 end

	elseif step == 5 then
		setStatus("Saber เควส 5/6: รองหยดน้ำ")
		equipByName("cup")
		local map = workspace:FindFirstChild("Map")
		local desert = map and map:FindFirstChild("Desert")
		streamTo(Config.SaberIcePos)
		task.wait(0.5)
		local best: Instance? = nil
		local bestD = math.huge
		if map then
			for _, d in ipairs(map:GetDescendants()) do
				if d.Name == "Cup" and not (desert and d:IsDescendantOf(desert)) then
					local p = targetPart(d)
					if p then
						local dist = (p.Position - Config.SaberIcePos).Magnitude
						if dist < bestD then bestD = dist best = d end
					end
				end
			end
		end
		if best then
			interact(best, 5) -- ยืนรอให้หยดน้ำตก
		else
			visit(Config.SaberIcePos, 3)
		end
		SQ.tries += 1
		if inventoryHas("water") or SQ.tries >= 3 then SQ.step = 6 SQ.tries = 0 end

	elseif step == 6 then
		setStatus("Saber เควส 6/6: คุยลุง/คนรวย")
		State.HoldPosition = nil
		if Remotes then
			local a: any = Remotes:FindFirstChild("ShankPuzzleRequest")
			local b: any = Remotes:FindFirstChild("RichManRequest")
			if a then pcall(function() a:InvokeServer() end) end
			if b then pcall(function() b:InvokeServer("Talk") end) end
		end
		task.wait(1)
		SQ.step = 7

	else
		-- ตรวจผล: ถ้าประตูยังไม่เปิด ลองวนทำใหม่อีก 2 รอบ
		SQ.rounds += 1
		if SQ.rounds <= 2 then
			SQ.step = 1
			SQ.tries = 0
		else
			setStatus("Saber เควสไม่ผ่าน: กดปุ่ม 'Dump เควส Saber' แล้วส่งไฟล์ให้ผู้พัฒนา")
			task.wait(3)
		end
	end
	State.HoldPosition = nil
	return false
end

-- เขียนข้อมูลของที่เกี่ยวข้องกับเควสลงไฟล์ (ส่งกลับมาให้แก้ขั้นตอนได้ตรงจุด)
local function saberDump()
	local lines: { string } = {}
	local function add(s: string) table.insert(lines, s) end
	add("== Saber dump ==")
	add("ShanksPuzzleComplete=" .. tostring(LocalPlayer:GetAttribute("ShanksPuzzleComplete")) .. " KilledSaberExpert=" .. tostring(LocalPlayer:GetAttribute("KilledSaberExpert")))
	add("door(Jungle.Final.Invis open)=" .. tostring(saberDoorOpen()))
	for _, holder in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") then add("tool: " .. t.Name) end
			end
		end
	end
	for _, p in ipairs({ Config.SaberRiddle1Pos, Config.SaberRiddle2Pos, Config.SaberBurnPos, Config.SaberIcePos, Config.SaberDoorPos }) do
		streamTo(p)
		task.wait(0.4)
	end
	local keys = { "plate", "torch", "burn", "fire", "cup", "riddle", "light", "final", "invis", "door", "icicle", "drop", "water" }
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, d in ipairs(map:GetDescendants()) do
			local n = d.Name:lower()
			local hit = false
			for _, k in ipairs(keys) do if n:find(k, 1, true) then hit = true break end end
			if hit and (d:IsA("Model") or d:IsA("BasePart") or d:IsA("Tool")) then
				local pos = ""
				pcall(function()
					local pv = d:IsA("Model") and d:GetPivot().Position or (d :: BasePart).Position
					pos = ("(%.1f, %.1f, %.1f)"):format(pv.X, pv.Y, pv.Z)
				end)
				local extra = {}
				for _, c in ipairs(d:GetDescendants()) do
					if c:IsA("ProximityPrompt") or c:IsA("ClickDetector") or c:IsA("TouchTransmitter") then
						table.insert(extra, c.ClassName .. "@" .. c.Parent.Name)
					end
				end
				local tr = d:IsA("BasePart") and (" T=" .. tostring((d :: BasePart).Transparency) .. " CC=" .. tostring((d :: BasePart).CanCollide)) or ""
				add(("%s [%s] %s%s %s"):format(d:GetFullName(), d.ClassName, pos, tr, table.concat(extra, ",")))
			end
		end
	end
	local text = table.concat(lines, "\n")
	pcall(function()
		if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
		if writefile then writefile(SAVE_DIR .. "/saber_dump.txt", text) end
	end)
	print(text)
	return #lines
end

--------------------------------------------------------------------
-- Auto Candy: ฟามมอนทุกตัวที่เกิดอยู่ในเกม (ใกล้สุดก่อน) ไม่รับเควส
--------------------------------------------------------------------
local function enemyLevelOf(e: Model): number
	local sp = e:GetAttribute("SpawnPartName")
	if typeof(sp) == "string" then
		local n = tonumber(sp:match("%[Lv%.?%s*(%d+)%]"))
		if n then return n end
	end
	local l = e:GetAttribute("Level")
	return typeof(l) == "number" and l or 1
end

local candyTarget: Model? = nil
local function pickCandyEnemy(): Model?
	local _, hrp = getChar()
	if not hrp or not Enemies then return nil end
	if candyTarget and candyTarget.Parent then
		local h = candyTarget:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then return candyTarget end
	end
	local lv = getLevel()
	local best: Model? = nil
	local bestD = math.huge
	for _, e in ipairs(Enemies:GetChildren()) do
		if e:IsA("Model") then
			local eh = e:FindFirstChildOfClass("Humanoid")
			local er = e:FindFirstChild("HumanoidRootPart")
			if eh and er and eh.Health > 0 and er:IsA("BasePart") then
				local isBoss = e:GetAttribute("IsBoss") == true
				if (Config.CandyAllowBosses or not isBoss) and enemyLevelOf(e) <= lv + Config.CandyMaxOver then
					local d = (er.Position - hrp.Position).Magnitude
					if d < bestD then bestD = d best = e end
				end
			end
		end
	end
	candyTarget = best
	return best
end

--------------------------------------------------------------------
-- PvP: ตรวจว่าใครเปิด PvP / เลือกเป้า / ESP / ล็อคเป้า / วิ่งไว
--------------------------------------------------------------------
local safeCache: { BasePart } = {}
local safeAt = 0
local function inSafeZone(pos: Vector3): boolean
	if os.clock() - safeAt > 5 then
		safeAt = os.clock()
		safeCache = {}
		local sz = workspace:FindFirstChild("SafeZones")
		if sz then
			for _, d in ipairs(sz:GetDescendants()) do
				if d:IsA("BasePart") then table.insert(safeCache, d) end
			end
		end
	end
	for _, p in ipairs(safeCache) do
		if p:IsA("Part") and p.Shape == Enum.PartType.Ball then
			if (pos - p.Position).Magnitude <= p.Size.X / 2 then return true end
		else
			local rel = p.CFrame:PointToObjectSpace(pos)
			local h = p.Size / 2
			if math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y + 30 and math.abs(rel.Z) <= h.Z then return true end
		end
	end
	return false
end

-- คืน (เปิด PvP อยู่ไหม, มั่นใจแค่ไหน) มั่นใจ = เจอ attribute ที่บอก PvP จริง
local function pvpState(plr: Player): (boolean, boolean)
	local ch = plr.Character
	if not ch then return false, false end
	for _, holder in ipairs({ plr :: Instance, ch :: Instance }) do
		for name, val in pairs(holder:GetAttributes()) do
			local ln = name:lower()
			if ln:find("pvp", 1, true) and typeof(val) == "boolean" then
				if ln:find("disable", 1, true) or ln:find("off", 1, true) then return not val, true end
				return val, true
			end
		end
	end
	if plr:GetAttribute("RespawnProtected") == true then return false, true end
	if ch:FindFirstChildOfClass("ForceField") then return false, true end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") and inSafeZone(hrp.Position) then return false, false end
	return true, false -- ตรวจจริงไม่ได้: ถือว่าเปิดถ้าไม่ได้อยู่ใน safezone
end

local function validPlayerTarget(plr: Player): boolean
	if plr == LocalPlayer then return false end
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and hum.Health > 0) then return false end
	return (pvpState(plr))
end

local pvpCurrent: Player? = nil
local pvpSince = 0
local function pvpPickTarget(): Player?
	if pvpCurrent and validPlayerTarget(pvpCurrent) and os.clock() - pvpSince < Config.PvPSwitch then
		return pvpCurrent
	end
	local _, myHrp = getChar()
	if not myHrp then return nil end
	local sure: { { P: Player, D: number } } = {}
	local guess: { { P: Player, D: number } } = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if validPlayerTarget(p) then
			local _, certain = pvpState(p)
			local hrp = (p.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
			local entry = { P = p, D = (hrp.Position - myHrp.Position).Magnitude }
			table.insert(certain and sure or guess, entry)
		end
	end
	local pool = #sure > 0 and sure or guess -- ตรวจเจอว่าเปิด PvP ก่อน ถ้าไม่เจอใช้ "ไม่ได้อยู่ใน safezone"
	table.sort(pool, function(a, b) return a.D < b.D end)
	local pick: Player? = nil
	for _, e in ipairs(pool) do
		if e.P ~= pvpCurrent then pick = e.P break end
	end
	pick = pick or (pool[1] and pool[1].P)
	pvpCurrent = pick
	pvpSince = os.clock()
	return pick
end

-- ESP
local espGui = Instance.new("Folder")
espGui.Name = "KM_ESP"
pcall(function() espGui.Parent = (gethui and gethui()) or CoreGui end)
if not espGui.Parent then espGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
local espObjs: { [Player]: { HL: Highlight, BB: BillboardGui, Lbl: TextLabel } } = {}

local function espRemove(p: Player)
	local o = espObjs[p]
	if o then
		pcall(function() o.HL:Destroy() end)
		pcall(function() o.BB:Destroy() end)
		espObjs[p] = nil
	end
end

local function espUpdate()
	local _, myHrp = getChar()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local ch = p.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if State.ESP and ch and hrp and hum then
				local o = espObjs[p]
				if not o or o.HL.Adornee ~= ch then
					espRemove(p)
					local hl = Instance.new("Highlight")
					hl.Adornee = ch
					hl.FillTransparency = 0.75
					hl.OutlineTransparency = 0
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Parent = espGui
					local bb = Instance.new("BillboardGui")
					bb.Adornee = hrp
					bb.AlwaysOnTop = true
					bb.Size = UDim2.fromOffset(170, 34)
					bb.StudsOffset = Vector3.new(0, 3.5, 0)
					bb.Parent = espGui
					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundTransparency = 1
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 13
					lbl.TextStrokeTransparency = 0.4
					lbl.TextColor3 = Color3.new(1, 1, 1)
					lbl.Parent = bb
					o = { HL = hl, BB = bb, Lbl = lbl }
					espObjs[p] = o
				end
				local on = (pvpState(p))
				local col = on and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(80, 255, 140)
				o.HL.FillColor = col
				o.HL.OutlineColor = col
				local dist = myHrp and math.floor((hrp.Position - myHrp.Position).Magnitude) or 0
				o.Lbl.Text = ("%s [%dm]\nHP %d%s"):format(p.DisplayName, dist, math.floor(hum.Health), on and " PVP" or "")
				o.Lbl.TextColor3 = col
			else
				espRemove(p)
			end
		else
			espRemove(p)
		end
	end
end

task.spawn(function()
	while alive do
		pcall(espUpdate)
		task.wait(0.2)
	end
end)
table.insert(connections, Players.PlayerRemoving:Connect(function(p) espRemove(p) end))

-- ล็อคเป้า (กล้อง + เมาส์สำหรับสกิล)
local aimPartCache: BasePart? = nil
local function aimPick(): BasePart?
	local cam = workspace.CurrentCamera
	local _, myHrp = getChar()
	if not cam or not myHrp then return nil end
	local best: BasePart? = nil
	local bestScore = math.huge
	local center = cam.ViewportSize / 2
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and validPlayerTarget(p) then
			local ch = p.Character :: Model
			local part = (ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")) :: BasePart?
			if part and (part.Position - myHrp.Position).Magnitude <= Config.AimRange then
				local sp, onScreen = cam:WorldToViewportPoint(part.Position)
				if onScreen then
					local score = (Vector2.new(sp.X, sp.Y) - center).Magnitude
					if score < bestScore then bestScore = score best = part end
				end
			end
		end
	end
	return best
end

table.insert(connections, RunService.RenderStepped:Connect(function()
	if not State.AimLock then
		aimPartCache = nil
		return
	end
	local cam = workspace.CurrentCamera
	local part = aimPick()
	aimPartCache = part
	if cam and part then
		cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position)
	end
end))

pcall(function()
	if hookmetamethod and newcclosure and checkcaller then
		local mouse = LocalPlayer:GetMouse()
		local old: any
		old = hookmetamethod(game, "__index", newcclosure(function(self: any, key: any)
			if alive and State.AimLock and aimPartCache and self == mouse and not checkcaller() then
				if key == "Hit" then return CFrame.new((aimPartCache :: BasePart).Position) end
				if key == "Target" then return aimPartCache end
			end
			return old(self, key)
		end))
	end
end)

-- วิ่งไว
local speedWasOn = false
table.insert(connections, RunService.Heartbeat:Connect(function()
	local _, _, hum = getChar()
	if not hum then return end
	if State.SpeedRun then
		speedWasOn = true
		if hum.WalkSpeed ~= Config.RunSpeed then hum.WalkSpeed = Config.RunSpeed end
	elseif speedWasOn then
		speedWasOn = false
		hum.WalkSpeed = 16
	end
end))

--------------------------------------------------------------------
-- ลดแลค: ตอนรัน (เบา) / Boot Ultra FPS (ภาพกาก ขาวดำ) / ปิดเรนเดอร์
--------------------------------------------------------------------
local function isEnemyDesc(i: Instance): boolean
	return Enemies ~= nil and i:IsDescendantOf(Enemies)
end

local function applyLowLag()
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level05 end)
	pcall(function()
		local L = game:GetService("Lighting")
		L.GlobalShadows = false
		for _, e in ipairs(L:GetChildren()) do
			if e:IsA("BlurEffect") or e:IsA("BloomEffect") or e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect") then
				e:Destroy()
			end
		end
	end)
end

local popupConns: { RBXScriptConnection } = {}
local function hidePopupLabel(d: Instance)
	if d:IsA("TextLabel") or d:IsA("TextButton") then
		local t = d.Text:lower()
		local n = d.Name:lower()
		local isLevelUp = t:find("level up", 1, true) or t:find("levelup", 1, true) or n:find("levelup", 1, true)
		local isGain = t:match("^%s*%+%s*[%d,%.]+%s*e?xp") or t:match("^%s*%+%s*[%d,%.]+%s*xp") or n:find("expgain", 1, true) or n:find("xpgain", 1, true)
		if isLevelUp or isGain then
			d.Visible = false
		end
	end
end

local ultraOn = false
local function applyUltraFps()
	if ultraOn then return end
	ultraOn = true
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	pcall(function()
		local L = game:GetService("Lighting")
		L.GlobalShadows = false
		L.FogEnd = 9e9
		L.Brightness = 2
		for _, e in ipairs(L:GetChildren()) do
			if e:IsA("PostEffect") or e:IsA("Atmosphere") or e:IsA("Sky") then e:Destroy() end
		end
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = -1 -- ขาวดำ
		cc.Parent = L
	end)
	pcall(function()
		local T = workspace.Terrain
		T.WaterWaveSize = 0
		T.WaterWaveSpeed = 0
		T.WaterReflectance = 0
		T.Decoration = false
	end)

	local function simplify(d: Instance)
		if d == anchorPart or d == waterPart then return end
		if isEnemyDesc(d) then return end
		if LocalPlayer.Character and d:IsDescendantOf(LocalPlayer.Character) then return end
		if d:IsA("BasePart") then
			if d.Name ~= "WaterShield" then
				d.Material = Enum.Material.SmoothPlastic
				d.Color = Color3.fromRGB(128, 128, 128)
				d.CastShadow = false
				if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
			end
		elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Explosion") then
			d:Destroy()
		elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			d.Enabled = false
		elseif d:IsA("SpecialMesh") then
			pcall(function() d.TextureId = "" end)
		elseif d:IsA("BillboardGui") and d.Name:lower():find("damage", 1, true) then
			d:Destroy()
		end
	end

	-- ผู้เล่นอื่น: ซ่อนโมเดล (เก็บ Humanoid/HRP ไว้ให้ ESP/ล็อคเป้ายังใช้ได้)
	local function hidePlayerChar(ch: Model)
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") then d.Transparency = 1
			elseif d:IsA("Accessory") or d:IsA("Decal") or d:IsA("ShirtGraphic") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ParticleEmitter") then d:Destroy() end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			if p.Character then pcall(hidePlayerChar, p.Character) end
			table.insert(connections, p.CharacterAdded:Connect(function(c) task.wait(1) pcall(hidePlayerChar, c) end))
		end
	end
	table.insert(connections, Players.PlayerAdded:Connect(function(p)
		table.insert(connections, p.CharacterAdded:Connect(function(c) task.wait(1) pcall(hidePlayerChar, c) end))
	end))

	task.spawn(function()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			pcall(simplify, d)
			n += 1
			if n % 400 == 0 then task.wait() end
		end
	end)
	table.insert(connections, workspace.DescendantAdded:Connect(function(d) pcall(simplify, d) end))

	-- ซ่อนข้อความเลเวลอัพ / +EXP บนจอ (ไม่แตะหลอด EXP)
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, d in ipairs(pg:GetDescendants()) do pcall(hidePopupLabel, d) end
		table.insert(connections, pg.DescendantAdded:Connect(function(d)
			task.defer(function() pcall(hidePopupLabel, d) end)
			if d:IsA("TextLabel") then
				d:GetPropertyChangedSignal("Text"):Connect(function() pcall(hidePopupLabel, d) end)
			end
		end))
	end
end

local function setNoRender(on: boolean)
	pcall(function() RunService:Set3dRenderingEnabled(not on) end)
end

local function kenBuy(): boolean
	local ev: any = Remotes and Remotes:FindFirstChild("COMMMMMM")
	if not ev then return false end
	local ok = pcall(function() ev:InvokeServer("KenTalk", "Start") end)
	return ok
end

local function farmActive(): boolean
	return State.AutoFarm or State.AutoSaber or State.AutoCandy or State.PvPHunt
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
					if not saberStep() then
						setEnemyRef(nil)
						return
					end
					local boss = findAliveEnemy(Config.SaberBossName)
					if not boss then
						setStatus("Auto Saber: ไปหา " .. Config.SaberBossName)
						pcall(function() LocalPlayer:RequestStreamAroundAsync(Config.SaberBossSpawn, 3) end)
						local targetPos = Config.SaberBossSpawn + Vector3.new(0, 25, 0)
						hrp.CFrame = CFrame.new(targetPos)
						State.HoldPosition = targetPos
						task.wait(0.35)
						boss = findAliveEnemy(Config.SaberBossName)
					end
					if boss then
						setEnemyRef(boss)
						setStatus("Auto Saber: ตี " .. Config.SaberBossName)
						return
					end
					setStatus("Auto Saber: บอสยังไม่เกิด")
				end

				if State.PvPHunt then
					local plr = pvpPickTarget()
					if plr and plr.Character then
						setEnemyRef(plr.Character)
						setStatus("PvP: ล่า " .. plr.DisplayName)
						return
					end
					setStatus("PvP: ไม่มีเป้าหมาย (ทุกคนอยู่ safezone) -> ฟามต่อ")
				end

				if State.AutoCandy then
					local e = pickCandyEnemy()
					if e then
						setEnemyRef(e)
						setStatus(("Candy: ตี %s"):format(tostring(e:GetAttribute("SpawnName") or e.Name)))
					else
						setEnemyRef(nil)
						setStatus("Candy: รอมอนเกิด...")
					end
					return
				end

				if not State.AutoFarm then
					setEnemyRef(nil)
					setStatus("เปิดระบบหลัก (ปิดฟามเลเวล)")
					return
				end

				local mob, isl, mode = pickTarget()
				if not mob or not isl then
					setEnemyRef(nil)
					setStatus("ไม่พบเป้าหมาย")
					return
				end
				State.Target = mob
				State.TargetIsland = isl

				ensureQuestForTarget(mob, isl)

				local primary = findAliveEnemy(mob.Name)
				if primary then
					setEnemyRef(primary)
					missingSince[mob.Name] = nil
					local tag = mode == "BOSS" and "ล่าบอส" or "ฟามหลัก"
					setStatus(("%s %s Lv.%d [%s #%d]"):format(tag, mob.Name, mob.Level, tostring(isl.Quest or "ไม่มีเควส"), mob.Number))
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
						setStatus(("รอมอนหลัก %s | ตีมอนใกล้ %s"):format(mob.Name, tostring(sec:GetAttribute("SpawnName"))))
					else
						setEnemyRef(nil)
						setStatus(("รอ %s เกิด..."):format(mob.Name))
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

-- ตี M1 รัวๆ + สลับถือ/เก็บอาวุธไวๆ แบบไม่ค้าง
local function getM1Remote(tool: Tool): RemoteEvent?
	local r = tool:FindFirstChild("M1Remote", true)
	if r and r:IsA("RemoteEvent") then return r end
	local g = ReplicatedStorage:FindFirstChild("M1Remote", true)
	if g and g:IsA("RemoteEvent") then return g end
	return nil
end

-- ยิง M1Remote(1) รัวๆ ด้วยอาวุธที่ถืออยู่ (ตรวจจับจากของที่ถือ) ไม่สลับถือ/เก็บแล้ว
-- ถ้าอาวุธที่เลือกไว้ยังไม่ได้ถือ จะถือให้อัตโนมัติ (ไม่ถือซ้ำถี่ๆ)
local FIRE_ARG = 1
local function heldM1(ch: Model): (Tool?, RemoteEvent?)
	for _, item in ipairs(ch:GetChildren()) do
		if item:IsA("Tool") then
			local r = item:FindFirstChild("M1Remote") or item:FindFirstChild("M1Remote", true)
			if r and r:IsA("RemoteEvent") then return item, r end
		end
	end
	return nil, nil
end

local function attackLoop()
	local lastEquip = 0
	while alive do
		local spd = Config.SpeedTable[math.clamp(Config.Burst, 1, #Config.SpeedTable)]
		if State.Enabled and farmActive() and not State.FruitBusy then
			local ok, err = pcall(function()
				local enemy = currentEnemy
				if not enemy or not enemy.Parent then return end
				local eh = enemy:FindFirstChildOfClass("Humanoid")
				if not eh or eh.Health <= 0 then return end
				local ch, ahrp, hum = getChar()
				if not ch or not hum or not ahrp then return end
				local aer = enemy:FindFirstChild("HumanoidRootPart")
				if not aer or not aer:IsA("BasePart") or (ahrp.Position - aer.Position).Magnitude > 30 then return end

				local held, m1 = heldM1(ch)
				local want = State.SelectedTool ~= "" and State.SelectedTool or nil
				if not held or (want and held.Name ~= want) then
					if os.clock() - lastEquip > 0.3 then
						lastEquip = os.clock()
						local tool = nil
						if want then
							local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
							tool = (bp and bp:FindFirstChild(want)) or ch:FindFirstChild(want)
						end
						tool = tool or getAttackTool()
						if tool and tool:IsA("Tool") and tool.Parent ~= ch then
							selfEquip = true
							hum:EquipTool(tool)
							selfEquip = false
						end
					end
					if not m1 then return end
				end
				if not m1 then return end
				for _ = 1, spd.n do
					m1:FireServer(FIRE_ARG)
				end
			end)
			selfEquip = false
			if not ok then warn("[AutoFarm:attack]", err) end
		end
		task.wait(spd.wait + Config.AttackDelay)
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

	if not farmActive() or State.FruitBusy then return end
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
-- ฟังก์ชันเสริม: Auto Buso / ซื้อ EXP x2
--------------------------------------------------------------------
local BusoRemote: any = Remotes and Remotes:FindFirstChild("EquipBuso")
local TestingEvent: any = Remotes and Remotes:FindFirstChild("TestingEvent")

local function fireBuso()
	if BusoRemote and BusoRemote:IsA("RemoteEvent") then
		pcall(function() BusoRemote:FireServer() end)
	end
end

local function busoAfterSpawn()
	if not State.AutoBuso then return end
	task.wait(Config.BusoDelayAfterSpawn)
	if alive and State.AutoBuso then fireBuso() end
end
table.insert(connections, LocalPlayer.CharacterAdded:Connect(function()
	task.spawn(busoAfterSpawn)
end))
if State.AutoBuso and LocalPlayer.Character then
	task.spawn(busoAfterSpawn)
end

-- ฟังก์ชันเสริมร้านค้า/สุ่มผล/อัพสตัต
local function testingBuy(a: string, b: string, c: number, d: number)
	local ev: any = Remotes and Remotes:FindFirstChild("TestingEvent")
	if ev and ev:IsA("RemoteFunction") then
		return pcall(function() return ev:InvokeServer(a, b, c, d) end)
	end
	return false
end

task.spawn(function()
	while alive do
		if State.AutoCandyFruit then testingBuy("CandyFruit", "Buy", 1, 1) end
		task.wait(Config.CandyFruitInterval)
	end
end)

task.spawn(function()
	while alive do
		if State.AutoBFRandom then
			local ev: any = Remotes and Remotes:FindFirstChild("BFRandom")
			if ev then
				pcall(function()
					if ev:IsA("RemoteFunction") then ev:InvokeServer("Buy") elseif ev:IsA("RemoteEvent") then ev:FireServer("Buy") end
				end)
			end
			local t0 = os.clock()
			while alive and State.AutoBFRandom and os.clock() - t0 < Config.BFRandomInterval do task.wait(0.25) end
		else
			task.wait(0.25)
		end
	end
end)

task.spawn(function()
	while alive do
		if State.AutoStat then
			local ev: any = Remotes and Remotes:FindFirstChild("RequestAddStat")
			if ev and ev:IsA("RemoteEvent") then pcall(function() ev:FireServer(State.StatChoice, 1) end) end
		end
		task.wait(Config.StatInterval)
	end
end)

task.spawn(function()
	while alive do
		if State.AutoExp and TestingEvent and TestingEvent:IsA("RemoteFunction") then
			pcall(function() TestingEvent:InvokeServer("Candy", "Buy", 1, 1) end)
		end
		task.wait(Config.ExpBuyInterval)
	end
end)

--------------------------------------------------------------------
-- HTTP / ใบอนุญาต / แอดมิน
--------------------------------------------------------------------
local function httpFn(): any
	return (syn and syn.request) or (http and http.request) or http_request or request
end

local ADMIN_TOKEN_FILE = SAVE_DIR .. "/admin_token.txt"
local LICENSE_CACHE_FILE = SAVE_DIR .. "/license_cache.json"

local function readTextFile(path: string): string?
	local ok, res = pcall(function()
		if isfile and readfile and isfile(path) then return readfile(path) end
		return nil
	end)
	if ok then return res end
	return nil
end
local function writeTextFile(path: string, text: string)
	pcall(function()
		if not writefile then return end
		if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
		writefile(path, text)
	end)
end

local adminToken = (readTextFile(ADMIN_TOKEN_FILE) or ""):gsub("%s+", "")

local function isAdminName(): boolean
	local me = LocalPlayer.Name:lower()
	for _, n in ipairs(Config.AdminNames) do
		if n:lower() == me then return true end
	end
	return false
end
local IS_ADMIN = isAdminName()

local lastApiError = ""
local function api(path: string, body: any, useToken: boolean?): any
	local fn = httpFn()
	if Config.LicenseUrl == "" then return nil end
	if not fn then lastApiError = "ตัวรันไม่มีฟังก์ชัน request/http_request" return nil end
	local headers: any = { ["Content-Type"] = "application/json" }
	if useToken or adminToken ~= "" then headers["X-Admin-Token"] = adminToken end
	local ok, res = pcall(fn, {
		Url = (Config.LicenseUrl :: string):gsub("%s+", ""):gsub("/+$", "") .. path,
		Method = "POST",
		Headers = headers,
		Body = HttpService:JSONEncode(body),
	})
	if not ok or not res then lastApiError = "request ล้มเหลว: " .. tostring(res) return nil end
	local code = res.StatusCode or 0
	if code < 200 or code >= 300 then lastApiError = "HTTP " .. tostring(code) .. " " .. tostring(res.Body):sub(1, 80) return nil end
	local okd, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
	if okd then return data end
	lastApiError = "ตอบกลับไม่ใช่ JSON: " .. tostring(res.Body):sub(1, 80)
	return nil
end

local License = {
	Enabled = Config.LicenseUrl ~= "",
	ExpiresAt = 0,
	ServerNow = 0,
	FetchedClock = 0,
	Admin = false,
}

local function licenseRemaining(): number
	return License.ExpiresAt - (License.ServerNow + (os.clock() - License.FetchedClock))
end

local function doKick()
	alive = false
	State.Enabled = false
	pcall(function() LocalPlayer:Kick(Config.KickMessage) end)
end

local function ping(): boolean
	local data = api("/ping", {
		userId = LocalPlayer.UserId,
		name = LocalPlayer.Name,
		display = LocalPlayer.DisplayName,
		running = State.Enabled,
		trialDays = Config.TrialDays,
	})
	if data and data.ok then
		License.ExpiresAt = data.expiresAt
		License.ServerNow = data.now
		License.FetchedClock = os.clock()
		License.Admin = data.admin == true
		writeTextFile(LICENSE_CACHE_FILE, HttpService:JSONEncode({ exp = data.expiresAt, uid = LocalPlayer.UserId }))
		return true
	end
	if data and not data.ok then lastApiError = "เซิร์ฟเวอร์ปฏิเสธ: " .. tostring(data.error) end
	return false
end

if License.Enabled then
	local okFirst = false
	for attempt = 1, 3 do
		okFirst = ping()
		if okFirst then break end
		task.wait(1.5)
	end
	if not okFirst then
		local raw = readTextFile(LICENSE_CACHE_FILE)
		local exp = 0
		if raw then
			local okc, d = pcall(function() return HttpService:JSONDecode(raw) end)
			if okc and d and d.uid == LocalPlayer.UserId then exp = d.exp end
		end
		License.ExpiresAt = exp
		License.ServerNow = os.time()
		License.FetchedClock = os.clock()
		if exp == 0 then
			warn("[LICENSE] " .. lastApiError)
			pcall(function() LocalPlayer:Kick("เชื่อมต่อเซิร์ฟเวอร์ใบอนุญาตไม่ได้ — ลองใหม่อีกครั้ง\n[" .. lastApiError .. "]") end)
			return
		end
	end
	if not License.Admin and licenseRemaining() <= 0 then
		doKick()
		return
	end
	task.spawn(function()
		while alive do
			task.wait(Config.PingInterval)
			if not alive then break end
			pcall(ping)
			if not License.Admin and licenseRemaining() <= 0 then
				doKick()
				break
			end
		end
	end)
end

local function fmtDur(sec: number): string
	if sec <= 0 then return "หมดเวลา" end
	local d = math.floor(sec / 86400)
	local h = math.floor((sec % 86400) / 3600)
	local m = math.floor((sec % 3600) / 60)
	if d > 0 then return ("%d วัน %d ชม. %d นาที"):format(d, h, m) end
	if h > 0 then return ("%d ชม. %d นาที"):format(h, m) end
	return ("%d นาที %d วิ"):format(m, math.floor(sec % 60))
end

--------------------------------------------------------------------
-- พื้นหลัง
--------------------------------------------------------------------
local BG_B64 = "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"

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64Lookup: { [number]: number } = {}
for i = 1, 64 do B64Lookup[string.byte(B64, i)] = i - 1 end

local function b64decode(data: string): string
	data = data:gsub("[^%w%+/=]", "")
	local out: { string } = {}
	for i = 1, #data, 4 do
		local a, b, c, d = string.byte(data, i, i + 3)
		local n = (B64Lookup[a] or 0) * 262144 + (B64Lookup[b] or 0) * 4096 + (B64Lookup[c or 61] or 0) * 64 + (B64Lookup[d or 61] or 0)
		local b1 = n // 65536
		local b2 = (n // 256) % 256
		local b3 = n % 256
		if c == 61 or c == nil then
			table.insert(out, string.char(b1))
		elseif d == 61 or d == nil then
			table.insert(out, string.char(b1, b2))
		else
			table.insert(out, string.char(b1, b2, b3))
		end
	end
	return table.concat(out)
end

local function imageExt(bytes: string): string?
	if bytes:sub(1, 4) == "\137PNG" then return ".png" end
	if bytes:sub(1, 2) == "\255\216" then return ".jpg" end
	return nil
end

local function loadBackgroundAsset(): string?
	local gca = (getcustomasset :: any) or (getsynasset :: any)
	if not (writefile and gca) then return nil end

	local bytes: string? = nil
	local src = (USER_BG_URL ~= "" and USER_BG_URL or Config.BackgroundSource :: string):gsub("^%s+", ""):gsub("%s+$", "")
	if src:match("^https?://") then
		local fn = httpFn()
		if fn then
			local ok, res = pcall(fn, { Url = src, Method = "GET" })
			if ok and res and res.Body and imageExt(res.Body) then bytes = res.Body end
		end
	end
	if not bytes and USER_BG_B64 ~= "" then
		local clean = USER_BG_B64:gsub("^%s*data:[^,]*,", ""):gsub("%s+", "")
		local ok, dec = pcall(b64decode, clean)
		if ok and imageExt(dec) then bytes = dec end
	end
	if not bytes then
		local ok, dec = pcall(b64decode, BG_B64)
		if ok and imageExt(dec) then bytes = dec end
	end
	if not bytes then return nil end

	local path = BG_DIR .. "/hub_bg" .. (imageExt(bytes) :: string)
	local okw = pcall(function()
		if makefolder then
			if not isfolder or not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
			if not isfolder or not isfolder(BG_DIR) then makefolder(BG_DIR) end
		end
		writefile(path, bytes :: string)
	end)
	if not okw then return nil end
	local oka, id = pcall(function() return gca(path) end)
	if oka and typeof(id) == "string" and id ~= "" then return id end
	return nil
end

--------------------------------------------------------------------
-- UI
--------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "KaimookHub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in pairs(props) do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 60, 60)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 190, 40)),
	ColorSequenceKeypoint.new(0.34, Color3.fromRGB(90, 235, 90)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(50, 220, 255)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(80, 100, 255)),
	ColorSequenceKeypoint.new(0.84, Color3.fromRGB(200, 70, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 60, 60)),
})
local rainbowGradients: { UIGradient } = {}
local function addRainbowStroke(parent: Instance, thickness: number)
	local st = make("UIStroke", { Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(1, 1, 1) }, parent)
	local g = make("UIGradient", { Color = RAINBOW }, st)
	table.insert(rainbowGradients, g)
end

local WIN_W, WIN_H = 350, 480

local frame = make("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(WIN_W, WIN_H),
	Position = UDim2.fromOffset(90, 70),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
	Visible = true,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, frame)
make("UIGradient", {
	Rotation = 45,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(125, 45, 255)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 40, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 160, 40)),
	}),
}, frame)
addRainbowStroke(frame, 3)

local girl = make("ImageLabel", {
	Name = "Girl",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(1, 1),
	Size = UDim2.fromOffset(300, 323),
	BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Crop,
	ImageTransparency = 1,
	ZIndex = 1,
}, frame)

local dim = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 8, 20),
	BorderSizePixel = 0,
	ZIndex = 2,
}, frame)
make("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.55, 0.5),
		NumberSequenceKeypoint.new(1, 0.82),
	}),
}, dim)

local title = make("TextLabel", {
	Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -110, 0, 26),
	BackgroundTransparency = 1, Text = Config.HubName, TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBlack, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
}, frame)
make("UIStroke", { Thickness = 1.2, Color = Color3.fromRGB(80, 0, 90), Transparency = 0.2 }, title)
make("TextLabel", {
	Position = UDim2.fromOffset(14, 33), Size = UDim2.new(1, -110, 0, 16),
	BackgroundTransparency = 1, Text = "ฟังก์ชันฟาร์ม • ปรับคอนฟิกต่าง ๆ", TextColor3 = Color3.fromRGB(235, 225, 255),
	Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
}, frame)

local closeBtn = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(28, 28),
	BackgroundColor3 = Color3.fromRGB(30, 20, 45), BackgroundTransparency = 0.25, Text = "×",
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 18, ZIndex = 6, AutoButtonColor = true,
}, frame)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, closeBtn)

local tabBar = make("Frame", {
	Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -24, 0, 28), BackgroundTransparency = 1, ZIndex = 5,
}, frame)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, tabBar)

local pages: { [string]: ScrollingFrame } = {}
local tabButtons: { [string]: TextButton } = {}

local function newPage(name: string): ScrollingFrame
	local p = make("ScrollingFrame", {
		Name = name,
		Position = UDim2.fromOffset(10, 92), Size = UDim2.new(1, -20, 1, -150),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 5, Visible = false,
	}, frame)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, p)
	pages[name] = p
	return p
end

local function showTab(name: string)
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, b in pairs(tabButtons) do
		b.BackgroundColor3 = (n == name) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(30, 20, 45)
		b.TextColor3 = (n == name) and Color3.fromRGB(40, 10, 70) or Color3.new(1, 1, 1)
	end
end

local function newTab(name: string, label: string)
	local b = make("TextButton", {
		Size = UDim2.fromOffset(72, 28), BackgroundColor3 = Color3.fromRGB(30, 20, 45), BackgroundTransparency = 0.2,
		Text = label, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), ZIndex = 6,
	}, tabBar)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	b.MouseButton1Click:Connect(function() showTab(name) end)
	tabButtons[name] = b
end

local farmPage = newPage("farm")
newTab("farm", "ฟาร์ม")
local extraPage = newPage("extra")
newTab("extra", "เสริม")
local pvpPage = newPage("pvp")
newTab("pvp", "PvP")
local adminPage: ScrollingFrame? = nil
if IS_ADMIN then
	adminPage = newPage("admin")
	newTab("admin", "แอดมิน")
end

local order = 0
local function nextOrder(): number order += 1 return order end

local toggleRenderers: { () -> () } = {}
local function rowBase(parent: Instance, height: number): Frame
	local f = make("Frame", {
		Size = UDim2.new(1, -4, 0, height), BackgroundColor3 = Color3.fromRGB(18, 12, 30), BackgroundTransparency = 0.35,
		BorderSizePixel = 0, LayoutOrder = nextOrder(), ZIndex = 5,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 9) }, f)
	return f
end

local function addToggle(parent: Instance, label: string, get: () -> boolean, set: (boolean) -> ())
	local b = make("TextButton", {
		Size = UDim2.new(1, -4, 0, 34), BackgroundColor3 = Color3.fromRGB(18, 12, 30), BackgroundTransparency = 0.35,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = nextOrder(), ZIndex = 5,
		AutoButtonColor = false, Text = "",
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 9) }, b)
	make("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -80, 1, 0), BackgroundTransparency = 1, Text = label,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
	}, b)
	local pill = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(40, 20),
		BackgroundColor3 = Color3.fromRGB(80, 80, 95), BorderSizePixel = 0, ZIndex = 6,
	}, b)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	local knob = make("Frame", {
		Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, ZIndex = 7,
	}, pill)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local function render()
		local on = get()
		pill.BackgroundColor3 = on and Color3.fromRGB(60, 210, 120) or Color3.fromRGB(80, 80, 95)
		knob.Position = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
	end
	b.MouseButton1Click:Connect(function()
		set(not get())
		render()
		saveSettings()
	end)
	table.insert(toggleRenderers, render)
	render()
end

local function addButton(parent: Instance, text: string, onClick: (TextButton) -> ()): TextButton
	local b = make("TextButton", {
		Size = UDim2.new(1, -4, 0, 34), BackgroundColor3 = Color3.fromRGB(18, 12, 30), BackgroundTransparency = 0.35,
		Text = text, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = nextOrder(), ZIndex = 5,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 9) }, b)
	b.MouseButton1Click:Connect(function() onClick(b) end)
	return b
end

local function setMain(v: boolean)
	State.Enabled = v
	if not v then
		setStatus("ปิดอยู่")
		State.HoldPosition = nil
		anchorPart.Parent = nil
	end
end

addToggle(farmPage, "ระบบฟาร์มหลัก", function() return State.Enabled end, setMain)
addToggle(farmPage, "ฟามเลเวล", function() return State.AutoFarm end, function(v) State.AutoFarm = v end)
addToggle(farmPage, "รับเควสอัตโนมัติ", function() return State.AutoQuest end, function(v) State.AutoQuest = v end)
addToggle(farmPage, "เก็บผลไม้ (ลำดับที่ 1)", function() return State.AutoFruit end, function(v) State.AutoFruit = v end)
addToggle(farmPage, "Auto Saber (ทำเควสหา Saber แล้วตีบอส)", function() return State.AutoSaber end, function(v)
	State.AutoSaber = v
	if v then SQ.step = 1 SQ.tries = 0 SQ.rounds = 0 end
end)
addToggle(farmPage, "Auto Candy (ฟามมอนทุกตัวที่เกิด)", function() return State.AutoCandy end, function(v) State.AutoCandy = v end)

do
	local row = rowBase(farmPage, 54)
	local lbl = make("TextLabel", {
		Position = UDim2.fromOffset(12, 2), Size = UDim2.new(1, -24, 0, 22), BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Text = "",
	}, row)
	local hit = make("Frame", {
		Position = UDim2.new(0, 8, 0, 28), Size = UDim2.new(1, -16, 0, 24), BackgroundTransparency = 1, ZIndex = 7,
	}, row)
	local track = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(1, -8, 0, 6),
		BackgroundColor3 = Color3.fromRGB(80, 80, 95), BorderSizePixel = 0, ZIndex = 7,
	}, hit)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 120, 200), BorderSizePixel = 0, ZIndex = 8 }, track)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 9,
	}, track)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local lo, hi = Config.MinAttackHeight, Config.MaxAttackHeight
	local function render()
		local frac = math.clamp((Config.AttackHeight - lo) / (hi - lo), 0, 1)
		fill.Size = UDim2.fromScale(frac, 1)
		knob.Position = UDim2.fromScale(frac, 0.5)
		lbl.Text = ("ความสูงตอนฟาม: %.2f studs  (%d ถึง %d)"):format(Config.AttackHeight, lo, hi)
	end
	local dragging = false
	local function setFromX(x: number)
		local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		Config.AttackHeight = math.floor((lo + rel * (hi - lo)) * 100 + 0.5) / 100 -- ทศนิยม 2 ตำแหน่ง
		render()
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			saveSettings()
		end
	end))
	render()
end

do
	local names = { "x1 (ทุก 0.1 วิ)", "x2 (0.03 วิ)", "x3 (0.01 วิ)", "x4 (ทุกเฟรม)", "x5 สูงสุด (ทุกเฟรม x3)" }
	local function label(): string return "ความเร็วตี: " .. names[Config.Burst] end
	addButton(farmPage, label(), function(b)
		Config.Burst = Config.Burst % #names + 1
		b.Text = label()
		saveSettings()
	end)
end

do
	local function label(): string
		return "อาวุธฟาม: " .. (State.SelectedTool ~= "" and State.SelectedTool or "อัตโนมัติ") .. "  ⟳"
	end
	addButton(farmPage, label(), function(b)
		local names = { "" }
		for _, t in ipairs(allTools()) do table.insert(names, t.Name) end
		local idx = table.find(names, State.SelectedTool) or 1
		State.SelectedTool = names[idx % #names + 1]
		b.Text = label()
		saveSettings()
	end)
end

addToggle(extraPage, "Auto Buso (เปิดตอนรัน / เกิดใหม่)", function() return State.AutoBuso end, function(v)
	State.AutoBuso = v
	if v then task.spawn(fireBuso) end
end)
addToggle(extraPage, "Auto ซื้อ EXP x2 (ทุก 0.3 วิ)", function() return State.AutoExp end, function(v) State.AutoExp = v end)
addToggle(extraPage, "ออโต้สุ่มผล (ใช้โคเคน ทุก 0.3 วิ)", function() return State.AutoCandyFruit end, function(v) State.AutoCandyFruit = v end)
addToggle(extraPage, "ออโต้สุ่มผล BFRandom (ทุก 10 วิ)", function() return State.AutoBFRandom end, function(v) State.AutoBFRandom = v end)
local function flashButton(b: TextButton, base: string, ok: boolean)
	b.Text = base .. (ok and "  ✓" or "  ✗")
	task.delay(1.2, function() if b.Parent then b.Text = base end end)
end
for _, it in ipairs({
	{ "ซื้อของลำดับที่ 3", "Candy", 3 },
	{ "ซื้อหมวกซานต้า", "CandyHats", 2 },
	{ "รีสตัต", "Candy", 2 },
}) do
	local text, a, d = it[1], it[2], it[3]
	addButton(extraPage, text, function(b)
		local ok = testingBuy(a, "Buy", 1, d)
		flashButton(b, text, ok)
	end)
end
do
	local stats = { "Melee", "Defense", "Sword", "Gun", "Blox Fruit" }
	local function label(): string return "อัพสตัตที่เลือก: " .. State.StatChoice .. "  ⟳" end
	addButton(extraPage, label(), function(b)
		local idx = table.find(stats, State.StatChoice) or 0
		State.StatChoice = stats[idx % #stats + 1]
		b.Text = label()
	end)
	addToggle(extraPage, "ออโต้อัพสตัต (ทุก 0.01 วิ)", function() return State.AutoStat end, function(v) State.AutoStat = v end)
end
addButton(extraPage, "ซื้อฮาคิสังเกต (Ken)", function(b)
	local ok = kenBuy()
	b.Text = "ซื้อฮาคิสังเกต (Ken)" .. (ok and "  ✓" or "  ✗")
	task.delay(1.5, function() if b.Parent then b.Text = "ซื้อฮาคิสังเกต (Ken)" end end)
end)
addButton(extraPage, "Boot Ultra FPS (ภาพกาก ขาวดำ ลดแลคสุด)", function(b)
	applyUltraFps()
	b.Text = "Boot Ultra FPS: เปิดแล้ว (ย้อนกลับต้อง rejoin)"
end)
local noRenderOn = false
addToggle(extraPage, "ปิดเรนเดอร์ 3D (No Render) *ถ้ามอนไม่เกิดให้ปิด", function() return noRenderOn end, function(v) noRenderOn = v setNoRender(v) end)
addButton(extraPage, "Dump เควส Saber (ไฟล์ saber_dump.txt)", function(b)
	b.Text = "กำลัง Dump..."
	task.spawn(function()
		local n = saberDump()
		b.Text = ("Dump แล้ว %d บรรทัด -> PR_AutoFarm_Configs/saber_dump.txt"):format(n)
	end)
end)
addToggle(extraPage, "กันตกแมพ / ล็อกตัว", function() return Config.AntiFall end, function(v)
	Config.AntiFall = v
	if not v then anchorPart.Parent = nil State.HoldPosition = nil end
end)
addToggle(extraPage, "กันน้ำ", function() return State.WaterWalk end, function(v) State.WaterWalk = v end)

local statusLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(1, -150, 0, 46),
	BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 6, Text = "",
}, frame)
make("UIStroke", { Thickness = 1, Color = Color3.fromRGB(40, 0, 60), Transparency = 0.3 }, statusLabel)

local adminRows: { [number]: any } = {}
local adminStatusLbl: TextLabel? = nil
local adminSearch = ""
addToggle(pvpPage, "PvP ล่าผู้เล่น (วาปหา 10 วิแล้วเปลี่ยนเป้า)", function() return State.PvPHunt end, function(v) State.PvPHunt = v end)
addToggle(pvpPage, "ล็อคเป้า Aimbot (กล้อง+สกิล)", function() return State.AimLock end, function(v) State.AimLock = v end)
addToggle(pvpPage, "ESP ผู้เล่น (แดง=เปิด PvP เขียว=ปลอดภัย)", function() return State.ESP end, function(v) State.ESP = v end)
addToggle(pvpPage, "วิ่งไว", function() return State.SpeedRun end, function(v) State.SpeedRun = v end)
do
	local speeds = { 32, 50, 60, 80, 120, 200 }
	local function label(): string return ("ความเร็ววิ่ง: %d  ⟳"):format(Config.RunSpeed) end
	addButton(pvpPage, label(), function(b)
		local idx = table.find(speeds, Config.RunSpeed) or 0
		Config.RunSpeed = speeds[idx % #speeds + 1]
		b.Text = label()
	end)
end

if IS_ADMIN and adminPage then
	local ap = adminPage :: ScrollingFrame

	local tokRow = rowBase(ap, 36)
	local tokBox = make("TextBox", {
		Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -92, 1, -10), BackgroundColor3 = Color3.fromRGB(35, 25, 55),
		Text = adminToken, PlaceholderText = "ADMIN TOKEN", TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = Color3.fromRGB(160, 150, 190),
		Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6, TextXAlignment = Enum.TextXAlignment.Left,
	}, tokRow)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, tokBox)
	local tokBtn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(70, 26),
		BackgroundColor3 = Color3.fromRGB(60, 210, 120), Text = "บันทึก", TextColor3 = Color3.fromRGB(10, 40, 20),
		Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 6,
	}, tokRow)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, tokBtn)
	tokBtn.MouseButton1Click:Connect(function()
		adminToken = tokBox.Text:gsub("%s+", "")
		writeTextFile(ADMIN_TOKEN_FILE, adminToken)
		tokBtn.Text = "แล้ว ✓"
		task.delay(1, function() tokBtn.Text = "บันทึก" end)
	end)

	local searchRow = rowBase(ap, 36)
	local searchBox = make("TextBox", {
		Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 1, -10), BackgroundColor3 = Color3.fromRGB(35, 25, 55),
		Text = "", PlaceholderText = "🔍 ค้นหาชื่อ / ไอดี", TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = Color3.fromRGB(160, 150, 190),
		Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6, TextXAlignment = Enum.TextXAlignment.Left,
	}, searchRow)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, searchBox)

	adminStatusLbl = make("TextLabel", {
		Size = UDim2.new(1, -4, 0, 18), BackgroundTransparency = 1, Text = "ยังไม่ได้เชื่อมต่อ", TextColor3 = Color3.fromRGB(235, 225, 255),
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(), ZIndex = 6,
	}, ap)

	local function matches(rec: any): boolean
		if adminSearch == "" then return true end
		local q = adminSearch:lower()
		return tostring(rec.userId):find(q, 1, true) ~= nil
			or tostring(rec.name):lower():find(q, 1, true) ~= nil
			or tostring(rec.display):lower():find(q, 1, true) ~= nil
	end

	local function applyFilter()
		for _, r in pairs(adminRows) do
			r.frame.Visible = matches(r.rec)
		end
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		adminSearch = searchBox.Text
		applyFilter()
	end)

	local function makeRow(rec: any): any
		local f = make("Frame", {
			Size = UDim2.new(1, -4, 0, 82), BackgroundColor3 = Color3.fromRGB(18, 12, 30), BackgroundTransparency = 0.3,
			BorderSizePixel = 0, ZIndex = 5,
		}, ap)
		make("UICorner", { CornerRadius = UDim.new(0, 9) }, f)
		local av = make("ImageLabel", {
			Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromRGB(40, 30, 60),
			Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(rec.userId), ZIndex = 6,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
		local dot = make("Frame", {
			Position = UDim2.fromOffset(38, 38), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(120, 120, 130),
			BorderSizePixel = 0, ZIndex = 8,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		make("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(18, 12, 30) }, dot)
		local nameL = make("TextLabel", {
			Position = UDim2.fromOffset(56, 6), Size = UDim2.new(1, -64, 0, 18), BackgroundTransparency = 1, Text = "",
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
		}, f)
		local stL = make("TextLabel", {
			Position = UDim2.fromOffset(56, 24), Size = UDim2.new(1, -64, 0, 14), BackgroundTransparency = 1, Text = "",
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(220, 210, 245), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
		}, f)
		local timeL = make("TextLabel", {
			Position = UDim2.fromOffset(56, 38), Size = UDim2.new(1, -64, 0, 14), BackgroundTransparency = 1, Text = "",
			Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.fromRGB(255, 225, 140), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
		}, f)
		local box = make("TextBox", {
			Position = UDim2.fromOffset(8, 54), Size = UDim2.new(1, -96, 0, 22), BackgroundColor3 = Color3.fromRGB(35, 25, 55),
			Text = "1", PlaceholderText = "จำนวนวัน", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 12, ZIndex = 6,
			ClearTextOnFocus = false,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
		local add = make("TextButton", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 54), Size = UDim2.fromOffset(74, 22),
			BackgroundColor3 = Color3.fromRGB(60, 210, 120), Text = "+ เพิ่มเวลา", TextColor3 = Color3.fromRGB(10, 40, 20),
			Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 6,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, add)
		local row = { frame = f, dot = dot, nameL = nameL, stL = stL, timeL = timeL, rec = rec }
		add.MouseButton1Click:Connect(function()
			local days = tonumber(box.Text)
			if not days then return end
			add.Text = "..."
			local res = api("/admin/add", { userId = row.rec.userId, days = days }, true)
			add.Text = (res and res.ok) and "สำเร็จ ✓" or "ผิดพลาด"
			if res and res.ok then
				row.rec.expiresAt = res.expiresAt
				row.rec.baseNow = res.now
				row.rec.baseClock = os.clock()
			end
			task.delay(1.2, function() add.Text = "+ เพิ่มเวลา" end)
		end)
		return row
	end

	local function adminPoll()
		local data = api("/admin/list", {}, true)
		if not data or not data.users then
			if adminStatusLbl then (adminStatusLbl :: TextLabel).Text = "เชื่อมต่อไม่ได้ / TOKEN ไม่ถูกต้อง" end
			return
		end
		local online, running = 0, 0
		for _, u in ipairs(data.users) do
			local r = adminRows[u.userId]
			if not r then
				r = makeRow(u)
				adminRows[u.userId] = r
			end
			r.rec = u
			u.baseNow = data.now
			u.baseClock = os.clock()
			local isOnline = (data.now - u.lastSeen) < Config.PingInterval * 2 + 10
			r.isOnline = isOnline
			r.isRunning = isOnline and u.running == 1
			if isOnline then online += 1 end
			if r.isRunning then running += 1 end
			r.nameL.Text = ("%s  (@%s)"):format(u.display, u.name)
			r.frame.LayoutOrder = 100 + (r.isRunning and 0 or (isOnline and 1000 or 2000)) + (u.userId % 997)
		end
		if adminStatusLbl then
			(adminStatusLbl :: TextLabel).Text = ("ผู้ใช้ทั้งหมด %d • ออนไลน์ %d • กำลังฟาร์ม %d"):format(#data.users, online, running)
		end
		applyFilter()
	end

	task.spawn(function()
		while alive do
			if License.Enabled then pcall(adminPoll) end
			task.wait(5)
		end
	end)
	task.spawn(function()
		while alive do
			for _, r in pairs(adminRows) do
				local u = r.rec
				local remain = u.expiresAt - (u.baseNow + (os.clock() - u.baseClock))
				if u.admin == 1 then
					r.timeL.Text = "แอดมิน (ไม่หมดอายุ)"
				else
					r.timeL.Text = "เหลือ: " .. fmtDur(remain)
				end
				if r.isRunning then
					r.dot.BackgroundColor3 = Color3.fromRGB(60, 210, 120)
					r.stL.Text = "🟢 ออนไลน์ • กำลังรันสคริปต์ฟาร์ม"
				elseif r.isOnline then
					r.dot.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
					r.stL.Text = "🟡 ออนไลน์ • เปิดสคริปต์แต่ยังไม่ได้ฟาร์ม"
				else
					r.dot.BackgroundColor3 = Color3.fromRGB(120, 120, 130)
					r.stL.Text = "⚫ ออฟไลน์ • เห็นล่าสุด " .. fmtDur(math.max(0, u.baseNow + (os.clock() - u.baseClock) - u.lastSeen)) .. "ก่อน"
				end
			end
			task.wait(1)
		end
	end)
	if not License.Enabled then
		(adminStatusLbl :: TextLabel).Text = "ยังไม่ได้ตั้งค่า LicenseUrl (ดูวิธีตั้งค่าในแชท)"
	end
end

showTab("farm")

--------------------------------------------------------------------
-- ปุ่มเปิด/ปิด UI เล็ก (มุมซ้ายบน มีรูป + ชื่อ hub) ลากย้ายได้
--------------------------------------------------------------------
local miniBtn = make("ImageButton", {
	Name = "Toggle",
	Position = UDim2.new(0, 14, 0, 14), Size = UDim2.fromOffset(72, 72),
	BackgroundColor3 = Color3.fromRGB(255, 70, 150), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop,
	ImageTransparency = 1, AutoButtonColor = false, ZIndex = 20,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, miniBtn)
make("UIGradient", {
	Rotation = 45,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(125, 45, 255)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 40, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 160, 40)),
	}),
}, miniBtn)
addRainbowStroke(miniBtn, 2)
local miniName = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 2), BackgroundTransparency = 1,
	Text = Config.HubName, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 10, ZIndex = 22,
}, miniBtn)
make("UIStroke", { Thickness = 1.2, Color = Color3.fromRGB(60, 0, 80) }, miniName)

miniBtn.MouseButton1Click:Connect(function() frame.Visible = not frame.Visible end)
closeBtn.MouseButton1Click:Connect(function() frame.Visible = false end)

local function makeDraggable(handle: GuiObject, target: GuiObject)
	local dragging, dragStart, startPos = false, Vector2.zero, target.Position
	table.insert(connections, handle.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(i.Position.X, i.Position.Y)
			startPos = target.Position
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(i: InputObject)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = Vector2.new(i.Position.X, i.Position.Y) - dragStart
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end
makeDraggable(title, frame)
makeDraggable(tabBar, frame)
makeDraggable(miniBtn, miniBtn)

task.spawn(function()
	local id = loadBackgroundAsset()
	if id and alive then
		girl.Image = id
		girl.ImageTransparency = 0.02
		miniBtn.Image = id
		miniBtn.ImageTransparency = 0
	end
end)

table.insert(connections, RunService.RenderStepped:Connect(function()
	local rot = (os.clock() * 70) % 360
	for _, g in ipairs(rainbowGradients) do g.Rotation = rot end
end))

task.spawn(function()
	while alive do
		pcall(function()
			local lic = ""
			if License.Enabled then
				lic = License.Admin and "\nสิทธิ์: แอดมิน" or ("\nเหลือเวลา: " .. fmtDur(licenseRemaining()))
			end
			statusLabel.Text = ("สถานะ: %s\nเลเวล: %d%s"):format(State.Status, getLevel(), lic)
		end)
		task.wait(0.25)
	end
end)

--------------------------------------------------------------------
-- เชื่อม Loop
--------------------------------------------------------------------
task.spawn(function()
	while alive do
		pcall(scanWorld)
		task.wait(15)
	end
end)

if Enemies then
	table.insert(connections, Enemies.ChildAdded:Connect(function(c)
		task.spawn(function()
			local t0 = os.clock()
			while c.Parent and not c:GetAttribute("SpawnName") and os.clock() - t0 < 1 do task.wait() end
			local nm = c:GetAttribute("SpawnName")
			local tgt = State.Target
			local want = (tgt and nm == tgt.Name) or (State.AutoSaber and nm == Config.SaberBossName)
			if not want or not State.Enabled then return end
			local er = c:WaitForChild("HumanoidRootPart", 1.5)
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

if LOW_LAG_ON_RUN then task.spawn(applyLowLag) end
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
		pcall(function() waterPart:Destroy() end)
		pcall(function() anchorPart:Destroy() end)
		pcall(function() espGui:Destroy() end)
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
	end,
}