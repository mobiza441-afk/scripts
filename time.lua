--[[ 2K | WarZ PVP : ESP (กล่อง / หลอดเลือด / ระยะห่าง) + กระสุนตรง(ยังมีแรงดีด) + เก็บของเร็ว ]]
if getgenv().TwoK and getgenv().TwoK.Stop then pcall(getgenv().TwoK.Stop) end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local Hub = {
	Running = true,
	Conns = {},
	Draws = {},
	Flags = {
		ESP = true, Box = true, HP = true, HPText = false, Name = true, Dist = true, MaxDist = 1000,
		NoSpread = false, NoGravity = false,
		AutoLoot = false, LootRadius = 30, FastHold = false,
	},
}
getgenv().TwoK = Hub

local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI

------------------------------------------------------------------
-- DRAWING HELPERS
------------------------------------------------------------------
local espCache = {}

local function mkDraw(class)
	local ok, d = pcall(function() return Drawing.new(class) end)
	if ok and d then
		table.insert(Hub.Draws, d)
		return d
	end
	return nil
end

local function getESP(plr)
	local o = espCache[plr]
	if o then return o end
	o = {
		box = mkDraw("Square"), hpBg = mkDraw("Square"), hpFill = mkDraw("Square"),
		name = mkDraw("Text"), hpText = mkDraw("Text"), dist = mkDraw("Text"),
	}
	if not o.box then return nil end
	o.box.Thickness = 1
	o.box.Filled = false
	o.box.Color = Color3.fromRGB(255, 255, 255)
	for _, k in ipairs({ "hpBg", "hpFill" }) do
		o[k].Thickness = 1
		o[k].Filled = true
	end
	o.hpBg.Color = Color3.fromRGB(25, 25, 25)
	o.name.Size = 14
	o.name.Center = true
	o.name.Outline = true
	o.name.OutlineColor = Color3.new(0, 0, 0)
	o.hpText.Size = 13
	o.hpText.Center = true
	o.hpText.Outline = true
	o.dist.Size = 13
	o.dist.Center = true
	o.dist.Outline = true
	o.dist.Color = Color3.fromRGB(200, 200, 200)
	espCache[plr] = o
	return o
end

local function hideESP(plr)
	local o = espCache[plr]
	if not o then return end
	for _, k in ipairs({ "box", "hpBg", "hpFill", "name", "hpText", "dist" }) do
		if o[k] then o[k].Visible = false end
	end
end

local function killESP(plr)
	local o = espCache[plr]
	if not o then return end
	for _, k in ipairs({ "box", "hpBg", "hpFill", "name", "hpText", "dist" }) do
		if o[k] then pcall(function() o[k]:Remove() end) end
	end
	espCache[plr] = nil
end

------------------------------------------------------------------
-- ESP RENDER
------------------------------------------------------------------
local function compute(plr, cam, lpos)
	local ch = plr.Character
	if not ch then return nil end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local wd = ch:GetAttribute("WarzDead")
	if wd == true or wd == "true" then return nil end
	local root = ch.PrimaryPart or ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChildWhichIsA("BasePart")
	if not root then return nil end
	local dist = (root.Position - lpos).Magnitude
	if dist > Hub.Flags.MaxDist then return nil end

	local cf, size = ch:GetBoundingBox()
	local topP = (cf * CFrame.new(0, size.Y * 0.5, 0)).Position
	local botP = (cf * CFrame.new(0, -size.Y * 0.5, 0)).Position
	local rightP = (cf * CFrame.new(size.X * 0.5, 0, 0)).Position
	local leftP = (cf * CFrame.new(-size.X * 0.5, 0, 0)).Position
	if (topP - cam.CFrame.Position):Dot(cam.CFrame.LookVector) <= 0 then return nil end

	local sTop = cam:WorldToViewportPoint(topP)
	local sBot = cam:WorldToViewportPoint(botP)
	local sR = cam:WorldToViewportPoint(rightP)
	local sL = cam:WorldToViewportPoint(leftP)

	local w = math.abs(sR.X - sL.X)
	local h = math.abs(sBot.Y - sTop.Y)
	if h < 4 then h = 4 end
	if w < 3 then w = h * 0.55 end
	return {
		x = math.min(sR.X, sL.X),
		y = math.min(sTop.Y, sBot.Y),
		w = w,
		h = h,
		dist = dist,
		hp = hum.Health,
		maxhp = math.max(hum.MaxHealth, 1),
		name = plr.Name,
	}
end

