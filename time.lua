-- 2K | WarZ AimLock (Smooth Head Lock + Camera Lock + Auto Fire)
if getgenv().WarzAim then pcall(function() getgenv().WarzAim.Stop() end) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local Hub = { Running = true, Flags = {}, Conns = {} }
getgenv().WarzAim = Hub
local F = Hub.Flags
F.Aim       = false
F.Part      = "หัว (Head)"
F.Fov       = 260
F.Smooth    = 30
F.MaxDist   = 900
F.WallCheck = true
F.TeamCheck = true
F.Predict   = 0
F.AutoFire  = false
F.FireFov   = 40
F.Circle    = true
F.NoSpread  = false
F.Key       = Enum.KeyCode.RightShift

local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI
UI:SetTitle("2K | WarZ AimLock")

local Client      = LP:WaitForChild("PlayerScripts"):WaitForChild("Client")
local CamMod      = require(Client:WaitForChild("world"):WaitForChild("WarzCamera"))
local CombatInput = require(Client:WaitForChild("input"):WaitForChild("CombatInput"))
local WarzSpread  = nil
pcall(function() WarzSpread = require(RS.Shared.WarzSpread) end)

local Cam   = workspace.CurrentCamera
local scale = 0.00697
Hub.Calibrating = false

-- ===== วง FOV =====
local gui = Instance.new("ScreenGui")
gui.Name = "WarzAimFOV"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local circle = Instance.new("Frame")
circle.BackgroundTransparency = 1
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.Position = UDim2.fromScale(0.5, 0.5)
circle.Size = UDim2.fromOffset(F.Fov * 2, F.Fov * 2)
circle.Visible = F.Circle
circle.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0.5, 0)
corner.Parent = circle
local stroke = Instance.new("UIStroke")
stroke.Thickness = 1.5
stroke.Color = Color3.fromRGB(255, 64, 64)
stroke.Transparency = 0.25
stroke.Parent = circle

local function refreshCircle()
	circle.Size = UDim2.fromOffset(F.Fov * 2, F.Fov * 2)
	circle.Visible = F.Circle
end

-- ===== คาลิเบรตความไวกล้อง -> สเกล AddLookDelta =====
local function calibrate()
	if Hub.Calibrating then return end
	Hub.Calibrating = true
	pcall(function()
		local y0 = CamMod.GetYaw()
		CamMod.AddLookDelta(1, 0)
		task.wait(0.09)
		local d = y0 - CamMod.GetYaw()
		if d > 1e-6 and d < 0.6 then scale = d end
	end)
	Hub.Calibrating = false
end
calibrate()

-- ===== หาเป้า =====
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = true

local function canSee(char, pos)
	if not F.WallCheck then return true end
	local ignore = { char, Cam }
	local c = LP.Character
	if c then table.insert(ignore, c) end
	rp.FilterDescendantsInstances = ignore
	local origin = Cam.CFrame.Position
	local hit = workspace:Raycast(origin, pos - origin, rp)
	if not hit then return true end
	return hit.Instance:IsDescendantOf(char)
end

local function findTarget()
	local vp = Cam.ViewportSize
	if vp.X < 10 then return nil end
	local center  = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	local camPos  = Cam.CFrame.Position
	local myParty = LP:GetAttribute("WarzPartyId")
	local wantHead = F.Part:find("Head") ~= nil
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local c = p.Character
			if c and c.Parent and c:IsDescendantOf(workspace) then
				local hum = c:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					local skip = false
					if F.TeamCheck and myParty and myParty ~= "" then
						if p:GetAttribute("WarzPartyId") == myParty then skip = true end
					end
					if not skip then
						local part = wantHead and c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
						if not part then part = c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart") end
						if part then
							local pos = part.Position
							if (pos - camPos).Magnitude <= F.MaxDist then
								local sp, front = Cam:WorldToScreenPoint(pos)
								if front then
									local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
									if d <= F.Fov then
										local hrp = c:FindFirstChild("HumanoidRootPart") or part
										table.insert(list, { char = c, pos = pos, vel = hrp.AssemblyLinearVelocity, d = d })
									end
								end
							end
						end
					end
				end
			end
		end
	end
	if #list > 1 then table.sort(list, function(a, b) return a.d < b.d end) end
	for _, t in ipairs(list) do
		if canSee(t.char, t.pos) then return t end
	end
	return nil
end

-- ===== ยิง =====
local fireHeld = false
local function setFire(on)
	if fireHeld == on then return end
	fireHeld = on
	pcall(function()
		if on then CombatInput.SetFireHeld(true) else CombatInput.CancelFire() end
	end)
end
local function isPlacing()
	local ok, res = pcall(function() return CombatInput.IsPlacing() end)
	return ok and res == true
end

-- ===== No Spread / No Recoil =====
local OrigSpread, OrigRecoil
local function setNoSpread(on)
	pcall(function()
		if not WarzSpread then return end
		if on then
			if not OrigSpread then OrigSpread = WarzSpread.ApplySpread end
			WarzSpread.ApplySpread = function(dir) return dir.Unit end
		elseif OrigSpread then
			WarzSpread.ApplySpread = OrigSpread
			OrigSpread = nil
		end
	end)
	pcall(function()
		if on then
			if not OrigRecoil then OrigRecoil = CamMod.ApplyRecoil end
			CamMod.ApplyRecoil = function() end
		elseif OrigRecoil then
			CamMod.ApplyRecoil = OrigRecoil
			OrigRecoil = nil
		end
	end)
end

