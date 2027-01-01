local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local lp = Players.LocalPlayer
local genv = (getgenv and getgenv()) or _G
if genv._ui and genv._ui.Destroy then pcall(function() genv._ui:Destroy() end) end

local parent
do
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and typeof(h) == "Instance" then parent = h else parent = CoreGui end
end

local sg = Instance.new("ScreenGui")
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 999
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() sg.ScreenInsets = Enum.ScreenInsets.None end)
sg.Parent = parent
genv._ui = sg

local win = Instance.new("Frame")
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.5)
win.Size = UDim2.fromOffset(520, 310)
win.BackgroundColor3 = Color3.fromRGB(11, 13, 19)
win.BorderSizePixel = 0
win.Active = true
win.Parent = sg
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 10)
local ws = Instance.new("UIStroke", win)
ws.Color = Color3.fromRGB(40, 54, 84)
ws.Thickness = 1.2

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 42)
top.BackgroundColor3 = Color3.fromRGB(15, 18, 26)
top.BorderSizePixel = 0
top.Parent = win
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 10)

local tlbl = Instance.new("TextLabel")
tlbl.Size = UDim2.new(1, -90, 1, 0)
tlbl.Position = UDim2.fromOffset(14, 0)
tlbl.BackgroundTransparency = 1
tlbl.Font = Enum.Font.GothamBold
tlbl.TextSize = 13
tlbl.TextXAlignment = Enum.TextXAlignment.Left
tlbl.TextColor3 = Color3.fromRGB(236, 241, 250)
tlbl.Text = ""
tlbl.Parent = top

local minb = Instance.new("TextButton")
minb.Size = UDim2.fromOffset(26, 24)
minb.Position = UDim2.new(1, -64, 0.5, -12)
minb.BackgroundColor3 = Color3.fromRGB(23, 28, 40)
minb.Font = Enum.Font.GothamBold
minb.TextSize = 14
minb.TextColor3 = Color3.fromRGB(236, 241, 250)
minb.Text = "-"
minb.Parent = top
Instance.new("UICorner", minb).CornerRadius = UDim.new(0, 6)

local clsb = Instance.new("TextButton")
clsb.Size = UDim2.fromOffset(26, 24)
clsb.Position = UDim2.new(1, -34, 0.5, -12)
clsb.BackgroundColor3 = Color3.fromRGB(23, 28, 40)
clsb.Font = Enum.Font.GothamBold
clsb.TextSize = 12
clsb.TextColor3 = Color3.fromRGB(235, 86, 98)
clsb.Text = "X"
clsb.Parent = top
Instance.new("UICorner", clsb).CornerRadius = UDim.new(0, 6)

local body = Instance.new("ScrollingFrame")
body.Size = UDim2.new(1, -20, 1, -76)
body.Position = UDim2.fromOffset(10, 50)
body.BackgroundTransparency = 1
body.ScrollBarThickness = 2
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.CanvasSize = UDim2.new()
body.Parent = win

local list = Instance.new("UIListLayout", body)
list.Padding = UDim.new(0, 7)

local foot = Instance.new("Frame")
foot.Size = UDim2.new(1, 0, 0, 22)
foot.Position = UDim2.new(0, 0, 1, -22)
foot.BackgroundColor3 = Color3.fromRGB(13, 16, 23)
foot.BorderSizePixel = 0
foot.Parent = win

local fl = Instance.new("TextLabel")
fl.Size = UDim2.new(0.55, -10, 1, 0)
fl.Position = UDim2.fromOffset(10, 0)
fl.BackgroundTransparency = 1
fl.Font = Enum.Font.GothamMedium
fl.TextSize = 10
fl.TextXAlignment = Enum.TextXAlignment.Left
fl.TextColor3 = Color3.fromRGB(138, 150, 174)
fl.Text = os.date("%Z") or "UTC"
fl.Parent = foot

local fr = Instance.new("TextLabel")
fr.Size = UDim2.new(0.45, -10, 1, 0)
fr.Position = UDim2.new(0.55, 0, 0, 0)
fr.BackgroundTransparency = 1
fr.Font = Enum.Font.GothamBold
fr.TextSize = 10
fr.TextXAlignment = Enum.TextXAlignment.Right
fr.TextColor3 = Color3.fromRGB(122, 166, 255)
fr.Text = lp and ("@" .. lp.Name) or ""
fr.Parent = foot

local pill = Instance.new("TextButton")
pill.Size = UDim2.fromOffset(96, 34)
pill.Position = UDim2.new(0, 14, 0.5, -17)
pill.BackgroundColor3 = Color3.fromRGB(15, 18, 26)
pill.Font = Enum.Font.GothamBold
pill.TextSize = 12
pill.TextColor3 = Color3.fromRGB(236, 241, 250)
pill.Text = ""
pill.Visible = false
pill.Parent = sg
Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 17)
local ps = Instance.new("UIStroke", pill)
ps.Color = Color3.fromRGB(64, 118, 240)
ps.Thickness = 1.4

