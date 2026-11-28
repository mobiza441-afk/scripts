--[[ 2K | Name ESP for WarZPVP (มาแล้ว) ]]
if getgenv().NameESP then pcall(function() getgenv().NameESP.Stop() end) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

local Hub = { Running = true, Conns = {}, Entries = {} }
getgenv().NameESP = Hub

local Flags = {
    Enabled = true,
    Names = true,
    Distance = true,
    Box = true,
    Health = true,
    UseDisplay = true,
    TeamCheck = false,
    MaxDist = 1200,
    TextSize = 16,
}
Hub.Flags = Flags

-- ================= UI =================
local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI
UI:SetTitle("2K | Name ESP")

local tab = UI:Tab("ESP")
local sec = tab:Section("PLAYER NAMES")

sec:Toggle({ Name = "เปิด ESP", Desc = "เปิด/ปิดทั้งหมด", Default = true, Callback = function(v) Flags.Enabled = v end })
sec:Toggle({ Name = "แสดงชื่อ", Default = true, Callback = function(v) Flags.Names = v end })
sec:Toggle({ Name = "แสดงระยะ", Default = true, Callback = function(v) Flags.Distance = v end })
sec:Toggle({ Name = "กล่องรอบตัว", Default = true, Callback = function(v) Flags.Box = v end })
sec:Toggle({ Name = "หลอดเลือด", Default = true, Callback = function(v) Flags.Health = v end })
sec:Toggle({ Name = "ใช้ DisplayName", Default = true, Callback = function(v) Flags.UseDisplay = v end })
sec:Toggle({ Name = "ซ่อนเพื่อนร่วมทีม", Default = false, Callback = function(v) Flags.TeamCheck = v end })
sec:Slider({ Name = "ระยะสูงสุด (studs)", Min = 50, Max = 5000, Step = 50, Default = 1200, Callback = function(v) Flags.MaxDist = v end })
sec:Slider({ Name = "ขนาดตัวหนังสือ", Min = 10, Max = 32, Step = 1, Default = 16, Callback = function(v) Flags.TextSize = v end })
sec:Label("ชื่อจะโชว์ทะลุกำแพง (AlwaysOnTop) ทั้งศัตรูและเพื่อน")

-- ================= DRAWING =================
local function mk(cls)
    if not Drawing or not Drawing.new then return nil end
    local ok, o = pcall(Drawing.new, cls)
    if not ok or not o then return nil end
    pcall(function() o.Visible = false end)
    return o
end

local function killEntry(e)
    for _, o in pairs(e) do
        if o then pcall(function() o:Remove() end) end
    end
end

local function getEntry(plr)
    local e = Hub.Entries[plr]
    if e then return e end
    e = {
        name   = mk("Text"),
        dist   = mk("Text"),
        box    = mk("Square"),
        hpBg   = mk("Square"),
        hpFill = mk("Square"),
    }
    Hub.Entries[plr] = e
    return e
end

local COL_ENEMY  = Color3.fromRGB(255, 95, 95)
local COL_FRIEND = Color3.fromRGB(120, 255, 140)
local COL_DIST   = Color3.fromRGB(255, 255, 255)

local function render()
    local cam = workspace.CurrentCamera
    if not cam then return end

    local myChar = LP.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local camPos = cam.CFrame.Position

    for _, plr in ipairs(Players:GetPlayers()) do
        local e = Hub.Entries[plr]
        local visible = false

        if Flags.Enabled and plr ~= LP then
            local char = plr.Character
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local head = char and (char:FindFirstChild("Head") or root)
            local sameTeam = (LP.Team ~= nil) and (plr.Team == LP.Team)

            if hum and root and head and hum.Health > 0 and not (Flags.TeamCheck and sameTeam) then
                local origin = myRoot and myRoot.Position or camPos
                local dist = (origin - root.Position).Magnitude

                if dist <= Flags.MaxDist then
                    local topV, topOn = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 1.2, 0))
                    local botV, botOn = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 2.9, 0))

                    if topOn or botOn then
                        e = getEntry(plr)

                        local topY       = topV.Y
                        local botY       = botV.Y
                        local h          = math.max(math.abs(botY - topY), 8)
                        local cx         = topV.X
                        local w          = math.clamp(h * 0.45, 16, 420)
                        local color      = sameTeam and COL_FRIEND or COL_ENEMY
                        local boxLeft    = cx - w * 0.5

                        if e.box then
                            e.box.Color     = color
                            e.box.Thickness = 1.6
                            e.box.Filled    = false
                            e.box.Size      = Vector2.new(w, h)
                            e.box.Position  = Vector2.new(boxLeft, topY)
                            e.box.Visible   = Flags.Box
                        end

                        if e.name then
                            e.name.Text    = Flags.UseDisplay and plr.DisplayName or plr.Name
                            e.name.Size 