-- ===== ลูปหลัก (ล็อกกล้องแบบ smooth) =====
local maxStep = 0.30
table.insert(Hub.Conns, RunService.RenderStepped:Connect(function(dt)
	if not Hub.Running or Hub.Calibrating then return end
	if workspace.CurrentCamera ~= Cam then Cam = workspace.CurrentCamera end
	if not F.Aim then setFire(false) return end

	local myChar = LP.Character
	local myHum  = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myHum or myHum.Health <= 0 then setFire(false) return end

	local t = findTarget()
	if not t then setFire(false) return end

	local aimPos = t.pos + (t.vel or Vector3.zero) * F.Predict
	local dir = aimPos - Cam.CFrame.Position
	if dir.Magnitude < 1 then setFire(false) return end
	dir = dir.Unit

	local tYaw   = math.atan2(-dir.X, -dir.Z)
	local tPitch = -math.asin(math.clamp(dir.Y, -1, 1))
	local cy, cp = CamMod.GetYaw(), CamMod.GetPitch()

	local errY = ((tYaw - cy + math.pi) % (math.pi * 2)) - math.pi
	local errP = tPitch - cp
	local k    = math.clamp(F.Smooth / 100, 0.01, 1)
	local kk   = 1 - (1 - k) ^ (dt * 60)

	pcall(CamMod.AddLookDelta,
		-math.clamp(errY * kk, -maxStep, maxStep) / scale,
		-math.clamp(errP * kk, -maxStep, maxStep) / scale)

	if F.AutoFire then
		setFire(t.d <= F.FireFov and not isPlacing())
	else
		setFire(false)
	end
end))

-- Anti AFK
table.insert(Hub.Conns, LP.Idled:Connect(function()
	pcall(function()
		local vu = game:GetService("VirtualUser")
		vu:CaptureController()
		vu:ClickButton2(Vector2.new())
	end)
end))

-- ปุ่มลัด เปิด/ปิด Aim
table.insert(Hub.Conns, UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == F.Key then
		F.Aim = not F.Aim
		setFire(false)
		pcall(function() UI:Notify({ Title = "Aim Lock", Text = F.Aim and "ON" or "OFF", Duration = 1.5 }) end)
	end
end))

-- ===== UI =====
local Main = UI:Tab("AIM")
local S1 = Main:Section("ล็อกเป้า")
S1:Toggle({ Name = "Aim Lock (ล็อกหัว)", Desc = "ล็อกกล้องเข้าจุดเป้าแบบเนียน", Default = false,
	Callback = function(v) F.Aim = v if not v then setFire(false) end end })
S1:Slider({ Name = "ความเนียน (Smoothing)", Min = 1, Max = 100, Step = 1, Default = 30, Suffix = "%",
	Callback = function(v) F.Smooth = v end })
S1:Slider({ Name = "FOV รัศมี (px)", Min = 60, Max = 800, Step = 10, Default = 260,
	Callback = function(v) F.Fov = v refreshCircle() end })
S1:Slider({ Name = "ระยะล็อกสูงสุด", Min = 100, Max = 2000, Step = 50, Default = 900,
	Callback = function(v) F.MaxDist = v end })
S1:Dropdown({ Name = "จุดเล็ง", Options = { "หัว (Head)", "ลำตัว (Body)" }, Default = "หัว (Head)",
	Callback = function(v) F.Part = v end })

local S2 = Main:Section("ปั๊มยิง")
S2:Toggle({ Name = "Auto Fire (ยิงอัตโนมัติ)", Desc = "ยิงเองเมื่อเป้าอยู่กลางจอ", Default = false,
	Callback = function(v) F.AutoFire = v if not v then setFire(false) end end })
S2:Slider({ Name = "รัศมีเหนี่ยวไก (px)", Min = 5, Max = 200, Step = 5, Default = 40,
	Callback = function(v) F.FireFov = v end })

local S3 = Main:Section("ตัวเลือก")
S3:Toggle({ Name = "กันกำแพง (Wall Check)", Default = true, Callback = function(v) F.WallCheck = v end })
S3:Toggle({ Name = "ไม่ล็อกเพื่อนร่วมปาร์ตี้", Default = true, Callback = function(v) F.TeamCheck = v end })
S3:Slider({ Name = "นำเป้า (Predict วินาที)", Min = 0, Max = 0.3, Step = 0.01, Default = 0,
	Callback = function(v) F.Predict = v end })
S3:Toggle({ Name = "แสดงวง FOV", Default = true, Callback = function(v) F.Circle = v refreshCircle() end })
S3:Toggle({ Name = "No Spread / No Recoil", Default = false,
	Callback = function(v) F.NoSpread = v setNoSpread(v) end })
S3:Keybind({ Name = "ปุ่มเปิด/ปิด Aim", Default = Enum.KeyCode.RightShift,
	Callback = function(key) F.Key = key end })
S3:Button({ Name = "สลับ เปิด/ปิด Aim", Callback = function() F.Aim = not F.Aim setFire(false) end })
S3:Button({ Name = "คาลิเบรตใหม่ (ถ้ากล้องเพี้ยน)", Callback = function() calibrate() end })

function Hub.Stop()
	Hub.Running = false
	pcall(setFire, false)
	for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
	pcall(setNoSpread, false)
	pcall(function() gui:Destroy() end)
	pcall(function() UI:Destroy() end)
	getgenv().WarzAim = nil
end

UI:AddSettingsTab()
UI:Toggle(true)
UI:SetStatus("AimLock พร้อม | scale " .. string.format("%.5f", scale))
