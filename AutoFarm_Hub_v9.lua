if game.PlaceId ~= 75616037906915 then
	game:GetService("Players").LocalPlayer:Kick("ไม่ใช่แมพนี้นะ งื้อๆ")
	return
end

-- =====================================================================
-- ตัวแปรที่แก้ง่าย (แก้ตรงนี้ที่เดียว)
-- =====================================================================
local USER_BG_URL = "https://i.ibb.co/kstfvFPQ/4097491b-a3e0-438d-a785-65b5dfee2645.jpg"   -- ลิงก์รูปพื้นหลังแบบตรงๆ (.png/.jpg) ถ้าใส่ จะใช้ก่อน
local USER_BG_B64 = ""   -- หรือวาง base64 ของรูปตรงนี้ (จะมี data:image/...;base64, นำหน้าหรือขึ้นบรรทัดใหม่ก็ได้)
-- ถ้าเว้นว่างทั้งสองอย่าง จะใช้รูปเริ่มต้นที่ฝังไว้
local UI_FALLBACK_TRANSPARENCY = 0.25 -- ตอนไม่มีรูป: พื้นหลังดำ/เทา โปร่งใส 0-1 (0.25 = เห็นพื้นหลังเกมนิดๆ)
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
	BehindDist = 4,          -- ลอยอยู่ข้างหลังมอนกี่ studs (ติดลบ = ข้างหน้า)
	MinBehind = -20,
	MaxBehind = 20,
	FaceFlat = true,         -- หันหน้าเข้าหามอนแนวนอนเสมอ (ตัวไม่เอียง)
	SkillSpamInterval = 0.05,
	SkillDuration = 0,           -- เวลาสกิลที่ส่งให้เซิร์ฟเวอร์ (0 = สั้นสุด) เกมส่งปกติ 0.25 / 1 / 2
	SkillKeepGameDuration = false, -- true = ใช้เวลาเดิมของเกม (ถ้า 0 ไม่ผ่าน ลองเปิดตัวนี้)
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
	SaberNpcPos = { ["Wenlock"] = Vector3.new(1416.3, 86.9, -1286.7), ["Sick Man"] = Vector3.new(1461.7, 85.3, -1390.5), ["Sword Dealer of the East"] = Vector3.new(1432.5, 86.0, -1388.4) },
	SaberBurnPos = Vector3.new(1113.0, 5.5, 4351.3),
	SaberRiddle2Pos = Vector3.new(1101.7, 4.6, 4365.3),
	SaberIcePos = Vector3.new(1394.9, 43.5, -1321.9), -- ตำแหน่ง ParticleDrop (หยดน้ำ) จากดัมพ์ ศูนย์กลางเกาะน้ำแข็ง (915,-8,-1370) เป็นทะเล ห้ามใช้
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
	MissingTimeout = 90,      -- รอมอนหลักเกิดนานสุดกี่วินาที ก่อนยอมลดไปตัวที่ต่ำกว่า (กันค้างถ้าพิกัดผิด)
	ProbeInterval = 5,
	SecondaryRadius = 350,
	BlacklistTime = 60,
	AllowSecondary = false,   -- ระหว่างรอมอนหลักเกิด: true = ตีมอนใกล้ๆ (เลเวลต่ำกว่า) ไปก่อน / false = ยืนรอมอนหลัก ไม่สลับไปมอนเลเวลอื่น
	SecondaryMaxLevelDrop = 50, -- ใช้เมื่อเปิด AllowSecondary: มอนที่ตีแทนต้องไม่ต่ำกว่ามอนหลักเกินกี่เลเวล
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
	BringFruit = false,
	NoCooldown = false,
	AutoSkill = false,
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
local waitPing: { [string]: number } = {}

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
		local bring = State.BringFruit
		if not bring then hrp.CFrame = handle.CFrame + Vector3.new(0, 2, 0) end
		local startedAt = os.clock()
		while alive and State.Enabled and fruit.Parent and os.clock() - startedAt < 3 do
			local picked = fruit:FindFirstAncestorOfClass("Backpack") ~= nil or fruit:FindFirstAncestorOfClass("Humanoid") ~= nil
				or (fruit.Parent == LocalPlayer.Character)
			if picked then break end
			if bring and os.clock() - startedAt > 1.5 then
				bring = false -- ดึงไม่เข้า (ผลไม้ไม่ใช่ของเรา) -> วาปไปเก็บแทน
				hrp.CFrame = handle.CFrame + Vector3.new(0, 2, 0)
			end
			if bring and handle.Parent then
				pcall(function()
					handle.CanCollide = false
					handle.AssemblyLinearVelocity = Vector3.zero
					handle.CFrame = hrp.CFrame
				end)
			end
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

