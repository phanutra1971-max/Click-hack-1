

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
-- Config / ตั้งค่าชื่อ UI + รูปพื้นหลัง (แก้ตรงนี้ได้เลย ผู้เล่นแก้ไม่ได้)
--------------------------------------------------------------------
local Config = {
	HubName = "kaimook .exe",
	-- รูปพื้นหลัง: ปล่อยว่างไว้ = ใช้รูปที่ฝังมาในสคริปต์ / หรือใส่ลิงก์ "ไฟล์รูปตรงๆ" (.png/.jpg) เช่น https://i.imgur.com/xxxx.png
	-- (ลิงก์หน้าเว็บ/หน้า store ของ Roblox ใช้ไม่ได้ เพราะไม่ใช่ไฟล์รูป)
	BackgroundSource = "",
	-- ระบบใบอนุญาต/แอดมิน: ใส่ URL ของ Cloudflare Worker ที่ deploy แล้ว (ว่าง = ปิดระบบ ใช้ได้ฟรีไม่จำกัด)
	LicenseUrl = "https://kaimook-license.xanda7621.workers.dev/",
	TrialDays = 3,
	PingInterval = 30,
	AdminNames = { "Epic_6gKUm", "aoyuiop_yui" },
	KickMessage = "หมดเวลาทดลองใช้ 3 วันแล้ว — อ้อนแอดมินสิ ;-;",
	BusoDelayAfterSpawn = 2,
	ExpBuyInterval = 0.3,

	AttackHeight = 8,
	MinAttackHeight = 2,
	MaxAttackHeight = 25,
	QuestRefresh = 1,
	FruitScanDelay = 0,       -- ตัดสินใจทุกเฟรม (0 = task.wait() 1 เฟรม)
	FruitScanInterval = 0.25, -- สแกนหาผลไม้ถี่แค่นี้ (กันหน่วง)
	SwapTool = true,          -- สลับ ถือ/เก็บ อาวุธรัวๆ ระหว่างตี
	Burst = 5,
	SwapEvery = 2,            -- โหมดสลับ: ยิงกี่เฟรมต่อการถือ 1 ครั้ง (ถือ > ยิง x SwapEvery > เก็บ > ถือ ...)
	SwapWatchdog = 5,         -- ถ้าสลับแล้ว 5 วิ ศัตรูไม่เสียเลือดเลย -> ปิดสลับอัตโนมัติ (ตีแบบถือค้างแทน)
	AttackDelay = 0,
	-- ===== ระบบล่าบอส =====
	HuntMinLevel = 175,       -- เลเวลต่ำกว่านี้ไม่วนกลับไปล่าบอส
	WatchInterval = 3,        -- เช็คบอสที่ยังไม่โหลดทีละตัวทุก ๆ กี่วินาที (หมุนเวียน)
	BossAliveTTL = 30,        -- จำว่าบอสเกิดไว้กี่วินาที
	HuntBosses = { "Warden", "Chief Warden", "Swan", "Magma Admiral", "Fishman Lord", "Wysper", "Thunder God", "Cyborg" },
	SaberBossName = "Saber Expert",
	SaberBossSpawn = Vector3.new(-1484, 23, -86),
	AutoDiscover = false,
	MissingTimeout = 25,     -- รอมอนหลักเกิดนานเท่านี้ (วินาที) และไม่มีมอนรองให้ตี ถึงจะถอยลง 1 ขั้น
	ProbeInterval = 15,      -- เช็คบอสที่ยังไม่โหลดได้ไม่ถี่กว่านี้ (วินาที) กันบินไปดูบอสรัว
	SecondaryRadius = 300,
	BlacklistTime = 60,
	DefaultSlot = 1,
	AntiFall = true,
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
	{ Quest = "FishmanQuest", Mobs = { -- เกาะ Fishman (พิกัดอยู่ไกลมากในไฟล์ Dump x~60000)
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
	AutoBuso: boolean,
	AutoExp: boolean,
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
		AutoBuso = false,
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
	AutoBuso = saved.AutoBuso,
	AutoExp = saved.AutoExp,
	HuntEnabled = true,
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
				if not isfolder or not isfolder(SAVE_DIR) then
					makefolder(SAVE_DIR)
				end
				if not isfolder or not isfolder(BG_DIR) then
					makefolder(BG_DIR)
				end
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
local HuntSet: { [string]: boolean } = {}
for _, n in ipairs(Config.HuntBosses) do HuntSet[n] = true end

-- รายชื่อบอสล่า เรียงเลเวลมาก -> น้อย (EXP เยอะสุดก่อน)
local HuntList: { { Mob: Mob, Island: Island } } = {}
for _, isl in ipairs(Islands) do
	for _, m in ipairs(isl.Mobs) do
		if HuntSet[m.Name] then table.insert(HuntList, { Mob = m, Island = isl }) end
	end
end
table.sort(HuntList, function(a, b) return a.Mob.Level > b.Mob.Level end)

local function allMobsSorted(): { { Mob: Mob, Island: Island } }
	local list = {}
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			-- บอสล่าไม่อยู่ในลิสต์ฟามหลัก (ไปตีตอนมันเกิดเท่านั้น) / Saber แยกเป็นโหมดของตัวเอง
			if m.Name ~= Config.SaberBossName and not HuntSet[m.Name] then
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
-- เช็คว่าบอสเกิดไหม: ไม่วาปไปดูแล้ว ใช้ RequestStreamAroundAsync ให้เกมโหลดแมพรอบจุดเกิดบอสแทน
-- เช็คไม่ถี่กว่า ProbeInterval และจำผลไว้ 45 วินาที (ช่วงที่ยังไม่ถึงเวลาเช็คจะใช้ผลที่จำไว้)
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
		-- ตัวรันไม่รองรับ: วาปไปดูครั้งเดียวแล้วค่อยกลับมาทำงานต่อ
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

-- ฟามหลัก: มอนเลเวลสูงสุดที่ <= เลเวลเรา (บอสล่าไม่นับ เพราะไปตีตอนเกิดเท่านั้น)
-- บอสธรรมดา (Gorilla King/Bobby/Yeti) ถ้าไม่เกิดให้ลดไปตัวที่ต่ำกว่า 1 ขั้น
local function pickTarget(): (Mob?, Island?)
	local lv = getLevel()
	local chosenIdx = 0
	for i, e in ipairs(SortedMobs) do
		local bl = Blacklist[e.Mob.Name]
		if bl and os.clock() < bl then continue end
		if e.Mob.Level <= lv then chosenIdx = i end
	end
	if chosenIdx == 0 then
		local f = SortedMobs[1]
		return f and f.Mob, f and f.Island
	end
	local chosen = SortedMobs[chosenIdx]
	local mob, isl = chosen.Mob, chosen.Island
	if mob.Boss and not bossAlive(mob) then
		for i = chosenIdx - 1, 1, -1 do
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
-- ล่าบอส: ตัวที่เลเวลถึงและกำลังเกิด -> ไปตีทันที (ได้เควสบอส + EXP เพิ่ม) แล้วกลับไปฟามหลัก
--------------------------------------------------------------------
local huntSeen: { [string]: boolean } = {}   -- เคยเห็นตัวนี้เป็นๆ รอบนี้แล้ว (ถ้าหายไป = ตายแล้ว)
local huntCooldown: { [string]: number } = {}

-- หมุนเช็คบอสที่ยังไม่ถูกโหลด (StreamingEnabled) ทีละตัว ไม่วาป ไม่หน่วง
local function bossWatcher()
	local idx = 0
	while alive do
		task.wait(Config.WatchInterval)
		if State.Enabled and State.AutoFarm and not State.FruitBusy and getLevel() >= Config.HuntMinLevel then
			local lv = getLevel()
			local n = #HuntList
			for _ = 1, n do
				idx = idx % n + 1
				local e = HuntList[idx]
				if e.Mob.Level <= lv then
					if not findAliveEnemy(e.Mob.Name) then
						pcall(function() LocalPlayer:RequestStreamAroundAsync(e.Mob.Spawn, 3) end)
						local found = findAliveEnemy(e.Mob.Name) ~= nil
						bossCache[e.Mob.Name] = { alive = found, t = os.clock() }
					else
						bossCache[e.Mob.Name] = { alive = true, t = os.clock() }
					end
					break
				end
			end
		end
	end
end

-- คืนบอสล่าที่ควรไปตีตอนนี้ (หรือ nil)
local function huntCandidate(): (Mob?, Island?, Model?)
	local lv = getLevel()
	if lv < Config.HuntMinLevel then return nil end
	for _, e in ipairs(HuntList) do
		local m = e.Mob
		if m.Level <= lv and os.clock() >= (huntCooldown[m.Name] or 0) then
			local model = findAliveEnemy(m.Name)
			if model then
				huntSeen[m.Name] = true
				bossCache[m.Name] = { alive = true, t = os.clock() }
				return m, e.Island, model
			elseif huntSeen[m.Name] then
				-- เคยเห็นแล้วหายไป = ถูกฆ่าแล้ว
				huntSeen[m.Name] = nil
				bossCache[m.Name] = { alive = false, t = os.clock() }
			else
				local c = bossCache[m.Name]
				if c and c.alive and os.clock() - c.t < Config.BossAliveTTL then
					return m, e.Island, nil -- เกิดอยู่แต่ยังไม่โหลดมา: ต้องวาปไปที่จุดเกิด
				end
			end
		end
	end
	return nil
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

local lastFruitScan = 0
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

				if State.AutoFruit and os.clock() - lastFruitScan >= Config.FruitScanInterval then
					lastFruitScan = os.clock()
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

				-- ล่าบอส: ถ้ามีบอสที่เลเวลถึงและกำลังเกิด ไปตีก่อนเสมอ (พร้อมรับเควสบอส)
				if State.HuntEnabled ~= false then
					local hb, hi, hm = huntCandidate()
					if hb and hi then
						if not hm then
							-- ยังไม่โหลด: วาปไปจุดเกิด ขอให้เกมโหลด แล้วรอสั้นๆ
							setStatus("บอส " .. hb.Name .. " เกิดแล้ว! กำลังไป...")
							pcall(function() LocalPlayer:RequestStreamAroundAsync(hb.Spawn, 3) end)
							local pos = hb.Spawn + Vector3.new(0, 25, 0)
							hrp.CFrame = CFrame.new(pos)
							State.HoldPosition = pos
							local t0 = os.clock()
							while os.clock() - t0 < 1.5 and not hm do
								hm = findAliveEnemy(hb.Name)
								if hm then break end
								task.wait()
							end
							if not hm then
								bossCache[hb.Name] = { alive = false, t = os.clock() }
								huntCooldown[hb.Name] = os.clock() + 20
								return
							end
							huntSeen[hb.Name] = true
						end
						State.Target = hb
						State.TargetIsland = hi
						ensureQuestForPrimary(hb, hi)
						setEnemyRef(hm)
						setStatus(("ล่าบอส %s Lv.%d [%s #%d]"):format(hb.Name, hb.Level, tostring(hi.Quest), hb.Number))
						return
					end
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

local cachedTool: Tool? = nil
local cachedToolAt = 0
local function attackTool(): Tool?
	-- เลือกอาวุธใหม่ทุก 0.5 วิ (ไม่เรียงลิสต์ทุกเฟรมให้หน่วง)
	if cachedTool and cachedTool.Parent and os.clock() - cachedToolAt < 0.5 then return cachedTool end
	cachedTool = getAttackTool()
	cachedToolAt = os.clock()
	return cachedTool
end

local function attackLoop()
	local lastEquipClock = 0
	local rounds = 0
	local phase = 0           -- โหมดสลับ: 0=ถือ 1=ยิง 2=เก็บ
	local fireFrames = 0
	local swapOK = true
	local watchEnemy: Model? = nil
	local watchHealth = 0
	local watchSince = 0
	local lastDamage = 0
	while alive do
		if State.Enabled and State.AutoFarm and not State.FruitBusy then
			local ok, err = pcall(function()
				local enemy = currentEnemy
				if not enemy or not enemy.Parent then return end
				local eh = enemy:FindFirstChildOfClass("Humanoid")
				if not eh or eh.Health <= 0 then return end
				local tool = attackTool()
				local ch, ahrp, hum = getChar()
				if not tool or not ch or not hum or not ahrp then return end
				local aer = enemy:FindFirstChild("HumanoidRootPart")
				if not aer or not aer:IsA("BasePart") or (ahrp.Position - aer.Position).Magnitude > 25 then watchEnemy = nil return end

				-- ตัวเฝ้าระวัง: ถ้าสลับ ถือ/เก็บ แล้วศัตรูไม่เสียเลือดเลย -> ปิดสลับ ใช้ถือค้างแทน
				if watchEnemy ~= enemy then
					watchEnemy = enemy
					watchHealth = eh.Health
					watchSince = os.clock()
					lastDamage = os.clock()
				elseif eh.Health < watchHealth then
					lastDamage = os.clock()
				end
				watchHealth = eh.Health
				if Config.SwapTool and swapOK and os.clock() - lastDamage > Config.SwapWatchdog and os.clock() - watchSince > Config.SwapWatchdog then
					swapOK = false
					setStatus("สลับถือ/เก็บไม่ลดเลือด -> ใช้ถือค้างแทน")
				end

				local m1 = tool:FindFirstChild("M1Remote")
				if not (m1 and m1:IsA("RemoteEvent")) then
					m1 = ReplicatedStorage:FindFirstChild("M1Remote", true)
				end
				if not (m1 and m1:IsA("RemoteEvent")) then return end

				local swapping = Config.SwapTool and swapOK

				if swapping then
					-- โหมดรัว: เฟรม1 ถือ -> เฟรม2..n ยิง 1-4 -> เฟรมสุดท้าย เก็บ -> วนทุกเฟรม (Heartbeat = wait(0))
					if phase == 0 then
						if tool.Parent ~= ch then
							selfEquip = true
							hum:EquipTool(tool)
							selfEquip = false
						end
						fireFrames = 0
						phase = 1
					elseif phase == 1 then
						if tool.Parent ~= ch then phase = 0 return end
						m1:FireServer(1)
						m1:FireServer(2)
						m1:FireServer(3)
						m1:FireServer(4)
						fireFrames += 1
						if fireFrames >= math.max(1, Config.SwapEvery) then phase = 2 end
					else
						selfEquip = true
						hum:UnequipTools()
						selfEquip = false
						phase = 0
					end
					return
				end

				-- โหมดถือค้าง (สำรอง / ปิดสลับ): ถือก่อน รอ 0.1 วิ แล้วยิงเป็นชุด
				if tool.Parent ~= ch then
					selfEquip = true
					hum:EquipTool(tool)
					selfEquip = false
					lastEquipClock = os.clock()
					return
				end
				if os.clock() - lastEquipClock < 0.1 then return end
				for i = 1, math.max(1, Config.Burst) do
					if not (tool.Parent == ch and enemy.Parent and eh.Health > 0) then break end
					m1:FireServer(1)
					m1:FireServer(2)
					m1:FireServer(3)
					m1:FireServer(4)
					if i < Config.Burst then RunService.Heartbeat:Wait() end
				end
			end)
			selfEquip = false
			if not ok then warn("[AutoFarm:attack]", err) end
		end
		RunService.Heartbeat:Wait()
		if Config.AttackDelay > 0 then task.wait(Config.AttackDelay) end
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
-- ฟังก์ชันเสริม: Auto Buso / ซื้อ EXP x2
--------------------------------------------------------------------
local BusoRemote: any = Remotes and Remotes:FindFirstChild("EquipBuso")
local TestingEvent: any = Remotes and Remotes:FindFirstChild("TestingEvent")

local function fireBuso()
	if BusoRemote and BusoRemote:IsA("RemoteEvent") then
		pcall(function() BusoRemote:FireServer() end)
	end
end

-- เปิด Buso ครั้งเดียวตอนรันสคริปต์ และอีกครั้งหลังเกิดใหม่ทุกครั้ง (ไม่ยิงซ้ำรัว เพราะรีโมทน่าจะเป็นสวิตช์ เปิด/ปิด)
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

-- ซื้อ EXP x2 ทุก 0.3 วินาที (รอให้รอบก่อนเสร็จก่อน ไม่ยิงซ้อน)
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
	ExpiresAt = 0,     -- เวลาหมดอายุ (unix วินาที ตามเวลาเซิร์ฟเวอร์)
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
		task.wait(2)
	end
	if not okFirst then
		-- เซิร์ฟเวอร์เข้าไม่ได้: ใช้ค่าที่จำไว้ในเครื่อง (ถ้าไม่เคยมีเลย = ไม่ให้ใช้)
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
-- พื้นหลัง: โหลดรูป (ฝังในสคริปต์ หรือ URL ตรง) -> ไฟล์ -> getcustomasset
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
	local src = (Config.BackgroundSource :: string):gsub("^%s+", ""):gsub("%s+$", "")
	if src:match("^https?://") then
		local fn = httpFn()
		if fn then
			local ok, res = pcall(fn, { Url = src, Method = "GET" })
			if ok and res and res.Body and imageExt(res.Body) then bytes = res.Body end
		end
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
-- UI (สไตล์ตามรูป: พื้นไล่สีม่วง-ชมพู-ส้ม + รูปมุมขวาล่าง + ขอบรุ้งหมุน)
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
	ScaleType = Enum.ScaleType.Fit,
	ImageTransparency = 1,
	ZIndex = 1,
}, frame)

-- เคลือบมืดไล่จากซ้ายไปขวา ให้ตัวอักษรอ่านง่ายแต่ยังเห็นรูป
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

-- หัว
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

-- แท็บ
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
		Size = UDim2.fromOffset(86, 28), BackgroundColor3 = Color3.fromRGB(30, 20, 45), BackgroundTransparency = 0.2,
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
local adminPage: ScrollingFrame? = nil
if IS_ADMIN then
	adminPage = newPage("admin")
	newTab("admin", "แอดมิน")
end

-- ตัวสร้างแถวต่าง ๆ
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
	local lbl = make("TextLabel", {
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

-- แท็บฟาร์ม
addToggle(farmPage, "ระบบฟาร์มหลัก", function() return State.Enabled end, setMain)
addToggle(farmPage, "ฟามเลเวล", function() return State.AutoFarm end, function(v) State.AutoFarm = v end)
addToggle(farmPage, "รับเควสอัตโนมัติ", function() return State.AutoQuest end, function(v) State.AutoQuest = v end)
addToggle(farmPage, "เก็บผลไม้ (ลำดับที่ 1)", function() return State.AutoFruit end, function(v) State.AutoFruit = v end)
addToggle(farmPage, "Auto Saber (บอสแชงค์)", function() return State.AutoSaber end, function(v) State.AutoSaber = v end)

-- ความสูงตอนฟาม
do
	local row = rowBase(farmPage, 38)
	local lbl = make("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -100, 1, 0), BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Text = "",
	}, row)
	local function render() lbl.Text = ("ความสูงตอนฟาม: %.0f studs"):format(Config.AttackHeight) end
	local function stepBtn(txt: string, xOff: number, delta: number)
		local b = make("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0), Size = UDim2.fromOffset(32, 26),
			BackgroundColor3 = Color3.fromRGB(60, 40, 90), Text = txt, TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 6,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
		b.MouseButton1Click:Connect(function()
			Config.AttackHeight = math.clamp(Config.AttackHeight + delta, Config.MinAttackHeight, Config.MaxAttackHeight)
			render()
			saveSettings()
		end)
	end
	stepBtn("+", -8, 1)
	stepBtn("−", -46, -1)
	render()
end

-- ความเร็วตี
do
	local levels = { 1, 2, 3, 6 }
	local names = { [1] = "ปกติ", [2] = "ไว", [3] = "เร็ว", [6] = "สุด" }
	local function label(): string return ("ความเร็วตี: %s (x%d)"):format(names[Config.Burst] or "กำหนดเอง", Config.Burst) end
	addButton(farmPage, label(), function(b)
		local idx = table.find(levels, Config.Burst) or 0
		Config.Burst = levels[idx % #levels + 1]
		b.Text = label()
		saveSettings()
	end)
end

-- เลือกอาวุธฟาม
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

-- แท็บเสริม
addToggle(extraPage, "Auto Buso (เปิดตอนรัน / เกิดใหม่)", function() return State.AutoBuso end, function(v)
	State.AutoBuso = v
	if v then task.spawn(fireBuso) end
end)
addToggle(extraPage, "Auto ซื้อ EXP x2 (ทุก 0.3 วิ)", function() return State.AutoExp end, function(v) State.AutoExp = v end)
addToggle(extraPage, "ล่าบอสวนกลับ (เมื่อบอสเกิด)", function() return State.HuntEnabled end, function(v) State.HuntEnabled = v end)
addToggle(extraPage, "สลับ ถือ/เก็บ อาวุธรัวๆ", function() return Config.SwapTool end, function(v) Config.SwapTool = v end)
addToggle(extraPage, "กันตกแมพ / ล็อกตัว", function() return Config.AntiFall end, function(v)
	Config.AntiFall = v
	if not v then anchorPart.Parent = nil State.HoldPosition = nil end
end)
addToggle(extraPage, "กันน้ำ", function() return State.WaterWalk end, function(v) State.WaterWalk = v end)

-- ส่วนท้าย: สถานะ
local statusLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(1, -150, 0, 46),
	BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 6, Text = "",
}, frame)
make("UIStroke", { Thickness = 1, Color = Color3.fromRGB(40, 0, 60), Transparency = 0.3 }, statusLabel)

-- แท็บแอดมิน
local adminRows: { [number]: any } = {}
local adminStatusLbl: TextLabel? = nil
local adminSearch = ""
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

	-- รีเฟรชข้อมูลจากเซิร์ฟเวอร์ทุก 5 วิ + อัปเดตเวลาที่เหลือทุกวินาที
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

-- ลากย้าย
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

-- โหลดรูปพื้นหลัง (ถ้าโหลดไม่ได้ ยังเห็นพื้นไล่สี)
task.spawn(function()
	local id = loadBackgroundAsset()
	if id and alive then
		girl.Image = id
		girl.ImageTransparency = 0.02
		miniBtn.Image = id
		miniBtn.ImageTransparency = 0
	end
end)

-- ขอบรุ้งหมุนเรื่อย ๆ + อัปเดตข้อความสถานะ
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
		task.wait(0.5)
	end
end)

---------------------------------------
