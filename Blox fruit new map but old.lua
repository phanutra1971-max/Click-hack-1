--!strict
--[[
	Projeto Remasterizado (PlaceId 75616037906915) - Auto Farm รวมทุกอย่าง
	ลำดับความสำคัญ (Priority Loop):
	  1) เก็บผลไม้/ไอเทมที่ตกในแมพ  (สูงสุด)
	  2) รับ/ตรวจเควสให้ตรงเกาะ + ตรง Number
	  3) วาปไปหามอนที่ถูกเป้า  (บอสเกิด -> ตีบอส / ไม่เกิด -> ฟามมอนเลเวลใกล้เรา "ที่ต่ำกว่าเรา" และลดเควสลง 1 ขั้น เช่น 3 -> 2)
	  4) ตีรัว 0 วินาที (M1 เฉพาะช่องหมัด Melee/combat) ไม่มีคูลดาวน์
	ฟีเจอร์เสริม: กันน้ำ (สร้าง Part ใต้เท้า + ปิดท่าว่ายน้ำ), No-clip ตอนฟาม, UI ลากย้ายได้
	หมายเหตุ: ข้อมูลเควส (Table/Number) อิงตามที่คุณให้มา + กฎ "เรียงเลเวลในเกาะ" -> ปรับใน Config.Islands ได้
]]

if game.PlaceId ~= 75616037906915 then
	warn("[AutoFarm] PlaceId ไม่ตรง (ต้องเป็น 75616037906915)")
end

-- กันรันซ้อน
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
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Enemies = workspace:WaitForChild("Enemies", 15)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local QuestRemote: any = Remotes and Remotes:FindFirstChild("QuestRequest")

--------------------------------------------------------------------
-- Config / ข้อมูลที่จำเป็นต่อการฟามเท่านั้น
--------------------------------------------------------------------
type Mob = {
	Name: string,        -- ตรงกับ Attribute SpawnName (เทียบแบบ "ตรงตัว" กันตีกอริลล่าเล็กแทน King)
	Level: number,       -- เลเวลมอน (บอสใน Dump ใส่ Level=1 จึงเก็บเลเวลจริงไว้ที่นี่)
	Boss: boolean,
	Number: number,      -- ลำดับเควสในเกาะ (เรียงเลเวลน้อย -> มาก)
	Spawn: Vector3,      -- พิกัดเกิด
}
type Island = { Quest: string?, Mobs: {Mob} }

local function V(x: number, y: number, z: number) return Vector3.new(x, y, z) end