local function findSecondary(center: Vector3, lv: number, primaryName: string, primaryLv: number): Model?
	if not Enemies or not Config.AllowSecondary then return nil end
	local best: Model? = nil
	local bestD = Config.SecondaryRadius
	for _, e in ipairs(Enemies:GetChildren()) do
		if e:IsA("Model") and not e:GetAttribute("IsBoss") then
			local sn = e:GetAttribute("SpawnName")
			local lbl = e:GetAttribute("SpawnPartName")
			local elv = typeof(lbl) == "string" and tonumber(string.match(lbl, "%[Lv%.%s*(%d+)%]")) or nil
			local eh = e:FindFirstChildOfClass("Humanoid")
			local er = e:FindFirstChild("HumanoidRootPart")
			if sn ~= Config.SaberBossName and sn ~= primaryName and elv and elv <= lv and elv >= primaryLv - Config.SecondaryMaxLevelDrop and eh and eh.Health > 0 and er and er:IsA("BasePart") then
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
	if LocalPlayer:GetAttribute("ShanksPuzzleComplete") == true then return true end -- ดัมพ์ของคนที่ทำเสร็จแล้วเป็น true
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
		task.wait(0.6)

		-- จุดปล่อยหยดน้ำจริง: ตำแหน่งของ ParticleEmitter ใน ParticleDrop (ไม่ใช้ศูนย์กลางโมเดล)
		local drop = mapFind("ParticleDrop", "Ice") or mapFind("ParticleDrop")
		local src = Config.SaberIcePos
		if drop then
			local found = false
			for _, d in ipairs(drop:GetDescendants()) do
				if d:IsA("ParticleEmitter") then
					local op = ownerPart(d)
					if op then src = op.Position found = true break end
				end
			end
			if not found then
				local tp = targetPart(drop)
				src = tp and tp.Position or drop:GetPivot().Position
			end
		end

		-- หาพื้นใต้จุดหยด แล้วไปยืนตรงนั้น ถือแก้วค้างไว้
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { ch, waterPart, anchorPart }
		local ground = workspace:Raycast(src, Vector3.new(0, -300, 0), rp)
		local stand = (ground and ground.Position or (src - Vector3.new(0, 12, 0))) + Vector3.new(0, 3, 0)
		hrp.CFrame = CFrame.new(stand)
		hrp.AssemblyLinearVelocity = Vector3.zero
		State.HoldPosition = stand
		task.wait(6) -- ยืนรอให้หยดน้ำตกใส่แก้ว

		-- แก้วที่วางอยู่ใกล้จุดหยด (ถ้ามี) ลองจิ้มด้วย
		if not inventoryHas("water") and map then
			local best: Instance? = nil
			local bestD = 120
			for _, d in ipairs(map:GetDescendants()) do
				if d.Name == "Cup" and not (desert and d:IsDescendantOf(desert)) then
					local p = targetPart(d)
					if p then
						local dist = (p.Position - src).Magnitude
						if dist < bestD then bestD = dist best = d end
					end
				end
			end
			if best then interact(best, 3) end
		end
		SQ.tries += 1
		if inventoryHas("water") or SQ.tries >= 3 then SQ.step = 6 SQ.tries = 0 end

	elseif step == 6 then
		setStatus("Saber เควส 6/6: คุยลุง/คนรวย")
		local function callRemotes()
			if Remotes then
				local a: any = Remotes:FindFirstChild("ShankPuzzleRequest")
				local b: any = Remotes:FindFirstChild("RichManRequest")
				if a then pcall(function() a:InvokeServer() end) end
				if b then pcall(function() b:InvokeServer("Talk") end) end
			end
		end
		-- NPC บนเกาะน้ำแข็ง (พิกัดจากดัมพ์) ไปยืนใกล้ๆ แล้วเรียกรีโมท เผื่อเซิร์ฟเวอร์เช็คระยะ
		local npcs = workspace:FindFirstChild("NPCs")
		for _, n in ipairs({ "Wenlock", "Sick Man", "Sword Dealer of the East" }) do
			if LocalPlayer:GetAttribute("ShanksPuzzleComplete") == true then break end
			local npc = npcs and npcs:FindFirstChild(n)
			local pos = Config.SaberNpcPos[n]
			if npc and npc:IsA("Model") then pos = npc:GetPivot().Position end
			if pos then
				visit(pos + Vector3.new(0, 0, 4), 0.5)
				callRemotes()
				task.wait(0.4)
			end
		end
		callRemotes()
		State.HoldPosition = nil
		task.wait(0.8)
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