local lockb = Instance.new("TextButton")
lockb.Size = UDim2.fromOffset(88, 32)
lockb.Position = UDim2.new(1, -102, 0.5, -16)
lockb.BackgroundColor3 = Color3.fromRGB(15, 18, 26)
lockb.Font = Enum.Font.GothamBold
lockb.TextSize = 11
lockb.TextColor3 = Color3.fromRGB(236, 241, 250)
lockb.Text = "OFF"
lockb.Parent = sg
Instance.new("UICorner", lockb).CornerRadius = UDim.new(0, 8)
local ls = Instance.new("UIStroke", lockb)
ls.Color = Color3.fromRGB(40, 54, 84)
ls.Thickness = 1.4

local prof = Instance.new("Frame")
prof.Size = UDim2.new(1, -4, 0, 54)
prof.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
prof.BorderSizePixel = 0
prof.Parent = body
Instance.new("UICorner", prof).CornerRadius = UDim.new(0, 7)

local av = Instance.new("ImageLabel")
av.Size = UDim2.fromOffset(40, 40)
av.Position = UDim2.fromOffset(7, 7)
av.BackgroundColor3 = Color3.fromRGB(11, 13, 19)
av.Image = lp and string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", lp.UserId) or ""
av.Parent = prof
Instance.new("UICorner", av).CornerRadius = UDim.new(0, 999)

local ptxt = Instance.new("TextLabel")
ptxt.Size = UDim2.new(1, -56, 1, 0)
ptxt.Position = UDim2.fromOffset(54, 0)
ptxt.BackgroundTransparency = 1
ptxt.Font = Enum.Font.GothamBold
ptxt.TextSize = 12
ptxt.TextXAlignment = Enum.TextXAlignment.Left
ptxt.TextColor3 = Color3.fromRGB(236, 241, 250)
ptxt.Text = lp and (lp.DisplayName .. "  (@" .. lp.Name .. ")") or ""
ptxt.Parent = prof

local labels = { "Aimbot", "Silent Aim", "FOV", "ESP", "No Fall", "Force Auto" }
for _, name in ipairs(labels) do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(23, 28, 40)
	row.BorderSizePixel = 0
	row.Parent = body
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -60, 1, 0)
	l.Position = UDim2.fromOffset(10, 0)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Gotham
	l.TextSize = 11
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = Color3.fromRGB(236, 241, 250)
	l.Text = name
	l.Parent = row

	local on = false
	local sw = Instance.new("TextButton")
	sw.Size = UDim2.fromOffset(38, 20)
	sw.Position = UDim2.new(1, -46, 0.5, -10)
	sw.BackgroundColor3 = Color3.fromRGB(36, 43, 58)
	sw.Text = ""
	sw.Parent = row
	Instance.new("UICorner", sw).CornerRadius = UDim.new(0, 999)

	local kb = Instance.new("Frame")
	kb.Size = UDim2.fromOffset(16, 16)
	kb.Position = UDim2.fromOffset(2, 2)
	kb.BackgroundColor3 = Color3.fromRGB(236, 241, 250)
	kb.BorderSizePixel = 0
	kb.Parent = sw
	Instance.new("UICorner", kb).CornerRadius = UDim.new(0, 999)

	sw.MouseButton1Click:Connect(function()
		on = not on
		TweenService:Create(sw, TweenInfo.new(0.14), { BackgroundColor3 = on and Color3.fromRGB(34, 78, 196) or Color3.fromRGB(36, 43, 58) }):Play()
		TweenService:Create(kb, TweenInfo.new(0.14), { Position = on and UDim2.new(1, -18, 0.5, -8) or UDim2.fromOffset(2, 2) }):Play()
	end)
end

local drag_tgt, drag_in, drag_pos
top.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		drag_tgt, drag_in, drag_pos = win, i.Position, win.Position
	end
end)
UserInputService.InputChanged:Connect(function(i)
	if drag_tgt and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - drag_in
		drag_tgt.Position = UDim2.new(drag_pos.X.Scale, drag_pos.X.Offset + d.X, drag_pos.Y.Scale, drag_pos.Y.Offset + d.Y)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		drag_tgt = nil
	end
end)

local l_on = false
lockb.MouseButton1Click:Connect(function()
	l_on = not l_on
	lockb.Text = l_on and "ON" or "OFF"
	lockb.BackgroundColor3 = l_on and Color3.fromRGB(34, 78, 196) or Color3.fromRGB(15, 18, 26)
end)
minb.MouseButton1Click:Connect(function() win.Visible = false pill.Visible = true end)
pill.MouseButton1Click:Connect(function() win.Visible = true pill.Visible = false end)
clsb.MouseButton1Click:Connect(function() sg:Destroy() end)
UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.K then
		win.Visible = not win.Visible
		pill.Visible = not win.Visible
	end
end)
