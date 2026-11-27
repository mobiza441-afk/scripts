local Players = game:GetService("Players")

local gui = Instance.new("ScreenGui")
gui.Name = "TimeDisplay"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or Players.LocalPlayer:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.Size = UDim2.fromOffset(160, 36)
label.Position = UDim2.new(1, -170, 0, 10)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
label.BackgroundTransparency = 0.3
label.TextColor3 = Color3.new(1, 1, 1)
label.Font = Enum.Font.GothamBold
label.TextSize = 20
label.Parent = gui
Instance.new("UICorner", label)

task.spawn(function()
	while gui.Parent do
		label.Text = os.date("%H:%M:%S")
		task.wait(1)
	end
end)