local Islands: {Island} = {
	{ Quest = "BanditQuest1", Mobs = { -- เกาะแรก (เลเวล 1+) Bandit Lv.5 -> ฟามตั้งแต่เลเวล 1 จนถึง 13
		{ Name = "Bandit", Level = 5, Boss = false, Number = 1, Spawn = V(1205, 17, 1579) },
	}},
	{ Quest = "JungleQuest", Mobs = {
		{ Name = "Monkey",           Level = 14, Boss = false, Number = 1, Spawn = V(-1365, 14, 156) },
		{ Name = "Gorilla",          Level = 20, Boss = false, Number = 2, Spawn = V(-1262, 9, -536) },
		{ Name = "The Gorilla King", Level = 25, Boss = true,  Number = 3, Spawn = V(-1089, 6, -489) },
	}},
	{ Quest = "BuggyQuest1", Mobs = {
		{ Name = "Pirate", Level = 35, Boss = false, Number = 1, Spawn = V(-1137, 6, 3941) },
		{ Name = "Brute",  Level = 45, Boss = false, Number = 2, Spawn = V(-1086, 14, 4235) },
		{ Name = "Bobby",  Level = 55, Boss = true,  Number = 3, Spawn = V(-1133, 31, 4105) },
	}},
	{ Quest = "DesertQuest", Mobs = {
		{ Name = "Desert Bandit",  Level = 60, Boss = false, Number = 1, Spawn = V(932, 5, 4485) },
		{ Name = "Desert Officer", Level = 70, Boss = false, Number = 2, Spawn = V(1632, 6, 4369) },
	}},
	{ Quest = "SnowQuest", Mobs = {
		{ Name = "Snow Bandit", Level = 90,  Boss = false, Number = 1, Spawn = V(1368, 86, -1394) },
		{ Name = "Snowman",     Level = 100, Boss = false, Number = 2, Spawn = V(1160, 104, -1507) },
		{ Name = "Yeti",        Level = 110, Boss = true,  Number = 3, Spawn = V(1118, 105, -1390) },
	}},
	{ Quest = "MarineQuest2", Mobs = {
		{ Name = "Chief Petty Officer", Level = 120, Boss = false, Number = 1, Spawn = V(-4823, 20, 4282) },
	}},
	{ Quest = "SkyQuest", Mobs = {
		{ Name = "Sky Bandit",  Level = 150, Boss = false, Number = 1, Spawn = V(-5002, 277, -2860) },
		{ Name = "Dark Master", Level = 175, Boss = false, Number = 2, Spawn = V(-5171, 387, -2243) },
	}},
	{ Quest = "ImpelQuest", Mobs = {
		{ Name = "Warden",       Level = 220, Boss = true, Number = 1, Spawn = V(5261, 3, 968) },
		{ Name = "Chief Warden", Level = 230, Boss = true, Number = 2, Spawn = V(5208, 3, 814) },
		{ Name = "Swan",         Level = 240, Boss = true, Number = 3, Spawn = V(5048, 3, 691) },
	}},
	{ Quest = "ColosseumQuest", Mobs = {
		{ Name = "Toga Warrior", Level = 250, Boss = false, Number = 1, Spawn = V(-1953, 6, -2750) },
		{ Name = "Gladiator",    Level = 275, Boss = false, Number = 2, Spawn = V(-1302, 6, -3224) },
	}},
	{ Quest = "MagmaQuest", Mobs = {
		{ Name = "Military Soldier", Level = 300, Boss = false, Number = 1, Spawn = V(-5490, 7, 8441) },
		{ Name = "Military Spy",     Level = 325, Boss = false, Number = 2, Spawn = V(-5837, 76, 8800) },
		{ Name = "Magma Admiral",    Level = 350, Boss = true,  Number = 3, Spawn = V(-5522, 17, 8754) },
	}},
	{ Quest = "SkyExp1Quest", Mobs = {
		{ Name = "God's Guard", Level = 450, Boss = false, Number = 1, Spawn = V(-4721, 842, -1985) },
		{ Name = "Shanda",      Level = 475, Boss = false, Number = 2, Spawn = V(-7684, 5544, -499) },
		{ Name = "Wysper",      Level = 500, Boss = true,  Number = 3, Spawn = V(-7920, 5545, -713) },
	}},
	{ Quest = "SkyExp2Quest", Mobs = {
		{ Name = "Royal Squad",   Level = 525, Boss = false, Number = 1, Spawn = V(-7686, 5606, -1471) },
		{ Name = "Royal Soldier", Level = 550, Boss = false, Number = 2, Spawn = V(-7825, 5606, -2028) },
		{ Name = "Thunder God",   Level = 575, Boss = true,  Number = 3, Spawn = V(-7779, 5607, -2422) },
	}},
	{ Quest = "FountainQuest", Mobs = {
		{ Name = "Galley Pirate",  Level = 625, Boss = false, Number = 1, Spawn = V(5620, 37, 3943) },
		{ Name = "Galley Captain", Level = 650, Boss = false, Number = 2, Spawn = V(5722, 46, 4855) },
		{ Name = "Cyborg",         Level = 675, Boss = true,  Number = 3, Spawn = V(6217, 7, 3990) },
	}},
}