local function plrLevel(p: Player): number?
	local a = p:GetAttribute("Level")
	if typeof(a) == "number" then return a end
	local o = p:FindFirstChild("Level")
	if o and o:IsA("ValueBase") then return (o :: any).Value end
	local d = p:FindFirstChild("Data")
	o = d and d:FindFirstChild("Level")
	if o and o:IsA("ValueBase") then return (o :: any).Value end
	local ls = p:FindFirstChild("leaderstats")
	o = ls and ls:FindFirstChild("Level")
	if o and o:IsA("ValueBase") then return (o :: any).Value end
	local ca = p.Character and p.Character:GetAttribute("Level")
	if typeof(ca) == "number" then return ca end
	return nil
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
					bb.Size = UDim2.fromOffset(210, 34)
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
				local lv = plrLevel(p)
				o.Lbl.Text = ("%s%s [%dm]\nHP %d%s"):format(lv and ("[Lv." .. tostring(lv) .. "] ") or "", p.DisplayName, dist, math.floor(hum.Health), on and " PVP" or "")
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
	local _, myHrp = getChar()
	if not myHrp then return nil end
	local best: BasePart? = nil
	local bestD = math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local ch = p.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local part = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head")) :: BasePart?
			if hum and hum.Health > 0 and part then
				local d = (part.Position - myHrp.Position).Magnitude
				if d <= Config.AimRange and d < bestD then bestD = d best = part end -- ล็อกคนที่ใกล้ที่สุดในระยะ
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

-- วิ่งไว: ตั้ง WalkSpeed ทุกเฟรม + ถ้าเกมรีเซ็ตกลับ (WalkSpeed ไม่ค้าง) จะดันตำแหน่งเสริมให้ตามทิศที่เดิน
local speedWasOn = false
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	local _, hrp, hum = getChar()
	if not hum or not hrp then return end
	if State.SpeedRun then
		speedWasOn = true
		local cur = hum.WalkSpeed
		local reverted = cur < Config.RunSpeed - 0.5
		if reverted then
			hum.WalkSpeed = Config.RunSpeed
			local md = hum.MoveDirection
			if md.Magnitude > 0.1 then
				local extra = math.max(0, Config.RunSpeed - cur)
				hrp.CFrame = hrp.CFrame + md.Unit * extra * dt
			end
		end
	elseif speedWasOn then
		speedWasOn = false
		hum.WalkSpeed = 16
	end