local function applyESP(plr, data)
	local o = getESP(plr)
	if not o then return end
	local F = Hub.Flags
	if not data or not F.ESP then return hideESP(plr) end
	local x, y, w, h = data.x, data.y, data.w, data.h

	-- กล่อง
	o.box.Visible = F.Box
	if F.Box then
		o.box.Position = Vector2.new(x, y)
		o.box.Size = Vector2.new(w, h)
		o.box.Color = Color3.fromRGB(255, 255, 255)
	end

	-- หลอดเลือด
	local pct = math.clamp(data.hp / data.maxhp, 0, 1)
	o.hpBg.Visible = F.HP
	o.hpFill.Visible = F.HP
	if F.HP then
		local bx = x - 7
		o.hpBg.Position = Vector2.new(bx, y)
		o.hpBg.Size = Vector2.new(3, h)
		o.hpBg.Color = Color3.fromRGB(20, 20, 20)
		o.hpFill.Position = Vector2.new(bx, y + h * (1 - pct))
		o.hpFill.Size = Vector2.new(3, math.max(h * pct, 1))
		o.hpFill.Color = Color3.fromRGB(255 * (1 - pct), 255 * pct, 40)
	end

	-- ชื่อ
	o.name.Visible = F.Name
	if F.Name then
		o.name.Position = Vector2.new(x + w * 0.5, y - 17)
		o.name.Text = data.name
		o.name.Color = Color3.fromRGB(255, 255, 255)
	end

	-- ตัวเลขเลือด
	o.hpText.Visible = F.HPText
	if F.HPText then
		o.hpText.Position = Vector2.new(x + w * 0.5, y + h + 2)
		o.hpText.Text = string.format("%d HP", math.floor(data.hp + 0.5))
		o.hpText.Color = Color3.fromRGB(120, 255, 120)
	end

	-- ระยะห่าง
	o.dist.Visible = F.Dist
	if F.Dist then
		o.dist.Position = Vector2.new(x + w * 0.5, y + h + (F.HPText and 17 or 2))
		o.dist.Text = string.format("[%d m]", math.floor(data.dist + 0.5))
	end
end

local renderConn = RunService.RenderStepped:Connect(function()
	if not Hub.Running then return end
	local cam = WS.CurrentCamera
	if not cam then return end
	local lpCh = LP.Character
	local lpos = lpCh and (lpCh.PrimaryPart or lpCh:FindFirstChild("HumanoidRootPart"))
	lpos = lpos and lpos.Position or Vector3.zero
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP then
			local ok, data = pcall(compute, plr, cam, lpos)
			if ok then
				pcall(applyESP, plr, data)
			else
				pcall(hideESP, plr)
			end
		end
	end
end)
table.insert(Hub.Conns, renderConn)

table.insert(Hub.Conns, Players.PlayerRemoving:Connect(function(p)
	pcall(killESP, p)
end))

------------------------------------------------------------------
-- กระสุนตรง (No Spread) — แรงดีดปืนยังทำงานปกติ
------------------------------------------------------------------
local SpreadMod
local function spreadMod()
	if SpreadMod then return SpreadMod end
	local ok, mod = pcall(require, RS:WaitForChild("Shared"):WaitForChild("WarzSpread"))
	if ok and type(mod) == "table" then SpreadMod = mod end
	return SpreadMod
end

local Spread = { hooked = false, orig = nil }
function Hub.SetNoSpread(on)
	local mod = spreadMod()
	if not mod then return end
	if on and not Spread.hooked then
		local orig = mod.ApplySpread
		Spread.orig = orig
		mod.ApplySpread = function(dir, ...)
			if typeof(dir) == "Vector3" and dir.Magnitude > 0 then
				return dir.Unit
			end
			if orig then return orig(dir, ...) end
			return dir
		end
		Spread.hooked = true
	elseif not on and Spread.hooked then
		mod.ApplySpread = Spread.orig
		Spread.hooked = false
	end
end

local Gravity = { on = false, orig = nil }
function Hub.SetNoGravity(on)
	local ok, mod = pcall(require, RS:WaitForChild("Shared"):WaitForChild("WarzProjectile"))
	if not ok or type(mod) ~= "table" then return end
	if on then
		if not Gravity.on then
			Gravity.orig = mod.Gravity
			Gravity.on = true
		end
		mod.Gravity = Vector3.zero
	elseif Gravity.on then
		mod.Gravity = Gravity.orig
		Gravity.on = false
	end
end

------------------------------------------------------------------
-- เก็บของเร็วขึ้น / อัตโนมัติ
------------------------------------------------------------------
local Loot = { seq = 0 }

local function lootFolder()
	return WS:FindFirstChild("WarzLoot")
end

local function nearestLoot(pos, maxDist)
	local f = lootFolder()
	if not f or not pos then return nil end
	local best, bd = nil, maxDist
	for _, m in ipairs(f:GetChildren()) do
		if m:GetAttribute("LootUid") then
			local part = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
			if part then
				local d = (part.Position - pos).Magnitude
				if d < bd then
					bd, best = d, m
				end
			end
		end
	end
	return best, bd
end