local Config = {
	AttackHeight = 6,        -- ลอยเหนือมอนกี่ studs (หนีระยะปลอดภัย)
	QuestRefresh = 10,       -- วินาที: ส่ง StartQuest ซ้ำ (เควสเสร็จแล้วจะได้เควสใหม่)
	FruitScanDelay = 0.1,
	SkipBossIfLowerLevel = true,
	SwapTool = true,         -- สลับ ถือ/เก็บ/ถือ ตอนตี
	Burst = 3,               -- ยิงชุด M1 (1-4) กี่ชุดต่อรอบ (1 = ปกติ, 3 = เร็ว, 6 = สุด) กดปุ่มใน UI สลับได้
	SwapEvery = 3,           -- สลับทุกกี่รอบการยิง (ยิงบ่อยกว่าสลับ จะได้ตีเข้า)
	AttackDelay = 0.001,     -- หน่วงต่อรอบ (0.001 = เร็วสุดเท่าที่เฟรมให้ แต่ไม่ค้าง)
	SaberBossName = "Saber Expert",
	SaberBossSpawn = Vector3.new(-1484, 23, -86),
	AutoDiscover = false,    -- true = เพิ่มมอนที่สแกนเจอเข้าลิสต์ฟามเอง (ปิดไว้: ฟามเฉพาะมอนในตาราง)
	MissingTimeout = 30,     -- วินาที: ถึงจุดเกิดแล้วรอมอนหลักนานเท่านี้และไม่มีมอนรองให้ตี -> ถอยลง 1 ขั้น
	SecondaryRadius = 300,   -- ระหว่างรอมอนหลักเกิด ตีมอนรองที่อยู่ใกล้ในระยะนี้ (studs)
	BlacklistTime = 90,      -- วินาทีที่พักมอนที่หาไม่เจอ
	DefaultSlot = 1,         -- ช่องเริ่มต้น (ถ้ายังไม่เคยกดถืออาวุธเอง)
}

--------------------------------------------------------------------
-- State
--------------------------------------------------------------------
local State = {
	Enabled = false,
	AutoFruit = true,
	AutoQuest = true,
	AutoFarm = true,
	WaterWalk = true,
	AutoSaber = false,
	Status = "ปิดอยู่",
	Target = nil :: Mob?,
	FruitBusy = false,
	ActiveQuestKey = "",
	LastQuestTime = 0,
	QuestBusy = false,
}
local connections: {RBXScriptConnection} = {}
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

local function setStatus(s: string) State.Status = s end

--------------------------------------------------------------------
-- เลือกเป้าหมายตามเลเวล + ตรรกะ Number ตามเกาะ
--------------------------------------------------------------------
local function allMobsSorted(): {{Mob: Mob, Island: Island}}
	local list = {}
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			if m.Name ~= Config.SaberBossName then -- แชงค์/Saber Expert ไม่รวมใน Auto Farm (มีโหมด Auto Saber แยก)
				table.insert(list, { Mob = m, Island = isl })
			end
		end
	end
	table.sort(list, function(a, b) return a.Mob.Level < b.Mob.Level end)
	return list
end
local SortedMobs = allMobsSorted()
local Blacklist: {[string]: number} = {}
local missingSince: {[string]: number} = {}

-- สแกนมอนจริงจากเกม (จุดเกิดใน _WorldOrigin.EnemySpawns + มอนในแมพ):
--  * อัปเดตพิกัดเกิดของมอนที่รู้จักอยู่แล้ว
--  * มอนที่ไม่รู้จัก -> เพิ่มเป็นเกาะ "ไม่มีเควส" (ฟามโดยไม่รับเควส) เพื่อไม่ให้เลขเควสผิด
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
	local found: {[string]: {pos: Vector3, lv: number, boss: boolean}} = {}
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

-- มอนตัวนั้นมีอยู่ในแมพไหม (เทียบชื่อ "ตรงตัว" ไม่ใช้ string.find)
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