end))

--------------------------------------------------------------------
-- Skill No Cooldown (ทดลอง / เดาจาก remote ที่เห็นใน Cobalt)
-- หลักการ: ดักจับ FireServer ของ SkillState / Remote ตอนที่คุณกดสกิลเองตามปกติ (HoldStart -> ActionStart -> update ...)
-- แล้วยิงชุดเดิมซ้ำถี่ๆ ขณะกดปุ่มค้าง + ล้าง SkillBusy/UsingSkill ฝั่งเรา
-- ถ้าเซิร์ฟเวอร์เช็คคูลดาวน์เอง อาจไม่ได้ผล: ปุ่ม "เซฟบันทึกสกิล" จะเขียนไฟล์ให้ส่งมาดู
--------------------------------------------------------------------
-- จากล็อกจริงของเกม: SkillState(HoldStart,key,0) -> [Remote(key,true,dir,pos)] -> SkillState(ActionStart,key,เวลาสกิล)
--   -> [Remote(key,false,dir,pos)] -> SkillState(HoldEnd,key,0) -> SkillState(ActionEnd,key,0)
-- Remote(key, ...) มีเฉพาะสกิลที่ "เล็ง" (key อยู่ arg แรก) / SkillState key อยู่ arg ที่สอง
local skillState: Instance? = nil
local skillRemote: Instance? = nil
local skillAim: { [string]: boolean } = {}   -- สกิลไหนมี Remote เล็ง
local skillDur: { [string]: number } = {}    -- เวลาสกิลที่เกมส่งมา (ActionStart arg3)
local skillLog: { string } = {}
local skillHeld: { [string]: boolean } = {}
local SKILL_NAMES = { Z = true, X = true, C = true, V = true, F = true }

local function fmtArg(v: any): string
	local t = typeof(v)
	if t == "Vector3" then return ("V3(%.2f,%.2f,%.2f)"):format(v.X, v.Y, v.Z) end
	if t == "CFrame" then return "CFrame" end
	return tostring(v)
end

pcall(function()
	if hookmetamethod and newcclosure and getnamecallmethod and checkcaller then
		local old: any
		old = hookmetamethod(game, "__namecall", newcclosure(function(self: any, ...)
			local m = getnamecallmethod()
			if alive and m == "FireServer" and not checkcaller() and typeof(self) == "Instance" then
				local nm = (self :: Instance).Name
				if nm == "SkillState" or nm == "Remote" then
					local packed = table.pack(...)
					pcall(function()
						if nm == "SkillState" then
							skillState = self
							local k = tostring(packed[2])
							if packed[1] == "ActionStart" and typeof(packed[3]) == "number" then skillDur[k] = packed[3] end
						else
							skillRemote = self
							local k = tostring(packed[1])
							if SKILL_NAMES[k] then skillAim[k] = true end
						end
						if #skillLog < 300 then
							local parts = {}
							for i = 1, packed.n do table.insert(parts, fmtArg(packed[i])) end
							table.insert(skillLog, nm .. "(" .. table.concat(parts, ", ") .. ")")
						end
					end)
				end
			end
			return old(self, ...)
		end))
	end
end)