-- ลดเวลากดค้างฝั่งไคลเอนต์ (เซิร์ฟเวอร์ยังเช็คของมันเอง)
local HoldHook = { on = false, old = nil }
function Hub.SetFastHold(on)
	if typeof(hookfunction) ~= "function" then return end
	local ok, mod = pcall(require, RS:WaitForChild("Shared"):WaitForChild("WarzSkills"))
	if not ok or type(mod) ~= "table" then return end
	if on and not HoldHook.on then
		HoldHook.old = hookfunction(mod.LootHoldSec, function() return 0.05 end)
		HoldHook.on = true
	elseif not on and HoldHook.on then
		pcall(function() hookfunction(mod.LootHoldSec, HoldHook.old) end)
		HoldHook.on = false
	end
end

task.spawn(function()
	while Hub.Running do
		if Hub.Flags.AutoLoot then
			local rem = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("PickupLoot")
			local ch = LP.Character
			local pos = ch and (ch.PrimaryPart or ch:FindFirstChild("HumanoidRootPart"))
			pos = pos and pos.Position
			if rem and pos then
				local m = nearestLoot(pos, Hub.Flags.LootRadius)
				if m then
					local uid = m:GetAttribute("LootUid")
					Loot.seq = Loot.seq + 1
					local seq = Loot.seq
					pcall(function() rem:FireServer(uid, "prep", seq) end)
					local t0 = os.clock()
					while Hub.Running and m.Parent and (os.clock() - t0) < 4 do
						task.wait(0.3)
						pcall(function() rem:FireServer(uid, "use", seq) end)
					end
				end
			end
		end
		task.wait(0.15)
	end
end)

------------------------------------------------------------------
-- UI
------------------------------------------------------------------
UI:SetTitle("2K | WarZ PVP")
UI:AddSettingsTab()

local tabESP = UI:Tab("ESP")
local sESP = tabESP:Section("ESP ผู้เล่น (แยกเปิด/ปิด)")
sESP:Toggle({ Name = "ESP ทั้งหมด", Desc = "สวิตช์หลัก", Default = true, Callback = function(v) Hub.Flags.ESP = v end })
sESP:Toggle({ Name = "กรอบ (Box)", Default = true, Callback = function(v) Hub.Flags.Box = v end })
sESP:Toggle({ Name = "หลอดเลือด (Health Bar)", Default = true, Callback = function(v) Hub.Flags.HP = v end })
sESP:Toggle({ Name = "ตัวเลขเลือด", Default = false, Callback = function(v) Hub.Flags.HPText = v end })
sESP:Toggle({ Name = "ชื่อผู้เล่น", Default = true, Callback = function(v) Hub.Flags.Name = v end })
sESP:Toggle({ Name = "ระยะห่าง", Default = true, Callback = function(v) Hub.Flags.Dist = v end })
sESP:Slider({ Name = "ระยะ ESP (สตัด)", Min = 50, Max = 3000, Step = 50, Default = 1000, Callback = function(v) Hub.Flags.MaxDist = v end })

local tabBullet = UI:Tab("BULLET")
local sBullet = tabBullet:Section("กระสุน")
sBullet:Toggle({ Name = "กระสุนตรง (No Spread)", Desc = "แรงดีดปืนยังอยู่ครบ", Default = true, Callback = function(v) Hub.Flags.NoSpread = v; Hub.SetNoSpread(v) end })
sBullet:Toggle({ Name = "ไม่มีความโค้งกระสุน (Gravity 0)", Desc = "ปิดแรงโน้มถ่วงของกระสุน", Default = false, Callback = function(v) Hub.Flags.NoGravity = v; Hub.SetNoGravity(v) end })
sBullet:Label("แรงดีด (Recoil) ไม่ถูกแก้ไข")

local tabLoot = UI:Tab("LOOT")
local sLoot = tabLoot:Section("เก็บของเร็ว")
sLoot:Toggle({ Name = "เก็บของอัตโนมัติ (เร็ว)", Desc = "ยิง prep/use เองไม่ต้องกดค้าง", Default = false, Callback = function(v) Hub.Flags.AutoLoot = v end })
sLoot:Slider({ Name = "ระยะเก็บของ (สตัด)", Min = 5, Max = 120, Step = 5, Default = 30, Callback = function(v) Hub.Flags.LootRadius = v end })
sLoot:Toggle({ Name = "กดค้างสั้นลง (ไคลเอนต์)", Desc = "ลดเวลาถือก่อนหยิบ", Default = false, Callback = function(v) Hub.Flags.FastHold = v; Hub.SetFastHold(v) end })
sLoot:Label("เซิร์ฟเวอร์ยังเช็คเวลาหยิบของของมันเอง")

------------------------------------------------------------------
function Hub.Stop()
	Hub.Running = false
	pcall(function() Hub.SetNoSpread(false) end)
	pcall(function() Hub.SetNoGravity(false) end)
	pcall(function() Hub.SetFastHold(false) end)
	for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
	for _, d in ipairs(Hub.Draws) do pcall(function() d:Remove() end) end
	Hub.Draws = {}
	pcall(function() UI:Destroy() end)
	if getgenv().TwoK == Hub then getgenv().TwoK = nil end
end

Hub.SetNoSpread(true)
UI:Toggle(true)