-- เช็คว่าบอสเกิดไหม: เกมโหลดแมพแบบ Streaming มอน/บอสที่อยู่ไกลจะ "ยังไม่มีในแมพ" ทั้งที่เกิดอยู่
-- จึงต้องดึงให้โหลดมาก่อน (RequestStreamAroundAsync / วาปไปดู) แล้วค่อยตัดสิน และจำผลไว้ 20 วินาที
local bossCache: {[string]: {alive: boolean, t: number}} = {}
local function bossAlive(mob: Mob): boolean
	if findAliveEnemy(mob.Name) then
		bossCache[mob.Name] = { alive = true, t = os.clock() }
		return true
	end
	local c = bossCache[mob.Name]
	if c and os.clock() - c.t < 20 then return c.alive end

	setStatus("เช็คบอส " .. mob.Name .. " ...")
	pcall(function() LocalPlayer:RequestStreamAroundAsync(mob.Spawn, 3) end)
	local _, hrp = getChar()
	if hrp and not findAliveEnemy(mob.Name) then
		hrp.CFrame = CFrame.new(mob.Spawn + Vector3.new(0, 25, 0))
		task.wait(1.5)
	end
	local alive = findAliveEnemy(mob.Name) ~= nil
	bossCache[mob.Name] = { alive = alive, t = os.clock() }
	return alive
end

-- เลือกเป้า: มอนเลเวลสูงสุดที่ <= เลเวลเรา (ต้องไม่สูงกว่าเรา)
-- ถ้าเป็นบอส: ถ้าเกิด -> ตีบอส / ถ้าไม่เกิด -> ลดไป Number ต่ำลง 1 (3 -> 2) แล้วฟามมอนธรรมดา
local function pickTarget(): (Mob?, Island?)
	local lv = getLevel()
	local chosen: {Mob: Mob, Island: Island}? = nil
	for _, e in ipairs(SortedMobs) do
		local bl = Blacklist[e.Mob.Name]
		if bl and os.clock() < bl then continue end -- กำลังพัก (หาไม่เจอ)
		if e.Mob.Level <= lv then chosen = e end
	end
	if not chosen then chosen = SortedMobs[1] end
	if not chosen then return nil, nil end

	local mob, isl = chosen.Mob, chosen.Island
	if mob.Boss then
		if bossAlive(mob) then
			return mob, isl            -- บอสเกิด -> ไปตีบอส
		end
		-- บอสไม่เกิด -> ลดเควสลงในเกาะเดียวกัน (3 -> 2 -> 1): บอสตัวล่างที่เกิดอยู่ก็ตีได้ / มอนธรรมดาที่เลเวลเราถึงก็ฟามได้
		local lower: {Mob} = {}
		for _, m in ipairs(isl.Mobs) do
			if m.Number < mob.Number and m.Level <= lv then table.insert(lower, m) end
		end
		table.sort(lower, function(x, y) return x.Number > y.Number end)
		for _, m in ipairs(lower) do
			if not m.Boss or bossAlive(m) then return m, isl end
		end
		-- ไม่มีมอนธรรมดาในเกาะ (เช่น ImpelQuest) -> ถอยไปมอนเลเวลถัดลงมาของเกาะอื่น
		local idx = table.find(SortedMobs, chosen) or 1
		for i = idx - 1, 1, -1 do
			local c = SortedMobs[i]
			local bl = Blacklist[c.Mob.Name]
			if not c.Mob.Boss and not (bl and os.clock() < bl) then return c.Mob, c.Island end
		end
	end
	return mob, isl
end

--------------------------------------------------------------------
-- เควส (กันเรียกซ้ำ: ใช้ QuestBusy + เวลา)
--------------------------------------------------------------------
-- เควสกำลังทำอยู่ไหม: ดูจาก PlayerGui.Main.Quest (Visible=false = ไม่มีเควส/เสร็จแล้ว)
local function isQuestActive(): boolean?
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local q = main and main:FindFirstChild("Quest")
	if q and q:IsA("GuiObject") then return q.Visible end
	return nil -- ไม่รู้สถานะ
end