local SKILL_KEYS = { [Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C", [Enum.KeyCode.V] = "V", [Enum.KeyCode.F] = "F" }
table.insert(connections, UserInputService.InputBegan:Connect(function(input, gp)
	local k = SKILL_KEYS[input.KeyCode]
	if k and not gp then skillHeld[k] = true end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
	local k = SKILL_KEYS[input.KeyCode]
	if k then skillHeld[k] = false end
end))

-- ยิงชุดสกิลเอง: ทิศ/ตำแหน่งชี้ไปที่ aimAt (ถ้าไม่ระบุใช้เมาส์) / เวลาสกิล = 0 (Config.SkillDuration) หรือใช้ค่าเดิมของเกม
local function castSkill(key: string, aimAt: Vector3?)
	local st: any = skillState
	if not st then return end
	local _, hrp = getChar()
	local rm: any = skillRemote
	pcall(function()
		local origin = hrp and hrp.Position or Vector3.zero
		local target = aimAt or LocalPlayer:GetMouse().Hit.Position
		local dir = (target - origin)
		dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, -1)
		local dur = Config.SkillKeepGameDuration and (skillDur[key] or 0.25) or Config.SkillDuration
		st:FireServer("HoldStart", key, 0)
		if rm and skillAim[key] then rm:FireServer(key, true, dir, origin) end
		st:FireServer("ActionStart", key, dur)
		if rm and skillAim[key] then rm:FireServer(key, false, dir, origin) end
		st:FireServer("HoldEnd", key, 0)
		st:FireServer("ActionEnd", key, 0)
	end)
end

task.spawn(function()
	local autoIdx = 0
	local autoOrder = { "Z", "X", "C", "V" }
	while alive do
		if State.NoCooldown then
			local ch = LocalPlayer.Character
			if ch then
				for _, t in ipairs(ch:GetChildren()) do
					if t:IsA("Tool") then
						if t:GetAttribute("SkillBusy") == true then t:SetAttribute("SkillBusy", false) end
						if t:GetAttribute("UsingSkill") == true then t:SetAttribute("UsingSkill", false) end
					end
				end
			end
			for k, held in pairs(skillHeld) do
				if held then castSkill(k) end
			end
			if State.AutoSkill and State.Enabled and currentEnemy and currentEnemy.Parent then
				local er = currentEnemy:FindFirstChild("HumanoidRootPart") :: BasePart?
				autoIdx = autoIdx % #autoOrder + 1
				castSkill(autoOrder[autoIdx], er and er.Position or nil)
			end
		end
		task.wait(Config.SkillSpamInterval)
	end
end)

local function saveSkillLog(): string
	local txt = table.concat(skillLog, "\n")
	pcall(function()
		if writefile then
			if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
			writefile(SAVE_DIR .. "/skill_log.txt", txt)
		end
	end)
	return ("บันทึก %d บรรทัด -> %s/skill_log.txt"):format(#skillLog, SAVE_DIR)
end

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

				if State.AutoSaber and LocalPlayer:GetAttribute("KilledSaberExpert") == true then
					State.AutoSaber = false
					setStatus("Auto Saber: ได้ Saber แล้ว (ปิดโหมดนี้ให้)")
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

					local sec = findSecondary(mob.Spawn, getLevel(), mob.Name, mob.Level)
					if sec then
						setEnemyRef(sec)
						setStatus(("รอมอนหลัก %s | ตีมอนใกล้ %s"):format(mob.Name, tostring(sec:GetAttribute("SpawnName"))))
					else
						setEnemyRef(nil)
						setStatus(("รอ %s เกิด... (ไม่สลับไปมอนอื่น)"):format(mob.Name))
						-- ทุก 15 วินาที ขอให้เกมโหลดจุดเกิดใหม่ + กลับไปยืนที่จุดเกิด (เผื่อโดนลากไป/มอนยังไม่โหลด)
						if os.clock() - (waitPing[mob.Name] or since) > 15 then
							waitPing[mob.Name] = os.clock()
							pcall(function() LocalPlayer:RequestStreamAroundAsync(mob.Spawn, 3) end)
							local spawnWaitPos = mob.Spawn + Vector3.new(0, 20, 0)
							hrp.CFrame = CFrame.new(spawnWaitPos)
							State.HoldPosition = spawnWaitPos
						end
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
	local ch, hrp, hum0 = getChar()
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

	local farming = farmActive() and not State.FruitBusy
	if hum0 then
		if farming then
			if hum0.AutoRotate then hum0.AutoRotate = false end -- ล็อกการหมุน ไม่ให้หันไปทางอื่น
		elseif not hum0.AutoRotate then
			hum0.AutoRotate = true
		end
	end
	if not farming then return end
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
	local fwd = er.CFrame.LookVector
	local flatFwd = Vector3.new(fwd.X, 0, fwd.Z)
	if flatFwd.Magnitude < 0.01 then flatFwd = Vector3.new(0, 0, 1) end
	local pos = er.Position - flatFwd.Unit * Config.BehindDist + Vector3.new(0, Config.AttackHeight, 0)
	local aimAt = er.Position
	if Config.FaceFlat and Vector3.new(er.Position.X - pos.X, 0, er.Position.Z - pos.Z).Magnitude > 0.5 then
		aimAt = Vector3.new(er.Position.X, pos.Y, er.Position.Z) -- หันหน้าตรงเข้าหามอน ไม่ก้มเงย
	end
	hrp.CFrame = CFrame.lookAt(pos, aimAt)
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
local BG_B64 = "" -- รูปเริ่มต้นถูกเอาออกแล้ว (ใส่รูปที่ USER_BG_URL / USER_BG_B64 ด้านบนสุด)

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

local WIN_W, WIN_H = 430, 430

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
make("UICorner", { CornerRadius = UDim.new(0, 30) }, frame)
local frameGrad = make("UIGradient", {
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
addToggle(farmPage, "Bring Fruit (ดึงผลไม้มาหาตัว ไม่วาปไปเก็บ)", function() return State.BringFruit end, function(v) State.BringFruit = v end)
addToggle(farmPage, "Auto Saber (ทำเควสหา Saber แล้วตีบอส)", function() return State.AutoSaber end, function(v)
	State.AutoSaber = v
	if v then SQ.step = 1 SQ.tries = 0 SQ.rounds = 0 end
end)
addToggle(farmPage, "ตีมอนใกล้ๆ ตอนรอมอนหลักเกิด (อาจเป็นเลเวลต่ำกว่า)", function() return Config.AllowSecondary end, function(v) Config.AllowSecondary = v end)
addToggle(farmPage, "Auto Candy (ฟามมอนทุกตัวที่เกิด)", function() return State.AutoCandy end, function(v) State.AutoCandy = v end)

local function addSlider(parent: Instance, lo: number, hi: number, get: () -> number, set: (number) -> (), fmt: (number) -> string)
	local row = rowBase(parent, 54)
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

	local function render()
		local frac = math.clamp((get() - lo) / (hi - lo), 0, 1)
		fill.Size = UDim2.fromScale(frac, 1)
		knob.Position = UDim2.fromScale(frac, 0.5)
		lbl.Text = fmt(get())
	end
	local dragging = false
	local function setFromX(x: number)
		local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		set(math.floor((lo + rel * (hi - lo)) * 100 + 0.5) / 100) -- ทศนิยม 2 ตำแหน่ง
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


addSlider(farmPage, Config.MinAttackHeight, Config.MaxAttackHeight, function() return Config.AttackHeight end,
	function(v) Config.AttackHeight = v end,
	function(v) return ("ความสูงตอนฟาม: %.2f studs  (%d ถึง %d)"):format(v, Config.MinAttackHeight, Config.MaxAttackHeight) end)
addSlider(farmPage, Config.MinBehind, Config.MaxBehind, function() return Config.BehindDist end,
	function(v) Config.BehindDist = v end,
	function(v) return ("ลอยหลังมอน: %.2f studs  (ติดลบ = ข้างหน้า)"):format(v) end)
addToggle(farmPage, "หันหน้าเข้ามอนแนวนอน (ตัวไม่เอียง)", function() return Config.FaceFlat end, function(v) Config.FaceFlat = v end)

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
local function addNumberBox(parent: Instance, label: string, get: () -> number, set: (number) -> ())
	local row = rowBase(parent, 36)
	make("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -110, 1, 0), BackgroundTransparency = 1, Text = label,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
	}, row)
	local box = make("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(86, 24),
		BackgroundColor3 = Color3.fromRGB(35, 25, 55), Text = tostring(get()), TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6,
	}, row)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, box)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n then set(n) end
		box.Text = tostring(get())
	end)