-- รับเควสเฉพาะตอนที่ "เควสสำเร็จ" (ไม่มีเควสค้างอยู่) เท่านั้น
local function ensureQuest(mob: Mob, isl: Island)
	if not State.AutoQuest or not QuestRemote or not isl.Quest or mob.Number <= 0 then return end
	if State.QuestBusy then return end
	local active = isQuestActive()
	if active == true then return end -- ยังทำเควสเดิมไม่เสร็จ -> ไม่รับใหม่
	if active == nil and os.clock() - State.LastQuestTime < Config.QuestRefresh * 3 then return end -- หา UI ไม่เจอ: ถอยไปใช้ตัวจับเวลา
	if os.clock() - State.LastQuestTime < 1.5 then return end -- กันยิงซ้ำรัว ๆ ระหว่างรอ UI อัปเดต

	State.QuestBusy = true
	task.spawn(function()
		setStatus(("รับเควส %s #%d"):format(tostring(isl.Quest), mob.Number))
		pcall(function()
			(QuestRemote :: any):InvokeServer("StartQuest", { Number = mob.Number, Table = isl.Quest :: string })
		end)
		State.ActiveQuestKey = tostring(isl.Quest) .. ":" .. mob.Number
		State.LastQuestTime = os.clock()
		State.QuestBusy = false
	end)
end

--------------------------------------------------------------------
-- ผลไม้ / ไอเทมตก (Priority 1)
--------------------------------------------------------------------
local fruitTried: {[Instance]: boolean} = {}

local function isFreeFruit(o: Instance): boolean
	if not o:IsA("Tool") or fruitTried[o] then return false end
	if not (o:GetAttribute("WorldFruit") or o:GetAttribute("PhysicalFruit")) then return false end
	if not o:FindFirstChild("Handle") then return false end
	-- ข้ามผลที่อยู่ในมือ/กระเป๋าผู้เล่น (ผลที่เก็บแล้ว)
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

-- วาปไปครั้งเดียว แล้วยืนนิ่งเก็บ (ไม่วาปตามผลซ้ำ ๆ) แต่ละผลลองแค่ครั้งเดียว
local function collectFruit(fruit: Tool)
	State.FruitBusy = true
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
-- กันน้ำ: Part โปร่งใสใต้เท้า เมื่อใต้เท้าเป็นน้ำ + ปิดท่าว่ายน้ำ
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
	rayParams.FilterDescendantsInstances = { ch, waterPart, Enemies :: any }
	-- ยิงลงจากเหนือหัวเล็กน้อย: ถ้าเจอ "น้ำ" ให้วาง Part ที่ผิวน้ำ
	local res = workspace:Raycast(hrp.Position + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), rayParams)
	if res and res.Material == Enum.Material.Water then
		waterPart.CFrame = CFrame.new(res.Position.X, res.Position.Y - 0.5, res.Position.Z)
		waterPart.Parent = workspace
	else
		-- ใกล้น้ำ/จมอยู่ (HRP อยู่ในน้ำแล้ว): เช็คว่าตัวอยู่ในน้ำหรือไม่
		local inWater = false
		pcall(function()
			local region = Region3.new(hrp.Position - Vector3.new(2, 3, 2), hrp.Position + Vector3.new(2, 1, 2)):ExpandToGrid(4)
			local mats = workspace.Terrain:ReadVoxels(region, 4)
			local size = mats.Size
			for x = 1, size.X do for y = 1, size.Y do for z = 1, size.Z do
				if mats[x][y][z] == Enum.Material.Water then inWater = true end
			end end end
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
-- หาเครื่องมือ Melee (combat) และ M1Remote ของ "ช่องหมัด" เท่านั้น
--------------------------------------------------------------------
-- จำ "อาวุธล่าสุดที่เรากดถือเอง" (ไม่นับตอนสคริปต์สลับเอง)
local selfEquip = false
local lastTool: Tool? = nil

local function hookCharacter(ch: Model)
	table.insert(connections, ch.ChildAdded:Connect(function(c)
		if c:IsA("Tool") and not selfEquip then lastTool = c end
	end))
end
if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
table.insert(connections, LocalPlayer.CharacterAdded:Connect(hookCharacter))

local function allTools(): {Tool}
	local list: {Tool} = {}
	local ch = LocalPlayer.Character
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, holder in ipairs({ ch, bp }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") then table.insert(list, t) end
			end
		end
	end
	table.sort(list, function(a, b)
		return (a:GetAttribute("ToolGiverOrder") or 99) < (b:GetAttribute("ToolGiverOrder") or 99)
	end)
	return list
end

-- เลือกอาวุธที่จะตี: ล่าสุดที่กดเอง -> ไม่มีก็ช่อง DefaultSlot
local function getAttackTool(): Tool?
	if lastTool and lastTool.Parent and (lastTool.Parent == LocalPlayer.Character or lastTool.Parent == LocalPlayer:FindFirstChildOfClass("Backpack")) then
		return lastTool
	end
	local list = allTools()
	return list[Config.DefaultSlot] or list[1]
end

--------------------------------------------------------------------
-- Loops
--------------------------------------------------------------------
local currentEnemy: Model? = nil

-- มอนรอง: มอนใกล้ ๆ (ในระยะ SecondaryRadius) ที่เลเวลไม่เกินเรา ไว้ตีระหว่างรอมอนหลักเกิด
local function findSecondary(center: Vector3, lv: number): Model?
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
			if sn ~= Config.SaberBossName and elv and elv <= lv and eh and eh.Health > 0 and er and er:IsA("BasePart") then
				local d = (er.Position - center).Magnitude
				if d < bestD then bestD = d; best = e end
			end
		end
	end
	return best
end

-- Loop 1: Priority / Movement / Quest (วนด้วย task.wait สั้น ๆ)
local function priorityLoop()
	while alive do
		if State.Enabled then
			local ok, err = pcall(function()
				local _, hrp = getChar()
				if not hrp then setStatus("รอตัวละคร..."); return end

				-- 1) ผลไม้
				if State.AutoFruit then
					local fruit = findDroppedFruit()
					if fruit then
						collectFruit(fruit)
						return
					end
				end

				-- 1.5) Auto Saber (แยกจากฟามปกติ): ตีบอส Saber Expert เฉพาะตอนเปิดโหมดนี้
				if State.AutoSaber then
					local boss = findAliveEnemy(Config.SaberBossName)
					if not boss then
						setStatus("Auto Saber: ไปหา " .. Config.SaberBossName)
						pcall(function() LocalPlayer:RequestStreamAroundAsync(Config.SaberBossSpawn, 3) end)
						hrp.CFrame = CFrame.new(Config.SaberBossSpawn + Vector3.new(0, 25, 0))
						task.wait(1.5)
						boss = findAliveEnemy(Config.SaberBossName)
					end
					if boss then
						currentEnemy = boss
						setStatus("Auto Saber: ตี " .. Config.SaberBossName)
						return
					end
					setStatus("Auto Saber: บอสยังไม่เกิด (ฟามปกติไปก่อน)")
				end

				if not State.AutoFarm then setStatus("ว่าง (ปิดฟาร์ม)"); return end

				-- 2) เลือกเป้า + เควส
				local mob, isl = pickTarget()
				if not mob or not isl then setStatus("ไม่พบเป้าหมาย"); return end
				State.Target = mob
				ensureQuest(mob, isl)

				-- 3) หามอน: เจอมอนหลัก -> ตี / ยังไม่เกิด -> วาปไปจุดเกิดครั้งเดียว แล้วตีมอนรองใกล้ ๆ ระหว่างรอ
				local primary = findAliveEnemy(mob.Name)
				if primary then
					currentEnemy = primary
					missingSince[mob.Name] = nil
					setStatus(("ฟาม %s Lv.%d [%s #%d]"):format(mob.Name, mob.Level, tostring(isl.Quest or "ไม่มีเควส"), mob.Number))
				else
					local since = missingSince[mob.Name]
					if not since then
						missingSince[mob.Name] = os.clock()
						since = os.clock()
						pcall(function() LocalPlayer:RequestStreamAroundAsync(mob.Spawn, 3) end)
						hrp.CFrame = CFrame.new(mob.Spawn + Vector3.new(0, 20, 0)) -- วาปครั้งเดียว
					end
					local sec = findSecondary(hrp.Position, getLevel())
					if sec then
						currentEnemy = sec
						setStatus(("รอ %s เกิด | ตีมอนรอง %s"):format(mob.Name, tostring(sec:GetAttribute("SpawnName"))))
					else
						currentEnemy = nil
						setStatus(("รอ %s เกิดที่จุดเกิด..."):format(mob.Name))
						if os.clock() - since > Config.MissingTimeout then
							-- รอนานและไม่มีอะไรให้ตี: ถอยลง 1 ขั้น (พักมอนนี้ชั่วคราว)
							Blacklist[mob.Name] = os.clock() + Config.BlacklistTime
							missingSince[mob.Name] = nil
						end
					end
				end
			end)
			if not ok then warn("[AutoFarm:priority]", err) end
		end
		task.wait(Config.FruitScanDelay)
	end