end

addToggle(pvpPage, "PvP ล่าผู้เล่น (วาปหา 10 วิแล้วเปลี่ยนเป้า)", function() return State.PvPHunt end, function(v) State.PvPHunt = v end)
addToggle(pvpPage, "ล็อคเป้า Aimbot (คนใกล้สุดในระยะ)", function() return State.AimLock end, function(v) State.AimLock = v end)
addToggle(pvpPage, "ESP ผู้เล่น (แดง=เปิด PvP เขียว=ปลอดภัย + เลเวล)", function() return State.ESP end, function(v) State.ESP = v end)
addToggle(pvpPage, "วิ่งไว", function() return State.SpeedRun end, function(v) State.SpeedRun = v end)
addNumberBox(pvpPage, "ความเร็ววิ่ง (พิมพ์เลข)", function() return Config.RunSpeed end, function(v) Config.RunSpeed = math.clamp(v, 16, 500) end)
addToggle(pvpPage, "Skill No Cooldown (ทดลอง)", function() return State.NoCooldown end, function(v) State.NoCooldown = v end)
addToggle(pvpPage, "ใช้สกิลออโต้ตอนฟาม (ต้องกดสกิลเองครั้งแรกให้บันทึกก่อน)", function() return State.AutoSkill end, function(v) State.AutoSkill = v end)
addToggle(pvpPage, "สกิล: ใช้เวลาสกิลเดิมของเกม (ถ้า 0 ไม่ได้ผล)", function() return Config.SkillKeepGameDuration end, function(v) Config.SkillKeepGameDuration = v end)
addButton(pvpPage, "เซฟบันทึกสกิล (ส่งไฟล์ให้ผมดู)", function(b)
	b.Text = saveSkillLog()
	task.delay(3, function() b.Text = "เซฟบันทึกสกิล (ส่งไฟล์ให้ผมดู)" end)
end)
addButton(pvpPage, "คัดลอกพิกัดตัวเอง (Vector3)", function(b)
	local _, hrp = getChar()
	if hrp then
		local p = hrp.Position
		local txt = ("Vector3.new(%.1f, %.1f, %.1f)"):format(p.X, p.Y, p.Z)
		pcall(function() if setclipboard then setclipboard(txt) end end)
		b.Text = txt
		task.delay(3, function() b.Text = "คัดลอกพิกัดตัวเอง (Vector3)" end)
	end
end)
addNumberBox(pvpPage, "ระยะ Aimbot (พิมพ์เลข studs)", function() return Config.AimRange end, function(v) Config.AimRange = math.clamp(v, 5, 5000) end)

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

-- หน้าตา: ไม่มีรูป = พื้นหลังดำ/เทา โปร่งใสนิดๆ  /  มีรูป = ไล่สีม่วง-ชมพู-ส้ม + รูป
local miniGrad = miniBtn:FindFirstChildOfClass("UIGradient")
local function setSkin(withImage: boolean)
	if withImage then
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		frame.BackgroundTransparency = 0
		frameGrad.Enabled = true
		dim.Visible = true
		miniBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 150)
		miniBtn.BackgroundTransparency = 0
		if miniGrad then miniGrad.Enabled = true end
	else
		frame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		frame.BackgroundTransparency = UI_FALLBACK_TRANSPARENCY
		frameGrad.Enabled = false
		dim.Visible = false
		miniBtn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		miniBtn.BackgroundTransparency = UI_FALLBACK_TRANSPARENCY
		if miniGrad then miniGrad.Enabled = false end
	end
end
setSkin(false)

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
		setSkin(true)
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