end

-- Loop 2: Combat (thread แยก) - ยิง M1 ครบ 4 ครั้ง + สลับ ถือ/เก็บ/ถือ เป็นระยะ
local function attackLoop()
	local n = 0
	while alive do
		if State.Enabled and State.AutoFarm and not State.FruitBusy then
			local ok, err = pcall(function()
				local enemy = currentEnemy
				if not enemy or not enemy.Parent then return end
				local tool = getAttackTool()
				local ch, ahrp, hum = getChar()
				if not tool or not ch or not hum or not ahrp then return end
				local aer = enemy:FindFirstChild("HumanoidRootPart")
				if not aer or not aer:IsA("BasePart") or (ahrp.Position - aer.Position).Magnitude > 25 then return end -- ยังไม่ถึงตัวมอน ไม่ยิง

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

-- Loop 3: ตามติด/หันหน้าเข้าหาเป้า + No-clip (Heartbeat เช่นกัน)
local noclipParts: {BasePart} = {}
local lastNoclip = 0
local function moveStep()
	if not State.Enabled or not State.AutoFarm or State.FruitBusy then return end
	local enemy = currentEnemy
	local ch, hrp = getChar()
	if not ch or not hrp then return end
	if not enemy or not enemy.Parent then return end
	local er = enemy:FindFirstChild("HumanoidRootPart")
	local eh = enemy:FindFirstChildOfClass("Humanoid")
	if not er or not er:IsA("BasePart") or not eh or eh.Health <= 0 then return end

	local pos = er.Position + Vector3.new(0, Config.AttackHeight, 0)
	hrp.CFrame = CFrame.lookAt(pos, er.Position)
	hrp.AssemblyLinearVelocity = Vector3.zero
	if os.clock() - lastNoclip > 0.5 then
		lastNoclip = os.clock()
		noclipParts = {}
		for _, p in ipairs(ch:GetDescendants()) do
			if p:IsA("BasePart") then table.insert(noclipParts, p) end
		end
	end
	for _, p in ipairs(noclipParts) do
		if p.CanCollide then p.CanCollide = false end
	end
end

--------------------------------------------------------------------
-- UI (ลากย้ายได้)
--------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "PR_AutoFarmUI"
gui.ResetOnSpawn = false
pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(250, 320)
frame.Position = UDim2.fromOffset(60, 120)
frame.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -30, 0, 28)
title.Position = UDim2.fromOffset(10, 0)
title.BackgroundTransparency = 1
title.Text = "Auto Farm - Projeto"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local body = Instance.new("Frame")
body.Size = UDim2.new(1, -16, 1, -36)
body.Position = UDim2.fromOffset(8, 32)
body.BackgroundTransparency = 1
body.Parent = frame
local layout = Instance.new("UIListLayout", body)
layout.Padding = UDim.new(0, 5)

local function mkButton(text: string, onClick: (TextButton) -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 28)
	b.BackgroundColor3 = Color3.fromRGB(48, 48, 58)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.Gotham
	b.TextSize = 13
	b.Text = text
	b.Parent = body
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.MouseButton1Click:Connect(function() onClick(b) end)
	return b
end

local function mkToggle(label: string, key: string, getter: () -> boolean, setter: (boolean) -> ())
	local function render(b: TextButton) b.Text = label .. ": " .. (getter() and "เปิด" or "ปิด")
		b.BackgroundColor3 = getter() and Color3.fromRGB(40, 130, 70) or Color3.fromRGB(48, 48, 58) end
	local btn = mkButton(label, function(b) setter(not getter()); render(b) end)
	render(btn)
end

mkToggle("ระบบฟาร์มหลัก", "Enabled", function() return State.Enabled end, function(v) State.Enabled = v; if not v then setStatus("ปิดอยู่") end end)
mkToggle("เก็บผลไม้ (ที่ 1)", "AutoFruit", function() return State.AutoFruit end, function(v) State.AutoFruit = v end)
mkToggle("รับเควสอัตโนมัติ", "AutoQuest", function() return State.AutoQuest end, function(v) State.AutoQuest = v end)
mkToggle("ฟามเลเวล", "AutoFarm", function() return State.AutoFarm end, function(v) State.AutoFarm = v end)
mkToggle("Auto Saber (บอสแชงค์)", "AutoSaber", function() return State.AutoSaber end, function(v) State.AutoSaber = v end)
do
	local levels = { 1, 3, 6 }
	local names = { [1] = "ปกติ", [3] = "เร็ว", [6] = "สุด" }
	local sb = mkButton("", function(b)
		local idx = table.find(levels, Config.Burst) or 1
		Config.Burst = levels[idx % #levels + 1]
		b.Text = "ความเร็วตี: " .. names[Config.Burst] .. " (x" .. Config.Burst .. ")"
	end)
	sb.Text = "ความเร็วตี: " .. (names[Config.Burst] or "?") .. " (x" .. Config.Burst .. ")"
end
mkToggle("กันน้ำ", "WaterWalk", function() return State.WaterWalk end, function(v) State.WaterWalk = v end)

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, 0, 0, 50)
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(180, 220, 255)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Parent = body

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(24, 24)
close.Position = UDim2.new(1, -28, 0, 2)
close.Text = "-"
close.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
close.TextColor3 = Color3.new(1, 1, 1)
close.Parent = frame
Instance.new("UICorner", close)
local minimized = false
close.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	frame.Size = minimized and UDim2.fromOffset(250, 30) or UDim2.fromOffset(250, 320)
end)

-- ลากย้าย
do
	local dragging, dragStart, startPos = false, Vector2.zero, frame.Position
	table.insert(connections, frame.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(i.Position.X, i.Position.Y)
			startPos = frame.Position
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(i: InputObject)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = Vector2.new(i.Position.X, i.Position.Y) - dragStart
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

-- UI Loop
task.spawn(function()
	while alive do
		pcall(function()
			statusLabel.Text = ("สถานะ: %s\nเลเวล: %d"):format(State.Status, getLevel())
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
-- ตรวจมอนเกิดแบบทันที (ไม่รอลูป): มอนหลัก/บอสเป้าหมายเกิดในโฟลเดอร์ Enemies -> สลับไปตีทันที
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
			if er and eh and eh.Health > 0 then currentEnemy = c end
		end)
	end))
end
-- กันหลุดเพราะ AFK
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
	end)
	if not ok then warn("[AutoFarm:heartbeat]", err) end
end))

genv.__PR_AUTOFARM = {
	Destroy = function()
		alive = false
		State.Enabled = false
		for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
		pcall(function() gui:Destroy() end)
		pcall(function() waterPart:Destroy() end)
	end,
}
