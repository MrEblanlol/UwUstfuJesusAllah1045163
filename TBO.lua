-- discord.gg/syncrypt

local function geniter(f, s, c)
	if type(f) ~= "function" then
		local mt = getmetatable(f)

		if type(mt) == "table" and mt.__iter then
			f, s, c = mt.__iter(f)
		elseif type(f) == "table" then
			f, s, c = next, f, nil
		end
	end

	return function()
		local r = table.pack(f(s, c))

		if r[1] == nil then
			return false
		end

		c = r[1]

		return true, table.unpack(r, 1, r.n)
	end
end

repeat
	task.wait()
until game:IsLoaded()

do
	-- Jujutsu Shenanigans main place; anywhere else the script only says what it is for and stops before any request, hook or UI is created
	local JJS_PLACE_ID = 9391468976

	if game.PlaceId ~= JJS_PLACE_ID then
		pcall(function()
			game:GetService("StarterGui"):SetCore("SendNotification", {
				Title = "TBO",
				Text = "This is JJS script",
				Duration = 5
			})
		end)

		return
	end
end

repeat
	task.wait()
until game.Players.LocalPlayer.Character

local n1 = 0
local connection = game:GetService("RunService").Heartbeat:Connect(function()
	n1 += 1
end)

repeat
	task.wait()
until n1 >= 2

connection:Disconnect()

if TBOjjs then
	return
end

getgenv().TBOjjs = true
game.DescendantAdded:Connect(function(descendant)
	if descendant and (descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("Message")) then
		if string.find(string.lower(descendant.Text), "https://peeky.pythonanywhere.com/alive") then
			while true do
			end
		end
	end
end)

local t1 = {
	setclipboard = setclipboard,
	writefile = writefile,
	appendfile = appendfile
}

getgenv().setclipboard = function()
end
getgenv().writefile = function()
end
getgenv().appendfile = function()
end

if string.find(game:HttpGet("https://peeky.pythonanywhere.com/Alive"), "yes") then
	local http_request_ = http_request or request


	local HttpService = game:GetService("HttpService")


	local function v9()
		local ok, result = pcall(function()
			for k, header in pairs(HttpService:JSONDecode(request({
				Url = "https://peeky.pythonanywhere.com/headers"
			}).Body).headers) do
				if string.find(tostring(k):lower(), "fingerprint") then
					return header
				end
			end
		end)

		if ok then
			return result
		end

		return "unavailable"
	end

	local u14
	local u15

	local function v16()
		if u14 ~= nil then
			return u14
		end

		local ok, result = pcall(function()
			return http_request_({
				Url = "https://peeky.pythonanywhere.com/use_key",
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/json"
				},
				Body = HttpService:JSONEncode({
					key = getgenv().Key,
					hwid = v9()
				})
			})
		end)

		if not ok or not result then
			u14 = false

			return false
		end

		local Body = result.Body or result.body

		if not Body then
			u14 = false

			return false
		end

		local data

		if not pcall(function()
			data = HttpService:JSONDecode(Body)
		end) or not data then
			u14 = false

			return false
		end

		if data.ok then
			u14 = true
			u15 = data
			Notify({
				Title = "TBO Premium",
				Description = "Welcome, " .. (data.discord_username or "User") .. "!",
				Duration = 5
			})

			return true
		end

		if data.reason == "hwid_mismatch" then
			Notify({
				Title = "TBO Premium",
				Description = "HWID mismatch detected!",
				Duration = 5
			})
		elseif data.reason == "expired" then
			Notify({
				Title = "TBO Premium",
				Description = "Your key has expired.",
				Duration = 5
			})
		elseif data.reason == "invalid_key" then
			Notify({
				Title = "TBO Premium",
				Description = "Invalid key.",
				Duration = 5
			})
		end

		u14 = false

		return false
	end
	local function v21()
		if v16() then
			return u15 and u15.infinite == true
		end

		return false
	end


	-- Key/HWID check made single-flight and prefetched: the two requests (headers, use_key) now run in the background while the rest of the script loads.
	-- Every v16() caller still gets the real server verdict; nothing about the check itself is changed.
	do
		local raw_check = v16
		local state = "idle"
		local verdict = false

		local function start_check()
			if state ~= "idle" then
				return
			end

			state = "running"
			task.spawn(function()
				local ok, res = pcall(raw_check)

				verdict = ok and res == true
				state = "done"
			end)
		end

		v16 = function()
			start_check()

			while state ~= "done" do
				task.wait()
			end

			return verdict
		end

		start_check()
	end

	task.delay(0.8, function()
		getgenv().setclipboard = t1.setclipboard
		getgenv().writefile = t1.writefile
		getgenv().appendfile = t1.appendfile
	end)

	if game.GameId ~= 3508322461 then
		return
	end

	local function v38(p1)
		for _, v in ipairs(getconnections(p1.MouseButton1Down)) do
			pcall(function()
				v:Fire()
			end)
		end

		for _, v in ipairs(getconnections(p1.Activated)) do
			pcall(function()
				v:Fire()
			end)
		end

		for _, v in ipairs(getconnections(p1.MouseButton1Click)) do
			pcall(function()
				v:Fire()
			end)
		end
	end
	-- shared state of the position swap below: swaps[part] = { home = real CFrame, depth = overlapping calls }, links = Heartbeat connections that must not outlive their job
	getgenv().TBODesync = { swaps = {}, links = {}, last_home = nil, last_home_time = 0 }

	-- Puts the body at p2 for one physics step and back. The real CFrame is captured only by the first of several overlapping calls and the last one out restores it:
	-- two Heartbeat loops (Move TP, Force Reset, v48 teleports...) used to capture the already displaced CFrame and then leave the body at the fake position for good.
	local function v45(p2)
		local ds = getgenv().TBODesync
		local char = game.Players.LocalPlayer.Character
		local hum = char and char:FindFirstChild("Humanoid")
		local part = getgenv().Respawnyea and char and char:FindFirstChild("Head") or nil

		part = part or (char and char:FindFirstChild("HumanoidRootPart"))

		if not hum or not part or not part.Parent then
			return
		end

		local swap = ds.swaps[part]

		if not swap then
			swap = {
				home = part.CFrame,
				depth = 0
			}
			ds.swaps[part] = swap
			ds.last_home = swap.home
			ds.last_home_time = os.clock()
		end

		swap.depth += 1
		pcall(function()
			hum.CameraOffset = p2:ToObjectSpace(CFrame.new(swap.home.Position)).Position
			part.CFrame = p2
			game:GetService("RunService").RenderStepped:Wait()
		end)
		swap.depth -= 1

		if swap.depth <= 0 then
			if ds.swaps[part] == swap then
				ds.swaps[part] = nil
			end

			pcall(function()
				if part.Parent then
					part.CFrame = swap.home
				end

				if hum.Parent then
					hum.CameraOffset = Vector3.zero
				end
			end)
		end
	end
	local function v48(p3)
		local ds = getgenv().TBODesync
		local connection2 = game:GetService("RunService").Heartbeat:Connect(function()
			pcall(v45, p3)
		end)

		ds.links[connection2] = {
			t = os.clock(),
			limit = 3
		}

		-- the connection is always dropped, even if the character dies or respawns in the middle
		pcall(function()
			task.wait(0.1)

			local char = game.Players.LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")

			if not root then
				return
			end

			local CFrame_ = root.CFrame

			char:PivotTo(CFrame.new(0, -457, 0))
			task.wait()
			char:PivotTo(CFrame_)
		end)
		ds.links[connection2] = nil
		connection2:Disconnect()
	end

	local RunService, lib, Main, Combat, Auto, Teleports, Target, Extra, Configs, Discord, BFC
	local t14, v62, Players, Camera, Services

	do
		local TweenService = game:GetService("TweenService")

		RunService = game:GetService("RunService")

		local TextService = game:GetService("TextService")
		local LocalPlayer = game:GetService("Players").LocalPlayer
		local ScreenGui = Instance.new("ScreenGui")

		ScreenGui.Name = "AkaliNotif"
		ScreenGui.Parent = LocalPlayer.PlayerGui
		ScreenGui.ResetOnSpawn = false

		local Frame = Instance.new("Frame")

		Frame.Name = "Container"
		Frame.Position = UDim2.new(0, 20, 0.5, -20)
		Frame.Size = UDim2.new(0, 300, 0.5, 0)
		Frame.BackgroundTransparency = 1
		Frame.Parent = ScreenGui

		local function v71(p4, p5)
			local instance = Instance.new("Image" .. (p5 and "Button" or "Label"))

			instance.Image = p4
			instance.BackgroundTransparency = 1

			return instance
		end
		local function v73()
			local v74 = v71("http://www.roblox.com/asset/?id=5761488251")

			v74.ScaleType = Enum.ScaleType.Slice
			v74.SliceCenter = Rect.new(2, 2, 298, 298)
			v74.ImageColor3 = Color3.fromRGB(100, 100, 255)

			return v74
		end
		local function v75()
			local v76 = v71("http://www.roblox.com/asset/?id=5761498316")

			v76.ScaleType = Enum.ScaleType.Slice
			v76.SliceCenter = Rect.new(17, 17, 283, 283)
			v76.Size = UDim2.fromScale(1, 1) + UDim2.fromOffset(30, 30)
			v76.Position = -UDim2.fromOffset(15, 15)
			v76.ImageColor3 = Color3.fromRGB(30, 30, 30)

			return v76
		end
		local function v77(p6)
			local UIStroke = Instance.new("UIStroke")

			UIStroke.Thickness = 1.2
			UIStroke.Transparency = 0.3
			UIStroke.Color = Color3.fromRGB(170, 170, 255)
			UIStroke.Parent = p6
		end
		local function v79(p7)
			local UIGradient = Instance.new("UIGradient")

			UIGradient.Rotation = 90
			UIGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(90, 90, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 40, 120))
			})
			UIGradient.Parent = p7
			TweenService:Create(UIGradient, TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				Rotation = 270
			}):Play()
		end
		local function v81(p8)
			local ImageLabel = Instance.new("ImageLabel")

			ImageLabel.Image = "rbxassetid://5028857084"
			ImageLabel.Size = UDim2.new(1, 40, 1, 40)
			ImageLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
			ImageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
			ImageLabel.BackgroundTransparency = 1
			ImageLabel.ImageColor3 = Color3.fromRGB(120, 120, 255)
			ImageLabel.ImageTransparency = 0.6
			ImageLabel.ZIndex = -2
			ImageLabel.Parent = p8
			TweenService:Create(ImageLabel, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				ImageTransparency = 0.8
			}):Play()
		end

		local t15 = {}
		local Sine = Enum.EasingStyle.Sine
		local Out = Enum.EasingDirection.Out
		local now = tick()

		local function v87(p9)
			local v88 = typeof(p9) == "table" and p9 or {}
			local n2 = 0
			local n3 = 0

			for _, v in next, v88, nil do
				n2 += v.AbsoluteSize.X
				n3 += v.AbsoluteSize.Y
			end

			return {
				X = n2,
				Y = n3,
				x = n2,
				y = n3
			}
		end

		local t16 = {}

		local function v94()
			local v95 = tick() - now
			local t17 = {}

			for _, v in next, t15, nil do
				local v99 = v[1]
				local v100 = v[2]

				if not v[3] then
					if v100 < 1 then
						v[2] = math.clamp(v100 + v95, 0, 1)
						v100 = v[2]
					else
						v[3] = true
					end
				end

				local value = TweenService:GetValue(v100, Sine, Out)

				v99.Position = v99.Position:Lerp(UDim2.new(0, 0, 0, v87(t17).Y + 10 * #t17), value)
				table.insert(t17, v99)
			end

			t16 = t17
			now = tick()
		end

		RunService:BindToRenderStep("UpdateList", 0, v94)

		local t18 = {
			Font = Enum.Font.GothamSemibold,
			Size = 14
		}
		local t19 = {
			Font = Enum.Font.Gotham,
			Size = 14
		}
		local v104 = Frame.AbsoluteSize.X - 10 - 10

		local function v105(p10, p11, p12, p13)
			local instance = Instance.new("Text" .. (p13 and "Button" or "Label"))

			instance.Text = p10
			instance.Font = p11
			instance.TextSize = p12
			instance.BackgroundTransparency = 1
			instance.TextXAlignment = Enum.TextXAlignment.Left
			instance.RichText = true
			instance.TextColor3 = Color3.fromRGB(255, 255, 255)

			return instance
		end
		local function v107(p14)
			return v105(p14, t18.Font, t18.Size)
		end
		local function v108(p15)
			return v105(p15, t19.Font, t19.Size)
		end
		local function v109(p16)
			if p16:IsA("TextLabel") or p16:IsA("TextButton") then
				TweenService:Create(p16, TweenInfo.new(0.25), {
					TextTransparency = 1,
					BackgroundTransparency = 1
				}):Play()
			elseif p16:IsA("ImageLabel") or p16:IsA("ImageButton") then
				TweenService:Create(p16, TweenInfo.new(0.25), {
					ImageTransparency = 1
				}):Play()
			elseif p16:IsA("Frame") then
				TweenService:Create(p16, TweenInfo.new(0.25), {
					BackgroundTransparency = 1
				}):Play()
			elseif p16:IsA("UIStroke") then
				TweenService:Create(p16, TweenInfo.new(0.25), {
					Transparency = 1
				}):Play()
			elseif p16:IsA("UIGradient") then
				p16.Transparency = NumberSequence.new(1)
			end
		end
		local function v110(p17, p18)
			task.wait(p18)
			v109(p17)

			local descendants, v112 = p17:GetDescendants()

			for _, v in next, descendants, v112 do
				v109(v)
			end

			task.wait(0.25)

			for i, v in ipairs(t15) do
				if v[1] == p17 then
					table.remove(t15, i)

					break
				end
			end
		end

		Notify = function(p19)
			local v117 = typeof(p19) == "table"

			v117 = v117 and p19 or {}

			local Title = v117.Title
			local Description = v117.Description
			local Duration = v117.Duration or 5

			if Title or Description then
				local v121 = Title and 26 or 0

				if Description then
					local textSize = TextService:GetTextSize(Description, t19.Size, t19.Font, Vector2.new(0, 0))

					for i = 1, math.ceil(textSize.X / v104) do
						v121 += textSize.Y
					end

					v121 += 8
				end

				local v124 = v73()

				v124.Size = UDim2.new(1, 0, 0, v121)

				local v125 = 10 * #t16

				v124.Position = UDim2.new(-1, 20, 0, v87(t16).Y + v125)
				v77(v124)
				v79(v124)
				v81(v124)

				if Title then
					local v126 = v107(Title)

					v126.Size = UDim2.new(1, -10, 0, 26)
					v126.Position = UDim2.fromOffset(10, 0)
					v126.Parent = v124
				end

				if Description then
					local v127 = v108(Description)

					v127.TextWrapped = true
					v127.Size = UDim2.fromScale(1, 1) + UDim2.fromOffset(-10, Title and -26 or 0)
					v127.Position = UDim2.fromOffset(10, Title and 26 or 0)
					v127.TextYAlignment = Enum.TextYAlignment[Title and "Top" or "Center"]
					v127.Parent = v124
				end

				local TextButton = Instance.new("TextButton")

				TextButton.Text = "X"
				TextButton.Font = Enum.Font.GothamBold
				TextButton.TextSize = 16
				TextButton.TextColor3 = Color3.fromRGB(255, 255, 255)
				TextButton.BackgroundTransparency = 1
				TextButton.BackgroundColor3 = Color3.fromRGB(50, 50, 80)
				TextButton.Size = UDim2.new(0, 20, 0, 20)
				TextButton.Position = UDim2.new(1, -25, 0, 5)
				TextButton.AnchorPoint = Vector2.new(0, 0)
				TextButton.Parent = v124
				TextButton.MouseButton1Click:Connect(function()
					v110(v124, 0)
				end)
				v75().Parent = v124

				local Frame2 = Instance.new("Frame")

				Frame2.Name = "Shadow"
				Frame2.Parent = v124
				Frame2.Size = UDim2.new(1, 16, 1, 16)
				Frame2.Position = UDim2.new(0.5, 0, 0.5, 0)
				Frame2.AnchorPoint = Vector2.new(0.5, 0.5)
				Frame2.BackgroundTransparency = 0.7
				Frame2.BackgroundColor3 = Color3.fromRGB(100, 100, 255)
				Frame2.BorderSizePixel = 0
				Frame2.ZIndex = -1
				v124.Parent = Frame
				table.insert(t15, {
					v124,
					0,
					false
				})
				coroutine.wrap(v110)(v124, Duration)
			end
		end
		-- Unload registry. fns: cleanup steps run last-in first-out; toggles: raw callback + last known state of every main-lib toggle;
		-- gui: instances created by the library, found by diffing the GUI containers around CreateWindow (the library's own API is not visible from this file).
		local unload = {
			fns = {},
			toggles = {},
			gui = {},
			wrapped = 0,
			done = false
		}

		getgenv().TBOUnload = unload
		table.insert(unload.gui, ScreenGui)

		function unload.add(fn)
			table.insert(unload.fns, fn)
		end

		local function gui_snapshot()
			local seen = {}
			local roots = {}

			pcall(function()
				table.insert(roots, game:GetService("CoreGui"))
			end)
			pcall(function()
				if type(gethui) == "function" then
					table.insert(roots, gethui())
				end
			end)
			pcall(function()
				table.insert(roots, LocalPlayer.PlayerGui)
			end)

			for _, root in ipairs(roots) do
				pcall(function()
					for _, child in ipairs(root:GetChildren()) do
						seen[child] = true
					end
				end)
			end

			return seen
		end

		local gui_before = gui_snapshot()

		lib = loadstring(game:HttpGet("https://peeky.pythonanywhere.com/LibraryY"))()
		lib:CreateWindow()
		Main = lib:AddTab("Main")
		Combat = lib:AddTab("Combat")
		Auto = lib:AddTab("Auto")
		Teleports = lib:AddTab("Teleports")
		Target = lib:AddTab("Target")
		Extra = lib:AddTab("Extra")
		BFC = lib:AddTab("BFC")
		getgenv().TBOTrollTab = lib:AddTab("Troll")
		Configs = lib:AddTab("Configs")
		lib:AddAiTab("Ai Assistant")
		Discord = lib:AddTab("Discord")
		Discord:AddDiscordInvite("jwYqu66bqm")
		for child in pairs(gui_snapshot()) do
			if not gui_before[child] then
				table.insert(unload.gui, child)
			end
		end

		-- Every toggle of the main tabs reports through unload.toggles so Unload can run its own "off" branch. Configs and BFC are left out on purpose:
		-- Configs holds "Auto Load Config" (an off-call would clear the user's autoload) and BFC persists toggle changes to TBO_BFC_extra.json and has its own Unload.
		for _, tab in ipairs({ Main, Combat, Auto, Teleports, Target, Extra }) do
			pcall(function()
				local original = tab.AddToggle

				tab.AddToggle = function(self, name, default, callback, ...)
					if type(callback) ~= "function" then
						return original(self, name, default, callback, ...)
					end

					local entry = {
						name = name,
						callback = callback,
						state = default == true
					}

					table.insert(unload.toggles, entry)

					return original(self, name, default, function(value, ...)
						entry.state = value == true

						if unload.done then
							return
						end

						return callback(value, ...)
					end, ...)
				end

				if not rawequal(tab.AddToggle, original) then
					unload.wrapped += 1
				end
			end)
		end
		-- CFG2-BEGIN
		t14 = {}
		v62 = function(p20, p21, p22, p23)
			local v130 = string.byte("Z\157l", 2, 2)
			local v131 = 22802 + (bit32.band(375, 462, v130) - 133) + -22668
			local v132 = p20
			local v133 = p21
			local v134 = p22
			local v135 = p23

			if not game:GetService("UserInputService").TouchEnabled then
				return
			end

			local Jump = game.Players.LocalPlayer.PlayerGui.Controls.Mobile.Jump
			local clone = Jump.Block:Clone()

			clone.Name = v132
			clone.Position = v135
			clone.Parent = Jump
			clone.Visible = false

			local ImageLabel = clone:FindFirstChild("ImageLabel")

			if ImageLabel and ImageLabel:IsA("ImageLabel") then
				ImageLabel.Image = v133
			end

			local u139 = false
			local Position
			local Position2

			local function v142(p24)
				local v143 = p24.Position - Position

				clone.Position = UDim2.new(Position2.X.Scale, Position2.X.Offset + v143.X, Position2.Y.Scale, Position2.Y.Offset + v143.Y)
			end

			clone.InputBegan:Connect(function(input, gameProcessed)
				if gameProcessed then
					return
				end

				if Jump.Block.ImageColor3 ~= Color3.fromRGB(85, 255, 255) then
					return
				end

				if input.UserInputType == Enum.UserInputType.Touch then
					u139 = true
					Position = input.Position
					Position2 = clone.Position

					local connection2

					connection2 = input.Changed:Connect(function()
						if u139 then
							v142(input)
						else
							connection2:Disconnect()
						end
					end)
				end
			end)
			clone.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch then
					u139 = false
				end
			end)
			clone.MouseButton1Click:Connect(v134)
			t14[v132] = clone

			return clone
		end

		local function v145()
			local t20 = {}

			for i = 1, math.random(10, 20) do
				t20[i] = string.char(math.random(32, 126))
			end

			return table.concat(t20)
		end

		local cloneref_ = cloneref or function(p25)
			return p25
		end

		local function v149(p26)
			return cloneref_(game:GetService(p26))
		end

		Players = v149("Players")
		Camera = game:GetService("Workspace").Camera
		Services = game:GetService("ReplicatedStorage").Knit.Knit.Services

		local t21 = {
			connections = {},
			Bind = function(p27, p28, p29, p30)
				if p27.connections[p28] then
					p27.connections[p28]:Disconnect()
				end

				local connection2 = p29:Connect(p30)

				p27.connections[p28] = connection2

				return connection2
			end,
			Disconnect = function(p31, p32)
				if p31.connections[p32] then
					p31.connections[p32]:Disconnect()
					p31.connections[p32] = nil
				end
			end,
			DisconnectAll = function(p33)
				for k, connection2 in pairs(p33.connections) do
					if connection2 then
						connection2:Disconnect()
					end

					p33.connections[k] = nil
				end
			end
		}
		local connection2
		local BodyVelocity
		local BodyGyro

		antistuff = function()
			if BodyVelocity then
				BodyVelocity:Destroy()
			end

			if BodyGyro then
				BodyGyro:Destroy()
			end

			BodyVelocity = Instance.new("BodyVelocity")
			BodyVelocity.MaxForce = Vector3.new(9e9, 0, 9e9)
			BodyVelocity.Velocity = Vector3.new(0, 0, 0)
			BodyVelocity.Parent = game.Players.LocalPlayer.Character.HumanoidRootPart
			BodyGyro = Instance.new("BodyGyro")
			BodyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
			BodyGyro.P = 0
			BodyGyro.D = 50
			BodyGyro.Parent = game.Players.LocalPlayer.Character.HumanoidRootPart
			connection2 = game:GetService("RunService").RenderStepped:Connect(function()
				local MoveDirection = game.Players.LocalPlayer.Character.Humanoid.MoveDirection
				local vector3 = Vector3.new(0, 0, 0)

				if MoveDirection.Magnitude > 0 then
					vector3 = Vector3.new(MoveDirection.X, 0, MoveDirection.Z).Unit * 22
				end

				BodyVelocity.Velocity = vector3
				BodyGyro.CFrame = Camera.CFrame
			end)
		end
		unantistuff = function()
			if BodyVelocity then
				BodyVelocity:Destroy()
				BodyVelocity = nil
			end

			if BodyGyro then
				BodyGyro:Destroy()
				BodyGyro = nil
			end

			if connection2 then
				connection2:Disconnect()
				connection2 = nil
			end
		end

		local t22 = {
			W = false,
			A = false,
			S = false,
			D = false
		}
		local UserInputService = game:GetService("UserInputService")

		UserInputService.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.W then
				t22.W = true
			elseif input.KeyCode == Enum.KeyCode.A then
				t22.A = true
			elseif input.KeyCode == Enum.KeyCode.S then
				t22.S = true
			elseif input.KeyCode == Enum.KeyCode.D then
				t22.D = true
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.W then
				t22.W = false
			elseif input.KeyCode == Enum.KeyCode.A then
				t22.A = false
			elseif input.KeyCode == Enum.KeyCode.S then
				t22.S = false
			elseif input.KeyCode == Enum.KeyCode.D then
				t22.D = false
			end
		end)

		local connection3
		local connection4
		local Part
		local Weld
		local u165
		local u166
		local FieldOfView = workspace.CurrentCamera.FieldOfView

		mobilefly = function(p34)
			local LocalPlayer2 = v149("Players").LocalPlayer
			local Character = LocalPlayer2.Character or LocalPlayer2.CharacterAdded:Wait()
			local Humanoid = Character:WaitForChild("Humanoid")
			local Sound = Instance.new("Sound")

			Sound.Name = "FlyingSound"
			Sound.SoundId = "rbxassetid://3308152153"
			Sound.Parent = game.Workspace
			Sound.Volume = 1
			Sound.Looped = true
			Sound:Play()

			if Part then
				Part:Destroy()
			end

			Part = Instance.new("Part", workspace)
			Part.Name = v145()
			Part.Size = Vector3.new(0.05, 0.05, 0.05)
			Part.CanCollide = false

			if Weld then
				Weld:Destroy()
			end

			Weld = Instance.new("Weld", Part)
			Weld.Name = v145()
			Weld.Part0 = Part
			Weld.Part1 = Humanoid.RootPart

			local BodyVelocity2 = Instance.new("BodyVelocity")

			BodyVelocity2.Name = v145()
			BodyVelocity2.MaxForce = Vector3.new(0, 0, 0)
			BodyVelocity2.Velocity = Vector3.new(0, 0, 0)
			BodyVelocity2.Parent = Part

			local BodyGyro2 = Instance.new("BodyGyro")

			BodyGyro2.Name = v145()
			BodyGyro2.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
			BodyGyro2.P = 1000
			BodyGyro2.D = 50
			BodyGyro2.Parent = Part
			connection3 = LocalPlayer2.CharacterAdded:Connect(function(character)
				Weld.Part1 = character:WaitForChild("Humanoid").RootPart
			end)

			local Animation = Instance.new("Animation")

			Animation.AnimationId = "rbxassetid://96310332498648"

			local Animation2 = Instance.new("Animation")

			Animation2.AnimationId = "rbxassetid://15984964491"
			u166 = Humanoid:LoadAnimation(Animation)
			u165 = Humanoid:LoadAnimation(Animation2)
			u166.Looped = true
			u165.Looped = true
			u166:Play()
			connection4 = RunService.RenderStepped:Connect(function()
				Character = LocalPlayer2.Character

				local v176 = Character
				local vector3, tween, tween2, ControlModule, moveVector, v182

				if v176 then
					Humanoid = Character:FindFirstChildOfClass("Humanoid")

					local v183 = Part

					if v183 then
						BodyVelocity2 = Part:FindFirstChildWhichIsA("BodyVelocity")
						v182 = Part

						if v182 then
							BodyGyro2 = Part:FindFirstChildWhichIsA("BodyGyro")

							if Humanoid and BodyVelocity2 then
								if BodyGyro2 then
									Humanoid.PlatformStand = true
									BodyVelocity2.MaxForce = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.CFrame = BodyGyro2.CFrame:Lerp(workspace.CurrentCamera.CFrame, 0.2)
									vector3 = Vector3.new()

									if identifyexecutor() == "AWP" then
										moveVector = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule")):GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											}):Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											}):Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif identifyexecutor() == "Swift" or UserInputService.TouchEnabled then
										ControlModule = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
										moveVector = ControlModule:GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											})
											tween:Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif t22.W then
										vector3 += workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.S then
											vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

											if t22.A then
												vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

												if t22.D then
													vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												else
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												end
											elseif t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.S then
										vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.A then
										vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

										if t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.D then
										vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 2
										tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 130
										})
										tween2:Play()

										if u166.IsPlaying then
											u166:Stop()
										end

										if not u165.IsPlaying then
											u165:Play()
										end

										u165.TimePosition = 0.5
										u165:AdjustSpeed(0)
									else
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 1
										tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 70
										})
										tween:Play()

										if u165.IsPlaying then
											u165:Stop()
										end

										if not u166.IsPlaying then
											u166:Play()
										end
									end
								end
							end
						else
							BodyGyro2 = v182

							if Humanoid and BodyVelocity2 then
							end
						end
					else
						BodyVelocity2 = v183

						local v184 = Part

						if v184 then
							BodyGyro2 = Part:FindFirstChildWhichIsA("BodyGyro")

							if Humanoid and BodyVelocity2 then
								if BodyGyro2 then
									Humanoid.PlatformStand = true
									BodyVelocity2.MaxForce = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.CFrame = BodyGyro2.CFrame:Lerp(workspace.CurrentCamera.CFrame, 0.2)
									vector3 = Vector3.new()

									if identifyexecutor() == "AWP" then
										ControlModule = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
										moveVector = ControlModule:GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											})
											tween:Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif identifyexecutor() == "Swift" or UserInputService.TouchEnabled then
										ControlModule = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
										moveVector = ControlModule:GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											})
											tween:Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif t22.W then
										vector3 += workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.S then
											vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

											if t22.A then
												vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

												if t22.D then
													vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												else
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												end
											elseif t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.S then
										vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.A then
										vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

										if t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.D then
										vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 2
										tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 130
										})
										tween2:Play()

										if u166.IsPlaying then
											u166:Stop()
										end

										if not u165.IsPlaying then
											u165:Play()
										end

										u165.TimePosition = 0.5
										u165:AdjustSpeed(0)
									else
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 1
										tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 70
										})
										tween:Play()

										if u165.IsPlaying then
											u165:Stop()
										end

										if not u166.IsPlaying then
											u166:Play()
										end
									end
								end
							end
						else
							BodyGyro2 = v184

							if Humanoid then
							end
						end
					end
				else
					Humanoid = v176

					local v185 = Part

					if v185 then
						BodyVelocity2 = Part:FindFirstChildWhichIsA("BodyVelocity")
						v182 = Part

						if v182 then
							BodyGyro2 = Part:FindFirstChildWhichIsA("BodyGyro")

							if Humanoid and BodyVelocity2 then
								if BodyGyro2 then
									Humanoid.PlatformStand = true
									BodyVelocity2.MaxForce = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.CFrame = BodyGyro2.CFrame:Lerp(workspace.CurrentCamera.CFrame, 0.2)
									vector3 = Vector3.new()

									if identifyexecutor() == "AWP" then
										ControlModule = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
										moveVector = ControlModule:GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											})
											tween:Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif identifyexecutor() == "Swift" or UserInputService.TouchEnabled then
										ControlModule = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
										moveVector = ControlModule:GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											})
											tween:Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif t22.W then
										vector3 += workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.S then
											vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

											if t22.A then
												vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

												if t22.D then
													vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												else
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												end
											elseif t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.S then
										vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.A then
										vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

										if t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.D then
										vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 2
										tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 130
										})
										tween2:Play()

										if u166.IsPlaying then
											u166:Stop()
										end

										if not u165.IsPlaying then
											u165:Play()
										end

										u165.TimePosition = 0.5
										u165:AdjustSpeed(0)
									else
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 1
										tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 70
										})
										tween:Play()

										if u165.IsPlaying then
											u165:Stop()
										end

										if not u166.IsPlaying then
											u166:Play()
										end
									end
								end
							end
						else
							BodyGyro2 = v182

							if Humanoid and BodyVelocity2 then
							end
						end
					else
						BodyVelocity2 = v185

						local v186 = Part

						if v186 then
							BodyGyro2 = Part:FindFirstChildWhichIsA("BodyGyro")

							if Humanoid and BodyVelocity2 then
								if BodyGyro2 then
									Humanoid.PlatformStand = true
									BodyVelocity2.MaxForce = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
									BodyGyro2.CFrame = BodyGyro2.CFrame:Lerp(workspace.CurrentCamera.CFrame, 0.2)
									vector3 = Vector3.new()

									if identifyexecutor() == "AWP" then
										ControlModule = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
										moveVector = ControlModule:GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											})
											tween:Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif identifyexecutor() == "Swift" or UserInputService.TouchEnabled then
										ControlModule = require(LocalPlayer2.PlayerScripts:WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
										moveVector = ControlModule:GetMoveVector()

										if moveVector.Magnitude > 0 then
											vector3 += (workspace.CurrentCamera.CFrame.RightVector * moveVector.X + workspace.CurrentCamera.CFrame.LookVector * -moveVector.Z) * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 1
											tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 70
											})
											tween:Play()

											if u165.IsPlaying then
												u165:Stop()
											end

											if not u166.IsPlaying then
												u166:Play()
											end
										end
									elseif t22.W then
										vector3 += workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.S then
											vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

											if t22.A then
												vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

												if t22.D then
													vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												else
													BodyVelocity2.Velocity = vector3
													Sound.Volume = 2
													tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
														FieldOfView = 130
													})
													tween2:Play()

													if u166.IsPlaying then
														u166:Stop()
													end

													if not u165.IsPlaying then
														u165:Play()
													end

													u165.TimePosition = 0.5
													u165:AdjustSpeed(0)
												end
											elseif t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.S then
										vector3 -= workspace.CurrentCamera.CFrame.LookVector * p34

										if t22.A then
											vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

											if t22.D then
												vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											else
												BodyVelocity2.Velocity = vector3
												Sound.Volume = 2
												tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
													FieldOfView = 130
												})
												tween2:Play()

												if u166.IsPlaying then
													u166:Stop()
												end

												if not u165.IsPlaying then
													u165:Play()
												end

												u165.TimePosition = 0.5
												u165:AdjustSpeed(0)
											end
										elseif t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.A then
										vector3 -= workspace.CurrentCamera.CFrame.RightVector * p34

										if t22.D then
											vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										else
											BodyVelocity2.Velocity = vector3
											Sound.Volume = 2
											tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
												FieldOfView = 130
											})
											tween2:Play()

											if u166.IsPlaying then
												u166:Stop()
											end

											if not u165.IsPlaying then
												u165:Play()
											end

											u165.TimePosition = 0.5
											u165:AdjustSpeed(0)
										end
									elseif t22.D then
										vector3 += workspace.CurrentCamera.CFrame.RightVector * p34
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 2
										tween2 = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 130
										})
										tween2:Play()

										if u166.IsPlaying then
											u166:Stop()
										end

										if not u165.IsPlaying then
											u165:Play()
										end

										u165.TimePosition = 0.5
										u165:AdjustSpeed(0)
									else
										BodyVelocity2.Velocity = vector3
										Sound.Volume = 1
										tween = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
											FieldOfView = 70
										})
										tween:Play()

										if u165.IsPlaying then
											u165:Stop()
										end

										if not u166.IsPlaying then
											u166:Play()
										end
									end
								end
							end
						else
							BodyGyro2 = v186
						end
					end
				end
			end)
		end
		unmobilefly = function()
			local Character = v149("Players").LocalPlayer.Character

			if Character then
				if Part then
					local Humanoid = Character:FindFirstChildOfClass("Humanoid")

					if Humanoid then
						Humanoid.PlatformStand = false
					end

					Part:Destroy()
				end
			end

			game.Workspace:FindFirstChild("FlyingSound"):Destroy()

			local t23 = {
				FieldOfView = FieldOfView
			}

			TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), t23):Play()

			if connection3 then
				connection3:Disconnect()
			end

			if connection4 then
				connection4:Disconnect()
			end

			if u166 then
				u166:Stop()
			end

			if u165 then
				u165:Stop()
			end

			Part = nil
			Weld = nil
			connection3 = nil
			connection4 = nil
			u166 = nil
			u165 = nil
		end

		local n4 = 130
		local u191 = false
		local u192 = false

		v149("Players").LocalPlayer.CharacterAdded:Connect(function()
			if u192 and u191 then
				unmobilefly()
				mobilefly(n4)
			end
		end)
		Main:AddToggle("Fly", false, function(p35)
			u192 = p35

			if p35 then
				u191 = false

				if t14.Fly then
					t14.Fly.Visible = true
				else
					local function v193()
						u191 = not u191

						if u191 then
							mobilefly(n4)
						else
							unmobilefly()
						end
					end

					v62("Fly", "rbxassetid://6684647765", v193, UDim2.new(0.5, 0, -3.1, 0)).Visible = true
				end
			else
				if u191 then
					unmobilefly()
				end

				u191 = false

				if t14.Fly then
					t14.Fly.Visible = false
				end
			end
		end)
		Main:AddKeybind("Fly Bind", Enum.KeyCode.X, function()
			if u192 then
				u191 = not u191

				if u191 then
					mobilefly(n4)
				else
					unmobilefly()
				end
			end
		end)
		Main:AddSlider("Fly Speed", 0, 800, n4, function(p36)
			n4 = p36

			if u191 then
				unmobilefly()
				mobilefly(n4)
			end
		end)
	end

	getgenv().KnockBackForceE = false
	getgenv().KnockBackForce = 0

	local t24 = {}

	Main:AddToggle("KnockBackForce", false, function(p37)
		getgenv().KnockBackForceE = p37

		for _, v in ipairs(t24) do
			v:Disconnect()
		end

		table.clear(t24)

		if p37 then
			local connection2 = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(function(character)
				local connection2 = character:WaitForChild("HumanoidRootPart").ChildAdded:Connect(function(child)
					if child.Name == "KnockbackForce" and child:IsA("BodyVelocity") then
						child.Velocity = Vector3.new(getgenv().KnockBackForce, getgenv().KnockBackForce, getgenv().KnockBackForce)
					end
				end)

				table.insert(t24, connection2)
			end)

			table.insert(t24, connection2)

			local connection3 = game:GetService("Players").LocalPlayer.Character.HumanoidRootPart.ChildAdded:Connect(function(child)
				if child.Name == "KnockbackForce" and child:IsA("BodyVelocity") then
					child.Velocity = Vector3.new(getgenv().KnockBackForce, getgenv().KnockBackForce, getgenv().KnockBackForce)
				end
			end)

			table.insert(t24, connection3)
		end
	end)
	Main:AddTextBox("KnockBackForce amount", "0", function(p38)
		getgenv().KnockBackForce = tonumber(p38)
	end)

	local u200 = false

	Main:AddButton("Force Reset", function()
		if replicatesignal then
			if u200 or INSTANTRESPAWN then
				return
			end

			u200 = true
			task.delay(0.1, function()
				u200 = false
			end)
			getgenv().Respawnyea = true

			local thread = task.delay(0.5, function()
				Camera.CameraType = Enum.CameraType.Custom
			end)
			local connection2

			connection2 = game.Players.LocalPlayer.CharacterAdded:Connect(function()
				if INSTANTRESPAWN then
					INSTANTRESPAWN:Disconnect()
					INSTANTRESPAWN = nil
				end

				if thread then
					task.cancel(thread)
					thread = nil
				end

				getgenv().Respawnyea = false
				Camera.CameraType = Enum.CameraType.Custom
				connection2:Disconnect()
				connection2 = nil
			end)
			INSTANTRESPAWN = game:GetService("RunService").Heartbeat:Connect(function()
				Camera.CameraType = Enum.CameraType.Scriptable
				v45(CFrame.new(0, -457, 0))
			end)
			getgenv().TBODesync.links[INSTANTRESPAWN] = {
				t = os.clock(),
				limit = 6
			}
			task.wait(0.29)
			replicatesignal(game.Players.LocalPlayer.Character.Humanoid.ServerBreakJoints)
		else
			Notify({
				Title = "TBO",
				Description = "Your executor does not support this feature but you can use Instant Respawn Instead!",
				Duration = 5
			})
		end
	end)

	do
		-- Safety net for the position swap: drops swap loops that outlived their job and gives a manual way out of a desync
		local ds = getgenv().TBODesync

		local function drop(conn)
			pcall(function()
				conn:Disconnect()
			end)

			ds.links[conn] = nil

			if conn == INSTANTRESPAWN then
				INSTANTRESPAWN = nil
				getgenv().Respawnyea = false
			end

			if conn == FORCERESET then
				FORCERESET = nil
				getgenv().Respawnyea = false
			end
		end

		-- Three steps, every one reported: (1) drop whatever the script left running, (2) put the real position back when it is known, (3) send the server a fresh position,
		-- because a character that stands still sends nothing and the server keeps its stale copy of it.
		function ds.fix()
			local ok, err = pcall(function()
				local char = game.Players.LocalPlayer.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local second_press = os.clock() - (ds.last_fix or -100) < 8
				local dropped, restored = 0, 0

				ds.last_fix = os.clock()

				for conn in pairs(ds.links) do
					drop(conn)

					dropped += 1
				end

				if INSTANTRESPAWN then
					drop(INSTANTRESPAWN)

					dropped += 1
				end

				if FORCERESET then
					drop(FORCERESET)

					dropped += 1
				end

				for part, swap in pairs(ds.swaps) do
					pcall(function()
						if part.Parent then
							part.CFrame = swap.home
						end
					end)

					ds.swaps[part] = nil
					restored += 1
				end

				getgenv().Respawnyea = false

				if workspace.CurrentCamera then
					workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
				end

				local offset = hum and hum.CameraOffset.Magnitude or 0

				if hum then
					hum.CameraOffset = Vector3.zero
				end

				-- isnetworkowner exists only in some executors; false means the server controls your character, so soft steps cannot help
				local owner = "unknown"

				if root and type(isnetworkowner) == "function" then
					local ok_owner, is_owner = pcall(isnetworkowner, root)

					if ok_owner then
						owner = is_owner and "you" or "SERVER"
					end
				end

				-- second press within 8 s (or the server owns the character): a respawn is the one thing that always puts you and the server back in the same place
				if (second_press or owner == "SERVER") and hum then
					Notify({
						Title = "Fix Desync",
						Description = second_press and "Second press: respawning to resync with the server" or "The server controls your character: respawning to resync",
						Duration = 5
					})
					pcall(function()
						hum.Health = 0
					end)
					task.delay(0.5, function()
						if char and char.Parent and hum.Parent and hum.Health > 0 then
							pcall(function()
								char:BreakJoints()
							end)
						end
					end)

					return
				end

				-- only returns you when the real position was recorded a moment ago, otherwise you stay where you are
				local moved = false

				if root and ds.last_home and os.clock() - ds.last_home_time < 3 and (root.Position - ds.last_home.Position).Magnitude > 15 then
					char:PivotTo(ds.last_home)
					moved = true
				end

				local nudged = false

				if root and root.Parent and not root.Anchored then
					local base = root.CFrame

					root.AssemblyLinearVelocity = Vector3.zero
					root.AssemblyAngularVelocity = Vector3.zero
					root.CFrame = base + Vector3.new(0, 0.25, 0)
					game:GetService("RunService").Heartbeat:Wait()

					if root.Parent then
						root.CFrame = base
						nudged = true
					end
				end

				-- lag numbers: a high ping or a low fps means the delay is the connection or the client, not script state
				local ping = "?"

				pcall(function()
					ping = string.format("%d ms", math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()))
				end)

				local t0 = os.clock()

				for _ = 1, 10 do
					game:GetService("RunService").Heartbeat:Wait()
				end

				local fps = math.floor(10 / math.max(os.clock() - t0, 0.001))
				local text = string.format("loops %d, swaps %d, offset %.1f, nudge %s, owner %s, ping %s, fps %d", dropped, restored, offset, tostring(nudged), owner, ping, fps)

				print("[TBO Fix Desync] " .. text .. ", returned " .. tostring(moved))
				Notify({
					Title = "Fix Desync",
					Description = text .. ". Still bad? Press F again within 8 s to respawn.",
					Duration = 8
				})
			end)

			if not ok then
				warn("[TBO Fix Desync] " .. tostring(err))
				Notify({
					Title = "Fix Desync",
					Description = "Failed: " .. tostring(err),
					Duration = 8
				})
			end
		end

		task.spawn(function()
			while true do
				task.wait(1)
				pcall(function()
					for conn, info in pairs(ds.links) do
						if not conn.Connected then
							ds.links[conn] = nil
						elseif os.clock() - info.t > info.limit then
							drop(conn)
						end
					end
				end)
			end
		end)
		Main:AddButton("Fix Desync", function()
			ds.fix()
		end)

		-- The same fix as a button in the game's own top bar: the game builds Characters / Settings / Shop with the TopbarPlus module in ReplicatedStorage.Modules.Icon,
		-- so the button is created with that same module. It is only kept if it really is in the game's bar (the module copy must be the game's, the widget on screen);
		-- otherwise a small draggable "F" button is put on the screen instead, and the reason is shown as a notification.
		task.spawn(function()
			getgenv().TBOFixIconState = nil

			local function say(text, seconds)
				pcall(Notify, {
					Title = "Fix Desync",
					Description = text,
					Duration = seconds or 6
				})
			end

			local function floating_button(reason)
				getgenv().TBOFixIconState = "floating"

				local ok_gui, err_gui = pcall(function()
					local UserInputService = game:GetService("UserInputService")
					local gui = Instance.new("ScreenGui")

					gui.Name = "TBOFixDesync"
					gui.ResetOnSpawn = false
					gui.DisplayOrder = 999
					gui.IgnoreGuiInset = true
					gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

					if getgenv().TBOUnload then
						table.insert(getgenv().TBOUnload.gui, gui)
					end

					local btn = Instance.new("TextButton")

					btn.Size = UDim2.fromOffset(40, 40)
					btn.Position = UDim2.new(0, 210, 0, 6)
					btn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
					btn.BackgroundTransparency = 0.25
					btn.Text = "F"
					btn.TextColor3 = Color3.fromRGB(255, 255, 255)
					btn.Font = Enum.Font.GothamBold
					btn.TextSize = 20
					btn.Parent = gui

					local corner = Instance.new("UICorner")

					corner.CornerRadius = UDim.new(1, 0)
					corner.Parent = btn

					local dragging, moved, drag_start, start_pos = false, false, nil, nil

					btn.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							dragging = true
							moved = false
							drag_start = input.Position
							start_pos = btn.Position
						end
					end)
					UserInputService.InputChanged:Connect(function(input)
						if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
							local delta = input.Position - drag_start

							if delta.Magnitude > 6 then
								moved = true
							end

							if moved then
								btn.Position = UDim2.new(start_pos.X.Scale, start_pos.X.Offset + delta.X, start_pos.Y.Scale, start_pos.Y.Offset + delta.Y)
							end
						end
					end)
					UserInputService.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							dragging = false
						end
					end)
					btn.Activated:Connect(function()
						if not moved then
							ds.fix()
						end
					end)
				end)

				if ok_gui then
					say("F is a floating button (drag it where you want). Top bar not used: " .. tostring(reason), 9)
				else
					say("F button failed: " .. tostring(err_gui), 9)
				end
			end

			local ok, result = pcall(function()
				local modules = game:GetService("ReplicatedStorage"):WaitForChild("Modules", 15)
				local module = modules and modules:WaitForChild("Icon", 15)

				if not module then
					return "Icon module not found"
				end

				local Icon = require(module)

				-- the game creates its icons a moment after start; if none ever show up, require gave a separate copy of the module and a button made with it would not be in the game's bar
				for _ = 1, 20 do
					if next(Icon.getIcons()) then
						break
					end

					task.wait(0.5)
				end

				if not next(Icon.getIcons()) then
					return "require returned a separate copy of the top bar module"
				end

				local icon = Icon.new()

				if getgenv().TBOUnload then
					getgenv().TBOUnload.add(function()
						pcall(function()
							icon:destroy()
						end)
					end)
				end

				icon:setLabel("F")
				icon:setCaption("Fix Desync")
				icon:setDestroyOnRespawn(false)
				icon:bindEvent("selected", function(self)
					self:deselect()
					ds.fix()
				end)
				task.wait(1)

				local widget = icon.widget

				if typeof(widget) ~= "Instance" or not widget:IsDescendantOf(game:GetService("Players").LocalPlayer.PlayerGui) or widget.AbsoluteSize.X <= 0 then
					pcall(function()
						icon:destroy()
					end)

					return "the button was created but is not on screen"
				end

				return nil
			end)

			if ok and result == nil then
				getgenv().TBOFixIconState = "topbar"
				say("F button added to the game's top bar", 4)
			else
				floating_button(result)
			end
		end)
	end

	do
		local u203 = false

		local function v204(p39)
			p39:GetAttributeChangedSignal("Dead"):Connect(function()
				if p39:GetAttribute("Dead") and u203 then
					getgenv().Respawnyea = true
					task.wait()
					v48(CFrame.new(0, -457, 0))
				end
			end)
		end

		v204(game.Players.LocalPlayer.Character)
		game.Players.LocalPlayer.CharacterAdded:Connect(function(character)
			getgenv().Respawnyea = false
			v204(character)
		end)
		Main:AddToggle("instant respawn", false, function(p40)
			u203 = p40
		end)
	end

	local u205 = false
	local u206 = false
	local u207

	local function v208()
		local v209
		local n5 = 200
		local v211, v212, v213 = ipairs(workspace.Characters:GetChildren())
		local v214 = geniter(v211, v212, v213)
		local v215

		for _, v in v211, v212, v213 do
			if v == Players.LocalPlayer.Character or not v then
				continue
			end

			local exitTo2
			local exitTo

			repeat
				if v:FindFirstChild("Head") and v:FindFirstChildOfClass("Humanoid") and v:FindFirstChildOfClass("Humanoid").Health > 0 then
					exitTo2 = 1

					break
				end

				exitTo = nil

				while true do
					local v220 = table.pack(v214())

					if not v220[1] then
						break
					end

					v = v220[3]

					if v ~= Players.LocalPlayer.Character and v then
						exitTo = 1

						break
					end
				end
			until exitTo ~= 1

			if exitTo2 == 1 then
				local exitTo4
				local exitTo3

				repeat
					local ok3 = v:FindFirstChild("Owner") or v:GetAttribute("NoProcess")

					if not ok3 then
						local v224

						v215, v224 = Camera:WorldToViewportPoint(v.Head.Position)
						ok3 = not v224
					end

					if not ok3 then
						exitTo4 = 1

						break
					end

					exitTo3 = nil

					while true do
						local v225 = table.pack(v214())

						if not v225[1] then
							break
						end

						v = v225[3]

						if v ~= Players.LocalPlayer.Character and v then
							if v:FindFirstChild("Head") then
								if v:FindFirstChildOfClass("Humanoid") and v:FindFirstChildOfClass("Humanoid").Health > 0 then
									exitTo3 = 1

									break
								end
							end
						end
					end
				until exitTo3 ~= 1

				if exitTo4 == 1 then
					local Magnitude = (Vector2.new(v215.X, v215.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude

					if Magnitude < n5 then
						n5 = Magnitude
						v209 = v
					end

					continue
				end
			end

			break
		end

		return v209
	end
	local function v227()
		local v228
		local n6 = 6

		for _, child in ipairs(workspace.Characters:GetChildren()) do
			if child ~= Players.LocalPlayer.Character and child:FindFirstChild("HumanoidRootPart") then
				if not child:FindFirstChild("Owner") and not child:GetAttribute("NoProcess") then
					if child.HumanoidRootPart.CFrame.LookVector:Dot((Players.LocalPlayer.Character.HumanoidRootPart.Position - child.HumanoidRootPart.Position).Unit) > 0.7 then
						local Magnitude = (child.HumanoidRootPart.Position - Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude

						if Magnitude < n6 then
							n6 = Magnitude
							v228 = child
						end
					end
				end
			end
		end

		return v228
	end

	local LockTarget = Players.LocalPlayer.PlayerGui.Controls.LockTarget

	local function v234()
		Camera.CameraType = Enum.CameraType.Custom
		Players.LocalPlayer.Character.Humanoid.AutoRotate = true
		LockTarget.Enabled = false
		u206 = false
		u207 = nil
		RunService:UnbindFromRenderStep("LockOnCam")
	end
	local function v235()
		RunService:BindToRenderStep("LockOnCam", Enum.RenderPriority.Camera.Value + 1, function()
			if u206 and u207 and u207.Parent and u207:FindFirstChild("HumanoidRootPart") and not u207:GetAttribute("Dead") then
				if not game.Players.LocalPlayer.Character:GetAttribute("Dead") then
					Camera.CameraType = Enum.CameraType.Track

					local HumanoidRootPart = game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
					local HumanoidRootPart2 = u207.HumanoidRootPart
					-- Velocity-extrapolated aim point: raw position + however far they travel in LockPrediction seconds.
					-- Only used for where we AIM, never for the <= 6 stud proximity checks below (those need the real distance).
					local PredictedPos2 = HumanoidRootPart2.Position + HumanoidRootPart2.AssemblyLinearVelocity * (getgenv().LockPrediction or 0)

					local function v238(p41)
						if p41 then
							if p41:FindFirstChild("HumanoidRootPart") then
								for _, descendant in ipairs(HumanoidRootPart2:GetDescendants()) do
									if not descendant:IsA("Weld") then
										continue
									end

									if descendant.Part0 then
										if descendant.Part0:IsDescendantOf(game.Players.LocalPlayer.Character) then
											return true
										end
									end

									if not descendant.Part1 then
										continue
									end

									if descendant.Part1:IsDescendantOf(game.Players.LocalPlayer.Character) then
										return true
									end
								end

								return false
							end
						end

						return false
					end
					local function v241()
						for _, child in ipairs(workspace.Effects:GetChildren()) do
							if child.Name == "BodyRepel" then
								for _, descendant in ipairs(child:GetDescendants()) do
									if descendant:IsA("BasePart") and (descendant.Position - Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 6 then
										return true
									end
								end
							end
						end

						return false
					end

					local Movement = game:GetService("ReplicatedStorage").Animations.Misc.Movement

					local function v247()
						for _, v in ipairs(u207.Humanoid:GetPlayingAnimationTracks()) do
							if not v.Animation then
								continue
							end

							if v.Animation.AnimationId == Movement.DashRight.AnimationId or v.Animation.AnimationId == Movement.DashLeft.AnimationId then
								return true
							end
						end

						return false
					end
					local function v250()
						for _, v in ipairs(u207.Humanoid:GetPlayingAnimationTracks()) do
							if not v.Animation then
								continue
							end

							if v.Animation.AnimationId == Movement.DashRight.AnimationId then
								return "Right"
							end

							if v.Animation.AnimationId == Movement.DashLeft.AnimationId then
								return "Left"
							end
						end

						return nil
					end

					if table.find(LockOnMethod, "Camera") then
						UserSettings().GameSettings.RotationType = Enum.RotationType.CameraRelative
						game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.LockCenter

						local v253 = (game:GetService("UserInputService").TouchEnabled and Vector3.new(2, 0.75, 0) or Vector3.new(1.75, 0, 0)) * game.Players.LocalPlayer.Character:GetScale()
						local Humanoid = game.Players.LocalPlayer.Character.Humanoid
						local v255 = game.Players.LocalPlayer.Character.Humanoid.CameraOffset - v253
						local v256 = v255
						local Lerp = v255.Lerp

						Humanoid.CameraOffset = v253 + Lerp(v256, (game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame + game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame.UpVector * 1.5):PointToObjectSpace(game.Players.LocalPlayer.Character.Head.Position), game.Players.LocalPlayer.Character:GetAttribute("Ragdoll") and 1 or 0.5)

						local Position = Camera.CFrame.Position

						if not getgenv().__TBO_SnowCamActive then
							if HumanoidRootPart and HumanoidRootPart2 and v247() and (HumanoidRootPart2.Position - HumanoidRootPart.Position).Magnitude <= 6 then
								Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Position, Position + CFrame.Angles(0, math.rad(v250() == "Right" and 75 or -75), 0) * Vector3.new(-HumanoidRootPart2.CFrame.LookVector.X, 0, -HumanoidRootPart2.CFrame.LookVector.Z).Unit), 1.3) - Camera.CFrame.Position + Position
							else
								Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Position, PredictedPos2 + Camera.CFrame.RightVector * 1.75), getgenv().LockFollow or 1) - Camera.CFrame.Position + Position
							end
						end
					end

					LockTarget.Adornee = u207.HumanoidRootPart
					LockTarget.Enabled = true

					if not table.find(LockOnMethod, "Character") or v241() or getgenv().ShutUp then
						return
					end

					local ok = not HumanoidRootPart or not HumanoidRootPart2 or not table.find(LockOnMethod, "Character") or not (not HumanoidRootPart:FindFirstChild("GrabWeld") and not v238(u207))

					if not ok then
						ok = game.Players.LocalPlayer.Character.Info:FindFirstChild("Knockback")
					end

					local ok2 = ok

					if not ok2 then
						ok2 = game.Players.LocalPlayer.Character.HumanoidRootPart:FindFirstChild("BodyGyro")
					end

					if ok2 then
						if not game.Players.LocalPlayer.Character.Info:FindFirstChild("Knockback") then
							Players.LocalPlayer.Character.Humanoid.AutoRotate = true
						end
					else
						Players.LocalPlayer.Character.Humanoid.AutoRotate = false

						if v247() and (HumanoidRootPart2.Position - HumanoidRootPart.Position).Magnitude <= 6 then
							HumanoidRootPart.CFrame = HumanoidRootPart.CFrame:Lerp(CFrame.lookAt(HumanoidRootPart.Position, HumanoidRootPart.Position + CFrame.Angles(0, math.rad(v250() == "Right" and 75 or -75), 0) * Vector3.new(-HumanoidRootPart2.CFrame.LookVector.X, 0, -HumanoidRootPart2.CFrame.LookVector.Z).Unit), 0.7)
						else
							HumanoidRootPart.CFrame = CFrame.lookAt(HumanoidRootPart.Position, Vector3.new(PredictedPos2.X, HumanoidRootPart.Position.Y, PredictedPos2.Z))
						end
					end

					return
				end
			end

			v234()
		end)
	end

	-- Anti Bait Lock: stops Auto Lock On from engaging on a lone M1 (bait). Toggled by the "B" top bar button that sits next to "F".
	do
		if getgenv().TBOAntiBait and getgenv().TBOAntiBait.cleanup then
			pcall(getgenv().TBOAntiBait.cleanup)
		end

		local M = {
			enabled = false,
			window = 0.6, -- UNCALIBRATED: seconds in which a second plain M1 from the same attacker counts as a string and may lock
			debug = false, -- getgenv().TBOAntiBait.debug = true prints how each hit was classified
			verdicts = setmetatable({}, { __mode = "k" }),
			last_attacker = nil,
			last_time = 0,
			stopped = false,
			icon = nil,
			gui = nil
		}

		-- Animations.<Moveset>.Melee exists for each moveset in ListData.lua; ids are resolved at runtime, no hardcoded table.
		function M.melee_anim_ids(moveset)
			local ids = {}
			local root = game:GetService("ReplicatedStorage"):FindFirstChild("Animations")
			local folder = root and type(moveset) == "string" and root:FindFirstChild(moveset)
			local melee = folder and folder:FindFirstChild("Melee")

			if melee then
				if melee:IsA("Animation") then
					ids[melee.AnimationId] = true
				else
					for _, d in ipairs(melee:GetDescendants()) do
						if d:IsA("Animation") then
							ids[d.AnimationId] = true
						end
					end
				end
			end

			return ids
		end

		-- UNVERIFIED: Character.Info attributes "M1" and "Skill" are read by DebugController.lua; what value they hold on a remote attacker at hit time is not visible in the dump.
		function M.is_plain_m1(attacker)
			local info = attacker:FindFirstChild("Info")
			local skill = info and info:GetAttribute("Skill")
			local m1_flag = info and info:GetAttribute("M1")
			local anim_match = false
			local hum = attacker:FindFirstChildOfClass("Humanoid")
			local ids = M.melee_anim_ids(attacker:GetAttribute("Moveset"))

			if hum and next(ids) then
				for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
					if track.Animation and ids[track.Animation.AnimationId] then
						anim_match = true

						break
					end
				end
			end

			local plain = not skill and ((m1_flag and true or false) or anim_match)

			return plain, { skill = skill, m1 = m1_flag, anim = anim_match, moveset = attacker:GetAttribute("Moveset") }
		end

		-- hit = the HitGlow / BlockHit instance that would start the lock. Verdict is cached per instance so a BlockHit that lingers for several frames counts once.
		function M.allows(hit, pick_target)
			if not M.enabled or typeof(hit) ~= "Instance" then
				return true
			end

			local cached = M.verdicts[hit]

			if cached ~= nil then
				return cached
			end

			local ok, verdict = pcall(function()
				local attacker = pick_target()

				if not attacker then
					return true
				end

				local plain, detail = M.is_plain_m1(attacker)
				local now = os.clock()
				local allowed = true

				if plain then
					allowed = M.last_attacker == attacker and now - M.last_time <= M.window
					M.last_attacker = attacker
					M.last_time = now
				end

				if M.debug then
					print("[AntiBait]", attacker.Name, "plain M1:", plain, "lock allowed:", allowed, "Info.Skill:", detail.skill, "Info.M1:", detail.m1, "melee anim:", detail.anim, "moveset:", detail.moveset)
				end

				return allowed
			end)

			if not ok then
				verdict = true
			end

			M.verdicts[hit] = verdict

			return verdict
		end

		function M.cleanup()
			M.enabled = false
			M.stopped = true

			if M.icon then
				pcall(function()
					M.icon:destroy()
				end)
			end

			if M.gui then
				pcall(function()
					M.gui:Destroy()
				end)
			end

			if getgenv().TBOAntiBait == M then
				getgenv().TBOAntiBait = nil
			end
		end

		getgenv().TBOAntiBait = M

		if getgenv().TBOUnload then
			getgenv().TBOUnload.add(M.cleanup)
		end

		-- The B button is created after F (F reports its state through getgenv().TBOFixIconState), so it lands right next to it in the bar.
		task.spawn(function()
			local ok, err = pcall(function()
				local started = os.clock()

				while getgenv().TBOFixIconState == nil and os.clock() - started < 30 and not M.stopped do
					task.wait(0.25)
				end

				if M.stopped then
					return
				end

				local modules = game:GetService("ReplicatedStorage"):WaitForChild("Modules", 15)
				local module = modules and modules:WaitForChild("Icon", 15)
				local Icon = module and require(module)

				if Icon and getgenv().TBOFixIconState ~= "floating" then
					local icon = Icon.new()

					icon:setName("TBOAntiBait")
					icon:setLabel("B")
					icon:setCaption("Anti Bait Lock")
					icon:setDestroyOnRespawn(false)
					icon:autoDeselect(false)
					icon.selected:Connect(function()
						M.enabled = true
					end)
					icon.deselected:Connect(function()
						M.enabled = false
					end)
					M.icon = icon

					return
				end

				-- fallback when the top bar is not usable (same situation in which F becomes a floating button)
				local gui = Instance.new("ScreenGui")

				gui.Name = "TBOAntiBait"
				gui.ResetOnSpawn = false
				gui.DisplayOrder = 999
				gui.IgnoreGuiInset = true
				gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
				M.gui = gui

				if getgenv().TBOUnload then
					table.insert(getgenv().TBOUnload.gui, gui)
				end

				local btn = Instance.new("TextButton")

				btn.Size = UDim2.fromOffset(40, 40)
				btn.Position = UDim2.new(0, 60, 0, 60)
				btn.BackgroundColor3 = Color3.fromRGB(150, 50, 60)
				btn.TextColor3 = Color3.new(1, 1, 1)
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 18
				btn.Text = "B"
				btn.Parent = gui
				Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
				btn.Activated:Connect(function()
					M.enabled = not M.enabled
					btn.BackgroundColor3 = M.enabled and Color3.fromRGB(46, 160, 90) or Color3.fromRGB(150, 50, 60)
				end)
			end)

			if not ok then
				warn("[AntiBait] B button failed:", err)
			end
		end)
	end

	Main:AddDropdown("Auto Lock On When You", {
		"Block",
		"Get Hit"
	}, function(p42)
		AutoLockOnMethod = p42
	end, true, { "Block" })

	local t25 = {}

	Main:AddToggle("Auto Lock On", false, function(p43)
		if p43 then
			game:GetService("RunService"):BindToRenderStep("Auto-LockOn", 0, function()
				for _, child in pairs(workspace.Effects:GetChildren()) do
					if child.Name == "HitGlow" and table.find(AutoLockOnMethod, "Get Hit") and not t25[child] then
						local v669Char = game.Players.LocalPlayer.Character
						local v669Torso = v669Char and (v669Char:FindFirstChild("Torso") or v669Char:FindFirstChild("UpperTorso") or v669Char:FindFirstChild("HumanoidRootPart"))

						for _, child2 in pairs(child:GetChildren()) do
							for _, child3 in pairs(child2:GetChildren()) do
								if v669Torso and child3:IsA("Weld") and (child3.Part0 == v669Torso or child3.Part1 == v669Torso) then
									t25[child] = true

									if u205 and not u206 and (not getgenv().TBOAntiBait or getgenv().TBOAntiBait.allows(child, v227)) then
										local v268 = v227()

										u206 = true
										u207 = v268
										v235()
									end
								end
							end
						end
					end
				end

				for k in pairs(t25) do
					if not k.Parent then
						t25[k] = nil
					end
				end

				if table.find(AutoLockOnMethod, "Block") then
					local v270Char = game.Players.LocalPlayer.Character
					local v270HRP = v270Char and v270Char:FindFirstChild("HumanoidRootPart")

					if v270HRP and v270HRP:FindFirstChild("BlockHit") and u205 and not u206 and (not getgenv().TBOAntiBait or getgenv().TBOAntiBait.allows(v270HRP:FindFirstChild("BlockHit"), v227)) then
						local v270 = v227()

						u206 = true
						u207 = v270
						v235()
					end
				end
			end)
		else
			game:GetService("RunService"):UnbindFromRenderStep("Auto-LockOn")
		end
	end)
	Main:AddDropdown("Lock On Method", {
		"Camera",
		"Character"
	}, function(p44)
		LockOnMethod = p44
	end, true, { "Camera" })
	Main:AddToggle("Lock On", false, function(p45)
		u205 = p45

		if not u205 then
			v234()

			if t14.LockOn then
				t14.LockOn.Visible = false
			end
		elseif t14.LockOn then
			t14.LockOn.Visible = true
		else
			local function v271()
				if u206 then
					v234()
				else
					local v272 = v208()

					if v272 then
						UserSettings().GameSettings.RotationType = Enum.RotationType.CameraRelative
						u206 = true
						u207 = v272
						v235()
					end
				end
			end

			v62("LockOn", "rbxassetid://11738355467", v271, UDim2.new(-0.7, 0, -2.4, 0)).Visible = true
		end
	end)
	Main:AddKeybind("Lock On Keybind", Enum.KeyCode.F, function()
		if not u205 then
			return
		end

		if u206 then
			v234()
		else
			local v273 = v208()

			if v273 then
				UserSettings().GameSettings.RotationType = Enum.RotationType.CameraRelative
				u206 = true
				u207 = v273
				v235()
			end
		end
	end)
	-- Lock On Prediction: extrapolates the locked target's HumanoidRootPart forward along its current
	-- AssemblyLinearVelocity before the camera/body aim at it, so a fast reposition (dash front->back etc.)
	-- is tracked ahead of the raw replicated position instead of strictly behind it. UNVERIFIED: whether this
	-- game's dash sets real physics velocity on AssemblyLinearVelocity or moves the character via a pure CFrame
	-- tween (in which case velocity reads ~0 here and this becomes a no-op, not harmful, just ineffective) --
	-- watch the "Lock On Prediction" value in-game against a real dashing enemy to confirm before tuning it up.
	getgenv().LockPrediction = getgenv().LockPrediction or 0.15
	Main:AddSlider("Lock On Prediction (%)", 0, 100, 15, function(p274)
		getgenv().LockPrediction = p274 / 100
	end)
	-- SNOW-BEGIN
	-- Snowball Aim (Camera Lift only, no hookmetamethod)
	do
		local SNOW = {
			enabled = false,
			lead = false,
			charge_fallback = 1,
			extra_lift_deg = 0,
			hand_height = 1.5,
			dt = 1 / 60,
			base_speed = 100,
			base_rate_deg = 50,
			max_time = 6,
			max_path = 600,
			cached_value = nil,
			last_scan = 0,
			solve_key = "",
			solve_theta = 0,
			solve_ok = false,
			last_theta = 0.2
		}

		local function snow_height_at(theta0, dist, speed, rate_rad)
			local x, y, theta = 0, 0, theta0
			local path, t = 0, 0
			local step = SNOW.dt

			while t < SNOW.max_time and path < SNOW.max_path do
				if -math.sin(theta) < 0.9 then
					theta -= rate_rad * step
				end

				local dx = math.cos(theta) * speed * step
				local dy = math.sin(theta) * speed * step

				if dx <= 0 then
					return nil
				end

				if x + dx >= dist then
					return y + dy * (dist - x) / dx
				end

				x += dx
				y += dy
				path += speed * step
				t += step
			end

			return nil
		end

		local function snow_solve_pitch(dist, dy, speed, rate_rad)
			local prev_theta, prev_err

			for deg = -30, 80, 2 do
				local theta = math.rad(deg)
				local h = snow_height_at(theta, dist, speed, rate_rad)

				if h then
					local err = h - dy

					if prev_err and prev_err <= 0 and err >= 0 then
						local lo, hi = prev_theta, theta

						for _ = 1, 14 do
							local mid = (lo + hi) / 2
							local hm = snow_height_at(mid, dist, speed, rate_rad)

							if hm and hm - dy < 0 then
								lo = mid
							else
								hi = mid
							end
						end

						return (lo + hi) / 2
					end

					prev_theta, prev_err = theta, err
				else
					prev_err = nil
				end
			end

			return nil
		end

		local function snow_in_hand()
			local char = game:GetService("Players").LocalPlayer.Character

			if not char then
				return false
			end

			local assets = char:FindFirstChild("SetAssets")

			if assets and assets:FindFirstChild("Snowball") then
				return true
			end

			local tool = char:FindFirstChildOfClass("Tool")

			if tool ~= nil and tool.Name == "Snowball" then
				return true
			end

			local cached = SNOW.cached_value
			return cached ~= nil and cached.Parent ~= nil and not cached:GetAttribute("Done")
		end

		local function snow_live_charge()
			local cached = SNOW.cached_value

			if cached and cached.Parent then
				return cached.Value
			end

			SNOW.cached_value = nil

			if os.clock() - SNOW.last_scan < 0.5 then
				return nil
			end

			SNOW.last_scan = os.clock()

			local roots = {}
			local effects = workspace:FindFirstChild("Effects")
			local char = game:GetService("Players").LocalPlayer.Character

			if effects then
				roots[#roots + 1] = effects
			end

			if char then
				roots[#roots + 1] = char
			end

			for _, root in ipairs(roots) do
				local visited = 0

				for _, d in ipairs(root:GetDescendants()) do
					visited += 1

					if visited > 3000 then
						break
					end

					if d:IsA("NumberValue") and (d:GetAttribute("Start") ~= nil or d:GetAttribute("Done") ~= nil) then
						SNOW.cached_value = d

						return d.Value
					end
				end
			end

			return nil
		end

		game:GetService("RunService"):BindToRenderStep("TBO_SnowballAim", Enum.RenderPriority.Camera.Value + 2, function()
			getgenv().__TBO_SnowCamActive = false

			if not SNOW.enabled or not u206 or not u207 or not u207.Parent or u207:GetAttribute("Dead") then
				return
			end

			local char = game:GetService("Players").LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local target_root = u207:FindFirstChild("HumanoidRootPart")
			local cam = workspace.CurrentCamera

			if not root or not target_root or not cam or char:GetAttribute("Dead") or not snow_in_hand() then
				return
			end

			local charge = snow_live_charge()

			if type(charge) ~= "number" or charge ~= charge then
				charge = SNOW.charge_fallback
			end

			charge = math.clamp(charge, 0, 2)

			local speed = SNOW.base_speed * (1 + charge)
			local rate_rad = math.rad(SNOW.base_rate_deg / (1 + charge))
			local origin = root.Position + Vector3.new(0, SNOW.hand_height, 0)
			local target_pos = target_root.Position

			if SNOW.lead then
				local flat0 = Vector3.new(target_pos.X - origin.X, 0, target_pos.Z - origin.Z).Magnitude
				local flight = flat0 / math.max(speed * math.cos(SNOW.last_theta), 1)
				local vel = target_root.AssemblyLinearVelocity

				if vel.Magnitude < 200 then
					target_pos += Vector3.new(vel.X, 0, vel.Z) * flight
				end
			end

			local to_target = Vector3.new(target_pos.X - origin.X, 0, target_pos.Z - origin.Z)
			local dist = to_target.Magnitude
			local dy = target_pos.Y - origin.Y
			local key = string.format("%.1f|%.2f|%.2f", dist, dy, charge)

			if key ~= SNOW.solve_key then
				local solved = snow_solve_pitch(dist, dy, speed, rate_rad)

				SNOW.solve_key = key
				SNOW.solve_ok = solved ~= nil
				SNOW.solve_theta = solved or 0
			end

			if not SNOW.solve_ok or dist < 0.01 then
				return
			end

			SNOW.last_theta = SNOW.solve_theta

			local theta = SNOW.solve_theta + math.rad(SNOW.extra_lift_deg)
			local cam_pos = cam.CFrame.Position
			local side = hum and hum.CameraOffset.X or 0
			local to_t = Vector3.new(target_pos.X - cam_pos.X, 0, target_pos.Z - cam_pos.Z)
			local stable_right = to_t.Magnitude > 0.01 and to_t.Unit:Cross(Vector3.new(0, 1, 0)) or cam.CFrame.RightVector
			local aim = target_pos + stable_right * side
			local flat = Vector3.new(aim.X - cam_pos.X, 0, aim.Z - cam_pos.Z)

			if flat.Magnitude < 0.01 then
				return
			end

			local h = flat.Unit
			local dir = Vector3.new(h.X * math.cos(theta), math.sin(theta), h.Z * math.cos(theta))

			getgenv().__TBO_SnowCamActive = true
			cam.CFrame = CFrame.lookAt(cam_pos, cam_pos + dir)
		end)

		Main:AddToggle("Snowball Aim (Lock On)", false, function(p_on)
			SNOW.enabled = p_on and true or false
			SNOW.solve_key = ""
		end)
		Main:AddToggle("Snowball Lead Target", false, function(p_on)
			SNOW.lead = p_on and true or false
		end)
		Main:AddSlider("Snowball Charge Fallback (%)", 0, 100, 100, function(p_v)
			SNOW.charge_fallback = p_v / 100
			SNOW.solve_key = ""
		end)
		Main:AddSlider("Snowball Extra Lift (0.1 deg)", 0, 150, 0, function(p_v)
			SNOW.extra_lift_deg = p_v / 10
		end)
	end
	-- SNOW-END
	getgenv().Size = 40

	local SphereHitbox

	Main:AddToggle("Hitbox (Only Works On Some Movements)", false, function(p46)
		local HitboxController = require(game.Players.LocalPlayer.PlayerScripts.Controllers.Combat.HitboxController)

		if p46 then
			if not SphereHitbox then
				SphereHitbox = HitboxController.SphereHitbox
			end

			HitboxController.SphereHitbox = function(p47, p48, p49)
				return SphereHitbox(p47, p48, p49, getgenv().Size)
			end
		elseif SphereHitbox then
			HitboxController.SphereHitbox = SphereHitbox
		end
	end)
	Main:AddSlider("Hitbox size", 1, 40, 40, function(p50)
		local genv = getgenv()

		genv.Size = p50
	end)
	Auto:AddSection("Auto Block/Counter")
	getgenv().CFrameStare = false
	getgenv().AutoBlockRange = 15
	getgenv().AutoCounterRange = 15
	getgenv().autopunish = false

	local t26 = {
		BlockAnimations = {},
		MeleeAnimations = {},
		AllMeleeAnimations = {},
		CounterAnimations = {},
		BlockDisableAnimations = {}
	}
	local AnimationId
	local AnimationId2
	local Animations = game:GetService("ReplicatedStorage").Animations
	local Misc = Animations.Misc

	for _, descendant in ipairs(Animations:GetDescendants()) do
		if descendant:IsA("Animation") then
			if descendant.Name == "CursedStrike" then
				AnimationId = descendant.AnimationId
			elseif descendant.Name == "RoughEnergy" then
				AnimationId2 = descendant.AnimationId
			end

			local v284 = string.lower(descendant.Name)
			local AnimationId3 = descendant.AnimationId

			if not descendant:IsDescendantOf(Misc) and not string.find(v284, "idle") and not string.find(v284, "hit") and (not string.find(v284, "melee") or descendant.Name == "Melee4") and not string.find(v284, "counter") and not string.find(v284, "dodge") and not string.find(v284, "divergent") and not string.find(v284, "clap") and not string.find(v284, "radiobreak") and not string.find(v284, "stabilizetarget") and not string.find(v284, "backstab") and not string.find(v284, "taunt") then
				if not table.find({
					"Ultimate",
					"UltimateEnchain",
					"DomainWarn",
					"DomainWarn2",
					"DivineDog",
					"ManjiKick",
					"Down",
					"LapseBlueMaximum",
					"ReversalRedMaximum",
					"ShortVoid",
					"InfiniteVoid",
					"HollowPurple",
					"RapidPunches",
					"SlaughterDemon",
					"MalevolentShrine",
					"FlameArrow",
					"Rush",
					"Cleave",
					"RushHit",
					"Instincts",
					"Convergence",
					"Supernova",
					"SupernovaCounter",
					"PlasmaWave",
					"WingKing",
					"WingKingVictim",
					"IdleDeath",
					"Counter",
					"LuckyRushdown",
					"OverLuck",
					"EnergySurge",
					"Rhythm",
					"Shadow",
					"Nue",
					"ShadowSwarm",
					"MahoragaUse",
					"MahoragaSummon",
					"ShadowSwarmHit",
					"ShadowSwarm1",
					"ShadowSwarm2",
					"ShadowSwarmRun",
					"GreatSerpent",
					"MaxElephant",
					"TakeDown",
					"WorldSlash",
					"GroundPitch",
					"Adaption",
					"DivinePummel",
					"Stockpile",
					"SelfPerfection",
					"BodyRepel",
					"IdleTransfig",
					"WideStrike",
					"FaceBlitz",
					"WideStrikeHit",
					"CrushingRushdownHit",
					"HeartPiercer",
					"DrillSplit",
					"HeadSplitter",
					"Arms",
					"Flight",
					"HeadSplitterHit",
					"BruteForce",
					"SlidePose",
					"ElbowDrop",
					"UltimateSummon",
					"IdolDebut",
					"ClimaxJump",
					"Homerun",
					"Littering",
					"PianoDrop",
					"Discard",
					"Coupon",
					"ClimaxJumpHit",
					"Dreams",
					"TakadaJoint",
					"Brothers",
					"Summon",
					"JusticeServed",
					"JusticeServedHit",
					"Execution",
					"FinalJudgement",
					"FinalJudgementHit",
					"ExecutionHit1",
					"ExecutionHit2",
					"ExecutionHit3",
					"Verdict",
					"TripleSentence",
					"TripleSentenceHit",
					"Pancake",
					"SecondHelping",
					"TheDessert",
					"WhatAreYouAfter",
					"HadNoIdea",
					"Recovery2",
					"JudgeReach",
					"JudgeReachHit",
					"JudgeReachHit2",
					"MassBreaker",
					"GarudaStab",
					"GarudaStabHit",
					"VeilstepDive",
					"YutaBeam",
					"Sheath",
					"Melee4Victim",
					"DomainWarn1",
					"Domain1",
					"Domain2",
					"RunSlash",
					"Grab",
					"Throw",
					"JacobLadder",
					"JacobLadderTarget",
					"ElbowBeatdown",
					"ElbowBeatdownTarget",
					"ShutUp",
					"ShutUpVictim",
					"UltimateHit",
					"UltimateAfter",
					"BoostOn",
					"BoostOnStart",
					"BoostOnEnd",
					"BoostOnTarget",
					"Bleedout",
					"BleedoutHit",
					"CursoryImpact"
				}, descendant.Name) then
					t26.BlockAnimations[AnimationId3] = true
				end
			end

			if string.find(v284, "melee") and descendant.Name ~= "Melee4" then
				t26.MeleeAnimations[AnimationId3] = true
			end

			if string.find(v284, "melee") then
				t26.AllMeleeAnimations[AnimationId3] = true
			end

			if not descendant:IsDescendantOf(Misc) and not string.find(v284, "idle") and not string.find(v284, "hit") and not string.find(v284, "counter") then
				if not string.find(v284, "dodge") and not string.find(v284, "clap") and not string.find(v284, "stabilizetarget") and not string.find(v284, "backstab") and not string.find(v284, "taunt") then
					if not table.find({
						"Ultimate",
						"UltimateEnchain",
						"DomainWarn",
						"DomainWarn2",
						"DivineDog",
						"ManjiKick",
						"LapseBlueMaximum",
						"ReversalRedMaximum",
						"ShortVoid",
						"InfiniteVoid",
						"HollowPurple",
						"SlaughterDemon",
						"MalevolentShrine",
						"FlameArrow",
						"Cleave",
						"RushHit",
						"Instincts",
						"Convergence",
						"Supernova",
						"SupernovaCounter",
						"PlasmaWave",
						"WingKing",
						"WingKingVictim",
						"IdleDeath",
						"Counter",
						"Flight",
						"EnergySurge",
						"Rhythm",
						"Shadow",
						"Nue",
						"ShadowSwarm",
						"MahoragaUse",
						"MahoragaSummon",
						"ShadowSwarmHit",
						"ShadowSwarm1",
						"ShadowSwarm2",
						"ShadowSwarmRun",
						"GreatSerpent",
						"MaxElephant",
						"TakeDown",
						"WorldSlash",
						"GroundPitch",
						"Adaption",
						"DivinePummel",
						"SelfPerfection",
						"BodyRepel",
						"IdleTransfig",
						"WideStrike",
						"FaceBlitz",
						"WideStrikeHit",
						"CrushingRushdownHit",
						"HeartPiercer",
						"DrillSplit",
						"HeadSplitter",
						"HeadSplitterHit",
						"SlidePose",
						"UltimateSummon",
						"IdolDebut",
						"ClimaxJump",
						"ClimaxJumpHit",
						"Dreams",
						"TakadaJoint",
						"Brothers",
						"Summon",
						"Execution",
						"FinalJudgement",
						"FinalJudgementHit",
						"ExecutionHit1",
						"ExecutionHit2",
						"ExecutionHit3",
						"Verdict",
						"TripleSentence",
						"TripleSentenceHit",
						"Pancake",
						"Arms",
						"JudgeReachHit",
						"JudgeReachHit2",
						"Recovery2",
						"MassBreaker",
						"GarudaStabHit",
						"VeilstepDive",
						"YutaBeam",
						"DomainWarn1",
						"Domain1",
						"Domain2",
						"RunSlash",
						"Sheath",
						"Grab",
						"Throw",
						"JacobLadder",
						"JacobLadderTarget",
						"ElbowBeatdown",
						"ElbowBeatdownTarget",
						"ShutUp",
						"ShutUpVictim",
						"Melee4Victim",
						"UltimateHit",
						"UltimateAfter",
						"CursoryImpact",
						"ExtendedSwings"
					}, descendant.Name) then
						t26.CounterAnimations[AnimationId3] = true
					end
				end
			end

			if not table.find({
				"Soulfire",
				"SpikeWrath",
				"ExtendSwing",
				"TwirlingStrikes",
				"Acceleration",
				"LuckyVolley",
				"Despair",
				"SeveringPath",
				"Revolve",
				"FourArmed",
				"Dismantle",
				"DisasterRoot",
				"RootSwarm",
				"SurgingThorns",
				"BudShot",
				"GarageSale",
				"Flock",
				"ImpetusUpdraft",
				"Circling",
				"GlidingFlight",
				"BirdControl",
				"Unsatisfied"
			}, descendant.Name) then
				if descendant ~= game:GetService("ReplicatedStorage").Animations.Hiromi.Melee.Melee2 then
					continue
				end
			end

			t26.BlockDisableAnimations[AnimationId3] = true
		end
	end

	local t27 = {}
	local t28 = {}
	local t29 = {}
	local u289 = false
	local u290 = false
	local u291 = false
	local u292
	local n7 = 0
	local n8 = 0.4
	local Bullets = workspace:WaitForChild("Bullets")
	local t30 = {}

	local function v297()
		t30 = Players:GetPlayers()
	end

	local t31 = {}
	local t32 = {}

	local function v300(character)
		if not character then
			return
		end

		local Humanoid = character:FindFirstChildOfClass("Humanoid")
		local Animator, t33

		if Humanoid then
			Animator = Humanoid:FindFirstChildOfClass("Animator")

			if Animator then
				t33 = {}
				t31[Humanoid] = t33
				t32[Humanoid] = Animator.AnimationPlayed:Connect(function(p51)
					t33[p51] = true
				end)

				for _, v in ipairs(Animator:GetPlayingAnimationTracks()) do
					t33[v] = true
				end

				return
			end

			Animator = Humanoid:WaitForChild("Animator", 5)

			if not Animator then
				return
			end
		else
			Humanoid = character:WaitForChild("Humanoid", 5)

			if not Humanoid then
				return
			end

			Animator = Humanoid:FindFirstChildOfClass("Animator")

			if Animator then
				t33 = {}
				t31[Humanoid] = t33
				t32[Humanoid] = Animator.AnimationPlayed:Connect(function(p52)
					t33[p52] = true
				end)

				for _, v in ipairs(Animator:GetPlayingAnimationTracks()) do
					t33[v] = true
				end

				return
			end

			Animator = Humanoid:WaitForChild("Animator", 5)

			if not Animator then
				return
			end
		end

		t33 = {}
		t31[Humanoid] = t33
		t32[Humanoid] = Animator.AnimationPlayed:Connect(function(p53)
			t33[p53] = true
		end)

		for _, v in ipairs(Animator:GetPlayingAnimationTracks()) do
			t33[v] = true
		end
	end
	local function v310(character)
		local Humanoid = character:FindFirstChildOfClass("Humanoid")

		if Humanoid then
			t31[Humanoid] = nil

			if t32[Humanoid] then
				t32[Humanoid]:Disconnect()
				t32[Humanoid] = nil
			end
		end
	end
	local function v312(p54)
		v300(p54.Character)
		p54.CharacterAdded:Connect(v300)
		p54.CharacterRemoving:Connect(v310)
	end

	for _, player in ipairs(Players:GetPlayers()) do
		v312(player)
	end

	Players.PlayerAdded:Connect(function(player)
		v297()
		v312(player)
	end)
	Players.PlayerRemoving:Connect(function()
		v297()
	end)
	v297()
	RunService.Heartbeat:Connect(function()
		if not (getgenv().AutoBlock or getgenv().AutoCounter or getgenv().autopunish) then
			return
		end

		local q = workspace:FindFirstChild("Effects") and workspace.Effects:FindFirstChild("Totality")
		local m = q and q:FindFirstChild("Target") and q.Target.Value
		local q = (tick() - n7) < n8

		if getgenv().AutoBlock and m == Players.LocalPlayer.Character then
			if not u290 then
				u290 = true
				Services.BlockService.RE.Activated:FireServer()
			end
		elseif u290 then
			u290 = false
			Services.BlockService.RE.Deactivated:FireServer()
		end

		if getgenv().AutoBlock or getgenv().AutoCounter then
			local y = {}

			for U, U in ipairs(Bullets:GetChildren()) do
				if U:IsA("BasePart") then
					local E = (U.Name == "Reserve") and 30 or 50

					if U.Name ~= "ArrowProjectile" and U.Name ~= "PurpleProjectile" then
						local m = Players.LocalPlayer.Character.HumanoidRootPart.Position - U.Position

						if m.Magnitude <= E and U.CFrame.LookVector:Dot(m.Unit) > 0.98 then
							table.insert(y, U)
						end
					end
				end
			end

			if #y > 1 then
				if not u291 then
					u291 = true
					u292 = y

					if getgenv().AutoBlock then
						Services.BlockService.RE.Activated:FireServer()
					end

					if getgenv().AutoCounter and Players.LocalPlayer.Character.Info:FindFirstChild("Sword") then
						Services.BlockService.RE.Activated:FireServer()
					end

					Services.OutBurstService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Outburst"))
				end

				local E = true

				for U, U in ipairs(u292) do
					if U then
						E = false

						break
					end
				end

				if E then
					Services.BlockService.RE.Deactivated:FireServer()
					u291 = false
					u292 = nil
				end
			elseif #y == 1 then
				local E = y[1]

				if not u291 then
					u291 = true
					u292 = E

					if getgenv().AutoBlock then
						Services.BlockService.RE.Activated:FireServer()
					end

					if getgenv().AutoCounter then
						if Players.LocalPlayer.Character.Moveset:FindFirstChild("Manji Kick") then
							Services.ManjiKickService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Manji Kick"))
						end

						if Players.LocalPlayer.Character.Moveset:FindFirstChild("Head Splitter") then
							Services.HeadSplitterService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Head Splitter"))
						end

						if Players.LocalPlayer.Character.Moveset:FindFirstChild("Eye Catching") then
							Services.EyeCatchService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Eye Catching"))
						end

						if Players.LocalPlayer.Character.Moveset:FindFirstChild("Adaptation") then
							Services.AdaptationService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Adaptation"))
						end

						Services.OutburstService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Outburst"))
					end

					if getgenv().AutoCounter and Players.LocalPlayer.Character:FindFirstChild("Info") and Players.LocalPlayer.Character.Info:FindFirstChild("Sword") then
						Services.BlockService.RE.Activated:FireServer()
					end
				end

				if Players.LocalPlayer.Character:FindFirstChild("BlockHit") or not E then
					Services.BlockService.RE.Deactivated:FireServer()
					u291 = false
					u292 = nil
				end
			else
				if u291 then
					Services.BlockService.RE.Deactivated:FireServer()
					u291 = false
					u292 = nil
				end
			end
		end

		for r, r in ipairs(t30) do
			local rChar = r ~= Players.LocalPlayer and r.Character
			local rHRP = rChar and rChar:FindFirstChild("HumanoidRootPart")
			local myChar = Players.LocalPlayer.Character
			local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

			if rHRP and myHRP then
				local y = rChar:FindFirstChildOfClass("Humanoid")
				local E = (rHRP.Position - myHRP.Position).Magnitude
				local U = y and y.FloorMaterial == Enum.Material.Air

				if E > 30 then
					continue
				end

				if getgenv().LockedOnPlayersOnly then
					local v = LockTarget and LockTarget.Adornee

					if not v or not r.Character or r.Character:FindFirstChild("HumanoidRootPart") ~= v then
						continue
					end
				end

				local _, v, f, m, L = false, false, false, false, false
				local s = t31[y]

				if s then
					for Q in next, s do
						if not Q.IsPlaying then
							s[Q] = nil

							continue
						end

						local y = (Q.TimePosition / Q.Length < math.clamp(1 - Players.LocalPlayer:GetNetworkPing(), 0, 1))
						local s = Q.Animation.AnimationId

						if t26.BlockAnimations[s] then
							if s == AnimationId then
								if not U then
									_ = y
								end
							elseif s == AnimationId2 then
								if U then
									_ = y
								end
							else
								_ = y
							end
						end

						if t26.MeleeAnimations[s] then
							t29[r] = tick()
						end

						if t29[r] and tick() - t29[r] <= 0.25 then
							v = true
						end

						if t26.AllMeleeAnimations[s] then
							f = true
						end

						if t26.CounterAnimations[s] and y then
							m = true
						end

						if t26.BlockDisableAnimations[s] then
							L = true
						end
					end
				end

				if ((t27[r]) or (getgenv().autopunish and not getgenv().AutoBlock)) and Players.LocalPlayer.Character.HumanoidRootPart:FindFirstChild("BlockHit") and not L and not r.Character.HumanoidRootPart:FindFirstChild("GrabWeld") then
					n7 = tick()

					if not getgenv().autopunish then
						Services.BlockService.RE.Deactivated:FireServer()
					end

					if getgenv().autopunish and E <= 11 then
						Services.BlockService.RE.Deactivated:FireServer()

						local a = Players.LocalPlayer.Character:GetAttribute("Moveset")

						if a == "Mahoraga" then
							Services.MahoragaService.RE.Activated:FireServer(false)
						else
							Services[a .. "Service"].RE.Activated:FireServer(false)
						end
					end
				end

				local a = getgenv().AutoCounter and E <= getgenv().AutoCounterRange and m and r.Character:GetAttribute("Ragdoll") == 0 and r.Character.HumanoidRootPart.CFrame.LookVector:Dot((Players.LocalPlayer.Character.HumanoidRootPart.Position - r.Character.HumanoidRootPart.Position).Unit) > 0.7
				local N = (getgenv().AutoBlock or getgenv().autopunish) and E <= getgenv().AutoBlockRange and (_ or v) and r.Character:GetAttribute("Ragdoll") == 0
				local Q = Players.LocalPlayer.Character:GetAttribute("Makora") == 2

				if a and not t28[r] and not q then
					t28[r] = true

					if not (Players.LocalPlayer.Character.SetAssets:FindFirstChild("Convergence") or Players.LocalPlayer.Character.HumanoidRootPart:FindFirstChild("JackpotAura")) then
						Services.HakariService.RE.RightActivated:FireServer()
						Services.SupernovaService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Supernova"))
					end

					Services.ManjiKickService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Manji Kick"))
					Services.HeadSplitterService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Head Splitter"))

					if Players.LocalPlayer:GetAttribute("Ultimate") == 100 then
						Services.NaoyaService.RE.Ultimate:FireServer()
						Services.CharlesService.RE.Ultimate:FireServer()
					else
						Services.EyeCatchService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Eye Catching"))
					end

					Services.AdaptationService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Adaptation"))

					if Q then
						Services.MahoragaService.RE.Activated:FireServer(false)
					end

					if Players.LocalPlayer.Character.Info:FindFirstChild("Sword") then
						if not f then
							task.wait(0.155)
						end

						Services.BlockService.RE.Activated:FireServer()
						task.wait()
						Services.BlockService.RE.Deactivated:FireServer()
					end
				elseif not a and t28[r] then
					t28[r] = nil
				end

				if getgenv().AutoBlock and N and not Q and not Players.LocalPlayer.Character.Info:FindFirstChild("Sword") and not t27[r] then
					t27[r] = true
					Services.BlockService.RE.Activated:FireServer()
				elseif (not N or not getgenv().AutoBlock) and t27[r] then
					t27[r] = nil
					Services.BlockService.RE.Deactivated:FireServer()
				end

				local q = Players.LocalPlayer.Character.HumanoidRootPart:FindFirstChild("Feint")

				local function a(N)
					local r = N:FindFirstChild("Ring")

					if not r or not r:IsA("ParticleEmitter") then
						return false
					end

					for N, N in ipairs(r.Color.Keypoints) do
						if N.Value.R >= 0.9 and N.Value.G >= 0.9 and N.Value.B >= 0.9 then
							return true
						end
					end

					return false
				end
				local function N(r)
					local Q = r:FindFirstChild("Ring")

					if not Q or not Q:IsA("ParticleEmitter") then
						return false
					end

					for r, r in ipairs(Q.Color.Keypoints) do
						for Q, Q in ipairs({ 0, 0.333333, 0.666667, 1 }) do
							if math.abs(r.Value.R - Q) < 0.01 or math.abs(r.Value.G - Q) < 0.01 or math.abs(r.Value.B - Q) < 0.01 then
								return true
							end
						end
					end

					return false
				end

				if (getgenv().AutoBlock or getgenv().AutoCounter) and q then
					local r = a(q)
					local a = N(q)

					if not u289 then
						u289 = true

						if getgenv().AutoCounter and a and not r then
							if not Players.LocalPlayer.Character.SetAssets:FindFirstChild("Convergence") then
								Services.SupernovaService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Supernova"))
							end

							Services.ManjiKickService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Manji Kick"))
							Services.HeadSplitterService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Head Splitter"))
							Services.EyeCatchService.RE.Activated:FireServer(Players.LocalPlayer.Character.Moveset:FindFirstChild("Eye Catching"))
						end

						if getgenv().AutoBlock and not r then
							Services.BlockService.RE.Activated:FireServer()
						end
					end
				else
					if u289 then
						u289 = false
						Services.BlockService.RE.Deactivated:FireServer()
					end
				end
			end
		end
	end)

	local u359 = false

	Auto:AddToggle("Auto Block", false, function(p55)
		u359 = p55
		getgenv().AutoBlock = p55
	end)
	Auto:AddKeybind("Auto Block Keybind", Enum.KeyCode.K, function()
		if not u359 then
			return
		end

		getgenv().AutoBlock = not getgenv().AutoBlock
	end)
	Auto:AddToggle("Auto Punish", false, function(p56)
		getgenv().autopunish = p56
	end)
	Auto:AddSlider("Auto Block Range", 2, 30, getgenv().AutoBlockRange, function(p57)
		getgenv().AutoBlockRange = p57
	end)
	Auto:AddToggle("Auto Counter", false, function(p58)
		getgenv().AutoCounter = p58
	end)
	Auto:AddSlider("Auto Counter Range", 2, 30, getgenv().AutoCounterRange, function(p59)
		getgenv().AutoCounterRange = p59
	end)
	Auto:AddToggle("Locked On Players Only", false, function(p60)
		getgenv().LockedOnPlayersOnly = p60
	end)
	Auto:AddSection("Auto Legit")

	if workspace.Map.Core:FindFirstChild("SnowPiles") then
		local connection2

		Auto:AddToggle("Auto Pick Snowball", false, function(p61)
			if p61 then
				connection2 = game:GetService("RunService").Heartbeat:Connect(function()
					v45(workspace.Map.Core.SnowPiles.Snow.CFrame)
					fireproximityprompt(workspace.Map.Core.SnowPiles.Snow:FindFirstChildOfClass("ProximityPrompt"))

					if game.Players.LocalPlayer.Character.SetAssets:FindFirstChild("Snowball") then
					else
					end
				end)
			elseif connection2 then
				connection2:Disconnect()
			end
		end)
	end

	if workspace.Map.Core:FindFirstChild("HalloweenDoors") then
		Auto:AddToggle("Auto Farm Doors", false, function(p62)
			if p62 then
				local t34 = {}

				game:GetService("RunService"):BindToRenderStep("Doors", 0, function()
					for _, child in pairs(workspace.Map.Core.HalloweenDoors:GetChildren()) do
						local Door = child:FindFirstChild("Door")

						if Door and Door:IsA("BasePart") then
							local ProximityPrompt = Door.Handle.Attachment:FindFirstChildOfClass("ProximityPrompt")

							if not ProximityPrompt or not ProximityPrompt.Enabled then
								if t34[child] then
									t34[child] = nil
								end
							elseif not t34[child] then
								local connection2 = game:GetService("RunService").Heartbeat:Connect(function()
									v45(Door.CFrame)
								end)

								task.wait(0.8)
								connection2:Disconnect()
								task.wait()
								fireproximityprompt(ProximityPrompt)
								t34[child] = true
							end
						end
					end
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Doors")
			end
		end)
	end

	if v16() then
		Auto:AddToggle("Auto BlackFlash Chain", false, function(p63)
			if p63 then
				_G.BLACKFLASHCHAIN = {}

				local function v367(character)
					local connection2 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p64)
						if (not p64.Animation or p64.Animation.AnimationId ~= "rbxassetid://100962226150441") and p64.Animation.AnimationId ~= "rbxassetid://95852624447551" and p64.Animation.AnimationId ~= "rbxassetid://74145636023952" and p64.Animation.AnimationId ~= "rbxassetid://110906451704074" then
							return
						end

						local function v369()
							local HumanoidRootPart = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

							if not HumanoidRootPart then
								return
							end

							local v371
							local n9 = 17
							local v373, v374, v375 = ipairs(game.Players:GetPlayers())
							local v376 = geniter(v373, v374, v375)
							local HumanoidRootPart2

							for _, v in v373, v374, v375 do
								if v == game.Players.LocalPlayer or not v.Character then
									continue
								end

								local exitTo2
								local exitTo

								repeat
									HumanoidRootPart2 = v.Character:FindFirstChild("HumanoidRootPart")

									if HumanoidRootPart2 then
										exitTo2 = 1

										break
									end

									exitTo = nil

									while true do
										local v382 = table.pack(v376())

										if not v382[1] then
											break
										end

										v = v382[3]

										if v ~= game.Players.LocalPlayer and v.Character then
											exitTo = 1

											break
										end
									end
								until exitTo ~= 1

								if exitTo2 == 1 then
									local Magnitude = (HumanoidRootPart2.Position - HumanoidRootPart.Position).Magnitude

									if Magnitude < n9 then
										n9 = Magnitude
										v371 = HumanoidRootPart2
									end

									continue
								end

								break
							end

							return v371
						end

						local HumanoidRootPart = game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						local v385 = v369()

						if not v385 then
							return
						end

						if not (v385.CFrame.LookVector:Dot((HumanoidRootPart.Position - v385.Position).Unit) < -0.6) then
							if not game.Players.LocalPlayer.Character.HumanoidRootPart:FindFirstChild("Feint") then
								getgenv().AutoFeintTiming = 0.24

								local connection2

								connection2 = game:GetService("RunService").RenderStepped:Connect(function()
									if not p64.IsPlaying or not getgenv().AutoFeint then
										connection2:Disconnect()
									end

									if getgenv().AutoFeint then
										local TimePosition = p64.TimePosition

										if getgenv().AutoFeintTiming <= TimePosition and v385 and v385.Parent then
											if v385.CFrame.LookVector:Dot((HumanoidRootPart.Position - v385.Position).Unit) > -0.7 then
												game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ItadoriService"):WaitForChild("RE"):WaitForChild("RightActivated"):FireServer()
											end
										end
									end
								end)

								local clone = game.ReplicatedStorage.Utils.Misc.SmokeTrail:Clone()

								clone.Parent = workspace.Effects
								clone.CFrame = HumanoidRootPart.CFrame * CFrame.new(0, -3, 0)
								game:GetService("Debris"):AddItem(clone, 1.6)
								clone.Dash.Smoke.Enabled = true
								clone.Dash.Smoke.Rate = 0

								local hit = workspace:Raycast(HumanoidRootPart.Position, Vector3.new(0, -HumanoidRootPart.Size.Y * 1.6, 0), _G.MapParams)

								if hit then
									clone.Position = hit.Position
									clone.Dash.Smoke:Emit(15)
								end

								local Smoke
								local connection3 = game:GetService("RunService").RenderStepped:Connect(function()
									local hit2 = workspace:Raycast(HumanoidRootPart.Position, Vector3.new(0, -HumanoidRootPart.Size.Y * 1.6, 0), _G.MapParams)

									if hit2 then
										clone.Dash.Smoke.Enabled = true
										clone.CFrame = HumanoidRootPart.CFrame + (hit2.Position - HumanoidRootPart.Position)
										clone.Velocity = HumanoidRootPart.Velocity

										if not Smoke then
											Smoke = clone.Smoke
											Smoke.Color = ColorSequence.new(hit2.Instance.Color)
											Smoke.Enabled = true
										elseif Smoke.Color.Keypoints[1].Value ~= hit2.Instance.Color then
											Smoke.Enabled = false
											Smoke = Smoke:Clone()
											Smoke.Color = ColorSequence.new(hit2.Instance.Color)
											Smoke.Enabled = true
											Smoke.Parent = clone
										end
									else
										clone.Dash.Smoke.Enabled = false

										if Smoke then
											Smoke.Enabled = false
										end
									end
								end)

								task.delay(1, function()
									if connection3 then
										connection3:Disconnect()
									end

									if Smoke then
										Smoke.Enabled = false
									end

									clone.Dash.Smoke.Enabled = false
								end)

								local Sound = Instance.new("Sound", HumanoidRootPart)

								Sound.SoundId = "rbxassetid://3929467229"
								Sound.Volume = 3
								Sound:Play()
								game:GetService("Debris"):AddItem(Sound, 2)
								game.ReplicatedStorage.Knit.Knit.Services.MovementService.RE.Dash:FireServer("Right")

								for _, child in ipairs(HumanoidRootPart:GetChildren()) do
									if child:IsA("BodyVelocity") then
										child:Destroy()
									end
								end

								local BodyVelocity = Instance.new("BodyVelocity", HumanoidRootPart)

								BodyVelocity.MaxForce = Vector3.new(100000, 100000, 100000)
								BodyVelocity.P = 100000

								local connection4 = game:GetService("RunService").RenderStepped:Connect(function()
									if _G.ChainMethod == "Hop" then
										BodyVelocity.Velocity = BodyVelocity.Velocity.Unit:Lerp((v385.Position - v385.CFrame.LookVector * 4.5 - HumanoidRootPart.Position).Unit, 0.18).Unit * 50.5
									elseif _G.ChainMethod == "Side" then
										BodyVelocity.Velocity = (v385.Position - v385.CFrame.LookVector * 5 - HumanoidRootPart.Position).Unit * 50.5
									end
								end)
								local n10 = 0.2

								if _G.ChainMethod == "Hop" then
									n10 = 0.27
								end

								task.delay(n10, function()
									if connection4 then
										connection4:Disconnect()
									end

									BodyVelocity:Destroy()
								end)

								return
							end
						end
					end)

					table.insert(_G.BLACKFLASHCHAIN, connection2)
				end

				v367(game:GetService("Players").LocalPlayer.Character)
				_G.BLACKFLASHCHAIN_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v367)
			else
				if _G.BLACKFLASHCHAIN then
					for _, v in ipairs(_G.BLACKFLASHCHAIN) do
						if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.BLACKFLASHCHAIN_CHARCONN then
					pcall(function()
						_G.BLACKFLASHCHAIN_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Auto:AddDropdown("Chain Method", {
			"Hop",
			"Side"
		}, function(p65)
			_G.ChainMethod = p65
		end, false, "Hop")
		Auto:AddToggle("Auto Feint", false, function(p66)
			getgenv().AutoFeint = p66
		end)
		Auto:AddSlider("Feint Timing", 1, 60, 1, function(p67)
			getgenv().AutoFeintTiming = 0.24 + (p67 - 1) * 0.01
		end)

	-- BFC Dash Chain, ported from blackflashchain.lua: after Divergent Fist is fired, the next chain animation dashes you behind the nearest enemy and fires Divergent Fist again.
	-- Do not enable together with "Auto BlackFlash Chain": both react to the same animations.
	do
		local RunService_ = game:GetService("RunService")
		local TweenService_ = game:GetService("TweenService")
		local ReplicatedStorage_ = game:GetService("ReplicatedStorage")
		local lp_ = game:GetService("Players").LocalPlayer
		local BFC_ANIMS = {
			["100962226150441"] = true,
			["95852624447551"] = true,
			["74145636023952"] = true,
			["123171106092050"] = true
		}
		local bfc = {
			enabled = false,
			cam_lock = true,
			max_dist = 15,
			fire_delay = 0.25,
			dash_dur = 0.35,
			lock_time = 0.1,
			style = "Cubic",
			direction = "Out",
			window = 2,
			last_fired = 0,
			remote = nil,
			remote_wait_started = false,
			hooked = false,
			anim_conn = nil,
			char_conn = nil
		}

		local function bfc_start_remote_wait()
			if bfc.remote_wait_started then
				return
			end

			bfc.remote_wait_started = true

			task.spawn(function()
				bfc.remote = ReplicatedStorage_:WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DivergentFistService"):WaitForChild("RE"):WaitForChild("Activated")
			end)
		end

		local function bfc_install_hook()
			if bfc.hooked then
				return true
			end

			if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" or type(checkcaller) ~= "function" then
				return false
			end

			local wrap = type(newcclosure) == "function" and newcclosure or function(f)
				return f
			end
			local old

			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()

				if bfc.enabled and method == "FireServer" and self == bfc.remote and not checkcaller() then
					bfc.last_fired = tick()
				end

				return old(self, ...)
			end))
			bfc.hooked = true

			return true
		end

		local function bfc_fire_divergent_fist()
			local char = lp_.Character
			local moveset = char and char:FindFirstChild("Moveset")
			local move = moveset and moveset:FindFirstChild("Divergent Fist")

			if move and bfc.remote then
				bfc.remote:FireServer(move, nil)
			end
		end

		local function bfc_closest_target(max_dist)
			local char = lp_.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")

			if not root then
				return nil
			end

			local closest
			local min_distance = math.huge
			local folder = workspace:FindFirstChild("Characters")
			local candidates = folder and folder:GetChildren() or workspace:GetChildren()

			for _, model in ipairs(candidates) do
				if model ~= char and model:IsA("Model") then
					local enemy_root = model:FindFirstChild("HumanoidRootPart")
					local enemy_hum = model:FindFirstChild("Humanoid")

					if enemy_root and enemy_hum and enemy_hum.Health > 0 then
						local dist = (enemy_root.Position - root.Position).Magnitude

						if dist < min_distance and dist <= max_dist then
							min_distance = dist
							closest = model
						end
					end
				end
			end

			return closest
		end

		local function bfc_perform_dash(target)
			local fire_delay = bfc.fire_delay
			local dash_duration = bfc.dash_dur
			local post_lock = bfc.lock_time
			local easing_style = Enum.EasingStyle[bfc.style] or Enum.EasingStyle.Cubic
			local easing_direction = Enum.EasingDirection[bfc.direction] or Enum.EasingDirection.Out
			local char = lp_.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local humanoid = char and char:FindFirstChild("Humanoid")
			local enemy_root = target:FindFirstChild("HumanoidRootPart")

			if not root or not enemy_root then
				task.delay(fire_delay, bfc_fire_divergent_fist)

				return
			end

			local enemy_cframe = enemy_root.CFrame
			local enemy_pos = enemy_cframe.Position
			local start_pos = root.Position
			local object_space = enemy_cframe:PointToObjectSpace(start_pos)
			local is_behind = object_space.Z > 0
			local distance_to_enemy = (start_pos - enemy_pos).Magnitude
			local is_dash = true
			local dash_type = "Arch"
			local end_pos = start_pos
			local control_pos = start_pos

			if is_behind and distance_to_enemy <= 10 then
				is_dash = false
			elseif is_behind and distance_to_enemy > 10 then
				dash_type = "Straight"
				end_pos = (enemy_cframe * CFrame.new(0, 0, 5)).Position
			else
				dash_type = "Arch"
				end_pos = (enemy_cframe * CFrame.new(0, 0, 4)).Position

				local distance = (end_pos - start_pos).Magnitude
				local arch_width = math.clamp(distance / 1.5, 5, 25)
				local direction = end_pos - start_pos
				local perp = Vector3.new(-direction.Z, 0, direction.X)

				if perp.Magnitude > 0.001 then
					perp = perp.Unit
				else
					perp = Vector3.new(1, 0, 0)
				end

				local mid_pos = (start_pos + end_pos) / 2
				local cp1 = mid_pos + perp * arch_width
				local cp2 = mid_pos - perp * arch_width
				local enemy_right = enemy_cframe.RightVector
				local player_on_right = (start_pos - enemy_pos):Dot(enemy_right) > 0
				local cp1_on_right = (cp1 - enemy_pos):Dot(enemy_right) > 0

				control_pos = player_on_right == cp1_on_right and cp1 or cp2
			end

			if humanoid then
				humanoid.AutoRotate = false
			end

			local start_time = tick()
			local has_fired = false
			local dash_conn

			local function finalize(final_cframe)
				if dash_conn then
					dash_conn:Disconnect()
				end

				if humanoid then
					humanoid.AutoRotate = true
				end

				if final_cframe and root and root.Parent then
					root.CFrame = final_cframe
				end

				if not has_fired then
					has_fired = true
					bfc_fire_divergent_fist()
				end
			end

			dash_conn = RunService_.Heartbeat:Connect(function()
				if not root or not root.Parent then
					finalize(nil)

					return
				end

				local elapsed = tick() - start_time

				if elapsed >= fire_delay and not has_fired then
					has_fired = true
					bfc_fire_divergent_fist()
				end

				local current_pos = start_pos

				if is_dash then
					local alpha = math.clamp(elapsed / dash_duration, 0, 1)
					local eased = TweenService_:GetValue(alpha, easing_style, easing_direction)

					if dash_type == "Straight" then
						current_pos = start_pos:Lerp(end_pos, eased)
					elseif dash_type == "Arch" then
						current_pos = (1 - eased) ^ 2 * start_pos + 2 * (1 - eased) * eased * control_pos + eased ^ 2 * end_pos
					end
				end

				root.CFrame = CFrame.lookAt(current_pos, enemy_pos)

				if bfc.cam_lock then
					local cam = workspace.CurrentCamera

					if cam then
						cam.CFrame = CFrame.lookAt(cam.CFrame.Position, enemy_pos)
					end
				end

				local total_wait = is_dash and dash_duration + post_lock or fire_delay + post_lock

				if elapsed >= total_wait then
					finalize(CFrame.lookAt(current_pos, enemy_pos))
				end
			end)
		end

		local function bfc_on_animation(track)
			if not bfc.enabled then
				return
			end

			local anim = track.Animation
			local id = anim and anim.AnimationId or ""
			local number = string.match(id, "%d+")

			if number and BFC_ANIMS[number] and tick() - bfc.last_fired <= bfc.window then
				bfc.last_fired = 0

				local target = bfc_closest_target(bfc.max_dist)

				if target then
					bfc_perform_dash(target)
				else
					task.delay(bfc.fire_delay, bfc_fire_divergent_fist)
				end
			end
		end

		local function bfc_setup_character(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			local animator = humanoid and humanoid:WaitForChild("Animator", 10)

			if not animator then
				return
			end

			if bfc.anim_conn then
				bfc.anim_conn:Disconnect()
			end

			bfc.anim_conn = animator.AnimationPlayed:Connect(bfc_on_animation)
		end

		Auto:AddSection("BFC Dash Chain")
		Auto:AddToggle("BFC Dash Chain", false, function(p_on)
			bfc.enabled = p_on and true or false

			if bfc.enabled then
				if not bfc_install_hook() then
					bfc.enabled = false
					Notify({
						Title = "BFC Dash Chain",
						Description = "Executor has no hookmetamethod/getnamecallmethod/checkcaller.",
						Duration = 5
					})

					return
				end

				bfc_start_remote_wait()

				if lp_.Character then
					task.spawn(bfc_setup_character, lp_.Character)
				end

				if not bfc.char_conn then
					bfc.char_conn = lp_.CharacterAdded:Connect(bfc_setup_character)
				end
			else
				if bfc.char_conn then
					bfc.char_conn:Disconnect()
					bfc.char_conn = nil
				end

				if bfc.anim_conn then
					bfc.anim_conn:Disconnect()
					bfc.anim_conn = nil
				end
			end
		end)
		Auto:AddToggle("BFC Camera Lock During Dash", true, function(p_on)
			bfc.cam_lock = p_on and true or false
		end)
		Auto:AddSlider("BFC Max Dash Distance", 5, 50, 15, function(p_v)
			bfc.max_dist = p_v
		end)
		Auto:AddSlider("BFC Fire Delay (ms)", 100, 1000, 250, function(p_v)
			bfc.fire_delay = p_v / 1000
		end)
		Auto:AddSlider("BFC Dash Duration (ms)", 100, 1000, 350, function(p_v)
			bfc.dash_dur = p_v / 1000
		end)
		Auto:AddSlider("BFC Post Dash Lock (ms)", 0, 500, 100, function(p_v)
			bfc.lock_time = p_v / 1000
		end)
		Auto:AddDropdown("BFC Easing Style", {
			"Linear", "Sine", "Quad", "Cubic", "Quart", "Quint", "Expo", "Circ", "Elastic", "Back", "Bounce"
		}, function(p_v)
			bfc.style = p_v
		end, false, "Cubic")
		Auto:AddDropdown("BFC Easing Direction", {
			"In", "Out", "InOut"
		}, function(p_v)
			bfc.direction = p_v
		end, false, "Out")
	end
	end

	local connection2

	-- patched: fast auto parkour (3 rays along move direction, speed-scaled reach, wall-only, state guards)
	do
		local ray = RaycastParams.new()
		ray.FilterType = Enum.RaycastFilterType.Exclude
		local pk = {
			interval = 0.08,
			reach_base = 2.5,
			reach_per_speed = 0.12,
			reach_max = 8,
			heights = { -1.5, 0, 1.5 },
			min_wall_dot = 0.3,
		}
		local last_jump, last_filter, last_char = 0, 0, nil

		local function is_ladder(inst)
			return inst.Name == "Climbing" or inst.Name == "Ladder" or inst:FindFirstAncestor("Ladders") ~= nil
		end

		local function info_has(char, name)
			local info = char:FindFirstChild("Info")
			return info ~= nil and info:FindFirstChild(name) ~= nil
		end

		local function step()
			local char = game.Players.LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not hum or not root or hum.Health <= 0 or char:GetAttribute("Dead") then
				return
			end
			local now = os.clock()
			if now - last_jump < pk.interval then
				return
			end
			local md = hum.MoveDirection
			if md.Magnitude < 0.1 then
				return
			end
			if (char:GetAttribute("Ragdoll") or 0) > 0 or info_has(char, "Stun") or info_has(char, "Knockback") then
				return
			end
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.Climbing or st == Enum.HumanoidStateType.Seated
				or st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.PlatformStanding then
				return
			end

			if char ~= last_char or now - last_filter > 1 then
				last_char, last_filter = char, now
				local f = { char }
				local chars = workspace:FindFirstChild("Characters")
				if chars then
					f[#f + 1] = chars
				end
				local eff = workspace:FindFirstChild("Effects")
				if eff then
					f[#f + 1] = eff
				end
				ray.FilterDescendantsInstances = f
			end

			local dir = Vector3.new(md.X, 0, md.Z).Unit
			local v = root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local reach = math.clamp(pk.reach_base + speed * pk.reach_per_speed, pk.reach_base, pk.reach_max)
			local scale = char:GetScale()
			for _, h in ipairs(pk.heights) do
				local res = workspace:Raycast(root.Position + Vector3.new(0, h * scale, 0), dir * reach, ray)
				if res and res.Instance.CanCollide and not is_ladder(res.Instance)
					and math.abs(res.Normal.Y) < 0.6 and res.Normal:Dot(dir) < -pk.min_wall_dot then
					hum.Jump = true
					last_jump = now
					return
				end
			end
		end

		Auto:AddToggle("Auto Parkour", false, function(p68)
			if p68 then
				if connection2 then
					connection2:Disconnect()
				end
				connection2 = game:GetService("RunService").RenderStepped:Connect(step)
			elseif connection2 then
				connection2:Disconnect()
				connection2 = nil
			end
		end)
	end


	do
		local n11 = 0
		local n12 = 0

		Auto:AddToggle("Auto QTE Minigame Click", false, function(p69)
			if p69 then
				game:GetService("RunService"):BindToRenderStep("Auto-QTE", 0, function()
					local v413 = n11 * 0.01

					if tick() - n12 < v413 then
						return
					end

					n12 = tick()

					for _, child in pairs(game.Players.LocalPlayer.PlayerGui:GetChildren()) do
						if child.Name == "QTE" or child.Name == "BeamQTE" then
							if game:GetService("UserInputService").TouchEnabled then
								v38(child.QTE_MOBILE)
							else
								game:GetService("VirtualInputManager"):SendKeyEvent(true, Enum.KeyCode[child.QTE_PC.Text], false, game)
								game:GetService("VirtualInputManager"):SendKeyEvent(false, Enum.KeyCode[child.QTE_PC.Text], false, game)
							end
						end
					end
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Auto-QTE")
			end
		end)
		Auto:AddSlider("Click Delay", 0, 50, 0, function(p70)
			n11 = p70
		end)
	end

	if v16() then
		local u416
		local connection3

		Auto:AddToggle("Auto Hiromi Guess Domain", false, function(p71)
			if p71 then
				connection3 = game:GetService("RunService").Heartbeat:Connect(function()
					local Choose = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Choose")

					if not Choose then
						return
					end

					if Choose:FindFirstChild("Timer").Text ~= "1" then
						u416 = nil

						return
					end

					local Domain = workspace.Domains.Domain

					if Domain:GetAttribute("UI2") == true then
						return
					end

					local attribute = Domain:GetAttribute("ConfessCount")
					local attribute2 = Domain:GetAttribute("DenialCount")
					local attribute3 = Domain:GetAttribute("SilenceCount")
					local s1
					local v424, v425, v426, v427

					if not attribute or not (attribute >= 1) then
						if attribute2 and attribute2 >= 1 then
							v426 = attribute or -math.huge

							if v426 < attribute2 then
								v427 = attribute3 or -math.huge

								if v427 < attribute2 then
									s1 = "Denial"
								elseif attribute3 and attribute3 >= 1 then
									v424 = attribute or -math.huge

									if v424 < attribute3 then
										v425 = attribute2 or -math.huge

										if v425 < attribute3 then
											s1 = "Silence"
										end
									end
								end
							elseif attribute3 and attribute3 >= 1 then
								v424 = attribute or -math.huge

								if v424 < attribute3 then
									v425 = attribute2 or -math.huge

									if v425 < attribute3 then
										s1 = "Silence"
									end
								end
							end
						elseif attribute3 and attribute3 >= 1 then
							v424 = attribute or -math.huge

							if v424 < attribute3 then
								v425 = attribute2 or -math.huge

								if v425 < attribute3 then
									s1 = "Silence"
								end
							end
						end
					elseif not ((attribute2 or -math.huge) < attribute) then
						if attribute2 and attribute2 >= 1 then
							v426 = attribute or -math.huge

							if v426 < attribute2 then
								v427 = attribute3 or -math.huge

								if v427 < attribute2 then
									s1 = "Denial"
								elseif attribute3 and attribute3 >= 1 then
									v424 = attribute or -math.huge

									if v424 < attribute3 then
										v425 = attribute2 or -math.huge

										if v425 < attribute3 then
											s1 = "Silence"
										end
									end
								end
							elseif attribute3 and attribute3 >= 1 then
								v424 = attribute or -math.huge

								if v424 < attribute3 then
									v425 = attribute2 or -math.huge

									if v425 < attribute3 then
										s1 = "Silence"
									end
								end
							end
						elseif attribute3 and attribute3 >= 1 then
							v424 = attribute or -math.huge

							if v424 < attribute3 then
								v425 = attribute2 or -math.huge

								if v425 < attribute3 then
									s1 = "Silence"
								end
							end
						end
					elseif (attribute3 or -math.huge) < attribute then
						s1 = "Confess"
					elseif not attribute2 or not (attribute2 >= 1) then
						if attribute3 and attribute3 >= 1 then
							v424 = attribute or -math.huge

							if v424 < attribute3 then
								v425 = attribute2 or -math.huge

								if v425 < attribute3 then
									s1 = "Silence"
								end
							end
						end
					elseif not ((attribute or -math.huge) < attribute2) then
						if attribute3 and attribute3 >= 1 then
							v424 = attribute or -math.huge

							if v424 < attribute3 then
								v425 = attribute2 or -math.huge

								if v425 < attribute3 then
									s1 = "Silence"
								end
							end
						end
					elseif (attribute3 or -math.huge) < attribute2 then
						s1 = "Denial"
					elseif attribute3 and attribute3 >= 1 then
						if (attribute or -math.huge) < attribute3 then
							if (attribute2 or -math.huge) < attribute3 then
								s1 = "Silence"
							end
						end
					end

					if s1 and s1 ~= u416 then
						v38(Choose[s1])
						u416 = s1
					end
				end)
			elseif connection3 then
				connection3:Disconnect()
				connection3 = nil
				u416 = nil
			end
		end)
	end

	do
		local t35 = {}
		local UseSetService
		local Melee
		local u431 = false
		local ToolController

		Auto:AddDropdown("M1 Method", {
			"UpperCut",
			"DownSlam"
		}, function(p72)
			_G.M1Method = p72
		end, false, "UpperCut")
		Auto:AddToggle("M1 Assist", false, function(p73)
			if p73 then
				local ok, result = pcall(function()
					return require(game:GetService("ReplicatedStorage").Knit.Knit)
				end)

				if ok and result and not u431 then
					u431 = true
					ToolController = result.GetController("ToolController")
					UseSetService = ToolController.UseSetService
					Melee = ToolController.Melee

					local n13 = 0
					local u436 = false

					ToolController.UseSetService = function(p74, p75, ...)
						local t36 = { ... }

						u436 = false

						if game.Players.LocalPlayer.Character and p75 == "Activated" then
							if _G.M1Method == "UpperCut" then
								if pcall(function()
									t36[1] = "Up"
								end) then
									u436 = true
								end
							elseif _G.M1Method == "DownSlam" then
								if game.Players.LocalPlayer.Character:GetAttribute("Moveset") == "Hanami" then
									t36[1] = "Down"
								end
							end
						end

						return UseSetService(p74, p75, unpack(t36))
					end
					ToolController.Melee = function(p76, ...)
						if game.Players.LocalPlayer.Character:GetAttribute("Moveset") == "Hanami" and tick() - n13 >= 0.4 then
							n13 = tick()
							game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid"):ChangeState(Enum.HumanoidStateType.Jumping)
						end

						return Melee(p76, ...)
					end

					for _, child in ipairs(game:GetService("ReplicatedStorage").Knit.Knit.Services:GetChildren()) do
						local RE = child:FindFirstChild("RE")

						if RE then
							local Effects = RE:FindFirstChild("Effects")

							if Effects then
								table.insert(t35, Effects.OnClientEvent:Connect(function(...)
									local t37 = { ... }

									if _G.M1Method == "UpperCut" and not u436 then
										local now, connection3

										if t37[1] ~= "Swing" then
											if t37[1] == "Swing2" then
												if game.Players.LocalPlayer:GetAttribute("Moveset") == "Hiromi" and t37[2] == game.Players.LocalPlayer.Character then
													game:GetService("StarterPlayer").CharacterJumpPower = 0
													now = tick()
													connection3 = nil
													connection3 = game:GetService("RunService").RenderStepped:Connect(function()
														game.Players.LocalPlayer.Character.Humanoid.Jump = true

														if tick() - now >= 0.324 then
															game:GetService("StarterPlayer").CharacterJumpPower = 40
															connection3:Disconnect()
														end
													end)
												end
											end
										elseif t37[2] == game.Players.LocalPlayer.Character then
											game:GetService("StarterPlayer").CharacterJumpPower = 0
											now = tick()
											connection3 = nil
											connection3 = game:GetService("RunService").RenderStepped:Connect(function()
												game.Players.LocalPlayer.Character.Humanoid.Jump = true

												if tick() - now >= 0.324 then
													game:GetService("StarterPlayer").CharacterJumpPower = 40
													connection3:Disconnect()
												end
											end)
										end
									elseif _G.M1Method == "DownSlam" and (t37[1] == "Swing2" or t37[1] == "Swing3") and t37[2] == game.Players.LocalPlayer.Character then
										if t37[3] == 3 then
											task.wait(0.02)

											local HumanoidRootPart = t37[2].HumanoidRootPart

											HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(HumanoidRootPart.AssemblyLinearVelocity.X, 45, HumanoidRootPart.AssemblyLinearVelocity.Z)
										end
									end
								end))
							end
						end
					end
				end
			else
				if u431 and ToolController then
					if UseSetService then
						ToolController.UseSetService = UseSetService
					end

					if Melee then
						ToolController.Melee = Melee
					end

					u431 = false
				end

				for _, v in ipairs(t35) do
					v:Disconnect()
				end

				table.clear(t35)
			end
		end)
		Auto:AddToggle("Auto Burst", false, function(p77)
			if p77 then
				game:GetService("RunService"):BindToRenderStep("Auto-Burst", 0, function()
					local v448, v449, v450 = pairs(game.Players.LocalPlayer.Character.HumanoidRootPart:GetChildren())
					local v451 = geniter(v448, v449, v450)

					for _, v in v448, v449, v450 do
						local exitTo10, exitTo9, MoveDirection, v457, t38, RE, s2

						if v.Name == "BurstIcon" then
							MoveDirection = game.Players.LocalPlayer.Character.Humanoid.MoveDirection

							local exitTo11

							while true do
								if MoveDirection.Magnitude > 0 then
									v457 = math.abs(MoveDirection.X)

									if not (math.abs(MoveDirection.Z) < v457) then
										if MoveDirection.Z < 0 then
											t38 = {}
											s2 = "Back"
											t38[1] = s2
											t38[2] = true
											RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
										else
											t38 = {
												"Left",
												true
											}
											RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
										end
									elseif MoveDirection.X > 0 then
										t38 = {}
										s2 = "Right"
										t38[1] = s2
										t38[2] = true
										RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
									else
										t38 = {
											"Left",
											true
										}
										RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
									end
								else
									t38 = {
										"Left",
										true
									}
									RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
								end

								RE:WaitForChild("Dash"):FireServer(unpack(t38))

								local v462 = table.pack(v451())

								if not v462[1] then
									break
								end

								v = v462[3]

								if v.Name ~= "BurstIcon" then
									exitTo11 = 1

									break
								end

								MoveDirection = game.Players.LocalPlayer.Character.Humanoid.MoveDirection
							end

							if exitTo11 == 1 then
								exitTo10 = nil

								repeat
									if v.Name ~= "Evade" then
										exitTo10 = 1

										break
									end

									MoveDirection = game.Players.LocalPlayer.Character.Humanoid.MoveDirection
									exitTo9 = nil

									while true do
										if MoveDirection.Magnitude > 0 then
											v457 = math.abs(MoveDirection.X)

											if not (math.abs(MoveDirection.Z) < v457) then
												if MoveDirection.Z < 0 then
													t38 = {}
													s2 = "Back"
													t38[1] = s2
													t38[2] = true
													RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
												else
													t38 = {
														"Left",
														true
													}
													RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
												end
											elseif MoveDirection.X > 0 then
												t38 = {}
												s2 = "Right"
												t38[1] = s2
												t38[2] = true
												RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
											else
												t38 = {
													"Left",
													true
												}
												RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
											end
										else
											t38 = {
												"Left",
												true
											}
											RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
										end

										RE:WaitForChild("Dash"):FireServer(unpack(t38))

										local v463 = table.pack(v451())

										if not v463[1] then
											break
										end

										v = v463[3]

										if v.Name ~= "BurstIcon" then
											exitTo9 = 1

											break
										end

										MoveDirection = game.Players.LocalPlayer.Character.Humanoid.MoveDirection
									end
								until exitTo9 ~= 1

								if exitTo10 == 1 then
									continue
								end
							end
						else
							exitTo10 = nil

							repeat
								if v.Name ~= "Evade" then
									exitTo10 = 1

									break
								end

								MoveDirection = game.Players.LocalPlayer.Character.Humanoid.MoveDirection
								exitTo9 = nil

								while true do
									if MoveDirection.Magnitude > 0 then
										v457 = math.abs(MoveDirection.X)

										if not (math.abs(MoveDirection.Z) < v457) then
											if MoveDirection.Z < 0 then
												t38 = {}
												s2 = "Back"
												t38[1] = s2
												t38[2] = true
												RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
											else
												t38 = {
													"Left",
													true
												}
												RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
											end
										elseif MoveDirection.X > 0 then
											t38 = {}
											s2 = "Right"
											t38[1] = s2
											t38[2] = true
											RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
										else
											t38 = {
												"Left",
												true
											}
											RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
										end
									else
										t38 = {
											"Left",
											true
										}
										RE = game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE")
									end

									RE:WaitForChild("Dash"):FireServer(unpack(t38))

									local v464 = table.pack(v451())

									if not v464[1] then
										break
									end

									v = v464[3]

									if v.Name ~= "BurstIcon" then
										exitTo9 = 1

										break
									end

									MoveDirection = game.Players.LocalPlayer.Character.Humanoid.MoveDirection
								end
							until exitTo9 ~= 1

							if exitTo10 == 1 then
								continue
							end
						end

						break
					end
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Auto-Burst")
			end
		end)
		Auto:AddSection("Auto Variants")

		local t39 = {}

		Auto:AddToggle("Auto BlackFlash V2 100% accuracy (yuji only)", false, function(p78)
			if p78 then
				t39.AutoBlackFlash = game.ReplicatedStorage.Knit.Knit.Services.DivergentFistService.RE.Effects.OnClientEvent:Connect(function(...)
					local t40 = { ... }

					if t40[1] == "CurseBuild" and t40[2] == game.Players.LocalPlayer.Character then
						task.wait(math.clamp(0.04 + (tonumber(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) or 80) * 0.0004, 0.045, 0.105))
						game:GetService("ReplicatedStorage").Knit.Knit.Services.DivergentFistService.RE.Activated:FireServer(game.Players.LocalPlayer.Character.Moveset:FindFirstChild("Divergent Fist"))
					end
				end)
			else
				t39.AutoBlackFlash:Disconnect()
			end
		end)
		Auto:AddToggle("Auto Blackflash", false, function(p79)
			if p79 then
				_G.BLACKFLASH = {}

				local function v467(character)
					local connection3 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p80)
						if p80.Animation and p80.Animation.AnimationId == "rbxassetid://100962226150441" or p80.Animation.AnimationId == "rbxassetid://95852624447551" or p80.Animation.AnimationId == "rbxassetid://74145636023952" or p80.Animation.AnimationId == "rbxassetid://115234621584704" or p80.Animation.AnimationId == "rbxassetid://124937162378188" or p80.Animation.AnimationId == "rbxassetid://110906451704074" or p80.Animation.AnimationId == "rbxassetid://72475960800126" then
							task.wait(0.142)
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("DivergentFistService"):WaitForChild("RE"):WaitForChild("Activated"):FireServer(game:GetService("Players").LocalPlayer.Character.Moveset:FindFirstChild("Divergent Fist"))
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("FocusStrikeService"):WaitForChild("RE"):WaitForChild("Activated"):FireServer(game:GetService("Players").LocalPlayer.Character.Moveset:FindFirstChild("Focus Strike"))
							game:GetService("ReplicatedStorage").Knit.Knit.Services.GojoService.RE.RightActivated:FireServer()
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("CleaveRushService"):WaitForChild("RE"):WaitForChild("Activated"):FireServer(game:GetService("Players").LocalPlayer.Character.Moveset:FindFirstChild("Cleave Rush"))
						end
					end)

					table.insert(_G.BLACKFLASH, connection3)
				end

				v467(game:GetService("Players").LocalPlayer.Character)
				_G.BLACKFLASH_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v467)
			else
				if _G.BLACKFLASH then
					for _, v in ipairs(_G.BLACKFLASH) do
						if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.BLACKFLASH_CHARCONN then
					pcall(function()
						_G.BLACKFLASH_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Auto:AddToggle("Auto Todo Blackflash", false, function(p81)
			if p81 then
				_G.TODOBLACKFLASH = {}

				local function v471(character)
					local connection3 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p82)
						if p82.Animation and p82.Animation.AnimationId == "rbxassetid://111720035828971" then
							task.wait(0.8)
							game:GetService("ReplicatedStorage").Knit.Knit.Services.TodoService.RE.RightActivated:FireServer()
							task.wait(0.4)
						end
					end)
					local connection4 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p83)
						if p83.Animation and p83.Animation.AnimationId == "rbxassetid://100081544058065" then
							game:GetService("ReplicatedStorage").Knit.Knit.Services.BruteForceService.RE.Activated:FireServer(game.Players.LocalPlayer.Character.Moveset:FindFirstChild("Brute Force"))
							task.wait(0.75)
							game:GetService("ReplicatedStorage").Knit.Knit.Services.BruteForceService.RE.Activated:FireServer(game.Players.LocalPlayer.Character.Moveset:FindFirstChild("Brute Force"))
						end
					end)

					table.insert(_G.TODOBLACKFLASH, connection3)
					table.insert(_G.TODOBLACKFLASH, connection4)
				end

				v471(game:GetService("Players").LocalPlayer.Character)
				_G.TODOBLACKFLASH_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v471)
			else
				if _G.TODOBLACKFLASH then
					for _, v in ipairs(_G.TODOBLACKFLASH) do
						if typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.TODOBLACKFLASH_CHARCONN then
					pcall(function()
						_G.TODOBLACKFLASH_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Auto:AddToggle("Auto Yuta BlackFlash", false, function(p84)
			if p84 then
				game:GetService("RunService"):BindToRenderStep("Auto-YutaFlash", 0, function()
					local v476, v477, v478 = pairs(workspace.Characters:GetChildren())
					local v479 = geniter(v476, v477, v478)
					local exitTo3
					local v481

					for _, v in v476, v477, v478 do
						if v ~= game.Players.LocalPlayer.Character then
							local exitTo2
							local exitTo

							repeat
								local ok = not v:FindFirstChild("Info")

								if not ok then
									ok = not v.Info:FindFirstChild("InSkill") or not (v.Humanoid.Health < 7.8)
								end

								if not ok then
									exitTo2 = 1

									break
								end

								exitTo = nil

								while true do
									local v487 = table.pack(v479())

									if not v487[1] then
										break
									end

									v = v487[3]

									if v ~= game.Players.LocalPlayer.Character then
										exitTo = 1

										break
									end
								end
							until exitTo ~= 1

							if exitTo2 == 1 then
								if (v.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 50 then
									v481 = v
									exitTo3 = 2

									break
								end
							else
								exitTo3 = 1

								break
							end
						end
					end

					if exitTo3 ~= 1 then
						if exitTo3 == 2 then
							local Activated = game.ReplicatedStorage.Knit.Knit.Services.ResoluteSlashService.RE.Activated
							local v489 = Activated
							local FireServer = Activated.FireServer

							while true do
								FireServer(v489, game.Players.LocalPlayer.Character.Moveset:FindFirstChild("Resolute Slash"), v481)

								local exitTo4

								while true do
									local v492 = table.pack(v479())

									if not v492[1] then
										break
									end

									v481 = v492[3]

									if v481 ~= game.Players.LocalPlayer.Character then
										if v481:FindFirstChild("Info") then
											if v481.Info:FindFirstChild("InSkill") and v481.Humanoid.Health < 7.8 and (v481.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 50 then
												exitTo4 = 1

												break
											end
										end
									end
								end

								if exitTo4 ~= 1 then
									break
								end

								local Activated2 = game.ReplicatedStorage.Knit.Knit.Services.ResoluteSlashService.RE.Activated

								v489 = Activated2
								FireServer = Activated2.FireServer
							end
						end
					end
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Auto-YutaFlash")
			end
		end)
		Auto:AddToggle("Auto Yuta Teleport Kill Backflash", false, function(p85)
			if p85 then
				t39.AutoYutaBlackFlash = game.ReplicatedStorage.Knit.Knit.Services.ResoluteSlashService.RE.Effects.OnClientEvent:Connect(function(...)
					local t41 = { ... }

					if t41[1] == "BlackFlashWindup" then
						if t41[2] == game.Players.LocalPlayer.Character then
							local t42 = {}

							for _, player in ipairs(Players:GetPlayers()) do
								if player ~= game.Players.LocalPlayer and player.Character then
									if not player.Character:GetAttribute("Dead") then
										if player.Character:FindFirstChild("HumanoidRootPart") then
											if player.Character:FindFirstChild("Humanoid") then
												table.insert(t42, player)
											end
										end
									end
								end
							end

							if #t42 > 0 then
								t39.currentTarget = t42[math.random(1, #t42)]
								task.wait(0.7)

								if t39.currentTarget and t39.currentTarget.Character and game.Players.LocalPlayer.Character.Head.Anchored == false then
									game.Workspace.FallenPartsDestroyHeight = 100
									game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(t39.currentTarget.Character.HumanoidRootPart.Position + t39.currentTarget.Character.Humanoid.MoveDirection * 0.8 * t39.currentTarget.Character.Humanoid.WalkSpeed, t39.currentTarget.Character.HumanoidRootPart.Position)
									task.wait(0.4)
									game.Workspace.FallenPartsDestroyHeight = -150
								end
							end
						end
					end
				end)
			else
				if t39.AutoYutaBlackFlash then
					t39.AutoYutaBlackFlash:Disconnect()
				end

				game:GetService("RunService"):UnbindFromRenderStep("Inf-Range")
				t39.currentTarget = nil
			end
		end)

		if game:GetService("Players").LocalPlayer.PlayerScripts.Controllers.Moveset.Custom:FindFirstChild("Chara") then
			Auto:AddToggle("Auto Chara Timing", false, function(p86)
				local n14 = 0

				if p86 then
					game:GetService("RunService"):BindToRenderStep("Auto-Time", 0, function()
						local UI = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("UI", true)

						if UI then
							if UI:FindFirstChild("Bar") then
								if UI.Bar:FindFirstChild("Line") then
									local Scale = UI.Bar.Line.Position.X.Scale

									if n14 < 0.5 and Scale >= 0.5 then
										v38(UI.Bar:FindFirstChild("Hitbox"))
									end

									n14 = Scale
								end
							end
						end
					end)
				else
					game:GetService("RunService"):UnbindFromRenderStep("Auto-Time")
				end
			end)
		end

		Auto:AddToggle("Auto Garuda Rebound", false, function(p87)
			if p87 then
				t39.AutoGarudaRebound = game.ReplicatedStorage.Knit.Knit.Services.GarudaReboundService.RE.Effects.OnClientEvent:Connect(function(...)
					local t43 = { ... }

					if t43[1] == "Recall" and t43[2] == game.Players.LocalPlayer.Character then
						if t43[5] == 0.1 then
							return
						end

						task.wait(math.max(t43[5] - math.clamp(0.1 + math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) / 1000 * 0.6, 0.12, 0.35), 0))
						game.ReplicatedStorage.Knit.Knit.Services.GarudaReboundService.RE.Activated:FireServer(game.Players.LocalPlayer.Character.Moveset:FindFirstChild("Garuda Rebound"))
					end
				end)
			else
				if t39.AutoGarudaRebound then
					t39.AutoGarudaRebound:Disconnect()
					t39.AutoGarudaRebound = nil
				end
			end
		end)
		Auto:AddToggle("Auto Air Variant", false, function(p88)
			if p88 then
				game:GetService("RunService"):BindToRenderStep("Auto-Air", 0, function()
					local v502, v503, v504 = pairs(game.Players.LocalPlayer.Character.Info:GetChildren())
					local v505 = geniter(v502, v503, v504)

					for _, v in v502, v503, v504 do
						if string.find(v.Name, "Air") then
							game:GetService("ReplicatedStorage").Knit.Knit.Services.LocustService.RE.RightActivated:FireServer()

							local Activated = game:GetService("ReplicatedStorage").Knit.Knit.Services.JudgeReachService.RE.Activated
							local v509 = Activated
							local FireServer = Activated.FireServer
							local LocalPlayer = game.Players.LocalPlayer

							while true do
								FireServer(v509, LocalPlayer.Character.Moveset:FindFirstChild("Judgement's Reach"))

								local exitTo

								while true do
									local v513 = table.pack(v505())

									if not v513[1] then
										break
									elseif string.find((v513[3]).Name, "Air") then
										exitTo = 1

										break
									end
								end

								if exitTo ~= 1 then
									break
								end

								game:GetService("ReplicatedStorage").Knit.Knit.Services.LocustService.RE.RightActivated:FireServer()

								local Activated2 = game:GetService("ReplicatedStorage").Knit.Knit.Services.JudgeReachService.RE.Activated

								v509 = Activated2
								FireServer = Activated2.FireServer
								LocalPlayer = game.Players.LocalPlayer
							end

							return
						end
					end
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Auto-Air")
			end
		end)

		local connection3
		local n15 = 0

		Auto:AddToggle("Auto Adapt", false, function(p89)
			if p89 then
				connection3 = game:GetService("RunService").RenderStepped:Connect(function()
					for _, player in ipairs(game.Players:GetPlayers()) do
						if player ~= game.Players.LocalPlayer and player.Character then
							if player.Character:FindFirstChild("HumanoidRootPart") then
								if player.Character:FindFirstChild("Humanoid") then
									for _, v in ipairs(player.Character.Humanoid.Animator:GetPlayingAnimationTracks()) do
										if not v.Animation or v.Animation.AnimationId ~= "rbxassetid://132725601768618" or not ((player.Character.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 46) or not (v.TimePosition >= 0.4) then
											if v:GetAttribute("Triggered") then
												v:SetAttribute("Triggered", nil)
											end
										elseif not v:GetAttribute("Triggered") then
											v:SetAttribute("Triggered", true)

											local connection4

											connection4 = game:GetService("RunService").RenderStepped:Connect(function()
												if game.Players.LocalPlayer.PlayerGui:WaitForChild("Adaptation"):WaitForChild("Type").ImageColor3 == Color3.fromRGB(0, 255, 0) then
													connection4:Disconnect()
													game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MahoragaService"):WaitForChild("RE"):WaitForChild("RightActivated"):FireServer()
												end

												if os.clock() - n15 >= 0.35 then
													n15 = os.clock()
													game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MahoragaService"):WaitForChild("RE"):WaitForChild("Ultimate"):FireServer()
												end
											end)
										end
									end
								end
							end
						end
					end
				end)
			elseif connection3 then
				connection3:Disconnect()
				connection3 = nil
			end
		end)
		Auto:AddToggle("Auto Ambush", false, function(p90)
			if p90 then
				t39.AutoAmbush1 = game.ReplicatedStorage.Knit.Knit.Services.AmbushService.RE.Effects.OnClientEvent:Connect(function(...)
					local t44 = { ... }

					if t44[1] == "Stab" and t44[2] == game.Players.LocalPlayer.Character then
						game:GetService("ReplicatedStorage").Knit.Knit.Services.AmbushService.RE.Activated:FireServer(game:GetService("Players").LocalPlayer.Character.Moveset:FindFirstChild("Ambush"))
					end
				end)
			else
				t39.AutoAmbush1:Disconnect()
			end
		end)
		Auto:AddToggle("Auto Ratio", false, function(p91)
			if p91 then
				t39.AutoRatio1 = game.ReplicatedStorage.Knit.Knit.Services.NanamiService.RE.Effects.OnClientEvent:Connect(function(...)
					local t45 = { ... }

					if t45[1] == "SpawnRatio" and t45[2] == game.Players.LocalPlayer then
						task.wait(t45[6] * math.clamp(0.56 - (math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) - 100) / 1000 * 0.9, 0.25, 0.85))
						game:GetService("ReplicatedStorage").Knit.Knit.Services.NanamiService.RE.RightActivated:FireServer()
					end
				end)
			else
				t39.AutoRatio1:Disconnect()
			end
		end)
		Auto:AddToggle("Auto Naoya Tech", false, function(p92)
			if p92 then
				t39.AutoNaoyaTech = game.ReplicatedStorage.Knit.Knit.Services.BleedoutService.RE.Effects.OnClientEvent:Connect(function(...)
					local t46 = { ... }

					if t46[1] == "Hit" and t46[2] == game.Players.LocalPlayer then
						task.wait(0.1)

						local now = tick()

						repeat
							task.wait()
							Camera.CFrame = CFrame.new(Camera.CFrame.Position + Camera.CFrame.RightVector * 0.22, Camera.CFrame.Position + Camera.CFrame.LookVector)
						until tick() - now >= 0.3
					end
				end)
			else
				t39.AutoNaoyaTech:Disconnect()
			end
		end)
		Auto:AddToggle("Auto ShutUp", false, function(p93)
			if p93 then
				_G.SHUTUP = {}

				local function v526(character)
					character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p94)
						if p94.Animation and p94.Animation.AnimationId == "rbxassetid://79860101129549" then
							local HumanoidRootPart = character:WaitForChild("HumanoidRootPart")
							local Humanoid = character:WaitForChild("Humanoid")
							local ShutUp = getgenv().ShutUp

							getgenv().ShutUp = true
							Humanoid.AutoRotate = false
							HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.Position - HumanoidRootPart.CFrame.LookVector)
							task.delay(0.5, function()
								getgenv().ShutUp = ShutUp
								Humanoid.AutoRotate = true
							end)
						end
					end)
				end

				v526(game:GetService("Players").LocalPlayer.Character)
				_G.SHUTUP_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v526)
			else
				if _G.SHUTUP then
					for _, v in ipairs(_G.SHUTUP) do
						if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.SHUTUP_CHARCONN then
					pcall(function()
						_G.SHUTUP_CHARCONN:Disconnect()
					end)
				end
			end
		end)

		if v16() then
			Auto:AddDropdown("Swap Method", {
				"Closest",
				"Furthest",
				"Random"
			}, function(p95)
				_G.SWAPMETHOD = p95
			end, false, "Closest")
			Auto:AddToggle("Auto Swap Players", false, function(p96)
				if p96 then
					t39.AutoSwapPlayers = game:GetService("ReplicatedStorage").Knit.Knit.Services.LapseBlueService.RE.Effects.OnClientEvent:Connect(function(...)
						local t47 = { ... }

						if t47[1] == "BlueGrab" then
							local v533

							if _G.SWAPMETHOD == "Random" then
								local t48 = {}

								for _, child in ipairs(workspace.Characters:GetChildren()) do
									if child ~= game.Players.LocalPlayer.Character and child ~= t47[2] and child:FindFirstChild("HumanoidRootPart") then
										table.insert(t48, child)
									end
								end

								if #t48 > 0 then
									v533 = t48[math.random(1, #t48)]
								end
							elseif _G.SWAPMETHOD == "Furthest" then
								local v537
								local n16 = 0

								for _, child in ipairs(workspace.Characters:GetChildren()) do
									if child ~= game.Players.LocalPlayer.Character and child ~= t47[2] and child:FindFirstChild("HumanoidRootPart") then
										local Magnitude = (child.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude

										if n16 < Magnitude then
											n16 = Magnitude
											v537 = child
										end
									end
								end

								v533 = v537
							else
								local v542
								local huge = math.huge

								for _, child in ipairs(workspace.Characters:GetChildren()) do
									if child ~= game.Players.LocalPlayer.Character and child ~= t47[2] and child:FindFirstChild("HumanoidRootPart") then
										local Magnitude = (child.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude

										if Magnitude < huge then
											huge = Magnitude
											v542 = child
										end
									end
								end

								v533 = v542
							end

							if v533 then
								game:GetService("ReplicatedStorage").Knit.Knit.Services.TodoService.RE.RightActivated:FireServer(v533)
							end
						end
					end)
				elseif t39.AutoSwapPlayers then
					t39.AutoSwapPlayers:Disconnect()
					t39.AutoSwapPlayers = nil
				end
			end)
		end

		-- Camel Dupe Auto (user-supplied CamelDupeAuto.lua), wrapped so a failure here cannot stop the rest of TBO from loading;
		-- cleanup runs on TBO Unload and before any re-execute so the topbar icon and Effects connection never double
		task.spawn(function()
			local ok_camel, err_camel = pcall(function()
				--mobile/PC
				--open source

				if getgenv().CamelDupeCleanup then
				    pcall(getgenv().CamelDupeCleanup)
				end

				local Players = game:GetService("Players")
				local ReplicatedStorage = game:GetService("ReplicatedStorage")

				local Knit = require(ReplicatedStorage:WaitForChild("Knit"):WaitForChild("Knit"))
				local Icon = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Icon"))
				local player = Players.LocalPlayer

				local todoService = Knit.GetService("TodoService")
				local pebbleService = Knit.GetService("PebbleThrowService")

				local pebbleActivated = pebbleService.Activated
				local rightActivated = todoService.RightActivated

				local enabled = false
				local burstRunning = false
				local lastTrigger = 0

				-- Short retry window around the release. Each pass sends 3, then R.
				-- task.wait() yields to the scheduler; it is not a timed interval.
				local BURST_DURATION = 0.22
				local TRIGGER_GUARD = 0.35

				local function getPebbleTool(character)
				    if not character or character:GetAttribute("Moveset") ~= "Todo" then
				        return nil
				    end

				    local moveset = character:FindFirstChild("Moveset")
				    return moveset and moveset:FindFirstChild("Pebble Throw")
				end

				local function sendPair(character)
				    local tool = getPebbleTool(character)
				    if not tool then
				        return false
				    end

				    local pebbleOk = pcall(function()
				        pebbleActivated:Fire(tool)
				    end)

				    local rOk = pcall(function()
				        rightActivated:Fire()
				    end)

				    return pebbleOk and rOk
				end

				local function startBurst(character)
				    if not enabled or burstRunning or character ~= player.Character then
				        return
				    end

				    local now = os.clock()
				    if now - lastTrigger < TRIGGER_GUARD then
				        return
				    end

				    lastTrigger = now
				    burstRunning = true

				    task.spawn(function()
				        local started = os.clock()
				        local sends = 0

				        while enabled
				            and player.Character == character
				            and os.clock() - started < BURST_DURATION do

				            if not sendPair(character) then
				                break
				            end

				            sends += 1
				            task.wait()
				        end

				        burstRunning = false
				        print("[Camel Dupe] Triggered burst finished; pairs sent:", sends)
				    end)
				end

				-- PebbleThrowController in the supplied dump receives Effects as:
				-- Effects:Connect(function(effectName, character, projectile))
				-- Its Interp handler is called when the pebble is released.
				local effectsConnection = pebbleService.Effects:Connect(function(effectName, character)
				    if not enabled or effectName ~= "Interp" then
				        return
				    end

				    if character ~= player.Character then
				        return
				    end

				    startBurst(character)
				end)

				local icon = Icon.new()
				icon:setName("CamelDupeC")
				icon:setLabel("C")
				icon:autoDeselect(false)

				icon.selected:Connect(function()
				    enabled = true
				    print("[Camel Dupe] ON — manually use Pebble Throw (3)")
				end)

				icon.deselected:Connect(function()
				    enabled = false
				    print("[Camel Dupe] OFF")
				end)

				local function cleanup()
				    enabled = false
				    if effectsConnection then
				        pcall(function()
				            effectsConnection:Disconnect()
				        end)
				    end
				    pcall(function()
				        icon:destroy()
				    end)
				    if getgenv().CamelDupeCleanup == cleanup then
				        getgenv().CamelDupeCleanup = nil
				    end
				end

				getgenv().CamelDupeCleanup = cleanup
				if getgenv().TBOUnload then
				    getgenv().TBOUnload.add(cleanup)
				end

				print("[Camel Dupe] Loaded. C toggles the helper; use 3 manually to trigger a short 3 + R burst.")
			end)
			if not ok_camel then
				warn("[Camel Dupe] failed to start:", err_camel)
			end
		end)

		-- Troll tab: "inf reversal red". The module is fetched only when the toggle is first switched on,
		-- so a failed download can never stop TBO itself from loading.
		do
			local RED_MODULE_URL = "https://raw.githubusercontent.com/Dragonfly5101/Minosr/refs/heads/main/obfuscated.lua"
			local RED_INTERVAL = 0.1

			local Troll = getgenv().TBOTrollTab
			local red_module
			local red_token = 0

			local function load_red_module()
				if red_module then
					return red_module
				end

				local ok, result = pcall(function()
					return loadstring(game:HttpGet(RED_MODULE_URL))()
				end)

				if not ok or not result then
					warn("[inf reversal red] failed to load module:", ok and "module returned nil" or result)

					return nil
				end

				local has_fn, fn = pcall(function()
					return result.RedStartCFrame
				end)

				if not has_fn or fn == nil then
					warn("[inf reversal red] module has no RedStartCFrame")

					return nil
				end

				red_module = result

				return red_module
			end

			local function stop_red()
				red_token += 1
			end

			local function start_red()
				stop_red()

				local module = load_red_module()

				if not module then
					return
				end

				local my_token = red_token
				local mouse = game:GetService("Players").LocalPlayer:GetMouse()

				print("[inf reversal red] active - move mouse and press 2")

				while red_token == my_token do
					pcall(function()
						module.RedStartCFrame(CFrame.new(mouse.Hit.Position))
					end)
					task.wait(RED_INTERVAL)
				end
			end

			if Troll then
				Troll:AddToggle("inf reversal red", false, function(on)
					if on then
						task.spawn(start_red)
					else
						stop_red()
					end
				end)
			end

			if getgenv().TBOUnload then
				getgenv().TBOUnload.add(stop_red)
			end
		end

	do
		-- Auto Perfect Swap (Todo). One persistent Effects listener while enabled; animation start only "arms" a short window.
		local Players = game:GetService("Players")
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local local_player = Players.LocalPlayer

		local TRIGGER_ANIMATIONS = {
			["rbxassetid://91074768993486"] = true,
			["rbxassetid://131358603583212"] = true,
			["rbxassetid://116040503139675"] = true,
		}
		local RELEASE_EFFECTS = { Swap = true, Swap2 = true, Fakeout = true }
		local ARM_WINDOW = 2 -- seconds the trigger stays armed after the animation starts (uncalibrated)

		local swap = {
			enabled = false,
			armed_until = 0,
			effects_conn = nil,
			char_conn = nil,
			anim_conn = nil,
			bind_token = 0,
			remotes = nil,
		}

		local function disconnect(conn)
			if conn then
				pcall(function()
					conn:Disconnect()
				end)
			end
		end

		local function resolve_remotes()
			local cached = swap.remotes

			if cached and cached.effects.Parent and cached.activated.Parent then
				return cached
			end

			local ok, result = pcall(function()
				local re = ReplicatedStorage:WaitForChild("Knit", 5):WaitForChild("Knit", 5):WaitForChild("Services", 5):WaitForChild("TodoService", 5):WaitForChild("RE", 5)

				return {
					effects = re:WaitForChild("Effects", 5),
					activated = re:WaitForChild("Activated", 5),
				}
			end)

			if ok and result and result.effects and result.activated then
				swap.remotes = result

				return result
			end

			return nil
		end

		local function bind_character(character)
			disconnect(swap.anim_conn)
			swap.anim_conn = nil
			swap.armed_until = 0
			swap.bind_token += 1

			if not character then
				return
			end

			local token = swap.bind_token

			task.spawn(function()
				local humanoid = character:WaitForChild("Humanoid", 10)

				if not humanoid or not swap.enabled or token ~= swap.bind_token then
					return
				end

				swap.anim_conn = humanoid.AnimationPlayed:Connect(function(track)
					local animation = track.Animation

					if animation and TRIGGER_ANIMATIONS[animation.AnimationId] then
						swap.armed_until = os.clock() + ARM_WINDOW
					end
				end)
			end)
		end

		local function on_effect(name, ...)
			if not RELEASE_EFFECTS[name] or os.clock() > swap.armed_until then
				return
			end

			-- Effects payload per TodoController: (name, caster, ...). Ignore other players' swaps.
			local caster = ...

			if typeof(caster) == "Instance" and caster ~= local_player.Character then
				return
			end

			swap.armed_until = 0

			local remotes = swap.remotes

			if remotes then
				pcall(function()
					remotes.activated:FireServer(false)
				end)
			end
		end

		local function disable_swap()
			swap.enabled = false
			swap.armed_until = 0
			swap.bind_token += 1
			disconnect(swap.effects_conn)
			disconnect(swap.char_conn)
			disconnect(swap.anim_conn)
			swap.effects_conn, swap.char_conn, swap.anim_conn = nil, nil, nil
		end

		local function enable_swap()
			disable_swap()
			swap.enabled = true

			task.spawn(function()
				local remotes = resolve_remotes()

				if not swap.enabled then
					return
				end

				if not remotes then
					warn("[AutoPerfectSwap] TodoService remotes not found, toggle off and on to retry")

					return
				end

				swap.effects_conn = remotes.effects.OnClientEvent:Connect(on_effect)
			end)

			swap.char_conn = local_player.CharacterAdded:Connect(bind_character)
			bind_character(local_player.Character)
		end

		if getgenv().TBOUnload then
			getgenv().TBOUnload.add(disable_swap)
		end

		Auto:AddToggle("Auto Perfect Swap", false, function(on)
			if on then
				enable_swap()
			else
				disable_swap()
			end
		end)
	end
		Auto:AddToggle("Auto Earth Quake", false, function(p99)
			if p99 then
				_G.EARTHQUAKE = {}

				local function v552(character)
					local connection4 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p100)
						if p100.Animation and p100.Animation.AnimationId == "rbxassetid://85024950165903" then
							while p100.IsPlaying and p100.TimePosition < 0.7 do
								task.wait()
							end

							if p100.IsPlaying then
								game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("EarthquakeService"):WaitForChild("RE"):WaitForChild("Deactivated"):FireServer(game:GetService("Players").LocalPlayer.Character.Moveset.Earthquake, false)
							end
						end
					end)

					table.insert(_G.EARTHQUAKE, connection4)
				end

				v552(game:GetService("Players").LocalPlayer.Character)
				_G.EARTHQUAKE_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v552)
			else
				if _G.EARTHQUAKE then
					for _, v in ipairs(_G.EARTHQUAKE) do
						if typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.EARTHQUAKE_CHARCONN then
					pcall(function()
						_G.EARTHQUAKE_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Auto:AddToggle("Auto Reversal Red Teleport", false, function(p101)
			if p101 then
				_G.REVERSALRED = {}

				local function v556(character)
					local function v557(p102)
						if p102.Animation and p102.Animation.AnimationId == "rbxassetid://137654778575373" then
							local v558 = v208()

							if v558 then
								if game.Players.LocalPlayer.Character.HumanoidRootPart.Position.Y + 5 < v558.HumanoidRootPart.Position.Y then
									game:GetService("ReplicatedStorage").Knit.Knit.Services.GojoService.RE.RightActivated:FireServer(v558)

									return
								elseif v558:FindFirstChild("Info") then
									if v558.Info:FindFirstChild("InSkill") then
										game:GetService("ReplicatedStorage").Knit.Knit.Services.GojoService.RE.RightActivated:FireServer(v558)
									end
								end
							end
						end
					end

					local connection4 = character.Humanoid.AnimationPlayed:Connect(v557)

					table.insert(_G.REVERSALRED, connection4)
				end

				v556(game.Players.LocalPlayer.Character)
				_G.REVERSALRED_CHARCONN = game.Players.LocalPlayer.CharacterAdded:Connect(v556)
			else
				if _G.REVERSALRED then
					for _, v in ipairs(_G.REVERSALRED) do
						if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.REVERSALRED_CHARCONN then
					pcall(function()
						_G.REVERSALRED_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Auto:AddToggle("Auto Nue variant", false, function(p103)
			if p103 then
				_G.NUEVARIANT = {}

				local function v562(character)
					local connection4 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p104)
						if p104.Animation and p104.Animation.AnimationId == "rbxassetid://111077341852080" then
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MegumiService"):WaitForChild("RE"):WaitForChild("RightActivated"):FireServer()
						end
					end)

					table.insert(_G.NUEVARIANT, connection4)
				end

				v562(game:GetService("Players").LocalPlayer.Character)
				_G.NUEVARIANT_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v562)
			else
				if _G.NUEVARIANT then
					for _, v in ipairs(_G.NUEVARIANT) do
						if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.NUEVARIANT_CHARCONN then
					pcall(function()
						_G.NUEVARIANT_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Auto:AddToggle("Auto Frog variant", false, function(p105)
			if p105 then
				_G.FROGVARIANT = {}

				local function v566(character)
					local connection4 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p106)
						if p106.Animation and p106.Animation.AnimationId == "rbxassetid://116432619539029" then
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("NueService"):WaitForChild("RE"):WaitForChild("Activated"):FireServer(game:GetService("Players").LocalPlayer.Character.Moveset.Nue)
						end
					end)

					table.insert(_G.FROGVARIANT, connection4)
				end

				v566(game:GetService("Players").LocalPlayer.Character)
				_G.FROGVARIANT_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v566)
			else
				if _G.FROGVARIANT then
					for _, v in ipairs(_G.FROGVARIANT) do
						if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.FROGVARIANT_CHARCONN then
					pcall(function()
						_G.FROGVARIANT_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Auto:AddToggle("Auto World Slash", false, function(p107)
			if p107 then
				_G.WORLDSLASH = {}

				local function v570(character)
					local connection4 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p108)
						if p108.Animation and p108.Animation.AnimationId == "rbxassetid://131506102901134" and game.Players.LocalPlayer.PlayerGui.Main.Ultimate.Special.Fill.Size.X.Scale == 1 then
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("RushService"):WaitForChild("RE"):WaitForChild("Activated"):FireServer(game:GetService("Players").LocalPlayer.Character.Moveset.Rush)
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("FlameArrowService"):WaitForChild("RE"):WaitForChild("Activated"):FireServer(game:GetService("Players").LocalPlayer.Character.Moveset.Open)
							task.wait(0.8)
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("ItadoriService"):WaitForChild("RE"):WaitForChild("RightActivated"):FireServer()
						end
					end)

					table.insert(_G.WORLDSLASH, connection4)
				end

				v570(game:GetService("Players").LocalPlayer.Character)
				_G.WORLDSLASH_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v570)
			else
				if _G.WORLDSLASH then
					for _, v in ipairs(_G.WORLDSLASH) do
						if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
							pcall(function()
								v:Disconnect()
							end)
						end
					end
				end

				if _G.WORLDSLASH_CHARCONN then
					pcall(function()
						_G.WORLDSLASH_CHARCONN:Disconnect()
					end)
				end
			end
		end)
		Combat:AddSection("Combat Defense")
		Combat:AddToggle("Silent animations", false, function(p109)
			if p109 then
				_G.SilentANIM = game:GetService("RunService").RenderStepped:Connect(function()
					for _, v in pairs(game.Players.LocalPlayer.Character.Humanoid:GetPlayingAnimationTracks()) do
						if v.Name == "FallAnim" or v.Name == "Animation1" or v.Name == "Animation2" or v.Name == "WalkAnim" or v.Name == "JumpAnim" or v.Name == "RunAnim" or v.Name == "idle" or v.Name == "walk" or v.Name == "walkL" or v.Name == "walkR" or v.Name == "sprint" or v.Name == "jump" or v.Name == "fall" or v.Name == "climb" or v.Name == "sit" or v.Name == "Land" or v.Name == "Roll" then
							v.Priority = Enum.AnimationPriority.Action2
						elseif v.Name == "ToolNoneAnim" and v.Animation.AnimationId ~= "rbxassetid://123456789" then
							v.Priority = Enum.AnimationPriority.Action3
						end
					end
				end)
			elseif _G.SilentANIM then
				_G.SilentANIM:Disconnect()
				_G.SilentANIM = nil
			end
		end)
		Combat:AddToggle("Aim Assist", false, function(p110)
			local ok, result = pcall(function()
				return require(game:GetService("ReplicatedStorage").Knit.Knit)
			end)

			if not ok or not result then
				return
			end

			ToolController = result.GetController("ToolController")

			local GetTarget = ToolController.GetTarget
			local GetMouseTarget = ToolController.GetMouseTarget

			if p110 then
				ToolController.GetTarget = function()
					local Character = game.Players.LocalPlayer.Character

					if not Character then
						return nil
					end

					local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")

					if not HumanoidRootPart then
						return nil
					end

					local v582
					local huge = math.huge

					for _, v in workspace.Characters:GetChildren() do
						if v ~= Character then
							local HumanoidRootPart2 = v:FindFirstChild("HumanoidRootPart")
							local Humanoid = v:FindFirstChildOfClass("Humanoid")

							if HumanoidRootPart2 and Humanoid and Humanoid.Health > 0 then
								local Magnitude = (HumanoidRootPart.Position - HumanoidRootPart2.Position).Magnitude

								if Magnitude < huge then
									huge = Magnitude
									v582 = v
								end
							end
						end
					end

					return v582
				end
				ToolController.GetMouseTarget = function(p111, p112)
					local target = p111:GetTarget()

					if target and target:FindFirstChild("HumanoidRootPart") and not target:GetAttribute("Dead") then
						return target.HumanoidRootPart.Position
					end

					return GetMouseTarget(p111, p112)
				end
			else
				ToolController.GetTarget = GetTarget
				ToolController.GetMouseTarget = GetMouseTarget
			end
		end)
	end

	if v16() then
		local DashRequest
		local u591 = false
		local u592 = false

		Combat:AddToggle("Side Dash Assist", false, function(p113)
			u591 = p113
		end)
		Combat:AddToggle("Modify Dash Cooldown", false, function(p114)
			u592 = p114
		end)

		local genv = getgenv()
		local NoDashCoolDown = getgenv().NoDashCoolDown

		genv.NoDashCoolDown = NoDashCoolDown or 0.75
		Combat:AddSlider("Dash Cooldown", 0, 100, math.floor(getgenv().NoDashCoolDown * 100), function(p115)
			getgenv().NoDashCoolDown = p115 / 100
		end)

		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Debris = game:GetService("Debris")
		local ok, result = pcall(function()
			return require(game.Players.LocalPlayer.PlayerScripts.Controllers.Character.MovementController)
		end)

		if ok and result then
			local n17 = 0
			local n18 = 0

			DashRequest = DashRequest or result.DashRequest
			result.DashRequest = function(p116, ...)
				local now = tick()
				local v602 = game.Players.LocalPlayer:GetAttribute("Moveset") == "Naoya"
				local Character = game.Players.LocalPlayer.Character

				if not Character then
					return
				end

				local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
				local Humanoid = Character:FindFirstChildOfClass("Humanoid")

				if not HumanoidRootPart or not Humanoid then
					return
				end

				local MoveDirection = Humanoid.MoveDirection
				local CFrame_ = workspace.CurrentCamera.CFrame
				local Unit = Vector3.new(CFrame_.LookVector.X, 0, CFrame_.LookVector.Z).Unit
				local Unit2 = Vector3.new(CFrame_.RightVector.X, 0, CFrame_.RightVector.Z).Unit
				local v610 = MoveDirection:Dot(Unit)
				local v611 = MoveDirection:Dot(Unit2)
				local s3

				if v610 > 0.5 then
					if not v602 then
						return DashRequest(p116, ...)
					end

					s3 = "Front"
				elseif v610 < -0.5 then
					s3 = "Back"
				elseif v611 > 0 then
					s3 = "Right"
				else
					s3 = "Left"
				end

				local v613 = v208()
				local v614 = false

				if v613 and v613:FindFirstChild("HumanoidRootPart") and not v613:FindFirstChildOfClass("Humanoid").FloorMaterial ~= Enum.Material.Air and v613:GetAttribute("Ragdoll") == 0 then
					v614 = true
				end

				if u591 and v614 then
					local HumanoidRootPart2 = v613.HumanoidRootPart

					if (HumanoidRootPart2.Position - HumanoidRootPart.Position).Magnitude <= 17 and HumanoidRootPart2.CFrame.LookVector:Dot((HumanoidRootPart.Position - HumanoidRootPart2.Position).Unit) > 0 and (s3 == "Right" or s3 == "Left") then
						if not (now - n18 < getgenv().NoDashCoolDown) then
							if not Character.Info:FindFirstChild("Stun") then
								if not Character.Info:FindFirstChild("Knockback") and not HumanoidRootPart:FindFirstChild("BurstIcon") then
									n18 = now

									local AssemblyLinearVelocity = HumanoidRootPart2.AssemblyLinearVelocity
									local Position = HumanoidRootPart2.Position
									local Magnitude = (Position - HumanoidRootPart.Position).Magnitude
									local v619 = math.clamp(Magnitude * 5, 80, 120)
									local v620 = math.clamp(Magnitude / v619, 0.2, 0.45)
									local v621 = Position + AssemblyLinearVelocity * v620 + HumanoidRootPart2.CFrame.LookVector * -5 + HumanoidRootPart.CFrame.RightVector * (s3 == "Right" and 2.5 or -2.5)
									local now2 = tick()
									local BodyVelocity = Instance.new("BodyVelocity")

									BodyVelocity.MaxForce = Vector3.new(1000000, 1000000, 1000000)
									BodyVelocity.P = 1000000
									BodyVelocity.Parent = HumanoidRootPart

									local v624 = Humanoid:LoadAnimation(ReplicatedStorage.Animations.Misc.Movement["Dash" .. s3])

									v624.Priority = Enum.AnimationPriority.Movement
									v624:Play()
									v624:AdjustSpeed(1.9)

									local Sound = Instance.new("Sound", HumanoidRootPart)

									Sound.SoundId = "rbxassetid://3929467229"
									Sound.Volume = 3
									Sound:Play()
									Debris:AddItem(Sound, 2)
									ReplicatedStorage.Knit.Knit.Services.MovementService.RE.Dash:FireServer(s3)
									ReplicatedStorage.Knit.Knit.Services[game.Players.LocalPlayer:GetAttribute("Moveset") .. "Service"].RE.Activated:FireServer(false)

									local AutoRotate = Humanoid.AutoRotate

									Humanoid.AutoRotate = false
									task.spawn(function()
										while tick() - now2 < v620 do
											local v627 = (tick() - now2) / v620
											local Position2 = HumanoidRootPart.Position
											local v629 = v621 - Position2
											local n19 = 1

											if v627 < 0.1 then
												n19 = v627 / 0.1
											elseif v627 > 0.9 then
												n19 = 1 - (v627 - 0.9) / 0.1
											end

											BodyVelocity.Velocity = v629.Unit * v619 * n19
											HumanoidRootPart.CFrame = CFrame.lookAt(Position2, HumanoidRootPart2.Position)
											game:GetService("RunService").Heartbeat:Wait()
										end
									end)
									task.delay(v620, function()
										if BodyVelocity then
											BodyVelocity:Destroy()
										end

										Humanoid.AutoRotate = AutoRotate
									end)

									return
								end
							end
						end

						ReplicatedStorage.Knit.Knit.Services.MovementService.RE.Dash:FireServer(s3, true)

						return
					end
				end

				if not u592 then
					return DashRequest(p116, ...)
				end

				if not (now - n17 < (v602 and s3 == "Front" and 0.3 or getgenv().NoDashCoolDown)) then
					if not Character.Info:FindFirstChild("Stun") then
						if not Character.Info:FindFirstChild("Knockback") and not HumanoidRootPart:FindFirstChild("BurstIcon") then
							if MoveDirection.Magnitude ~= 0 then
								n17 = now
								p116:Dash(game.Players.LocalPlayer, Character, s3)
								ReplicatedStorage.Knit.Knit.Services.MovementService.RE.Dash:FireServer(s3)

								return
							end

							if not v602 then
								return DashRequest(p116, ...)
							end

							p116:Dash(game.Players.LocalPlayer, Character, "Front")
							ReplicatedStorage.Knit.Knit.Services.MovementService.RE.Dash:FireServer("Front")
							n17 = now

							return
						end
					end
				end

				ReplicatedStorage.Knit.Knit.Services.MovementService.RE.Dash:FireServer(s3, true)
			end
		end

		Combat:AddToggle("No Parkour Cooldown", false, function(p117)
			if p117 then
				local ok2, result2 = pcall(function()
					return require(game.Players.LocalPlayer.PlayerScripts.Controllers.Character.MovementController)
				end)

				if not ok2 or not result2 then
					Notify({
						Title = "UnSupported Feature.",
						Description = "Your Executor Does Not Support This Feature.",
						Duration = 5
					})

					return
				end

				game:GetService("RunService"):BindToRenderStep("Parkour-Inf", 0, function()
					debug.setupvalue(result2.Parkour, 2, 0)
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Parkour-Inf")
			end
		end)
	end

	Combat:AddToggle("Anti Ragdoll", false, function(p118)
		if p118 == true then
			game:GetService("RunService"):BindToRenderStep("Anti-Ragdoll", 0, function()
				if game.Players.LocalPlayer.Character:GetAttribute("Ragdoll") == 1 then
					game.Players.LocalPlayer.Character:SetAttribute("Ragdoll", 0)
				end
			end)
		else
			game:GetService("RunService"):UnbindFromRenderStep("Anti-Ragdoll")
		end
	end)

	do
		local u633 = false

		local function v634()
			local Character = Players.LocalPlayer.Character

			if not Character then
				return false
			end

			local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")

			if not HumanoidRootPart then
				return false
			end

			for _, child in ipairs(workspace.Characters:GetChildren()) do
				if Players:GetPlayerFromCharacter(child) == Players.LocalPlayer then
					continue
				end

				local HumanoidRootPart2 = child:FindFirstChild("HumanoidRootPart")
				local Info = child:FindFirstChild("Info")

				if not HumanoidRootPart2 then
					continue
				end

				if not Info then
					continue
				end

				if not Info:FindFirstChild("Counter") then
					continue
				end

				if not ((HumanoidRootPart2.Position - HumanoidRootPart.Position).Magnitude <= 12) then
					continue
				end

				if HumanoidRootPart.CFrame.LookVector:Dot((HumanoidRootPart2.Position - HumanoidRootPart.Position).Unit) > 0.8 then
					return true
				end
			end

			return false
		end

		Combat:AddToggle("Anti Counter", false, function(p119)
			if p119 then
				RunService:BindToRenderStep("Anti-Counter", 0, function()
					local v641 = v634()

					if not v641 or u633 then
						if not v641 and u633 then
							u633 = false
							Services.BlockService.RE.Deactivated:FireServer()
						end
					else
						u633 = true
						Services.BlockService.RE.Activated:FireServer()
					end
				end)
			else
				RunService:UnbindFromRenderStep("Anti-Counter")

				if u633 then
					u633 = false
					Services.BlockService.RE.Deactivated:FireServer()
				end
			end
		end)
	end

	do
		local connection3
		local u643 = false

		Combat:AddToggle("Anti BlackHole", false, function(p120)
			if p120 then
				connection3 = game:GetService("RunService").RenderStepped:Connect(function()
					if not workspace.Effects:FindFirstChild("BlackHole") then
						if u643 then
							u643 = false
							unantistuff()
						end
					elseif not ((workspace.Effects.BlackHole.CFrame.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame.Position).Magnitude <= 100) then
						if u643 then
							u643 = false
							unantistuff()
						end
					elseif not u643 then
						u643 = true
						antistuff()
					end
				end)
			elseif connection3 then
				connection3:Disconnect()
				connection3 = nil
				u643 = false
			end
		end)
	end

	Combat:AddToggle("Anti Domain", false, function(p121)
		if not p121 then
			if _G.AntiDomain then
				_G.AntiDomain:Disconnect()
				_G.AntiDomain = nil
			end
		elseif _G.antidomainMethod == "tp away" then
			_G.AntiDomain = game:GetService("RunService").RenderStepped:Connect(function()
				for _, player in pairs(game.Players:GetPlayers()) do
					if player ~= game.Players.LocalPlayer and player.Character then
						if player.Character.Info:FindFirstChild("DomainData") and (player.Character.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 48 then
							game.Players.LocalPlayer.Character.Humanoid.AutoRotate = false
							game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(game.Players.LocalPlayer.Character.HumanoidRootPart.Position + game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame.LookVector.Unit * 30)
							task.wait()
							game.Players.LocalPlayer.Character.Humanoid.AutoRotate = true
						end
					end
				end
			end)
		elseif _G.antidomainMethod == "Hit And Tp Back" then
			_G.AntiDomain = game:GetService("RunService").RenderStepped:Connect(function()
				for _, player in pairs(game.Players:GetPlayers()) do
					if player ~= game.Players.LocalPlayer and player.Character then
						if player.Character.Info:FindFirstChild("DomainData") and (player.Character.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Magnitude <= 48 then
							local Position = game.Players.LocalPlayer.Character.HumanoidRootPart.Position

							game.Players.LocalPlayer.Character.Humanoid.AutoRotate = false
							game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(player.Character.HumanoidRootPart.Position - player.Character.HumanoidRootPart.CFrame.LookVector * 5, player.Character.HumanoidRootPart.Position)
							game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild(game.Players.LocalPlayer:GetAttribute("Moveset") .. "Service"):WaitForChild("RE"):WaitForChild("Activated"):FireServer(false)
							task.wait()
							game.Players.LocalPlayer.Character:MoveTo(Position)
							game.Players.LocalPlayer.Character.Humanoid.AutoRotate = true
						end
					end
				end
			end)
		end
	end)
	Combat:AddDropdown("Anti Domain Method", {
		"tp away",
		"Hit And Tp Back"
	}, function(p122)
		_G.antidomainMethod = p122
	end, false, "tp away")

	do
		local connection3
		local u650 = false

		Combat:AddToggle("Anti Kill", false, function(p123)
			if p123 then
				if not replicatesignal then
					Notify({
						Title = "TBO",
						Description = "Your executor does not support this feature.",
						Duration = 5
					})

					return
				end

				connection3 = game:GetService("RunService").RenderStepped:Connect(function()
					local Character = game.Players.LocalPlayer.Character
					local Humanoid = Character and Character:FindFirstChild("Humanoid")

					if Humanoid and Humanoid.Health <= 10 then
						if not u650 then
							u650 = true
							Camera.CameraType = Enum.CameraType.Scriptable
							getgenv().Respawnyea = true

							local connection4

							connection4 = game.Players.LocalPlayer.CharacterAdded:Connect(function()
								if FORCERESET then
									FORCERESET:Disconnect()
									FORCERESET = nil
								end

								getgenv().Respawnyea = false
								Camera.CameraType = Enum.CameraType.Custom
								u650 = false
								connection4:Disconnect()
								connection4 = nil
							end)
							FORCERESET = game:GetService("RunService").Heartbeat:Connect(function()
								v45(CFrame.new(0, -457, 0))
							end)
							getgenv().TBODesync.links[FORCERESET] = {
								t = os.clock(),
								limit = 6
							}
							task.wait(0.29)
							replicatesignal(Humanoid.ServerBreakJoints)
						end
					end
				end)
			else
				if connection3 then
					connection3:Disconnect()
					connection3 = nil
				end

				u650 = false
			end
		end)
	end

	Combat:AddDropdown("Anti Stun Methods", {
		"Stun",
		"NoSprint",
		"NoJump",
		"Block"
	}, function(p124)
		_G.StunMethod = p124
	end, true, { "Stun" })
	Combat:AddToggle("Anti Stun", false, function(p125)
		if p125 then
			game:GetService("RunService"):BindToRenderStep("Anti-Stun", 0, function()
				for _, v in ipairs(_G.StunMethod) do
					local v656 = game.Players.LocalPlayer.Character:FindFirstChild("Info"):FindFirstChild(v)

					if v656 then
						v656:Destroy()
					end
				end
			end)
		else
			game:GetService("RunService"):UnbindFromRenderStep("Anti-Stun")
		end
	end)
	Teleports:AddSection("Patched currenctly")
	Teleports:AddButton("Blue Building", function()
		v48(CFrame.new(43, 183, 141))
	end)
	Teleports:AddButton("Mall", function()
		v48(CFrame.new(156, -30, -235))
	end)
	Teleports:AddButton("Shinjuku station", function()
		v48(CFrame.new(175, -10, 121))
	end)
	Teleports:AddButton("Shinjuku sewer", function()
		v48(CFrame.new(-146, -31, -66))
	end)
	Teleports:AddButton("Safe Place", function()
		v48(CFrame.new(-4, 50, 432))
	end)
	Teleports:AddButton("Teleport To a Random Domain", function()
		local t50 = {}
		local Players2 = game:GetService("Players")

		for _, player in ipairs(Players2:GetPlayers()) do
			if player ~= game.Players.LocalPlayer and player.Character then
				if player.Character.Info:FindFirstChild("DomainTag") then
					table.insert(t50, player)
				end
			end
		end

		if #t50 > 0 then
			local v661 = t50[math.random(1, #t50)]

			if v661.Character then
				if v661.Character:FindFirstChild("HumanoidRootPart") then
					v48(v661.Character.HumanoidRootPart.CFrame)
				end
			end
		end
	end)
	Teleports:AddButton("Teleport To Dummy", function()
		v48(workspace.Characters.Dummy.HumanoidRootPart.CFrame)
	end)

	local u662

	Teleports:AddButton("Save Position", function()
		local Position = game.Players.LocalPlayer.Character.HumanoidRootPart.Position

		u662 = math.round(Position.X) .. ", " .. math.round(Position.Y) .. ", " .. math.round(Position.Z)

		if writefile and isfile then
			writefile("savedpos.txt", u662)
		end
	end)
	Teleports:AddButton("Load Positon", function()
		if readfile and isfile and isfile("savedpos.txt") then
			u662 = readfile("savedpos.txt")
		end

		if u662 then
			local match, v665, v666 = u662:match("([^,]+), ([^,]+), ([^,]+)")

			v48(CFrame.new(tonumber(match), tonumber(v665), tonumber(v666)))
		end
	end)

	local t51 = {}
	local t52 = {}
	local u669 = false

	local function v670(p126, p127)
		p126.D = 1250
		p126.P = 10000
		p126.MaxForce = Vector3.new(1000000, 1000000, 1000000)
		t51[p126] = true

		local connection3

		connection3 = RunService.RenderStepped:Connect(function()
			if not u669 or not _G.targetPlayer then
				return
			end

			if not p126.Parent or p126.Parent ~= p127 then
				t51[p126] = nil
				connection3:Disconnect()

				return
			end

			if (p127.Position - _G.targetPlayer.HumanoidRootPart.Position).Magnitude >= 1000 then
				return
			end

			p126.Position = _G.targetPlayer.HumanoidRootPart.Position + Vector3.new(0, 0, 3)

			local now = tick()

			while true do
				RunService.Heartbeat:Wait()

				if (p127.Position - p126.Position).Magnitude < 3 then
					break
				elseif tick() - now > 1.5 then
					break
				end
			end
		end)
		table.insert(t52, connection3)
	end
	local function v673(character)
		local LocalPlayer = Players.LocalPlayer
		local HumanoidRootPart = character:WaitForChild("HumanoidRootPart")

		HumanoidRootPart.ChildAdded:Connect(function(child)
			if u669 then
				if child:IsA("BodyPosition") then
					local targetPlayer = _G.targetPlayer

					if targetPlayer and (HumanoidRootPart.Position - targetPlayer.HumanoidRootPart.Position).Magnitude >= 1000 then
						Notify({
							Description = targetPlayer.Name .. " or you is in a Domain",
							Title = "BlackHole Lock",
							Duration = 5
						})
					end

					v670(child, HumanoidRootPart, LocalPlayer)
				end
			end
		end)

		for _, child in ipairs(HumanoidRootPart:GetChildren()) do
			if u669 and child:IsA("BodyPosition") then
				v670(child, HumanoidRootPart, LocalPlayer)
			end
		end
	end

	local LocalPlayer = Players.LocalPlayer

	if LocalPlayer.Character then
		v673(LocalPlayer.Character)
	end

	LocalPlayer.CharacterAdded:Connect(v673)
	Target:AddTargetTextBox()
	game.Players.PlayerRemoving:Connect(function(player)
		if _G.targetPlayer and player.Name == _G.targetPlayer.Name then
			Notify({
				Description = player.Name .. " has left.",
				Title = "TBO",
				Duration = 5
			})
		end
	end)
	game.Players.PlayerAdded:Connect(function(player)
		if _G.targetPlayer and player.Name == _G.targetPlayer.Name then
			_G.targetPlayer = player
			Notify({
				Description = player.Name .. " has Rejoined.",
				Title = "TBO",
				Duration = 5
			})
		end
	end)

	if v21() then
		local connection3

		Target:AddToggle("Inf Range", false, function(p128)
			if p128 then
				local function v681()
					v48(_G.targetPlayer.Character.HumanoidRootPart.CFrame)
				end

				connection3 = game.Players.LocalPlayer.CharacterAdded:Connect(function()
					repeat
						task.wait()
					until game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

					if p128 then
						v681()
					end
				end)
				v681()
				game:GetService("RunService"):BindToRenderStep("Inf-Range", 0, function()
					if _G.targetPlayer then
						if _G.targetPlayer.Character then
							if _G.targetPlayer.Character:FindFirstChild("HumanoidRootPart") and not getgenv().Stop then
								game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(_G.targetPlayer.Character.HumanoidRootPart.Position + _G.targetPlayer.Character.Humanoid.MoveDirection * 0.8 * _G.targetPlayer.Character.Humanoid.WalkSpeed - _G.targetPlayer.Character.HumanoidRootPart.CFrame.LookVector * 5, _G.targetPlayer.Character.HumanoidRootPart.Position)
							end
						end
					end
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Inf-Range")

				if connection3 then
					connection3:Disconnect()
					connection3 = nil
				end
			end
		end)

		local t53 = {}

		Target:AddToggle("M1 Farm", false, function(p129)
			if p129 then
				game:GetService("RunService"):BindToRenderStep("M1-Farm", 0, function()
					game:GetService("ReplicatedStorage").Knit.Knit.Services[game.Players.LocalPlayer:GetAttribute("Moveset") .. "Service"].RE.Activated:FireServer(false)
				end)

				for _, child in ipairs(game:GetService("ReplicatedStorage").Knit.Knit.Services:GetChildren()) do
					if child:FindFirstChild("RE") then
						if child.RE:FindFirstChild("Effects") then
							table.insert(t53, child.RE.Effects.OnClientEvent:Connect(function(...)
								local t54 = { ... }

								if t54[1] == "Swing2" then
									if t54[2] == game.Players.LocalPlayer.Character and t54[3] == 3 then
										task.wait(0.3)

										if _G.targetPlayer and _G.targetPlayer.Character then
											getgenv().Stop = true
											v48(CFrame.new((0/0), (0/0), (0/0)))
											task.wait(0.3)
											getgenv().Stop = false
										end
									end
								end
							end))
						end
					end
				end
			else
				game:GetService("RunService"):UnbindFromRenderStep("M1-Farm")

				for _, v in ipairs(t53) do
					v:Disconnect()
				end
			end
		end)
	end

	Target:AddDropdown("Move TP Method", {
		"Red",
		"Lapse Blue Max"
	}, function(p130)
		_G.MoveMethod = p130
	end, true, { "Red" })

	local connection3

	Target:AddToggle("Move TP", false, function(p131)
		if p131 then
			connection3 = game:GetService("RunService").Heartbeat:Connect(function()
				if table.find(_G.MoveMethod, "Red") then
					if game.Players.LocalPlayer.Character.Info:FindFirstChild("RedTeleport") then
						v45(_G.targetPlayer.Character.HumanoidRootPart.CFrame)
					end
				end

				if table.find(_G.MoveMethod, "Lapse Blue Max") then
					if game.Players.LocalPlayer.Character.Info:FindFirstChild("MaxHold") then
						if game.Players.LocalPlayer.Character.Info:FindFirstChild("NoSprint") then
							local HumanoidRootPart = _G.targetPlayer.Character.HumanoidRootPart

							v45(CFrame.new(HumanoidRootPart.Position + HumanoidRootPart.CFrame.LookVector * -6, HumanoidRootPart.Position))
						end
					end
				end
			end)
		elseif connection3 then
			connection3:Disconnect()
			connection3 = nil
		end
	end)
	Target:AddToggle("Todo Bring (Swift Kick)", false, function(p132)
		if p132 then
			if _G.SilentANIM then
				Notify({
					Description = "Please Disable Silent Animations For This To Work.",
					Title = "TBO",
					Duration = 5
				})
			end

			_G.TODOBRING = {}

			local function v690(character)
				local connection4 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p133)
					if p133.Animation and p133.Animation.AnimationId == "rbxassetid://94720627091769" then
						while p133.IsPlaying do
							if p133.TimePosition < 1.7 then
								task.wait()

								continue
							end

							break
						end

						if p133.IsPlaying then
							_G.targetPlayer.Character.HumanoidRootPart.Size = Vector3.new(40, 40, 40)

							if game.Players.LocalPlayer.Character.Humanoid.AutoRotate == true then
								game.Players.LocalPlayer.Character.Humanoid.AutoRotate = false
							end

							game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(_G.targetPlayer.Character.HumanoidRootPart.Position + _G.targetPlayer.Character.Humanoid.MoveDirection * 0.8 * _G.targetPlayer.Character.Humanoid.WalkSpeed - _G.targetPlayer.Character.HumanoidRootPart.CFrame.LookVector * 5, _G.targetPlayer.Character.HumanoidRootPart.Position)

							while p133.IsPlaying do
								task.wait()
							end

							_G.targetPlayer.Character.HumanoidRootPart.Size = Vector3.new(2, 2, 1)
							game.Players.LocalPlayer.Character.Humanoid.AutoRotate = true
						end
					end
				end)

				table.insert(_G.TODOBRING, connection4)
			end

			v690(game:GetService("Players").LocalPlayer.Character)
			_G.TODOBRING_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v690)
		else
			if _G.TODOBRING then
				for _, v in ipairs(_G.TODOBRING) do
					if typeof(v) == "Instance" or typeof(v) == "RBXScriptConnection" then
						pcall(function()
							v:Disconnect()
						end)
					end
				end
			end

			if _G.TODOBRING_CHARCONN then
				pcall(function()
					_G.TODOBRING_CHARCONN:Disconnect()
				end)
			end
		end
	end)
	Target:AddToggle("Blackhole Lock", false, function(p134)
		u669 = p134

		if not p134 then
			for _, v in ipairs(t52) do
				if v and v.Disconnect then
					v:Disconnect()
				end
			end

			t52 = {}
		end
	end)

	do
		local s4 = ""
		local s5 = ""
		local t55 = {}
		local s6 = ""
		local v700

		local function v701()
			t55 = lib:GetConfigs()

			if v700 then
				v700:Clear()

				for _, v in ipairs(t55) do
					v700:AddOption(v)
				end

				s6 = t55[1] or ""
			end
		end

		pcall(function()
			t55 = lib:GetConfigs()
			s6 = t55[1] or ""
		end)

		local function v704(p135)
			s4 = p135
		end

		Configs:AddTextBox("Import Config", "Paste Config Here", v704)
		Configs:AddTextBox("Config Name", "Enter config name (optional)", function(p136)
			s5 = p136
		end)
		v700 = Configs:AddDropdown("Select Config", t55, function(p137)
			s6 = p137
		end, false, "Select")
		Configs:AddButton("Save Config", function()
			pcall(function()
				local v705

				if not s5 or s5 == "" then
					v705 = "TBO_CONFIG_" .. tostring(os.time()) .. ".json"
				else
					v705 = lib:SanitizeFilename(s5) .. ".json"
				end

				if lib:SaveConfig(v705) then
					v701()
					s5 = ""
				end
			end)
		end)
		Configs:AddButton("Load Config", function()
			pcall(function()
				if not s4 or s4 == "" then
					if s6 and s6 ~= "" then
						lib:LoadConfig(s6)
					end
				elseif lib:ImportConfig(s4) then
					s4 = ""
				else
					Notify({
						Title = "TBO",
						Description = "Invalid JSON config.",
						Duration = 5
					})
				end
			end)
		end)
		Configs:AddToggle("Auto Load Config", false, function(p138)
			pcall(function()
				if not p138 then
					lib:DisableAutoload()
				elseif not s6 or s6 == "" then
					lib:SetAutoloadConfig(lib.DEFAULT_CONFIG)
				else
					lib:SetAutoloadConfig(s6)
				end
			end)
		end)
		Configs:AddButton("Copy Config", function()
			pcall(function()
				if s6 and s6 ~= "" then
					local v706 = lib:ExportConfig(s6)

					if v706 then
						setclipboard(v706)
					end
				end
			end)
		end)
		Configs:AddButton("Delete Config", function()
			pcall(function()
				if s6 and s6 ~= "" then
					lib:DeleteConfig(s6)
					v701()
				end
			end)
		end)
	end

	Configs:AddButton("Reset to Defaults", function()
		pcall(function()
			lib:ResetConfig()
		end)
	end)

	-- Unload Script: runs the "off" branch of every tracked toggle, then the registered cleanups (BFC), then unbinds every render step this file binds,
	-- then removes the library window and lets the script be executed again. Things the file connects at load time without a toggle stay connected but inert.
	do
		local RENDER_STEPS = {
			"Anti-Counter",
			"Anti-Ragdoll",
			"Anti-Stun",
			"AntiBuildLag",
			"Auto-Air",
			"Auto-Burst",
			"Auto-LockOn",
			"Auto-QTE",
			"Auto-SoundBoard",
			"Auto-Time",
			"Auto-YutaFlash",
			"Doors",
			"Inf-Range",
			"LockOnCam",
			"LowHp",
			"M1-Farm",
			"MeditationFocus",
			"Parkour-Inf",
			"RazorbillTargetLock",
			"SpamDash",
			"TBO_SnowballAim",
			"UpdateList",
			"Walk-Domain"
		}

		local function unload_script()
			local unload = getgenv().TBOUnload

			if not unload or unload.done then
				return
			end

			unload.done = true

			local failed = {}

			for i = #unload.toggles, 1, -1 do
				local entry = unload.toggles[i]

				if entry.state then
					entry.state = false

					if not pcall(entry.callback, false) then
						table.insert(failed, tostring(entry.name))
					end
				end
			end

			for i = #unload.fns, 1, -1 do
				if not pcall(unload.fns[i]) then
					table.insert(failed, "cleanup #" .. i)
				end
			end

			for _, name in ipairs(RENDER_STEPS) do
				pcall(function()
					RunService:UnbindFromRenderStep(name)
				end)
			end

			local desync = getgenv().TBODesync

			if type(desync) == "table" and type(desync.links) == "table" then
				for link in pairs(desync.links) do
					desync.links[link] = nil
					pcall(function()
						link:Disconnect()
					end)
				end
			end

			for _, method in ipairs({ "Unload", "Destroy" }) do
				if type(lib[method]) == "function" then
					pcall(lib[method], lib)
				end
			end

			local destroyed = 0

			for _, inst in ipairs(unload.gui) do
				if pcall(function()
					inst:Destroy()
				end) then
					destroyed += 1
				end
			end

			getgenv().TBOjjs = nil
			getgenv().TBOUnload = nil

			if #failed > 0 then
				warn("[TBO] unload: these steps errored: " .. table.concat(failed, ", "))
			end

			if unload.wrapped == 0 then
				warn("[TBO] unload: toggle tracking could not be installed on this library, toggles were NOT switched off")
			end

			if destroyed <= 1 then
				warn("[TBO] unload: library window was not found among the GUI containers, it may still be on screen")
			end

			pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", {
					Title = "TBO",
					Text = "Unloaded",
					Duration = 4
				})
			end)
		end

		Configs:AddButton("Unload Script", unload_script)
	end

	Extra:AddSection("Items")

	do
		local t56 = {}
		local n20 = 0
		local u709
		local connection4
		local v711 = Extra:AddDropdown("Select Item", {}, function(p139)
			for k, v in pairs(t56) do
				if v == p139 and k:IsA("BasePart") then
					u709 = k

					break
				end
			end
		end, false, "Select")

		Extra:AddButton("Pick Item", function()
			if u709 then
				if u709:IsA("BasePart") then
					local connection5

					connection5 = game:GetService("RunService").Heartbeat:Connect(function()
						local ProximityPrompt = u709:FindFirstChildOfClass("ProximityPrompt")

						if ProximityPrompt and ProximityPrompt.Enabled then
							v45(u709.CFrame)
							task.wait(0.1)
							fireproximityprompt(ProximityPrompt)
							task.wait(0.8)
							connection5:Disconnect()
						end
					end)
				end
			end
		end)
		Extra:AddToggle("Auto Pick Up", false, function(p140)
			if p140 then
				connection4 = game:GetService("RunService").Heartbeat:Connect(function()
					if u709 and u709:IsA("BasePart") then
						if not game.Players.LocalPlayer.Character.SetAssets:FindFirstChild(u709.Name) then
							local ProximityPrompt = u709:FindFirstChildOfClass("ProximityPrompt")

							if ProximityPrompt and ProximityPrompt.Enabled then
								v45(u709.CFrame)
								fireproximityprompt(ProximityPrompt)
							end
						end
					end
				end)
			elseif connection4 then
				connection4:Disconnect()
				connection4 = nil
			end
		end)

		local function v717(child)
			if child.Name == "ItemSpawns" then
				return
			end

			if t56[child] then
				return
			end

			if child.Position.Magnitude > 10000 then
				return
			end

			if not child:IsA("BasePart") then
				return
			end

			n20 += 1

			local v718 = child.Name .. string.rep(utf8.char(8203), n20)

			t56[child] = v718
			v711:AddOption(v718)
		end
		local function v719(child)
			if t56[child] then
				v711:RemoveOption(t56[child])
				t56[child] = nil
			end
		end

		for _, child in pairs(workspace.Items:GetChildren()) do
			v717(child)
		end

		workspace.Items.ChildAdded:Connect(v717)
		workspace.Items.ChildRemoved:Connect(v719)
	end

	if workspace.Map.Core:FindFirstChild("CollabEventPlace") then
		local connection4
		local u723 = false

		Extra:AddToggle("Auto Get Knife", false, function(p141)
			u723 = p141

			if u723 then
				connection4 = game:GetService("RunService").Heartbeat:Connect(function()
					if game.Players.LocalPlayer.Character.SetAssets:FindFirstChild("RealKnife") then
						return
					end

					local KnifeSpawner = workspace.Map.Core:FindFirstChild("CollabEventPlace"):FindFirstChild("KnifeSpawner")
					local ProximityPrompt = KnifeSpawner:FindFirstChildOfClass("ProximityPrompt")

					if ProximityPrompt then
						if ProximityPrompt.Enabled then
							v48(KnifeSpawner.CFrame)
							fireproximityprompt(ProximityPrompt)
						end
					end
				end)
			else
				connection4:Disconnect()
			end
		end)
	end

	if workspace.Map.Core:FindFirstChild("SnowPiles") then
		Extra:AddButton("Snowball", function()
			local connection4

			connection4 = game:GetService("RunService").Heartbeat:Connect(function()
				v45(workspace.Map.Core.SnowPiles.Snow.CFrame)
				fireproximityprompt(workspace.Map.Core.SnowPiles.Snow:FindFirstChildOfClass("ProximityPrompt"))

				if game.Players.LocalPlayer.Character.SetAssets:FindFirstChild("Snowball") then
					connection4:Disconnect()
				end
			end)
		end)
	end

	Extra:AddSection("Rockets")

	do
		local Players_R = game:GetService("Players")
		local Workspace_R = game:GetService("Workspace")
		local RunService_R = game:GetService("RunService")
		local LocalPlayer_R = Players_R.LocalPlayer
		local Camera_R = Workspace_R.CurrentCamera

		Workspace_R:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			if Workspace_R.CurrentCamera then
				Camera_R = Workspace_R.CurrentCamera
			end
		end)

		local RocketSettings = {
			AutoRocketRide = false,
			AutoPerfectAim = false,
			AimSmoothness = 0.25,
			MaxAimDistance = 350
		}

		local RocketState = {
			ActiveRocket = nil,
			ActiveGyro = nil
		}

		local function getBulletsFolder()
			local b = Workspace_R:FindFirstChild("Bullets")
			if not b then
				for _, obj in ipairs(Workspace_R:GetChildren()) do
					if string.lower(obj.Name) == "bullets" then
						return obj
					end
				end
			end
			return b
		end

		local function getRocketPart(rocket)
			if not rocket then return nil end
			if rocket:IsA("BasePart") then return rocket end
			if rocket:IsA("Model") then
				return rocket.PrimaryPart or rocket:FindFirstChildWhichIsA("BasePart")
			end
			return nil
		end

		local function getNearestEnemy(maxDist)
			local shortest = maxDist or RocketSettings.MaxAimDistance
			local nearest = nil
			local char = LocalPlayer_R.Character
			local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
			if not hrp then return nil end

			local search = Workspace_R:FindFirstChild("Characters") or Workspace_R
			for _, obj in ipairs(search:GetChildren()) do
				if obj:IsA("Model") and obj ~= char then
					local hum = obj:FindFirstChildOfClass("Humanoid")
					local eHrp = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Torso")
					if hum and eHrp and hum.Health > 0 and not obj:FindFirstChildOfClass("ForceField") then
						local d = (eHrp.Position - hrp.Position).Magnitude
						if d <= shortest then
							shortest = d
							nearest = obj
						end
					end
				end
			end
			return nearest
		end

		local function calculateAvoidanceVector(origin, targetPos, ignoreList)
			local direct = targetPos - origin
			local dist = direct.Magnitude
			if dist < 1 then return direct end
			local unit = direct.Unit

			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = ignoreList or {}
			params.IgnoreWater = true

			local hit = Workspace_R:Raycast(origin, unit * dist, params)
			if not hit then
				return unit
			end

			local up = Vector3.new(0, 1, 0)
			local right = unit:Cross(up)
			if right.Magnitude < 0.05 then
				right = Vector3.new(1, 0, 0)
			else
				right = right.Unit
			end
			local trueUp = right:Cross(unit).Unit

			local testAngles = { 18, 32, 48, 64 }
			local bestVector = unit
			local maxClearDist = 0

			for _, ang in ipairs(testAngles) do
				local rad = math.rad(ang)
				local candidates = {
					(CFrame.fromAxisAngle(trueUp, rad) * unit).Unit,
					(CFrame.fromAxisAngle(trueUp, -rad) * unit).Unit,
					(CFrame.fromAxisAngle(right, -rad) * unit).Unit,
					(CFrame.fromAxisAngle(right, -rad) * CFrame.fromAxisAngle(trueUp, rad) * unit).Unit,
					(CFrame.fromAxisAngle(right, -rad) * CFrame.fromAxisAngle(trueUp, -rad) * unit).Unit
				}

				for _, cand in ipairs(candidates) do
					local testHit = Workspace_R:Raycast(origin, cand * math.min(dist, 120), params)
					if not testHit then
						return cand
					else
						local clearD = (testHit.Position - origin).Magnitude
						if clearD > maxClearDist then
							maxClearDist = clearD
							bestVector = cand
						end
					end
				end
			end

			return bestVector
		end

		local function attachGyroToRocket(rocket)
			local rPart = getRocketPart(rocket)
			if not rPart then return nil end

			local existing = rPart:FindFirstChild("RocketSteerGyro")
			if existing and existing:IsA("BodyGyro") then
				return existing
			end

			local bg = Instance.new("BodyGyro")
			bg.Name = "RocketSteerGyro"
			bg.MaxTorque = Vector3.new(400000, 400000, 400000)
			bg.P = 15000
			bg.D = 400
			bg.CFrame = rPart.CFrame
			bg.Parent = rPart
			return bg
		end

		local function isRocketObj(child)
			local lower = string.lower(child.Name)
			return child.Name == "Rocket" or lower:find("rocket") ~= nil or lower:find("rpg") ~= nil
		end

		local function handleRocketAdded(child)
			if not isRocketObj(child) then return end

			local char = LocalPlayer_R.Character
			local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
			if not hrp then return end

			task.wait(0.03)
			local rPart = getRocketPart(child)
			if rPart and (rPart.Position - hrp.Position).Magnitude <= 28 then
				RocketState.ActiveRocket = child
				RocketState.ActiveGyro = attachGyroToRocket(child)

				if RocketSettings.AutoRocketRide then
					hrp.CFrame = rPart.CFrame * CFrame.new(0, 3.2, 0)
					hrp.AssemblyLinearVelocity = rPart.AssemblyLinearVelocity
				end
			end
		end

		local bullets = getBulletsFolder()
		if bullets then
			bullets.ChildAdded:Connect(handleRocketAdded)
			for _, c in ipairs(bullets:GetChildren()) do
				task.spawn(handleRocketAdded, c)
			end
		end

		Workspace_R.ChildAdded:Connect(function(c)
			if string.lower(c.Name) == "bullets" then
				c.ChildAdded:Connect(handleRocketAdded)
			elseif isRocketObj(c) then
				handleRocketAdded(c)
			end
		end)

		RunService_R.Stepped:Connect(function()
			if not RocketSettings.AutoRocketRide then return end
			local rocket = RocketState.ActiveRocket
			if not (rocket and rocket.Parent) then return end

			local char = LocalPlayer_R.Character
			if char then
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") then
						p.CanCollide = false
					end
				end
			end
		end)

		RunService_R.Heartbeat:Connect(function()
			local rocket = RocketState.ActiveRocket
			if not (rocket and rocket.Parent) then
				if RocketState.ActiveGyro and RocketState.ActiveGyro.Parent then
					pcall(function() RocketState.ActiveGyro:Destroy() end)
				end
				RocketState.ActiveRocket = nil
				RocketState.ActiveGyro = nil
				return
			end

			local rPart = getRocketPart(rocket)
			if not rPart then return end

			local char = LocalPlayer_R.Character
			local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
			local hum = char and char:FindFirstChildOfClass("Humanoid")

			if RocketSettings.AutoRocketRide and hrp and hum and hum.Health > 0 then
				local topCFrame = rPart.CFrame * CFrame.new(0, 3.2, 0)
				hrp.CFrame = topCFrame
				hrp.AssemblyLinearVelocity = rPart.AssemblyLinearVelocity
				hrp.AssemblyAngularVelocity = Vector3.zero

				if hum:GetState() ~= Enum.HumanoidStateType.Running then
					hum:ChangeState(Enum.HumanoidStateType.Running)
				end
			end

			if not RocketState.ActiveGyro or not RocketState.ActiveGyro.Parent then
				RocketState.ActiveGyro = attachGyroToRocket(rocket)
			end

			if RocketState.ActiveGyro then
				if RocketSettings.AutoPerfectAim then
					local target = getNearestEnemy(RocketSettings.MaxAimDistance)
					if target then
						local eHrp = target:FindFirstChild("HumanoidRootPart") or target:FindFirstChild("Torso")
						if eHrp then
							local ignoreList = { char, rocket, target }
							local steerVector = calculateAvoidanceVector(rPart.Position, eHrp.Position, ignoreList)
							local targetLook = CFrame.lookAt(rPart.Position, rPart.Position + steerVector)

							RocketState.ActiveGyro.CFrame = RocketState.ActiveGyro.CFrame:Lerp(targetLook, RocketSettings.AimSmoothness)
						end
					end
				elseif Camera_R then
					local camLook = Camera_R.CFrame.LookVector
					RocketState.ActiveGyro.CFrame = RocketState.ActiveGyro.CFrame:Lerp(CFrame.lookAt(rPart.Position, rPart.Position + camLook), 0.3)
				end
			end
		end)

		Extra:AddToggle("Auto Ride RPG", false, function(v)
			RocketSettings.AutoRocketRide = v
		end)
		Extra:AddToggle("Auto Perfect Aim", false, function(v)
			RocketSettings.AutoPerfectAim = v
		end)
		Extra:AddSlider("RPG Aim Smoothness (%)", 5, 100, 25, function(v)
			RocketSettings.AimSmoothness = v / 100
		end)
	end

	Extra:AddSection("Extra Features")

	-- Instant ProximityPrompt: HoldDuration = 0 on every prompt in workspace, originals are restored when the toggle goes off.
	-- If the game resets HoldDuration later, the change is caught and re-zeroed; the hold event is a last-resort fallback (fireproximityprompt, executor API).
	do
		local ProximityPromptService = game:GetService("ProximityPromptService")
		local originals = setmetatable({}, { __mode = "k" })
		local watchers = setmetatable({}, { __mode = "k" })
		local added_link
		local hold_link

		local function apply(prompt)
			if originals[prompt] == nil then
				originals[prompt] = prompt.HoldDuration
			end

			if prompt.HoldDuration ~= 0 then
				prompt.HoldDuration = 0
			end

			if not watchers[prompt] then
				watchers[prompt] = prompt:GetPropertyChangedSignal("HoldDuration"):Connect(function()
					if prompt.HoldDuration ~= 0 then
						originals[prompt] = prompt.HoldDuration
						prompt.HoldDuration = 0
					end
				end)
			end
		end

		local function enable()
			for _, descendant in ipairs(workspace:GetDescendants()) do
				if descendant:IsA("ProximityPrompt") then
					pcall(apply, descendant)
				end
			end

			added_link = workspace.DescendantAdded:Connect(function(descendant)
				if descendant:IsA("ProximityPrompt") then
					pcall(apply, descendant)
				end
			end)

			if fireproximityprompt then
				hold_link = ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
					if prompt.HoldDuration > 0 then
						pcall(fireproximityprompt, prompt)
					end
				end)
			end
		end

		local function disable()
			if added_link then
				added_link:Disconnect()
				added_link = nil
			end

			if hold_link then
				hold_link:Disconnect()
				hold_link = nil
			end

			for prompt, link in pairs(watchers) do
				link:Disconnect()
				watchers[prompt] = nil
			end

			for prompt, hold in pairs(originals) do
				originals[prompt] = nil

				if prompt.Parent then
					pcall(function()
						prompt.HoldDuration = hold
					end)
				end
			end
		end

		Extra:AddToggle("Instant ProximityPrompt", false, function(state)
			if state then
				enable()
			else
				disable()
			end
		end)
	end

	do
		local u727 = false
		local u728 = false
		local t57 = {}
		local t58 = {}
		local u731
		local Emote = game.Players.LocalPlayer.PlayerGui.Emotes.Emote
		local Emotes = Extra:AddDropdown("Emotes", t57, function(p142)
			u731 = t58[p142]
		end, false, "Select")
		local t59 = {}

		RunService.Heartbeat:Connect(function()
			for _, child in ipairs(Emote:GetChildren()) do
				if string.find(child.Name, "Page") then
					for _, child2 in ipairs(child:GetChildren()) do
						if child2:FindFirstChild("EmoteName") then
							local Text = child2.EmoteName.Text
							local v740 = t59[child2]

							if Text ~= "None" and Text ~= v740 then
								if v740 then
									Emotes:RemoveOption(v740)
									t58[v740] = nil

									for i = #t57, 1, -1 do
										if t57[i] == v740 then
											table.remove(t57, i)

											break
										end
									end
								end

								Emotes:AddOption(Text)
								t58[Text] = tonumber(child2.Name)
								t59[child2] = Text
							elseif Text == "None" then
								t59[child2] = Text
							end
						end
					end
				end
			end
		end)

		local t60 = {}
		local Id

		for k, v in pairs({
			[5775509840] = "waste of time",
			[6265242673] = "satoru gojo!!!",
			[6743603446] = "toji fushiguro",
			[7061190867] = "for real",
			[7061193663] = "yo its been a while",
			[7061369096] = "next",
			[7948969023] = "yowai mo",
			[10173613362] = "nanami sigh",
			[12917642257] = "don",
			[13997948756] = "angry",
			[15753185070] = "apologize",
			[15917626934] = "convergence",
			[16159090773] = "for real",
			[16363777391] = "huh",
			[18246120711] = "vibraslap",
			[18257697094] = "best friend",
			[18319797565] = "laugh",
			[18370175258] = "oi",
			[18680487885] = "sorry nanami",
			[18976119144] = "sata andagi",
			[71411567772779] = "what are you mahito",
			[78044670447386] = "idk this guy",
			[82476745705122] = "heavenly ramble",
			[89667437228243] = "yujiiiii",
			[96326653225562] = "where are you going",
			[97871211303571] = "mambo",
			[99137255050147] = "you did it",
			[100445971002729] = "stand proud",
			[105199432380841] = "mahito itadori",
			[106755448566954] = "hidoi na",
			[108907296117028] = "JACKPOT",
			[112599702984899] = "you cryin",
			[128755610900618] = "ganbare ganbare",
			[129622474979733] = "BEST FRIEND",
			[131371183130808] = "somethings off",
			[134719689134074] = "words are unnecessary",
			[136335654594541] = "disrespectful rush",
			[137318879402973] = "idiot"
		}) do
			table.insert(t60, {
				Name = v,
				Id = k
			})
		end

		local function v746()
			local t61 = {}

			for _, v in ipairs(t60) do
				table.insert(t61, v.Name)
			end

			return t61
		end

		Extra:AddDropdown("Soundboard", v746(), function(p143)
			for _, v in ipairs(t60) do
				if v.Name == p143 then
					Id = v.Id

					break
				end
			end
		end, false, "Select")
		Extra:AddToggle("Auto Play", false, function(p144)
			u727 = p144

			if u727 and Id then
				game:GetService("RunService"):BindToRenderStep("Auto-SoundBoard", 0, function()
					game:GetService("ReplicatedStorage").Knit.Knit.Services.JoinService.RE.Talk:FireServer(Id)
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Auto-SoundBoard")
			end
		end)
		Extra:AddToggle("Auto Play On Kill", false, function(p145)
			u728 = p145
		end)

		local leaderstats = game.Players.LocalPlayer:FindFirstChild("leaderstats")
		local Kills = leaderstats and leaderstats:FindFirstChild("Kills")

		if Kills then
			local u754 = tonumber(Kills.Value) or 0

			Kills:GetPropertyChangedSignal("Value"):Connect(function()
				local v755 = tonumber(Kills.Value)

				if v755 and u754 < v755 and u728 then
					if u731 then
						game:GetService("ReplicatedStorage").Knit.Knit.Services.EmoteService.RE.Emote:FireServer(u731)
					end

					if Id then
						game:GetService("ReplicatedStorage").Knit.Knit.Services.JoinService.RE.Talk:FireServer(Id)
					end
				end

				if v755 then
					u754 = v755
				end
			end)
		end

		if v21() then
			_G.DOMAIN_CHECK = false
			Extra:AddToggle("Domain Check", false, function(p146)
				_G.DOMAIN_CHECK = p146
			end)
			Extra:AddToggle("Gojo 0.2 domain Kill All", false, function(p147)
				if p147 then
					_G.GOJOKILLALL = {}

					local function v756(character)
						local connection4 = character:WaitForChild("Humanoid").AnimationPlayed:Connect(function(p148)
							if p148.Animation and p148.Animation.AnimationId == "rbxassetid://116811846715462" then
								while p148.IsPlaying and p148.TimePosition < 1.6 do
									task.wait()
								end

								local function v758()
									local t62 = {}

									for _, player in ipairs(game.Players:GetPlayers()) do
										if player ~= game.Players.LocalPlayer and player.Character then
											if player.Character:FindFirstChild("HumanoidRootPart") then
												if not player.Character:GetAttribute("Dead") then
													if not _G.DOMAIN_CHECK then
														table.insert(t62, player)
													elseif (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - player.Character.HumanoidRootPart.Position).Magnitude <= 800 then
														table.insert(t62, player)
													end
												end
											end
										end
									end

									return t62
								end

								if #v758() > 0 then
									game.Players.LocalPlayer.Character.Humanoid:Move((game.Players.LocalPlayer.Character.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Unit, false)
								end

								task.spawn(function()
									while p148.IsPlaying and p148.TimePosition < 2.2 do
										task.wait()
									end

									while p148.IsPlaying do
										local v762 = v758()

										if #v762 > 0 then
											local Character = v762[math.random(1, #v762)].Character
											local HumanoidRootPart = Character.HumanoidRootPart
											local Humanoid = Character:FindFirstChild("Humanoid")

											if HumanoidRootPart and Humanoid then
												pcall(function()
													if p148.TimePosition >= 11.65 then
														game.Players.LocalPlayer.Character.Humanoid:Move((game.Players.LocalPlayer.Character.HumanoidRootPart.Position - game.Players.LocalPlayer.Character.HumanoidRootPart.Position).Unit, false)
													end
												end)
												game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(HumanoidRootPart.Position + Humanoid.MoveDirection * 0.8 * Humanoid.WalkSpeed - HumanoidRootPart.CFrame.LookVector * 5, HumanoidRootPart.Position)
											end
										end

										task.wait()
									end
								end)
							end
						end)

						table.insert(_G.GOJOKILLALL, connection4)
					end

					v756(game:GetService("Players").LocalPlayer.Character)
					_G.GOJOKILLALL_CHARCONN = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(v756)
				else
					if _G.GOJOKILLALL then
						for _, v in ipairs(_G.GOJOKILLALL) do
							if typeof(v) == "RBXScriptConnection" then
								pcall(function()
									v:Disconnect()
								end)
							end
						end
					end

					if _G.GOJOKILLALL_CHARCONN then
						pcall(function()
							_G.GOJOKILLALL_CHARCONN:Disconnect()
						end)
					end
				end
			end)

			local connection4
			local connection5
			local connection6
			local connection7
			local u772

			Extra:AddToggle("Invisibility", false, function(p149)
				local function v773(p150)
					p150.Enabled = false
				end
				local function v774(p151)
					p151.Enabled = true
				end
				local function v775(p152)
					p152.Archivable = true

					local clone = p152:Clone()

					clone.HumanoidRootPart.Anchored = false
					clone.Humanoid.WalkSpeed = 23

					for _, descendant in pairs(clone:GetDescendants()) do
						if descendant:IsA("BasePart") then
							descendant.CustomPhysicalProperties = PhysicalProperties.new(100, 2, 0.5, 100, 1)
							descendant.CanCollide = false
							descendant.Transparency = 1

							local Decal = descendant:FindFirstChildOfClass("Decal")

							if Decal then
								Decal.Transparency = 1
							end
						elseif descendant:IsA("Humanoid") then
							descendant.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
						elseif descendant:IsA("ForceField") then
							descendant:Destroy()
						end
					end

					clone.Parent = p152
					clone.HumanoidRootPart.CFrame = p152.HumanoidRootPart.CFrame
					p152.Archivable = false

					return clone
				end
				local function v780()
					if connection4 then
						connection4:Disconnect()
					end

					if connection5 then
						connection5:Disconnect()
					end

					if connection7 then
						connection7:Disconnect()
					end

					if u772 then
						u772:Destroy()
					end

					for _, descendant in ipairs(workspace:GetDescendants()) do
						if descendant:IsA("ProximityPrompt") then
							v774(descendant)
						end
					end

					local Character = Players.LocalPlayer.Character

					workspace.CurrentCamera.CameraSubject = Character

					for _, descendant in ipairs(Character:GetDescendants()) do
						if not descendant:IsA("BasePart") or descendant.Name == "HumanoidRootPart" or descendant.Name == "Collide" then
							if descendant:IsA("Decal") then
								descendant.Transparency = 0
							end
						else
							descendant.Transparency = 0
							descendant.CanCollide = true
						end
					end
				end
				local function v786(p153)
					v780()

					for _, descendant in ipairs(workspace:GetDescendants()) do
						if descendant:IsA("ProximityPrompt") then
							v773(descendant)
						end
					end

					connection7 = workspace.DescendantAdded:Connect(function(descendant)
						if descendant:IsA("ProximityPrompt") then
							v773(descendant)
						end
					end)

					for _, descendant in ipairs(p153:GetDescendants()) do
						if descendant:IsA("BasePart") then
							descendant.Transparency = 1
							descendant.CanCollide = false
						elseif descendant:IsA("Decal") then
							descendant.Transparency = 1
						end
					end

					u772 = v775(p153)
					workspace.CurrentCamera.CameraSubject = u772
					connection4 = RunService.Stepped:Connect(function()
						for _, descendant in ipairs(p153:GetDescendants()) do
							if descendant:IsA("BasePart") then
								descendant.CanCollide = false
							end
						end
					end)
					connection5 = RunService.RenderStepped:Connect(function()
						u772.Humanoid.Jump = p153.Humanoid.Jump
						u772.Humanoid:Move(p153.Humanoid.MoveDirection, false)
						p153.HumanoidRootPart.CFrame = u772.HumanoidRootPart.CFrame
					end)
				end

				if connection6 then
					connection6:Disconnect()
				end

				connection6 = Players.LocalPlayer.CharacterAdded:Connect(function(character)
					character:WaitForChild("HumanoidRootPart")
					task.wait(0.13)

					if p149 then
						v786(character)
					end
				end)

				if p149 then
					v786(Players.LocalPlayer.Character)
				else
					v780()
				end
			end)
		end

		if v16() then
			Extra:AddToggle("Set Low Hp", false, function(p154)
				if p154 then
					if not replicatesignal then
						Notify({
							Title = "TBO",
							Description = "Your executor does not support this feature.",
							Duration = 5
						})

						return
					end

					RunService:BindToRenderStep("LowHp", 0, function()
						replicatesignal(game.Players.LocalPlayer.Kill)
					end)
				else
					RunService:UnbindFromRenderStep("LowHp")
				end
			end)
		end

		local u793 = false
		local n21 = 0
		local t63 = {}

		Extra:AddToggle("Instant Blackhole", false, function(p155)
			local t64 = {
				{
					t = 0,
					a = "on"
				},
				{
					t = 0.05,
					a = "off"
				},
				{
					t = 0.1,
					a = "on"
				},
				{
					t = 0.15,
					a = "off"
				}
			}

			local function v797()
				u793 = false
				n21 += 1

				for _, v in ipairs(t63) do
					if v then
						v:Disconnect()
					end
				end

				t63 = {}
			end
			local function v800()
				n21 += 1

				local v801 = n21

				while true do
					if not u793 or v801 ~= n21 then
						return
					end

					local now = tick()

					for _, v in ipairs(t64) do
						if not u793 or v801 ~= n21 then
							return
						end

						local v805 = v.t / 100 - (tick() - now)

						if v805 > 0 then
							task.wait(v805)
						end

						if v.a == "on" then
							game:GetService("ReplicatedStorage").Knit.Knit.Services.YukiService.RE.RightActivated:FireServer(workspace.Characters.Dummy)
						else
							game:GetService("ReplicatedStorage").Knit.Knit.Services.YukiService.RE.RightDeactivated:FireServer()
						end
					end
				end
			end
			local function v806(character)
				v797()
				u793 = true

				if character:WaitForChild("HumanoidRootPart"):FindFirstChild("GrabOST") then
					v800()
				end

				table.insert(t63, character:WaitForChild("HumanoidRootPart").ChildAdded:Connect(function(child)
					if child.Name == "GrabOST" and u793 then
						v800()
					end
				end))
				table.insert(t63, character:WaitForChild("Humanoid").Died:Connect(function()
					v797()
				end))
			end

			v797()

			if p155 then
				v806(game.Players.LocalPlayer.Character)
				table.insert(t63, game.Players.LocalPlayer.CharacterAdded:Connect(v806))
			end
		end)

		local u807 = false

		Extra:AddToggle("Yuki Instant Charge", false, function(p156)
			u807 = p156

			if u807 then
				local t65 = {
					{
						t = 0,
						a = "on"
					},
					{
						t = 0.05,
						a = "off"
					},
					{
						t = 0.1,
						a = "on"
					},
					{
						t = 0.15,
						a = "off"
					}
				}

				local function v809()
					local HumanoidRootPart = game.Players.LocalPlayer.Character.HumanoidRootPart

					if not game.Players.LocalPlayer.Character.Info:FindFirstChild("InSkill") then
						if game:GetService("Players").LocalPlayer.PlayerGui.Main.Controls.Ultimate.Special.Fill.Size == UDim2.new(1, 0, 1, 0) then
							while true do
								if not u807 or HumanoidRootPart:FindFirstChild("Finish") or HumanoidRootPart:FindFirstChild("GrabOST") then
									return
								end

								local now = tick()

								for _, v in ipairs(t65) do
									if not u807 or HumanoidRootPart:FindFirstChild("Finish") or HumanoidRootPart:FindFirstChild("GrabOST") then
										return
									end

									local v814 = v.t / 100 - (tick() - now)

									if v814 > 0 then
										task.wait(v814)
									end

									if v.a == "on" then
										game:GetService("ReplicatedStorage").Knit.Knit.Services.YukiService.RE.RightActivated:FireServer(workspace.Characters.Dummy)
									else
										game:GetService("ReplicatedStorage").Knit.Knit.Services.YukiService.RE.RightDeactivated:FireServer()
									end
								end
							end
						end
					end
				end

				table.insert(t63, game:GetService("UserInputService").InputBegan:Connect(function(input, gameProcessed)
					if gameProcessed then
						return
					end

					if input.KeyCode == Enum.KeyCode.R and u807 then
						task.spawn(v809)
					end
				end))
				table.insert(t63, game.Players.LocalPlayer.PlayerGui.Controls.Mobile.Jump.Special.MouseButton1Click:Connect(function()
					if u807 then
						task.spawn(v809)
					end
				end))
			else
				for _, v in ipairs(t63) do
					v:Disconnect()
				end

				table.clear(t63)
			end
		end)
		getgenv().__BirdControlOldNamecall = getgenv().__BirdControlOldNamecall or getrawmetatable(game).__namecall

		local genv = getgenv()

		genv.__BirdControlState = getgenv().__BirdControlState or {
			connections = {},
			part = nil,
			remote = nil
		}
		Extra:AddToggle("Bird Control", false, function(p157)
			local Effects = workspace:WaitForChild("Effects")
			local __BirdControlState = getgenv().__BirdControlState
			local connections = __BirdControlState.connections
			local v821 = getrawmetatable(game)

			setreadonly(v821, false)

			local __BirdControlOldNamecall = getgenv().__BirdControlOldNamecall
			local ok, result = pcall(function()
				return require(Players.LocalPlayer.PlayerScripts.PlayerModule.ControlModule)
			end)

			if not ok or typeof(result) ~= "table" then
				Notify({
					Title = "UnSupported Feature.",
					Description = "Your Executor Does Not Support This Feature.",
					Duration = 5
				})

				return
			end

			local v825 = result

			local function v826()
				for _, connection4 in ipairs(connections) do
					connection4:Disconnect()
				end

				table.clear(connections)
			end
			local function v829()
				if __BirdControlState.part then
					__BirdControlState.part:Destroy()
					__BirdControlState.part = nil
				end

				local Character = Players.LocalPlayer.Character

				if Character then
					local Humanoid = Character:FindFirstChildOfClass("Humanoid")

					if Humanoid then
						Camera.CameraSubject = Humanoid
					end
				end
			end

			if not p157 then
				v826()
				v829()
				__BirdControlState.remote = nil
				v821.__namecall = __BirdControlOldNamecall

				return
			end

			v826()
			v829()

			local function v832(p158)
				local HumanoidRootPart = p158:WaitForChild("HumanoidRootPart")

				task.wait(0.93)

				if not p157 then
					return
				end

				if not p158 or not p158.Parent then
					return
				end

				v829()

				local Part = Instance.new("Part")

				Part.Size = Vector3.new(1, 1, 1)
				Part.Transparency = 1
				Part.Anchored = true
				Part.CanCollide = false
				Part.Position = HumanoidRootPart.Position
				Part.Parent = workspace
				__BirdControlState.part = Part
				Camera.CameraSubject = Part

				local Attachment = Instance.new("Attachment")

				Attachment.Parent = HumanoidRootPart

				local Attachment2 = Instance.new("Attachment")

				Attachment2.Parent = Part

				local Beam = Instance.new("Beam")

				Beam.Attachment0 = Attachment
				Beam.Attachment1 = Attachment2
				Beam.Width0 = 0.1
				Beam.Width1 = 0.1
				Beam.FaceCamera = true
				Beam.Parent = Part
				table.insert(connections, p158.Destroying:Connect(function()
					Attachment:Destroy()
					Attachment2:Destroy()
					Beam:Destroy()
					v829()
				end))
			end
			local function v838()
				if __BirdControlState.remote and Effects:FindFirstChild("Crow") then
					v832(Effects.Crow)
				end
			end
			local function v839(p159)
				for _, child in ipairs(p159:GetChildren()) do
					if child.Name == "ControlRemote" then
						__BirdControlState.remote = child
						v838()
					end
				end

				table.insert(connections, p159.ChildAdded:Connect(function(child)
					if child.Name == "ControlRemote" then
						__BirdControlState.remote = child
						v838()
					end
				end))
				table.insert(connections, p159.ChildRemoved:Connect(function(child)
					if child == __BirdControlState.remote then
						__BirdControlState.remote = nil
						v829()
					end
				end))
			end
			local function v842(character)
				local Info = character:WaitForChild("Info")

				v839(Info)
			end

			if Players.LocalPlayer.Character then
				v842(Players.LocalPlayer.Character)
			end

			table.insert(connections, Players.LocalPlayer.CharacterAdded:Connect(v842))
			table.insert(connections, Effects.ChildAdded:Connect(function(child)
				if child.Name == "Crow" and __BirdControlState.remote then
					task.defer(function()
						v832(child)
					end)
				end
			end))
			table.insert(connections, RunService.RenderStepped:Connect(function()
				if not p157 then
					return
				end

				if __BirdControlState.part then
					Camera.CameraSubject = __BirdControlState.part

					local moveVector = v825:GetMoveVector()

					if moveVector.Magnitude > 0 then
						local part = __BirdControlState.part

						part.Position += Camera.CFrame.RightVector * moveVector.X + Camera.CFrame.LookVector * -moveVector.Z * 2
					end
				end
			end))
			v821.__namecall = newcclosure(function(p160, ...)
				local v846 = getnamecallmethod()

				if not __BirdControlState.remote or not p157 or not __BirdControlState.part or p160 ~= __BirdControlState.remote or v846 ~= "FireServer" then
					return __BirdControlOldNamecall(p160, ...)
				end

				local t66 = { ... }

				if typeof(t66[1]) == "Vector3" then
					t66[1] = __BirdControlState.part.Position
				end

				return __BirdControlOldNamecall(p160, unpack(t66))
			end)
		end)

		local t67 = {}
		local connection4

		Extra:AddToggle("Cooldown Viewer", false, function(p161)
			if p161 then
				connection4 = game:GetService("RunService").Heartbeat:Connect(function()
					for _, player in ipairs(Players:GetPlayers()) do
						if player ~= Players.LocalPlayer and player.Character then
							if player.Character:FindFirstChild("HumanoidRootPart") then
								local Character = player.Character
								local v853 = t67[player]

								if v853 and v853.char ~= Character then
									v853.destroy()
									t67[player] = nil
								end

								if not t67[player] then
									t67[player] = {
										destroy = CooldownBillboard(Character),
										char = Character
									}
								end
							end
						end
					end
				end)
			else
				if connection4 then
					connection4:Disconnect()
					connection4 = nil
				end

				for _, v in pairs(t67) do
					v.destroy()
				end

				table.clear(t67)
			end
		end)
		CooldownBillboard = function(p162)
			local playerFromCharacter = Players:GetPlayerFromCharacter(p162)

			if not playerFromCharacter then
				return
			end

			local HumanoidRootPart = p162:WaitForChild("HumanoidRootPart")
			local BillboardGui = Instance.new("BillboardGui")

			BillboardGui.Name = "Reveal"
			BillboardGui.Adornee = HumanoidRootPart
			BillboardGui.Parent = HumanoidRootPart
			BillboardGui.Size = UDim2.new(0, 230, 0, 165)
			BillboardGui.SizeOffset = Vector2.new(0.1, 0.28)
			BillboardGui.StudsOffset = Vector3.new(1, 5.1, 0)
			BillboardGui.AlwaysOnTop = false
			BillboardGui.MaxDistance = 75

			local ScrollingFrame = Instance.new("ScrollingFrame")

			ScrollingFrame.Parent = BillboardGui
			ScrollingFrame.Size = UDim2.new(1, -70, 1, -8)
			ScrollingFrame.Position = UDim2.new(0, 6, 0, 4)
			ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
			ScrollingFrame.ScrollBarImageTransparency = 1
			ScrollingFrame.BackgroundTransparency = 1
			ScrollingFrame.ClipsDescendants = true

			local UIListLayout = Instance.new("UIListLayout")

			UIListLayout.Parent = ScrollingFrame
			UIListLayout.Padding = UDim.new(0, 5)
			UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
				ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, UIListLayout.AbsoluteContentSize.Y + 4)
			end)

			local t68 = {}
			local t69 = {}

			local function v863()
				table.clear(t68)

				for _, v in ipairs(t69) do
					v:Disconnect()
				end

				table.clear(t69)

				for _, child in ipairs(ScrollingFrame:GetChildren()) do
					if child:IsA("Frame") then
						child:Destroy()
					end
				end
			end
			local function v868(p163)
				if t68[p163] then
					return
				end

				local Frame = Instance.new("Frame")

				Frame.Size = UDim2.new(1, -4, 0, 28)
				Frame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
				Frame.BorderSizePixel = 0
				Frame.ClipsDescendants = true
				Frame.Parent = ScrollingFrame
				Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 8)

				local UIStroke = Instance.new("UIStroke", Frame)

				UIStroke.Thickness = 1
				UIStroke.Transparency = 0.45
				UIStroke.Color = Color3.fromRGB(80, 110, 150)

				local Frame2 = Instance.new("Frame")

				Frame2.Parent = Frame
				Frame2.AnchorPoint = Vector2.new(0, 1)
				Frame2.Position = UDim2.new(0, 0, 1, 0)
				Frame2.Size = UDim2.fromScale(1, 0)
				Frame2.BorderSizePixel = 0
				Frame2.ZIndex = 1
				Frame2.BackgroundColor3 = Color3.fromRGB(80, 140, 210)
				Frame2.ClipsDescendants = true
				Instance.new("UICorner", Frame2).CornerRadius = UDim.new(0, 8)

				local UIGradient = Instance.new("UIGradient", Frame2)

				UIGradient.Rotation = -90
				UIGradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 200, 255)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 140, 210))
				})

				local TextLabel = Instance.new("TextLabel")

				TextLabel.Parent = Frame
				TextLabel.Size = UDim2.new(1, -8, 1, 0)
				TextLabel.Position = UDim2.new(0, 4, 0, 0)
				TextLabel.BackgroundTransparency = 1
				TextLabel.Text = p163.Name
				TextLabel.TextColor3 = Color3.fromRGB(235, 240, 245)
				TextLabel.Font = Enum.Font.GothamMedium
				TextLabel.TextSize = 12
				TextLabel.TextYAlignment = Enum.TextYAlignment.Center
				TextLabel.ZIndex = 2
				t68[p163] = Frame2
				t69[#t69 + 1] = p163:GetAttributeChangedSignal("LastUse"):Connect(function()
					if p162.Info:GetAttribute("CD") then
						Frame2.Size = UDim2.fromScale(1, 0)

						return
					end

					local Value = p163.Value or 0

					if not (Value <= 0) then
						local now = tick()

						task.spawn(function()
							local exitTo

							while true do
								if not Frame2.Parent then
									exitTo = 1

									break
								end

								if p162.Info:GetAttribute("CD") then
									break
								end

								local v877 = Value - (tick() - now)
								local v878 = math.clamp(v877 / Value, 0, 1)

								Frame2.Size = UDim2.fromScale(1, v878)

								if not (v877 <= 0) then
									task.wait()

									continue
								end

								exitTo = 1

								break
							end

							if exitTo == 1 then
								if Frame2.Parent then
									Frame2.Size = UDim2.fromScale(1, 0)
								end

								return
							end

							Frame2.Size = UDim2.fromScale(1, 0)
						end)

						return
					end

					Frame2.Size = UDim2.fromScale(1, 0)
				end)
			end
			local function v879()
				v863()

				local Moveset = p162:FindFirstChild("Moveset")

				if not Moveset then
					return
				end

				for _, child in ipairs(Moveset:GetChildren()) do
					if child:IsA("NumberValue") then
						v868(child)
					end
				end

				table.insert(t69, Moveset.ChildAdded:Connect(function(child)
					if child:IsA("NumberValue") then
						v868(child)
					end
				end))
				table.insert(t69, Moveset.ChildRemoved:Connect(v879))
			end

			p162.ChildAdded:Connect(function(child)
				if child.Name == "Moveset" then
					v879()
				end
			end)
			v879()

			local function v883(p164, p165, p166, p167)
				local Frame = Instance.new("Frame")

				Frame.Parent = BillboardGui
				Frame.Size = UDim2.new(0, 24, 0, p166)
				Frame.Position = UDim2.new(0, p164, 0, p165)
				Frame.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
				Frame.BorderSizePixel = 0
				Frame.ClipsDescendants = true
				Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 10)

				local UIStroke = Instance.new("UIStroke", Frame)

				UIStroke.Thickness = 1.2
				UIStroke.Transparency = 0.5
				UIStroke.Color = p167

				local Frame2 = Instance.new("Frame")

				Frame2.Parent = Frame
				Frame2.AnchorPoint = Vector2.new(0, 1)
				Frame2.Position = UDim2.new(0, 0, 1, 0)
				Frame2.Size = UDim2.fromScale(1, 0)
				Frame2.BorderSizePixel = 0
				Frame2.ZIndex = 1
				Frame2.BackgroundColor3 = p167
				Frame2.ClipsDescendants = true
				Instance.new("UICorner", Frame2).CornerRadius = UDim.new(0, 10)

				local UIGradient = Instance.new("UIGradient", Frame2)

				UIGradient.Rotation = -90
				UIGradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, p167:Lerp(Color3.fromRGB(255, 255, 255), 0.6)),
					ColorSequenceKeypoint.new(1, p167)
				})

				return Frame2, UIStroke
			end

			local v888 = BillboardGui.Size.X.Offset - 60
			local v889, v890 = v883(v888, 6, 78, Color3.fromRGB(85, 255, 255))
			local v891 = v883(v888, 92, 58, Color3.fromRGB(0, 85, 127))

			local function v892()
				local v893 = math.clamp((playerFromCharacter:GetAttribute("Ultimate") or 0) / 100, 0, 1)

				v889.Size = UDim2.fromScale(1, v893)
				v890.Transparency = v893 >= 1 and 0 or 0.5
				v890.Thickness = v893 >= 1 and 2.5 or 1.2
			end
			local function v894()
				local v895 = math.clamp((p162:GetAttribute("Evade") or 0) / 50, 0, 1)

				v891.Size = UDim2.fromScale(1, v895)
			end

			v892()
			v894()
			t69[#t69 + 1] = playerFromCharacter:GetAttributeChangedSignal("Ultimate"):Connect(v892)
			t69[#t69 + 1] = p162:GetAttributeChangedSignal("Evade"):Connect(v894)

			return function()
				v863()
				BillboardGui:Destroy()

				for _, v in ipairs(t69) do
					v:Disconnect()
				end

				table.clear(t69)
			end
		end
		Extra:AddToggle("Spawn Train Button", false, function(p168)
			local SpawnTrain = game.Players.LocalPlayer.PlayerGui:FindFirstChild("SpawnTrain")

			if p168 then
				local Button = game.Workspace.Map.Destructible.Model.StationControl.ButtonTrain.Button

				if SpawnTrain then
					SpawnTrain.Enabled = true
				else
					local ScreenGui = Instance.new("ScreenGui", game.Players.LocalPlayer.PlayerGui)

					ScreenGui.Name = "SpawnTrain"
					ScreenGui.ResetOnSpawn = false

					local Frame = Instance.new("Frame", ScreenGui)

					Frame.Size = UDim2.new(0, 220, 0, 70)
					Frame.AnchorPoint = Vector2.new(1, 0)
					Frame.Position = UDim2.new(1, -20, 0.02, 0)
					Frame.BackgroundColor3 = Color3.fromRGB(40, 45, 55)
					Frame.BackgroundTransparency = 0.15
					Frame.BorderSizePixel = 0
					Frame.Active = true
					Frame.Draggable = true
					Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 14)

					local UIStroke = Instance.new("UIStroke", Frame)

					UIStroke.Thickness = 3
					UIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					UIStroke.Color = Color3.fromRGB(185, 205, 225)
					UIStroke.Transparency = 0.05

					local UIStroke2 = Instance.new("UIStroke", Frame)

					UIStroke2.Thickness = 1
					UIStroke2.Color = Color3.fromRGB(255, 255, 255)
					UIStroke2.Transparency = 0.6

					local TextButton = Instance.new("TextButton", Frame)

					TextButton.Name = "SpawnTrain"
					TextButton.Text = "Spawn Train"
					TextButton.Size = UDim2.new(1, -18, 1, -18)
					TextButton.Position = UDim2.new(0, 9, 0, 9)
					TextButton.FontFace = Font.new("rbxassetid://12187375716", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
					TextButton.TextSize = 22
					TextButton.TextColor3 = Color3.fromRGB(255, 255, 255)
					TextButton.BackgroundTransparency = 1
					TextButton.AutoButtonColor = false
					TextButton.BorderSizePixel = 0
					Instance.new("UICorner", TextButton).CornerRadius = UDim.new(0, 10)

					local function v905()
						if not Button then
							Frame.BackgroundColor3 = Color3.fromRGB(150, 30, 30)
						elseif Button.BrickColor == BrickColor.new("Shamrock") and Button.Color == Color3.fromRGB(91, 154, 76) then
							Frame.BackgroundColor3 = Color3.fromRGB(82, 210, 135)
						else
							Frame.BackgroundColor3 = Color3.fromRGB(150, 30, 30)

							return
						end
					end

					v905()
					Button:GetPropertyChangedSignal("Color"):Connect(v905)
					Button:GetPropertyChangedSignal("BrickColor"):Connect(v905)
					TextButton.MouseButton1Click:Connect(function()
						if Button and Button.BrickColor == BrickColor.new("Shamrock") then
							if Button.Color == Color3.fromRGB(91, 154, 76) then
								fireproximityprompt(Button.Button)
								Notify({
									Title = "Spawned Train",
									Description = "Train Coming at the Train Station",
									Duration = 5
								})
							end
						end
					end)
				end
			else
				game.Players.LocalPlayer.PlayerGui:FindFirstChild("SpawnTrain").Enabled = false
			end
		end)

		local connection5
		local n22 = 0
		local TextLabel

		Extra:AddToggle("Auto Spawn Train", false, function(p169)
			if p169 then
				if connection5 then
					return
				end

				local u909 = false
				local TrainCountdownGui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("TrainCountdownGui")

				if TrainCountdownGui then
					TrainCountdownGui.Enabled = true
					TextLabel = TrainCountdownGui:FindFirstChildWhichIsA("TextLabel")
				else
					local ScreenGui = Instance.new("ScreenGui", game.Players.LocalPlayer.PlayerGui)

					ScreenGui.Name = "TrainCountdownGui"
					ScreenGui.ResetOnSpawn = false
					TextLabel = Instance.new("TextLabel", ScreenGui)
					TextLabel.Size = UDim2.new(0, 150, 0, 22)
					TextLabel.Position = UDim2.new(0.5, 220, 0.1, 0)
					TextLabel.BackgroundTransparency = 1
					TextLabel.TextColor3 = Color3.fromRGB(180, 200, 215)
					TextLabel.TextStrokeTransparency = 0.85
					TextLabel.TextStrokeColor3 = Color3.fromRGB(100, 130, 160)
					TextLabel.Font = Enum.Font.Gotham
					TextLabel.TextSize = 18
					TextLabel.Text = "Next Train: 3:00"
					TextLabel.TextXAlignment = Enum.TextXAlignment.Center
					TextLabel.TextYAlignment = Enum.TextYAlignment.Center
				end

				connection5 = game:GetService("RunService").RenderStepped:Connect(function()
					local Button = game.Workspace.Map.Destructible.Model.StationControl.ButtonTrain.Button

					if Button and Button.BrickColor == BrickColor.new("Shamrock") and Button.Color == Color3.fromRGB(91, 154, 76) then
						fireproximityprompt(Button.Button)

						if not u909 then
							Notify({
								Title = "Spawned Train",
								Description = "Train Coming at the Train Station",
								Duration = 5
							})
							n22 = tick()
							u909 = true
						end
					else
						u909 = false
					end

					if n22 > 0 and TextLabel then
						TextLabel.Text = string.format("Next Train: %d:%02d", math.floor(math.max(0, 180 - math.floor(tick() - n22)) / 60), math.max(0, 180 - math.floor(tick() - n22)) % 60)
					end
				end)
			else
				if connection5 then
					connection5:Disconnect()
					connection5 = nil
				end

				game.Players.LocalPlayer:FindFirstChild("PlayerGui"):FindFirstChild("TrainCountdownGui").Enabled = false
			end
		end)
		Extra:AddToggle("Walk into Domains", false, function(p170)
			if p170 then
				game:GetService("RunService"):BindToRenderStep("Walk-Domain", 0, function()
					if game.Workspace.Domains:FindFirstChild("Domain") then
						if game.Workspace.Domains.Domain:IsA("BasePart") then
							game.Workspace.Domains.Domain.CanCollide = false
						end
					end
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("Walk-Domain")
			end
		end)
		Extra:AddToggle("Spam dash noises", false, function(p171)
			if p171 == true then
				Notify({
					Description = "Only other players can hear the noises.",
					Title = "TBO",
					Duration = 4
				})
				game:GetService("RunService"):BindToRenderStep("SpamDash", 0, function()
					game:GetService("ReplicatedStorage"):WaitForChild("Knit"):WaitForChild("Knit"):WaitForChild("Services"):WaitForChild("MovementService"):WaitForChild("RE"):WaitForChild("Dash"):FireServer("Right")
				end)
			else
				game:GetService("RunService"):UnbindFromRenderStep("SpamDash")
			end
		end)
		Extra:AddToggle("Unlock Extra Emote slot", false, function(p172)
			local Equipped = game.Players.LocalPlayer.PlayerGui.Menus:WaitForChild("Group").Inventory.Items.Emotes.Equipped

			Equipped.Switch.Visible = p172

			for _, child in ipairs(Equipped:GetChildren()) do
				local v916 = tonumber(child.Name)

				if v916 and v916 >= 5 then
					child.Visible = p172
				end
			end

			Emote.Switch.Visible = p172

			for _, child in ipairs(Emote:GetChildren()) do
				if child.Name:sub(1, 4) == "Page" then
					for _, child2 in ipairs(child:GetChildren()) do
						local v921 = tonumber(child2.Name)

						if v921 and v921 >= 5 then
							child2.Visible = p172
						end
					end
				end
			end
		end)
	end

	if v16() then
		Extra:AddSection("Map Strealer")

		local BuildEvent = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("BuildEvent")
		local t70 = {}
		local v924 = Extra:AddLabel("Status: Idle")

		local function v925(p173)
			v924:SetText(p173)
		end
		local function v926()
			return Players.LocalPlayer:FindFirstChild("BuildTag") ~= nil
		end

		local t71 = {}
		local t72 = {}

		local function v929(p174, p175, p176)
			return p174 .. "_" .. math.floor(p175.X * 100) .. "_" .. math.floor(p175.Y * 100) .. "_" .. math.floor(p175.Z * 100) .. "_" .. math.floor(p176.X * 100) .. "_" .. math.floor(p176.Y * 100) .. "_" .. math.floor(p176.Z * 100)
		end
		local function v930(p177)
			for _, child in ipairs(p177:GetChildren()) do
				if child:IsA("BasePart") then
					local v933 = v929(child.Name, child.Position, child.Size)

					t71[v933] = t71[v933] or {}
					table.insert(t71[v933], child)
				end
			end
		end
		local function v934(p178, p179, p180, p181)
			local v935 = v929(p179, p180, p181)
			local v936 = t71[v935]

			if not v936 then
				return
			end

			t72[v935] = t72[v935] or 1

			local v937 = t72[v935]

			if not v936[v937] then
				return
			end

			t72[v935] += 1

			return v936[v937]
		end
		local function v938(p182)
			return {
				Pos = {
					X = p182.Position.X,
					Y = p182.Position.Y,
					Z = p182.Position.Z
				},
				Right = {
					X = p182.RightVector.X,
					Y = p182.RightVector.Y,
					Z = p182.RightVector.Z
				},
				Up = {
					X = p182.UpVector.X,
					Y = p182.UpVector.Y,
					Z = p182.UpVector.Z
				}
			}
		end
		local function v939(p183)
			return CFrame.fromMatrix(Vector3.new(p183.Pos.X, p183.Pos.Y, p183.Pos.Z), Vector3.new(p183.Right.X, p183.Right.Y, p183.Right.Z), Vector3.new(p183.Up.X, p183.Up.Y, p183.Up.Z))
		end
		local function v940(p184)
			local t73 = {}

			for _, child in ipairs(p184:GetChildren()) do
				if child:IsA("BasePart") then
					local attributes = child:GetAttributes()

					if attributes then
						if attributes.Boost ~= nil then
							attributes.Boost = {
								X = attributes.Boost.X,
								Y = attributes.Boost.Y,
								Z = attributes.Boost.Z
							}
						end

						if attributes.Des ~= nil then
							attributes.Des = v938(attributes.Des)
						end
					end

					local t74
					local Core = child:FindFirstChild("Core")

					if Core then
						local Sound = Core:FindFirstChildWhichIsA("Sound", true)

						if Sound then
							t74 = {
								SoundId = tostring(Sound.SoundId):gsub("rbxassetid://", ""),
								Range = Sound.RollOffMaxDistance,
								Looped = Sound.Looped,
								Volume = Sound.Volume
							}
						end
					end

					local insert = table.insert
					local v949 = t73

					insert(v949, {
						Name = child.Name,
						Position = {
							X = child.Position.X,
							Y = child.Position.Y,
							Z = child.Position.Z
						},
						CFrame = v938(child.CFrame),
						Size = {
							X = child.Size.X,
							Y = child.Size.Y,
							Z = child.Size.Z
						},
						Attributes = attributes,
						Sound = t74,
						Color = {
							child.Color.R,
							child.Color.G,
							child.Color.B
						},
						Material = tostring(child.Material):gsub("Enum.Material.", ""),
						CanCollide = child.CanCollide,
						CastShadow = child.CastShadow,
						Transparency = child.Transparency,
						Neutral = child.Name == "SpawnLocation" and child.Neutral or nil
					})
				end
			end

			return t73
		end

		if not isfolder("Builds") then
			makefolder("Builds")
		end

		local function v950()
			local t75 = {}

			for _, v in ipairs(listfiles("Builds")) do
				if v:match("%.json$") then
					table.insert(t75, v)
				end
			end

			return t75
		end

		local u954 = false
		local u955
		local v956
		local n23 = 1
		local n24 = 1
		local n25 = 0
		local u960 = false
		local n26 = 0

		Extra:AddButton("Save Map", function()
			local v962 = v940(workspace.Logic)
			local v963 = v940(workspace.Map.Destructible.Buildable)
			local v964 = v940(workspace.Map.Core.Buildable)
			local t76 = {
				Logic = v962,
				Buildable = v963,
				CoreBuildable = v964
			}
			local v966 = #v962 + #v963 + #v964

			if v966 == 0 then
				v925("No parts found")

				return
			end

			local BindableFunction = Instance.new("BindableFunction")

			BindableFunction.OnInvoke = function(p185)
				if p185 == "Yes" then
					task.spawn(function()
						v925("Scanning parts...")

						local v968 = "Builds/Build_" .. os.time() .. ".json"

						writefile(v968, HttpService:JSONEncode(t76))
						v956:AddOption(v968)
						v925("Save complete ✔ (" .. v966 .. " parts) as " .. v968)
					end)
				end
			end
			game:GetService("StarterGui"):SetCore("SendNotification", {
				Title = "TBO",
				Text = "This Map Has " .. v966 .. " Parts Are You Sure you Want to Save it",
				Duration = 9e9,
				Callback = BindableFunction,
				Button1 = "Yes",
				Button2 = "No"
			})
		end)
		v956 = Extra:AddDropdown("Select Map File", {}, function(p186)
			u960 = true
			u954 = false
			n23 = 1
			n24 = 1
			n25 = 0
			task.wait()
			u960 = false
			u955 = p186
			v925("Selected file: " .. p186)
		end, false, "Select")

		for _, v in ipairs(v950()) do
			v956:AddOption(v)
		end

		Extra:AddToggle("Anti Build Lag", false, function(p187)
			if p187 then
				RunService:BindToRenderStep("AntiBuildLag", 0, function()
					local BuildTools = LocalPlayer.PlayerGui:FindFirstChild("BuildTools")

					if BuildTools then
						BuildTools:Destroy()
					end
				end)
			else
				RunService:UnbindFromRenderStep("AntiBuildLag")
			end
		end)
		Extra:AddToggle("Build Map", false, function(p188)
			u954 = p188

			if not p188 or u960 then
				return
			end

			n26 += 1
			t71 = {}
			t72 = {}
			v930(workspace.Logic)
			v930(workspace.Map.Destructible.Buildable)
			v930(workspace.Map.Core.Buildable)

			local v972 = n26

			task.spawn(function()
				if not u955 or not isfile(u955) then
					v925("No file selected")

					return
				end

				if not v926() then
					u954 = false
					v925("You don't have a build")

					return
				end

				local data = HttpService:JSONDecode(readfile(u955))
				local v974 = #data.Logic + #data.Buildable + #data.CoreBuildable
				local t77 = {
					{
						workspace.Logic,
						data.Logic
					},
					{
						workspace.Map.Destructible.Buildable,
						data.Buildable
					},
					{
						workspace.Map.Core.Buildable,
						data.CoreBuildable,
						true,
						false
					}
				}

				for i = n23, #t77 do
					local value, v978, v979, v980 = unpack(t77[i])

					for i2 = n24, #v978 do
						if v972 ~= n26 then
							return
						end

						while true do
							if not u954 then
								if v972 == n26 then
									task.wait()

									continue
								end

								return
							end

							break
						end

						if not v926() then
							u954 = false
							v925("You don't have a build")

							return
						end

						local v982 = v978[i2]
						local vector3 = Vector3.new(v982.Position.X, v982.Position.Y, v982.Position.Z)
						local vector32 = Vector3.new(v982.Size.X, v982.Size.Y, v982.Size.Z)
						local Buildable = v979 and workspace.Map.Destructible.Buildable or value
						local spawn = v934(Buildable, v982.Name, vector3, vector32)

						if not spawn and v982.Name == "SpawnLocation" then
							spawn = v934(Buildable, "Spawn", vector3, vector32)
						end

						if not spawn then
							BuildEvent:FireServer("Create", v982.Name == "SpawnLocation" and "Spawn" or v982.Name, vector3)

							repeat
								task.wait()

								for _, child in ipairs(Buildable:GetChildren()) do
									if child:IsA("BasePart") and (child.Position - vector3).Magnitude < 0.05 then
										spawn = child

										local v989 = v929(child.Name, child.Position, child.Size)

										t71[v989] = t71[v989] or {}
										table.insert(t71[v989], child)

										break
									end
								end
							until spawn or v972 ~= n26
						end

						if not spawn or v972 ~= n26 then
							return
						end

						table.insert(t70, {
							spawn,
							v939(v982.CFrame),
							vector32
						})

						if #t70 >= 30 then
							BuildEvent:FireServer("Move", t70)
							table.clear(t70)
						end

						if v982.Name == "SpawnLocation" then
							BuildEvent:FireServer("Neutral", { spawn }, v982.Neutral)
						end

						if v982.Attributes then
							local I = v982.Attributes.I
							local O = v982.Attributes.O

							for k, attribute in pairs(v982.Attributes) do
								local v994 = k == "DMG" and "Damage" or k

								if v994 == "Des" then
									BuildEvent:FireServer("LogicProp", { spawn }, "Destination", { v939(attribute) })
								elseif v994 == "Boost" then
									BuildEvent:FireServer("LogicProp", { spawn }, "Boost", Vector3.new(attribute.X, attribute.Y, attribute.Z))
								elseif v994 == "CD" then
									BuildEvent:FireServer("LogicProp", { spawn }, "Cooldown", tonumber(attribute))
								elseif v994 == "IMG" then
									BuildEvent:FireServer("LogicProp", { spawn }, "Image", tostring(v982.Attributes.IMG))
								elseif v994 == "Time" then
									BuildEvent:FireServer("LogicProp", { spawn }, "Delay", tostring(attribute))
								elseif v994 ~= "I" and v994 ~= "O" then
									BuildEvent:FireServer("LogicProp", { spawn }, v994, attribute)
								end
							end

							if I or O then
								BuildEvent:FireServer("Inputs", { spawn }, I or "", O or "")
							end
						end

						if v982.Sound then
							if v982.Sound.SoundId and v982.Sound.SoundId ~= "" then
								BuildEvent:FireServer("LogicProp", { spawn }, "SoundId", v982.Sound.SoundId)
							end

							if v982.Sound.Range then
								BuildEvent:FireServer("LogicProp", { spawn }, "SoundRange", tonumber(v982.Sound.Range))
							end

							if v982.Sound.Looped ~= nil then
								BuildEvent:FireServer("LogicProp", { spawn }, "SoundLoop", v982.Sound.Looped)
							end

							if v982.Sound.Volume ~= nil then
								BuildEvent:FireServer("LogicProp", { spawn }, "SoundVol", tostring(v982.Sound.Volume))
							end
						end

						BuildEvent:FireServer("Color", { spawn }, Color3.new(v982.Color[1], v982.Color[2], v982.Color[3]))
						BuildEvent:FireServer("Material", { spawn }, v982.Material)
						BuildEvent:FireServer("Transparency", { spawn }, v982.Transparency)
						BuildEvent:FireServer("Collide", { spawn }, v982.CastShadow, v982.CanCollide)

						if v980 ~= nil then
							BuildEvent:FireServer("Breakable", { spawn }, v980)
						end

						n25 += 1
						n24 = i2 + 1
						n23 = i
						v925("Building: " .. n25 .. " / " .. v974)
					end

					n24 = 1
				end

				if #t70 > 0 then
					BuildEvent:FireServer("Move", t70)
					table.clear(t70)
				end

				v925("Build complete ✔ (" .. v974 .. " parts)")
				n23 = 1
				n24 = 1
				n25 = 0
			end)
		end)
	end

	Discord:AddButton("Copy Discord invite", function()
		if setclipboard then
			setclipboard("https://discord.gg/jwYqu66bqm")
		elseif toclipboard then
			toclipboard("https://discord.gg/jwYqu66bqm")
		end

		Notify({
			Title = "TBO Discord",
			Description = "https://discord.gg/jwYqu66bqm",
			Duration = 5
		})
	end)
	Discord:AddSection("Feedback")

	do
		local s7 = ""

		commentTextbox = Discord:AddTextBox("Comment", "Leave a comments and a rate :3", function(p189)
			s7 = p189
		end, true)

		local function v996(p190, p191)
			if p191 == "" then
				warn("No comment to send!")

				return
			end

			http_request_({
				Url = "https://peeky.pythonanywhere.com/webhook/XFiNLGnfhC8M",
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/json"
				},
				Body = game:GetService("HttpService"):JSONEncode({
					content = p190 .. p191
				})
			})
			s7 = ""
		end

		Discord:AddButton("Send message as a comment/rate", function()
			v996("**Comment/Rate:** ", s7)
		end)
		Discord:AddButton("Send message as a suggestion/bug report", function()
			v996("**Suggestion/Bug Report:** ", s7)
		end)
	end

	-- BFC-BEGIN: blackflashchain.lua ported into the BFC tab (Obsidian calls go through the adapter at the top of this function)
	local function bfc_port(bfc_tab, notify)
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local TeleportService = game:GetService("TeleportService")
	local HttpService = game:GetService("HttpService")
	local UserInputService = game:GetService("UserInputService")
	local PathfindingService = game:GetService("PathfindingService")
	local Player = Players.LocalPlayer
	local Mouse = Player:GetMouse()

	local NO_DRAWING = Drawing == nil
	local Drawing = Drawing
	if NO_DRAWING then
	    Drawing = { new = function() return setmetatable({}, { __index = function() return function() end end }) end }
	end

	-- Obsidian -> TBO lib adapter: every Obsidian group/control used by blackflashchain.lua becomes a control on the BFC tab.
	-- Values live in Options/Toggles exactly like in Obsidian, so the original logic reads them unchanged.
	local Options, Toggles = {}, {}
	local Library = { Options = Options, Toggles = Toggles, UnloadFns = {}, Unloaded = false }

	function Library:Notify(info)
	    local data = type(info) == "table" and info or { Description = tostring(info) }

	    pcall(notify, {
	        Title = data.Title or "BFC",
	        Description = tostring(data.Description or ""),
	        Duration = data.Time or 3
	    })
	end

	function Library:OnUnload(fn)
	    table.insert(self.UnloadFns, fn)
	end

	function Library:Unload()
	    if self.Unloaded then
	        return
	    end

	    self.Unloaded = true

	    for _, fn in ipairs(self.UnloadFns) do
	        local ok, err = pcall(fn)

	        if not ok then
	            warn("[BFC] unload step failed: " .. tostring(err))
	        end
	    end
	end

	if getgenv().TBOUnload then
	    getgenv().TBOUnload.add(function()
	        Library:Unload()
	    end)
	end

	local creating = false
	local last_group

	local function new_group(tab, title)
	    local group = {}

	    local function header()
	        if last_group ~= group then
	            last_group = group
	            pcall(function()
	                tab:AddSection(title)
	            end)
	        end
	    end

	    local function make_keypicker(kidx, kinfo, text, toggle)
	        header()

	        local obj = { Type = "KeyPicker", Value = kinfo.Default, State = false, Clicks = {}, Sync = kinfo.SyncToggleState and true or false }
	        local keycode = Enum.KeyCode.Unknown

	        if type(kinfo.Default) == "string" then
	            local ok, kc = pcall(function()
	                return Enum.KeyCode[kinfo.Default]
	            end)

	            if ok and kc then
	                keycode = kc
	            end
	        end

	        function obj:GetState()
	            return self.State
	        end

	        function obj:OnClick(fn)
	            table.insert(self.Clicks, fn)
	        end

	        function obj:SetValue() end

	        tab:AddKeybind(kinfo.Text or text or kidx, keycode, function()
	            if Library.Unloaded then
	                return
	            end

	            if toggle and obj.Sync then
	                obj.State = not toggle.Value
	            else
	                obj.State = not obj.State
	            end

	            for _, fn in ipairs(obj.Clicks) do
	                pcall(fn, obj.State)
	            end
	        end)

	        Options[kidx] = obj

	        return obj
	    end

	    function group:AddToggle(idx, info)
	        header()
	        info = info or {}

	        local default = info.Default and true or false
	        local obj = { Type = "Toggle", Value = default, Changed = {}, Calls = 0 }

	        local function fire(v)
	            if creating then
	                return
	            end

	            v = v and true or false
	            obj.Value = v
	            obj.Calls += 1

	            if obj.KeyPicker and obj.KeyPicker.Sync then
	                obj.KeyPicker.State = v
	            end

	            if info.Callback then
	                info.Callback(v)
	            end

	            for _, fn in ipairs(obj.Changed) do
	                fn(v)
	            end
	        end

	        creating = true
	        obj.Control = tab:AddToggle(info.Text or idx, default, fire)
	        creating = false

	        function obj:SetValue(v)
	            v = v and true or false

	            if self.Value == v then
	                return
	            end

	            local before = self.Calls
	            local ok, setter = pcall(function()
	                return self.Control.SetState
	            end)

	            if ok and type(setter) == "function" then
	                pcall(setter, self.Control, v)
	            end

	            if self.Calls == before then
	                fire(v)
	            end
	        end

	        function obj:OnChanged(fn)
	            table.insert(self.Changed, fn)
	        end

	        function obj:AddColorPicker(cidx, cinfo)
	            -- colors use their defaults: no color picker widget is created
	            local c = {
	                Type = "ColorPicker",
	                Value = (cinfo and cinfo.Default) or Color3.new(1, 1, 1),
	                SetValueRGB = function(self, color)
	                    self.Value = color
	                end
	            }

	            c.SetValue = c.SetValueRGB
	            Options[cidx] = c

	            return self
	        end

	        function obj:AddKeyPicker(kidx, kinfo)
	            self.KeyPicker = make_keypicker(kidx, kinfo or {}, info.Text, self)

	            return self
	        end

	        Toggles[idx] = obj

	        return obj
	    end

	    function group:AddSlider(idx, info)
	        header()
	        info = info or {}

	        local scale = 10 ^ (info.Rounding or 0)
	        local min, max = info.Min or 0, info.Max or 100
	        local default = info.Default
	        local label = info.Text or idx

	        if default == nil then
	            default = min
	        end

	        if scale ~= 1 then
	            label = label .. " [x" .. tostring(1 / scale) .. "]"
	        end

	        local obj = { Type = "Slider", Value = default, Min = min, Max = max, Changed = {}, Calls = 0 }

	        local function fire(v)
	            obj.Value = v
	            obj.Calls += 1

	            if info.Callback then
	                info.Callback(v)
	            end

	            for _, fn in ipairs(obj.Changed) do
	                fn(v)
	            end
	        end

	        creating = true
	        obj.Control = tab:AddSlider(label, math.floor(min * scale + 0.5), math.floor(max * scale + 0.5), math.floor(default * scale + 0.5), function(raw)
	            if creating then
	                return
	            end

	            fire(raw / scale)
	        end)
	        creating = false

	        function obj:SetValue(v)
	            v = math.clamp(v, self.Min, self.Max)

	            if self.Value ~= v then
	                fire(v)
	            end
	        end

	        function obj:OnChanged(fn)
	            table.insert(self.Changed, fn)
	        end

	        Options[idx] = obj

	        return obj
	    end

	    function group:AddDropdown(idx, info)
	        header()
	        info = info or {}

	        local values = {}

	        for _, v in ipairs(info.Values or {}) do
	            values[#values + 1] = tostring(v)
	        end

	        local default_value

	        if type(info.Default) == "number" then
	            default_value = values[info.Default]
	        elseif type(info.Default) == "string" then
	            default_value = info.Default
	        end

	        local obj = { Type = "Dropdown", Values = values, Value = default_value, Changed = {}, Calls = 0 }

	        local function fire(v)
	            if creating then
	                return
	            end

	            obj.Value = v
	            obj.Calls += 1

	            if info.Callback then
	                info.Callback(v)
	            end

	            for _, fn in ipairs(obj.Changed) do
	                fn(v)
	            end
	        end

	        creating = true
	        obj.Control = tab:AddDropdown(info.Text or idx, values, fire, false, default_value)
	        creating = false

	        function obj:SetValues(list)
	            local copy = {}

	            for _, v in ipairs(list) do
	                copy[#copy + 1] = tostring(v)
	            end

	            self.Values = copy

	            local control = self.Control

	            if control then
	                pcall(function()
	                    control:Clear()
	                end)

	                for _, v in ipairs(copy) do
	                    pcall(function()
	                        control:AddOption(v)
	                    end)
	                end
	            end
	        end

	        function obj:SetValue(v)
	            if self.Value ~= v then
	                fire(v)
	            end
	        end

	        function obj:OnChanged(fn)
	            table.insert(self.Changed, fn)
	        end

	        Options[idx] = obj

	        return obj
	    end

	    function group:AddButton(a, b)
	        header()

	        local text, func, double

	        if type(a) == "table" then
	            text, func, double = a.Text, a.Func, a.DoubleClick
	        else
	            text, func = a, b
	        end

	        text = text or "Button"

	        local armed_at = -10

	        tab:AddButton(text, function()
	            if double then
	                if os.clock() - armed_at > 2 then
	                    armed_at = os.clock()
	                    Library:Notify({ Title = "BFC", Description = "Press again to confirm: " .. text, Time = 2 })

	                    return
	                end

	                armed_at = -10
	            end

	            local ok, err = pcall(func)

	            if not ok then
	                warn("[BFC] button '" .. text .. "' failed: " .. tostring(err))
	            end
	        end)

	        local chain = {}

	        function chain:AddButton(...)
	            return group:AddButton(...)
	        end

	        return chain
	    end

	    function group:AddLabel(a, b)
	        if type(b) ~= "table" then
	            -- a label that only hosts a key picker: no separate label is drawn, the key picker carries the name
	            local proxy = {}

	            function proxy:AddKeyPicker(kidx, kinfo)
	                return make_keypicker(kidx, kinfo or {}, a, nil)
	            end

	            function proxy:SetText() end

	            return proxy
	        end

	        header()

	        local text = b.Text or tostring(a)
	        local obj = { Type = "Label", Value = text }

	        obj.Control = tab:AddLabel(text)

	        function obj:SetText(t)
	            self.Value = t

	            local control = self.Control

	            if control then
	                pcall(function()
	                    control:SetText(t)
	                end)
	            end
	        end

	        return obj
	    end

	    function group:AddDivider() end

	    return group
	end

	local BFC_TABS
	do
	    local shim_tab = {}

	    function shim_tab:AddLeftGroupbox(title)
	        return new_group(bfc_tab, title)
	    end

	    function shim_tab:AddRightGroupbox(title)
	        return new_group(bfc_tab, title)
	    end

	    BFC_TABS = {
	        Main = shim_tab, Visuals = shim_tab, Lock = shim_tab,
	        Teleports = shim_tab, SideDash = shim_tab, Servers = shim_tab, UISettings = shim_tab
	    }
	end

	if NO_DRAWING then
	    Library:Notify({ Title = "BFC", Description = "Drawing API missing: ESP and lock overlays will not be visible.", Time = 6 })
	end
 




	local UI = {}
	local Logic = {
	    TIME_WINDOW = 2,
	    LastFiredTick = 0,
	    TargetAnimations = {
	        ["100962226150441"] = true,
	        ["95852624447551"] = true,
	        ["74145636023952"] = true,
	        ["123171106092050"] = true
	    },
    
	    DashAnimLeft = Instance.new("Animation"),
	    DashAnimRight = Instance.new("Animation"),
	    DashAssistState = {
	        Enabled = false,
	        CameraLock = false,
	        OnlyIfFacing = false,
	        DetectionRange = 60,
	        BehindDistance = 5,
	        FlightDuration = 0.42,
	        CurveStrength = 10,
	        ArchHeight = 3,
	        LockDuration = 0.35,
	    }, 
	    Pathfinding = {
	        Active = false,
	        Speed = 350,
	        VisualizeOn = true,
	        CurrentTween = nil,
	        VisualParts = {},
	        VisualFolder = nil,
	    },
	    TargetRemote = nil,
	    ESPObjects = {},
	    Connections = {},
	    ServerMap = {},
	    ShadowColor = Color3.fromRGB(0, 0, 0),
	    CooldownGradient = ColorSequence.new({
	        ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 255, 255)),
	        ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 177, 255))
	    }),
	    R15Bones = {
	        {"Head","UpperTorso"}, {"UpperTorso","LowerTorso"},
	        {"UpperTorso","LeftUpperArm"},  {"LeftUpperArm","LeftLowerArm"},  {"LeftLowerArm","LeftHand"},
	        {"UpperTorso","RightUpperArm"}, {"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
	        {"LowerTorso","LeftUpperLeg"},  {"LeftUpperLeg","LeftLowerLeg"},  {"LeftLowerLeg","LeftFoot"},
	        {"LowerTorso","RightUpperLeg"}, {"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
	    },
	    R6Bones = {
	        {"Head","Torso"}, {"Torso","Left Arm"}, {"Torso","Right Arm"},
	        {"Torso","Left Leg"}, {"Torso","Right Leg"},
	    },
    
	    LockSettings = {
	        ESPEnabled = false,
	        Sticky = false,
	        Method = "Camera",
	        TargetMode = "Closest",
	        TargetPart = "HumanoidRootPart",
	        Smoothness = 0,
	        SideOffset = 1.75,
        
	        MaxDistance = 500,
	        WallCheck = false,
	        ShowFOV = false,
	        FOVRadius = 200,
	        FOVFilled = false,
	        FOVTransparency = 0.8,
	        FOVSides = 60,
	        Prediction = 0,
	        SelectedPlayer = "Auto",
	        ShowTargetInfo = false,
	        LockNotification = true,
	        AutoRetarget = false,
	        TargetInfoPos = "Top",
	    },
	    LockState = {
	        Enabled = false,
	        LastTargetSearch = 0,
	        WasLockedBody = false,
	        ZoomDistance = 10,
	        CurrentLockTarget = nil,
	        CameraLocked = false,
	        OrigCamType = Enum.CameraType.Custom,
	        LockBodyGyro = nil,
	        ESPGui = nil,
        
	        FOVCircle = nil,
	        TargetInfoName = nil,
	        TargetInfoHP = nil,
	        TargetInfoDist = nil,
	        TargetInfoLine = nil,
	        LastTargetName = nil,
	    }
	}




	UI.Tabs = BFC_TABS




	UI.CombatGroup = UI.Tabs.Main:AddLeftGroupbox("Black Flash Chain", "swords")

	UI.CombatGroup:AddToggle("BlackFlashEnabled", {
	    Text = "Enable Black Flash Chain",
	    Default = false,
	    Tooltip = "Automatically target and dash behind enemies when using Divergent Fist."
	})

	UI.CombatGroup:AddToggle("SmartDashEnabled", {
	    Text = "Smart Dash",
	    Default = false,
	    Tooltip = "BFC dashes as a side arc or a back dash, but only while the dash cooldown (2s) is ready. Your own dashes count too. Do not combine with Side Dash Assist."
	})

	UI.CombatGroup:AddDropdown("SmartDashDirection", {
	    Values = {"Left", "Right", "Side (random L/R)", "Back", "Random"},
	    Default = "Random",
	    Multi = false,
	    Text = "Smart Dash Direction",
	    Tooltip = "Random picks Left, Right or Back each time the dash is ready."
	})

	UI.CombatGroup:AddToggle("CameraLockEnabled", {
	    Text = "Camera Lock During Dash",
	    Default = true,
	    Tooltip = "Forces your camera to lock onto the enemy's back while dashing."
	})

	UI.CombatGroup:AddSlider("DashDistance", {
	    Text = "Max Dash Distance",
	    Default = 15,
	    Min = 5,
	    Max = 50,
	    Rounding = 0,
	})

	UI.CombatGroup:AddSlider("FireDelay", {
	    Text = "Combo Fire Delay (s)",
	    Default = 0.25,
	    Min = 0.1,
	    Max = 1.0,
	    Rounding = 2,
	})

	UI.CombatGroup:AddSlider("DashDuration", {
	    Text = "Dash Duration (s)",
	    Default = 0.35,
	    Min = 0.1,
	    Max = 1.0,
	    Rounding = 2,
	})

	UI.CombatGroup:AddSlider("LockTime", {
	    Text = "post Dash Lock Time",
	    Default = 0.1,
	    Min = 0.0,
	    Max = 0.5,
	    Rounding = 2,
	})

	UI.CombatGroup:AddDropdown("DashEasingStyle", {
	    Values = {"Linear", "Sine", "Quad", "Cubic", "Quart", "Quint", "Expo", "Circ", "Elastic", "Back", "Bounce"},
	    Default = "Cubic",
	    Multi = false,
	    Text = "Dash Easing Style",
	    Tooltip = "Changes the momentum curve of the dash."
	})

	UI.CombatGroup:AddDropdown("DashEasingDirection", {
	    Values = {"In", "Out", "InOut"},
	    Default = "Out",
	    Multi = false,
	    Text = "Dash Easing Direction",
	    Tooltip = "In = Fast at end. Out = Fast at start. InOut = Fast in middle."
	})




	UI.ESPBoxGrp = UI.Tabs.Visuals:AddLeftGroupbox("ESP Overlays")

	UI.ESPBoxGrp:AddToggle("ESPBox", { Text = "Box ESP", Default = false })
	    :AddColorPicker("ESPBoxColor", { Default = Color3.fromRGB(255, 65, 65), Title = "Box Color" })

	UI.ESPBoxGrp:AddToggle("ESPCorner", { Text = "Corner ESP", Default = false })
	    :AddColorPicker("ESPCornerColor", { Default = Color3.fromRGB(0, 255, 255), Title = "Corner Color" })

	UI.ESPBoxGrp:AddToggle("ESPOutline", { Text = "Outline ESP", Default = false })
	    :AddColorPicker("ESPOutlineColor", { Default = Color3.fromRGB(255, 255, 255), Title = "Outline Color" })

	UI.ESPBoxGrp:AddToggle("ESPSkeleton", { Text = "Skeleton ESP", Default = false })
	    :AddColorPicker("ESPSkeletonColor", { Default = Color3.fromRGB(190, 90, 255), Title = "Skeleton Color" })

	UI.ESPBoxGrp:AddToggle("ESPHeadDot", { Text = "Head Dot", Default = false })
	    :AddColorPicker("ESPHeadDotColor", { Default = Color3.fromRGB(255, 255, 0), Title = "Head Dot Color" })

	UI.ESPBoxGrp:AddToggle("ESPTracer", { Text = "Tracer ESP", Default = false })
	    :AddColorPicker("ESPTracerColor", { Default = Color3.fromRGB(85, 255, 85), Title = "Tracer Color" })


	UI.ESPInfoGrp = UI.Tabs.Visuals:AddRightGroupbox("ESP Information")

	UI.ESPInfoGrp:AddToggle("ESPName", { Text = "Name ESP", Default = false })
	    :AddColorPicker("ESPNameColor", { Default = Color3.fromRGB(255, 255, 255), Title = "Name Color" })

	UI.ESPInfoGrp:AddToggle("ESPCharacter", { Text = "Character Moveset ESP", Default = false })
	    :AddColorPicker("ESPCharacterColor", { Default = Color3.fromRGB(180, 200, 255), Title = "Character Color" })

	UI.ESPInfoGrp:AddToggle("ESPDistance", { Text = "Distance ESP", Default = false })
	    :AddColorPicker("ESPDistanceColor", { Default = Color3.fromRGB(120, 200, 255), Title = "Distance Color" })

	UI.ESPInfoGrp:AddToggle("ESPKill", { Text = "Kill ESP", Default = false })
	    :AddColorPicker("ESPKillColor", { Default = Color3.fromRGB(255, 170, 0), Title = "Kill Color" })

	UI.ESPInfoGrp:AddToggle("ESPHPText", { Text = "HP Text", Default = false, Tooltip = "Shows actual Health values" })
	UI.ESPInfoGrp:AddToggle("ESPHPBar", { Text = "HP Bar", Default = false, Tooltip = "Shows a graphical Health bar" })

	UI.ESPInfoGrp:AddDivider()

	UI.ESPInfoGrp:AddToggle("CooldownRevealer", { Text = "Cooldown Revealer", Default = false, Tooltip = "Shows enemy moveset cooldowns, ultimate, and evasive." })





	UI.LockGroup = UI.Tabs.Lock:AddLeftGroupbox("Target Lock", "crosshair")
	UI.LockConfigGroup = UI.Tabs.Lock:AddRightGroupbox("Configuration", "settings")


	UI.LockGroup:AddToggle("EnableLock", { 
	    Text = "Enable Lock", 
	    Default = Logic.LockState.Enabled,
	    Callback = function(state) 
	        Logic.LockState.Enabled = state 
	        if Logic.LockSettings.LockNotification then
	            if state then
	                Library:Notify({ Title = "Target Lock", Description = "Lock ENABLED - searching for targets...", Time = 2 })
	            else
	                if Logic.LockState.LastTargetName then
	                    Library:Notify({ Title = "Target Lock", Description = "Unlocked from " .. tostring(Logic.LockState.LastTargetName), Time = 2 })
	                else
	                    Library:Notify({ Title = "Target Lock", Description = "Lock DISABLED", Time = 2 })
	                end
	                Logic.LockState.LastTargetName = nil
	            end
	        end
	    end 
	}):AddKeyPicker("LockKeybind", {
	    Default = "C",
	    SyncToggleState = true,
	    Mode = "Toggle",
	    Text = "Lock Keybind",
	    NoUI = false
	})

	Options.LockKeybind:OnClick(function()
	    Toggles.EnableLock:SetValue(Options.LockKeybind:GetState())
	end)

	UI.LockGroup:AddToggle("LockESP", { 
	    Text = "Lock ESP", 
	    Default = Logic.LockSettings.ESPEnabled,
	    Callback = function(state) Logic.LockSettings.ESPEnabled = state end 
	})




	UI.LockGroup:AddDivider()

	UI.LockGroup:AddDropdown("LockSpecificPlayer", {
	    Values = {"Auto"},
	    Default = 1,
	    Multi = false,
	    Text = "Target Player",
	    Searchable = true,
	    Tooltip = "Lock onto a specific player only, or Auto for normal targeting.",
	    Callback = function(val) 
	        Logic.LockSettings.SelectedPlayer = val 
        
	        if val ~= "Auto" then
	            Logic.LockState.CurrentLockTarget = nil
	            Logic.LockState.LastTargetSearch = 0
	        end
	    end
	})

	UI.LockGroup:AddButton({
	    Text = "Refresh Player List",
	    Func = function()
	        local vals = {"Auto"}
	        local charsFolder = workspace:FindFirstChild("Characters")
        
        
	        for _, p in ipairs(Players:GetPlayers()) do
	            if p ~= Player then
	                table.insert(vals, p.Name)
	            end
	        end
        
        
	        if charsFolder then
	            for _, model in ipairs(charsFolder:GetChildren()) do
	                if model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
	                    local hum = model:FindFirstChildOfClass("Humanoid")
	                    if hum and hum.Health > 0 then
	                        local npcName = "[NPC] " .. model.Name
	                        if not table.find(vals, npcName) then
	                            table.insert(vals, npcName)
	                        end
	                    end
	                end
	            end
	        end
        
	        Options.LockSpecificPlayer:SetValues(vals)
	        if not table.find(vals, Logic.LockSettings.SelectedPlayer) then
	            Logic.LockSettings.SelectedPlayer = "Auto"
	            Options.LockSpecificPlayer:SetValue("Auto")
	        end
	        Library:Notify({ Title = "Target Lock", Description = "Player list refreshed! Found " .. (#vals - 1) .. " targets.", Time = 2 })
	    end,
	    Tooltip = "Refresh the list of available players and NPCs",
	})


	UI.LockGroup:AddToggle("LockWallCheck", {
	    Text = "Wall Check",
	    Default = false,
	    Tooltip = "Won't lock onto targets behind walls/obstacles.",
	    Callback = function(state) Logic.LockSettings.WallCheck = state end
	})


	UI.LockGroup:AddToggle("LockAutoRetarget", {
	    Text = "Auto Retarget",
	    Default = false,
	    Tooltip = "Automatically find a new target when current one dies (different from Sticky).",
	    Callback = function(state) Logic.LockSettings.AutoRetarget = state end
	})


	UI.LockGroup:AddToggle("LockNotification", {
	    Text = "Lock Notifications",
	    Default = true,
	    Tooltip = "Show notifications when locking/unlocking targets.",
	    Callback = function(state) Logic.LockSettings.LockNotification = state end
	})


	UI.LockConfigGroup:AddDropdown("LockMethod", {
	    Values = {"Camera", "Body"},
	    Default = 1,
	    Multi = false,
	    Text = "Method",
	    Callback = function(val) Logic.LockSettings.Method = val end
	})

	UI.LockConfigGroup:AddDropdown("LockTargetMode", {
	    Values = {"Closest", "Closest to Mouse"},
	    Default = 1,
	    Multi = false,
	    Text = "Target Mode",
	    Callback = function(val) Logic.LockSettings.TargetMode = val end
	})

	UI.LockConfigGroup:AddDropdown("LockTargetPart", {
	    Values = {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"},
	    Default = 2,
	    Multi = false,
	    Text = "Target Part",
	    Callback = function(val) Logic.LockSettings.TargetPart = val end
	})

	UI.LockConfigGroup:AddSlider("LockSmoothness", {
	    Text = "Smoothness",
	    Default = 0,
	    Min = 0,
	    Max = 20,
	    Rounding = 1,
	    Callback = function(val) Logic.LockSettings.Smoothness = val end
	})

	UI.LockConfigGroup:AddSlider("LockSideOffset", {
	    Text = "Camera Side Offset",
	    Default = 1.75,
	    Min = -8,
	    Max = 8,
	    Rounding = 2,
	    Callback = function(val) Logic.LockSettings.SideOffset = val end
	})


	UI.LockConfigGroup:AddDivider()

	UI.LockConfigGroup:AddSlider("LockMaxDistance", {
	    Text = "Max Lock Distance",
	    Default = 500,
	    Min = 10,
	    Max = 2000,
	    Rounding = 0,
	    Tooltip = "Maximum distance to lock onto a target (studs).",
	    Callback = function(val) Logic.LockSettings.MaxDistance = val end
	})


	UI.LockConfigGroup:AddSlider("LockPrediction", {
	    Text = "Prediction",
	    Default = 0,
	    Min = 0,
	    Max = 1,
	    Rounding = 2,
	    Tooltip = "Predicts target movement for smoother tracking. 0 = off.",
	    Callback = function(val) Logic.LockSettings.Prediction = val end
	})




	UI.DashGroup = UI.Tabs.SideDash:AddLeftGroupbox("Side Dash Settings", "move")
	UI.DashConfigGroup = UI.Tabs.SideDash:AddRightGroupbox("Arc Modifiers", "settings")

	UI.DashGroup:AddToggle("EnableDashAssist", {
	    Text = "Enable Side Dash Assist",
	    Default = Logic.DashAssistState.Enabled,
	    Callback = function(val) Logic.DashAssistState.Enabled = val end
	})

	UI.DashGroup:AddToggle("DashCameraLock", {
	    Text = "Lock Camera On Enemy",
	    Default = Logic.DashAssistState.CameraLock,
	    Callback = function(val) Logic.DashAssistState.CameraLock = val end
	})

	UI.DashGroup:AddToggle("DashOnlyIfFacing", {
	    Text = "Dash Only If Facing Front",
	    Default = Logic.DashAssistState.OnlyIfFacing,
	    Callback = function(val) Logic.DashAssistState.OnlyIfFacing = val end
	})

	UI.DashGroup:AddLabel("Dash Keybind"):AddKeyPicker("DashAssistKeybind", {
	    Default = "J",
	    SyncToggleState = false,
	    Mode = "Toggle",
	    Text = "Dash Keybind",
	    NoUI = false
	})

	UI.DashGroup:AddSlider("DashDetectionRange", {
	    Text = "Detection Range",
	    Default = 15, Min = 1, Max = 50, Rounding = 0,
	    Callback = function(val) Logic.DashAssistState.DetectionRange = val end
	})

	UI.DashGroup:AddSlider("DashBehindDistance", {
	    Text = "Behind Distance",
	    Default = 5, Min = 1, Max = 15, Rounding = 1,
	    Callback = function(val) Logic.DashAssistState.BehindDistance = val end
	})

	UI.DashGroup:AddSlider("DashFlightDuration", {
	    Text = "Flight Duration",
	    Default = 0.42, Min = 0.1, Max = 1, Rounding = 2,
	    Callback = function(val) Logic.DashAssistState.FlightDuration = val end
	})

	UI.DashConfigGroup:AddSlider("DashCurveStrength", {
	    Text = "Curve Strength",
	    Default = 10, Min = 0, Max = 25, Rounding = 1,
	    Callback = function(val) Logic.DashAssistState.CurveStrength = val end
	})

	UI.DashConfigGroup:AddSlider("DashArchHeight", {
	    Text = "Arch Height",
	    Default = 3, Min = 0, Max = 10, Rounding = 1,
	    Callback = function(val) Logic.DashAssistState.ArchHeight = val end
	})

	UI.DashConfigGroup:AddSlider("DashLockDuration", {
	    Text = "Lock Duration",
	    Default = 0.35, Min = 0.1, Max = 1.5, Rounding = 2,
	    Callback = function(val) Logic.DashAssistState.LockDuration = val end
	})




	local TeleportLocations = {
	    ["Under the Map"]      = Vector3.new(-20.23, -61.53, -146.34),
	    ["Unlicensed Studios"] = Vector3.new(196.86, 23.58, -37.27),
	    ["Towers"]             = Vector3.new(25.35, 183.08, 110.77),
	    ["Train Button"]       = Vector3.new(182.21, -9.33, 562.54),
	    ["Bowling"]            = Vector3.new(267.60, -59.89, -255.06),
	    ["Restaurant"]         = Vector3.new(-43.24, 23.63, -83.07),
	    ["Storage House"]      = Vector3.new(195.69, 23.58, 151.44),
	    ["Sewers 1"]           = Vector3.new(-148.14, -31.48, -127.22),
	    ["Train Station"]      = Vector3.new(185.27, -9.69, -97.17),
	    ["Sewers 2"]           = Vector3.new(60.84, -10.58, 167.47),
	    ["Shenanigans Mall"]   = Vector3.new(155.66, -26.38, -254.85),
	    ["Rhythm Game"]        = Vector3.new(12.23, -30.21, -315.03),
	    ["Piano"]              = Vector3.new(-86.38, 26.65, -252.48),
	    ["Convenience Store"]  = Vector3.new(-247.51, 26.96, -116.64),
	    ["Court"]              = Vector3.new(124.48, 23.78, -247.06),
	    ["Graveyard"]          = Vector3.new(228.55, 23.68, -130.48),
	    ["Train Station Exit"] = Vector3.new(1.52, 24.72, 396.06),
	    ["Tze's"]              = Vector3.new(-55.30, 23.62, 245.42),
	    ["Jail"]               = Vector3.new(-243.84, 23.58, 126.97),
	}

	local LocationNames = {}
	for k, _ in pairs(TeleportLocations) do table.insert(LocationNames, k) end
	table.sort(LocationNames)

	_G.MiscState = _G.MiscState or {}
	local Invisibility = { Connections = {} }

	function Invisibility.toggle(state, silent)
	    local char = Player.Character
	    if not char then return end
	    local hum = char:FindFirstChildOfClass("Humanoid")
	    local hrp = char:FindFirstChild("HumanoidRootPart")
	    local animator = hum and hum:FindFirstChildOfClass("Animator")
	    if not (hum and hrp and animator) then return end
	    local Camera = workspace.CurrentCamera

	    if state then
	        _G.MiscState.IsInvisible = true
	        if not silent then
	            hum.AutoRotate = false
	            hrp.Anchored = true
	        end

	        Invisibility.Connections["InvisNoclip"] = RunService.Stepped:Connect(function()
	            if not _G.MiscState.IsInvisible then return end
	            for _, part in ipairs(char:GetDescendants()) do
	                if part:IsA("BasePart") then part.CanCollide = false end
	            end
	        end)

	        _G.MiscState.InvisibleFakeTorso = Instance.new("Part")
	        _G.MiscState.InvisibleFakeTorso.Name = "FakeTorso"
	        _G.MiscState.InvisibleFakeTorso.Size = Vector3.new(2,2,1)
	        _G.MiscState.InvisibleFakeTorso.Transparency = 1
	        _G.MiscState.InvisibleFakeTorso.CanCollide = false
	        _G.MiscState.InvisibleFakeTorso.Anchored = true
	        _G.MiscState.InvisibleFakeTorso.Parent = workspace
	        Camera.CameraType = Enum.CameraType.Custom
	        Camera.CameraSubject = _G.MiscState.InvisibleFakeTorso

	        if not silent then
	            RunService:BindToRenderStep("MeditationFocus", Enum.RenderPriority.Camera.Value - 1, function()
	                if not _G.MiscState.IsInvisible or not hrp or not hrp.Parent or not _G.MiscState.InvisibleFakeTorso then return end
	                local camCF = Camera.CFrame
	                local lookDir = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
	                if lookDir.Magnitude > 0.001 then
	                    hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + lookDir.Unit)
	                end
	                _G.MiscState.InvisibleFakeTorso.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 1.5, 0))
	            end)
	        end

	        pcall(function()
	            local animObj = ReplicatedStorage.Modules.MVP.Meditation.Character
	            _G.MiscState.InvisibleTrack = animator:LoadAnimation(animObj)
	            _G.MiscState.InvisibleTrack.Priority = Enum.AnimationPriority.Action4
	            _G.MiscState.InvisibleTrack:Play()
	            task.wait(0.1)
	            _G.MiscState.InvisibleTrack.TimePosition = 0.1
	            _G.MiscState.InvisibleTrack:AdjustSpeed(0)

	            for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
	                if t ~= _G.MiscState.InvisibleTrack then t:Stop(0) end
	            end

	            Invisibility.Connections["InvisAnim"] = animator.AnimationPlayed:Connect(function(newTrack)
	                if newTrack ~= _G.MiscState.InvisibleTrack then newTrack:Stop(0) end
	            end)
	        end)
	        Library:Notify({ Title = "Invisibility", Description = "Invisibility Enabled", Time = 2 })
	    else
	        _G.MiscState.IsInvisible = false
        
	        if Invisibility.Connections["InvisNoclip"] then 
	            Invisibility.Connections["InvisNoclip"]:Disconnect() 
	            Invisibility.Connections["InvisNoclip"] = nil 
	        end
	        if Invisibility.Connections["InvisAnim"] then 
	            Invisibility.Connections["InvisAnim"]:Disconnect() 
	            Invisibility.Connections["InvisAnim"] = nil 
	        end
	        pcall(function() RunService:UnbindFromRenderStep("MeditationFocus") end)

	        if char and char.Parent then
	            for _, part in ipairs(char:GetDescendants()) do
	                if part:IsA("BasePart") then part.CanCollide = true end
	            end
	        end
	        if hrp and hrp.Parent then hrp.Anchored = false end
	        if hum and hum.Parent then hum.AutoRotate = true; Camera.CameraSubject = hum end
	        if _G.MiscState.InvisibleFakeTorso then 
	            _G.MiscState.InvisibleFakeTorso:Destroy() 
	            _G.MiscState.InvisibleFakeTorso = nil 
	        end
	        if _G.MiscState.InvisibleTrack then
	            pcall(function() _G.MiscState.InvisibleTrack:Stop(0) end)
	            pcall(function() _G.MiscState.InvisibleTrack:Destroy() end)
	            _G.MiscState.InvisibleTrack = nil
	        end
	        Library:Notify({ Title = "Invisibility", Description = "Invisibility Disabled", Time = 2 })
	    end
	end

	local function getWaypointSpacing(speed)
	    if speed <= 30 then return 4
	    elseif speed <= 100 then return 6
	    elseif speed <= 300 then return 10
	    elseif speed <= 600 then return 16
	    else return 24 end
	end

	local function clearPathVisualization()
	    for _, p in ipairs(Logic.Pathfinding.VisualParts) do pcall(function() p:Destroy() end) end
	    Logic.Pathfinding.VisualParts = {}
	    if Logic.Pathfinding.VisualFolder and Logic.Pathfinding.VisualFolder.Parent then
	        Logic.Pathfinding.VisualFolder:Destroy()
	    end
	    Logic.Pathfinding.VisualFolder = nil
	end

	local function visualizePath(waypoints)
	    clearPathVisualization()
	    if not Logic.Pathfinding.VisualizeOn then return end

	    local folder = Instance.new("Folder")
	    folder.Name = "PathVisuals"
	    folder.Parent = workspace
	    Logic.Pathfinding.VisualFolder = folder

	    for i, wp in ipairs(waypoints) do
	        local isJump = (wp.Action == Enum.PathWaypointAction.Jump)
	        local node = Instance.new("Part")
	        node.Shape = Enum.PartType.Ball
	        node.Size = isJump and Vector3.new(1.4, 1.4, 1.4) or Vector3.new(0.9, 0.9, 0.9)
	        node.Position = wp.Position
	        node.Anchored = true
	        node.CanCollide = false
	        node.Material = Enum.Material.Neon
	        node.Transparency = 0.25
	        node.Color = isJump and Color3.fromRGB(255, 180, 30) or Color3.fromRGB(30, 180, 255)
	        node.Parent = folder
	        table.insert(Logic.Pathfinding.VisualParts, node)

	        if i > 1 then
	            local prevPos = waypoints[i - 1].Position
	            local currPos = wp.Position
	            local mid = (prevPos + currPos) / 2
	            local dist = (currPos - prevPos).Magnitude
	            local line = Instance.new("Part")
	            line.Anchored = true
	            line.CanCollide = false
	            line.Material = Enum.Material.Neon
	            line.Color = Color3.fromRGB(50, 100, 255)
	            line.Transparency = 0.55
	            line.Size = Vector3.new(0.22, 0.22, dist)
	            line.CFrame = CFrame.lookAt(mid, currPos)
	            line.Parent = folder
	            table.insert(Logic.Pathfinding.VisualParts, line)
	        end
	    end
	end

	local function batchWaypoints(waypoints, minSegmentLength)
	    local batched = {}
	    local lastAdded = waypoints[1]
	    table.insert(batched, waypoints[1])
	    for i = 2, #waypoints do
	        local wp = waypoints[i]
	        local isJump = (wp.Action == Enum.PathWaypointAction.Jump)
	        local isLast = (i == #waypoints)
	        local distFromLast = (wp.Position - lastAdded.Position).Magnitude
	        if isJump or isLast or distFromLast >= minSegmentLength then
	            table.insert(batched, wp)
	            lastAdded = wp
	        end
	    end
	    return batched
	end

	local function tweenToPosition(hrp, targetPos, speed)
	    local distance = (hrp.Position - targetPos).Magnitude
	    if distance < 0.5 then return true end
	    local duration = math.max(distance / speed, 0.001)

	    local direction = (targetPos - hrp.Position)
	    local flatDir = Vector3.new(direction.X, 0, direction.Z)
	    local targetCF = flatDir.Magnitude > 0.1 and CFrame.new(targetPos, targetPos + flatDir.Unit) or CFrame.new(targetPos) * hrp.CFrame.Rotation

	    local tween = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = targetCF })
	    Logic.Pathfinding.CurrentTween = tween
	    tween:Play()

	    local done = false
	    local conn
	    conn = tween.Completed:Connect(function()
	        done = true
	        if conn then conn:Disconnect() end
	    end)

	    while not done and Logic.Pathfinding.Active do RunService.Heartbeat:Wait() end
	    if not done and Logic.Pathfinding.CurrentTween == tween then tween:Cancel() end
	    return done and Logic.Pathfinding.Active
	end

	local function stepToPosition(hrp, targetPos, speed)
	    local startPos = hrp.Position
	    local direction = (targetPos - startPos)
	    local distance = direction.Magnitude
	    if distance < 0.5 then return true end

	    local dirUnit = direction.Unit
	    local flatDir = Vector3.new(dirUnit.X, 0, dirUnit.Z)
	    local lookCF = flatDir.Magnitude > 0.01 and CFrame.lookAt(Vector3.zero, flatDir) or CFrame.new()

	    local traveled = 0
	    while traveled < distance and Logic.Pathfinding.Active do
	        local dt = RunService.Heartbeat:Wait()
	        local step = speed * dt
	        traveled = math.min(traveled + step, distance)
	        hrp.CFrame = CFrame.new(startPos + dirUnit * traveled) * lookCF.Rotation
	    end
	    return traveled >= distance and Logic.Pathfinding.Active
	end

	local function stopPathfinding()
	    Logic.Pathfinding.Active = false
	    if _G.MiscState and _G.MiscState.IsInvisible then Invisibility.toggle(false, false) end
	    if Logic.Pathfinding.CurrentTween then pcall(function() Logic.Pathfinding.CurrentTween:Cancel() end) end
    
	    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
	    if hrp then hrp.Anchored = false end
	    local hum = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
	    if hum then hum.PlatformStand = false end
    
	    clearPathVisualization()
	end

	local function startPathfinding(targetPos)
	    if Logic.Pathfinding.Active then stopPathfinding(); task.wait(0.15) end
	    Logic.Pathfinding.Active = true

	    task.spawn(function()
	        while Logic.Pathfinding.Active do
	            local speed = Logic.Pathfinding.Speed
	            local agentParams = { AgentRadius = 3, AgentHeight = 6, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = getWaypointSpacing(speed) }
	            local path = PathfindingService:CreatePath(agentParams)

	            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
	            local humanoid = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
	            if not hrp or not humanoid then task.wait(1) continue end

	            if (hrp.Position - targetPos).Magnitude < 6 then
	                Library:Notify({ Title = "Teleport", Description = "Destination reached!", Time = 3 })
	                stopPathfinding()
	                break
	            end

	            local ok, _ = pcall(function() path:ComputeAsync(hrp.Position, targetPos) end)
	            if not ok or path.Status == Enum.PathStatus.NoPath then
	                Library:Notify({ Title = "Teleport", Description = "No path found! Retrying...", Time = 2 })
	                task.wait(1.5)
	                continue
	            end

	            local batchedWP = batchWaypoints(path:GetWaypoints(), math.max(speed * 0.05, 2))
	            visualizePath(path:GetWaypoints())

	            local pathBlocked = false
	            local blockedConn = path.Blocked:Connect(function() pathBlocked = true end)

	            hrp.Anchored = true
	            humanoid.PlatformStand = true

	            local completed = true
	            for i = 2, #batchedWP do
	                if not Logic.Pathfinding.Active or pathBlocked then completed = false break end
                
	                local success
	                if Logic.Pathfinding.Speed > 500 then
	                    success = stepToPosition(hrp, batchedWP[i].Position, Logic.Pathfinding.Speed)
	                else
	                    success = tweenToPosition(hrp, batchedWP[i].Position, Logic.Pathfinding.Speed)
	                end

	                if not success then completed = false break end
	            end

	            if blockedConn then blockedConn:Disconnect() end

	            if completed and Logic.Pathfinding.Active then
	                Library:Notify({ Title = "Teleport", Description = "Destination reached!", Time = 3 })
	                stopPathfinding()
	                break
	            end
	            task.wait(0.3)
	        end
	    end)
	end




	UI.TeleportGroup = UI.Tabs.Teleports:AddLeftGroupbox("Auto Teleport Settings", "map")

	UI.TeleportGroup:AddDropdown("TeleportDestination", {
	    Values = LocationNames,
	    Default = 1,
	    Multi = false,
	    Text = "Destination",
	    Searchable = true,
	})

	UI.TeleportGroup:AddDropdown("TeleportMode", {
	    Values = {"Tween", "Tween + Invis"},
	    Default = 1,
	    Multi = false,
	    Text = "Teleport Method",
	})

	UI.TeleportGroup:AddSlider("TeleportSpeed", {
	    Text = "Teleport Speed (Studs/s)",
	    Default = 350, Min = 30, Max = 1500, Rounding = 0,
	    Callback = function(val) Logic.Pathfinding.Speed = val end
	})

	UI.TeleportGroup:AddToggle("TeleportVisualize", {
	    Text = "Show Path Visualization",
	    Default = true,
	    Callback = function(val) Logic.Pathfinding.VisualizeOn = val end
	})

	UI.TeleportGroup:AddDivider()

	UI.TeleportGroup:AddButton({
	    Text = "Start Teleport",
	    Func = function()
	        local destName = Options.TeleportDestination.Value
	        local destPos = TeleportLocations[destName]
	        if destPos then
	            if Options.TeleportMode.Value == "Tween + Invis" then Invisibility.toggle(true, false) end
	            Library:Notify({ Title = "Teleport", Description = "Pathfinding to " .. destName .. "...", Time = 2 })
	            startPathfinding(destPos)
	        end
	    end
	})

	UI.TeleportGroup:AddButton({
	    Text = "Stop Teleport",
	    Func = function()
	        stopPathfinding()
	        Library:Notify({ Title = "Teleport", Description = "Teleport manually stopped.", Time = 2 })
	    end
	})






	task.spawn(function()
	    local circle = Drawing.new("Circle")
	    circle.Visible = false
	    circle.Thickness = 1.5
	    circle.NumSides = 60
	    circle.Filled = false
	    circle.Transparency = 0.2
	    circle.Color = Color3.fromRGB(255, 255, 255)
	    circle.Radius = 200
	    Logic.LockState.FOVCircle = circle
	end)


	task.spawn(function()
	    local nameText = Drawing.new("Text")
	    nameText.Visible = false
	    nameText.Size = 18
	    nameText.Center = true
	    nameText.Outline = true
	    nameText.OutlineColor = Color3.new(0, 0, 0)
	    nameText.Font = 2
	    nameText.Color = Color3.fromRGB(255, 255, 255)
	    Logic.LockState.TargetInfoName = nameText

	    local hpText = Drawing.new("Text")
	    hpText.Visible = false
	    hpText.Size = 15
	    hpText.Center = true
	    hpText.Outline = true
	    hpText.OutlineColor = Color3.new(0, 0, 0)
	    hpText.Font = 2
	    Logic.LockState.TargetInfoHP = hpText

	    local distText = Drawing.new("Text")
	    distText.Visible = false
	    distText.Size = 14
	    distText.Center = true
	    distText.Outline = true
	    distText.OutlineColor = Color3.new(0, 0, 0)
	    distText.Font = 2
	    Logic.LockState.TargetInfoDist = distText
    
	    local sepLine = Drawing.new("Line")
	    sepLine.Visible = false
	    sepLine.Thickness = 1
	    sepLine.Color = Color3.fromRGB(255, 255, 255)
	    sepLine.Transparency = 0.5
	    Logic.LockState.TargetInfoLine = sepLine
	end)


	task.spawn(function()
	    if Logic.LockState.ESPGui then pcall(function() Logic.LockState.ESPGui:Destroy() end) end

	    local lockEspGui = Instance.new("BillboardGui")
	    lockEspGui.Name = "RazorbillLockESP"
	    lockEspGui.Size = UDim2.new(0, 150, 0, 150)
	    lockEspGui.AlwaysOnTop = true
	    lockEspGui.LightInfluence = 0
	    lockEspGui.Enabled = false 
	    lockEspGui.Adornee = nil

	    local mainImg = Instance.new("ImageLabel")
	    mainImg.Name = "Main"
	    mainImg.BackgroundTransparency = 1
	    mainImg.Image = "rbxassetid://119160428107030"
	    mainImg.Size = UDim2.new(0, 110, 0, 110)
	    mainImg.Position = UDim2.new(0.5, 0, 0.5, 0)
	    mainImg.AnchorPoint = Vector2.new(0.5, 0.5)
	    mainImg.Parent = lockEspGui

	    local markerImg = Instance.new("ImageLabel")
	    markerImg.Name = "Marker"
	    markerImg.BackgroundTransparency = 1
	    markerImg.Image = "rbxassetid://85142373343991"
	    markerImg.Size = UDim2.new(0, 25, 0, 15) 
	    markerImg.Position = UDim2.new(0.5, 0, -0.05, 0) 
	    markerImg.AnchorPoint = Vector2.new(0.5, 0.5)
	    markerImg.Parent = lockEspGui

	    pcall(function()
	        local coreGui = game:GetService("CoreGui")
	        if coreGui then lockEspGui.Parent = coreGui else lockEspGui.Parent = Player:WaitForChild("PlayerGui") end
	    end)
	    if not lockEspGui.Parent then lockEspGui.Parent = Player:WaitForChild("PlayerGui") end

	    Logic.LockState.ESPGui = lockEspGui
	end)


	local function refreshPlayerDropdown()
	    local vals = {"Auto"}
	    local charsFolder = workspace:FindFirstChild("Characters")
    
	    for _, p in ipairs(Players:GetPlayers()) do
	        if p ~= Player then
	            table.insert(vals, p.Name)
	        end
	    end
    
	    if charsFolder then
	        for _, model in ipairs(charsFolder:GetChildren()) do
	            if model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
	                local hum = model:FindFirstChildOfClass("Humanoid")
	                if hum and hum.Health > 0 then
	                    local npcName = "[NPC] " .. model.Name
	                    if not table.find(vals, npcName) then
	                        table.insert(vals, npcName)
	                    end
	                end
	            end
	        end
	    end
    
	    pcall(function()
	        Options.LockSpecificPlayer:SetValues(vals)
	        if not table.find(vals, Logic.LockSettings.SelectedPlayer) then
	            Logic.LockSettings.SelectedPlayer = "Auto"
	            Options.LockSpecificPlayer:SetValue("Auto")
	        end
	    end)
	end


	Logic.Connections.PlayerAdded = Players.PlayerAdded:Connect(function()
	    task.wait(1)
	    refreshPlayerDropdown()
	end)

	Logic.Connections.PlayerRemoving = Players.PlayerRemoving:Connect(function(plr)
	    task.wait(0.5)
	    refreshPlayerDropdown()
    
	    if Logic.LockState.CurrentLockTarget then
	        local targetPlayer = Players:GetPlayerFromCharacter(Logic.LockState.CurrentLockTarget)
	        if targetPlayer == plr then
	            Logic.LockState.CurrentLockTarget = nil
	            Logic.LockState.LastTargetName = nil
	            if Logic.LockSettings.LockNotification then
	                Library:Notify({ Title = "Target Lock", Description = plr.Name .. " left the game. Target lost.", Time = 3 })
	            end
	        end
	    end
	end)


	task.spawn(function()
	    task.wait(1)
	    refreshPlayerDropdown()
	end)


	local function getLockTarget()
	    if tick() - Logic.LockState.LastTargetSearch < 0.5 then return nil end
	    Logic.LockState.LastTargetSearch = tick()

	    local char = Player.Character
	    if not char then return nil end
	    local root = char:FindFirstChild("HumanoidRootPart")
	    if not root then return nil end

    
	    if Logic.LockSettings.SelectedPlayer ~= "Auto" then
	        local selectedName = Logic.LockSettings.SelectedPlayer
	        local isNPC = string.sub(selectedName, 1, 6) == "[NPC] "
        
	        if isNPC then
	            local npcName = string.sub(selectedName, 7)
	            local charsFolder = workspace:FindFirstChild("Characters")
	            if charsFolder then
	                for _, model in ipairs(charsFolder:GetChildren()) do
	                    if model.Name == npcName and model:IsA("Model") then
	                        local tHum = model:FindFirstChildOfClass("Humanoid")
	                        local tRoot = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
	                        if tHum and tHum.Health > 0 and tRoot then
	                            local dist = (root.Position - tRoot.Position).Magnitude
	                            if dist <= Logic.LockSettings.MaxDistance then
                                
	                                if Logic.LockSettings.WallCheck then
	                                    local rayParams = RaycastParams.new()
	                                    rayParams.FilterDescendantsInstances = {char, model}
	                                    rayParams.FilterType = Enum.RaycastFilterType.Exclude
	                                    local ray = workspace:Raycast(root.Position, (tRoot.Position - root.Position).Unit * dist, rayParams)
	                                    if ray then return nil end
	                                end
	                                return model
	                            end
	                        end
	                    end
	                end
	            end
	            return nil
	        else
	            local targetPlayer = Players:FindFirstChild(selectedName)
	            if targetPlayer and targetPlayer.Character then
	                local tChar = targetPlayer.Character
	                local tHum = tChar:FindFirstChildOfClass("Humanoid")
	                local tRoot = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso")
	                if tHum and tHum.Health > 0 and tRoot and tChar ~= char then
	                    local dist = (root.Position - tRoot.Position).Magnitude
	                    if dist <= Logic.LockSettings.MaxDistance then
                        
	                        if Logic.LockSettings.WallCheck then
	                            local rayParams = RaycastParams.new()
	                            rayParams.FilterDescendantsInstances = {char, tChar}
	                            rayParams.FilterType = Enum.RaycastFilterType.Exclude
	                            local ray = workspace:Raycast(root.Position, (tRoot.Position - root.Position).Unit * dist, rayParams)
	                            if ray then return nil end
	                        end
	                        return tChar
	                    end
	                end
	            end
	            return nil
	        end
	    end

    
	    local best, shortest = nil, math.huge
	    local charsFolder = workspace:FindFirstChild("Characters")
	    local entities = charsFolder and charsFolder:GetChildren() or {}
	    if #entities == 0 then
	        for _, p in ipairs(Players:GetPlayers()) do
	            if p.Character then table.insert(entities, p.Character) end
	        end
	    end

	    local Camera = workspace.CurrentCamera

	    for _, tChar in ipairs(entities) do
	        if tChar:IsA("Model") and tChar ~= char then
	            local tHum = tChar:FindFirstChildOfClass("Humanoid")
	            local tRoot = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso")

	            if tHum and tHum.Health > 0 and tRoot then
	                local worldDist = (root.Position - tRoot.Position).Magnitude
                
                
	                if worldDist > Logic.LockSettings.MaxDistance then continue end
                
                
	                if Logic.LockSettings.WallCheck then
	                    local rayParams = RaycastParams.new()
	                    rayParams.FilterDescendantsInstances = {char, tChar}
	                    rayParams.FilterType = Enum.RaycastFilterType.Exclude
	                    local ray = workspace:Raycast(root.Position, (tRoot.Position - root.Position).Unit * worldDist, rayParams)
	                    if ray then continue end
	                end

	                if Logic.LockSettings.TargetMode == "Closest" then
	                    if worldDist < shortest then shortest = worldDist; best = tChar end
	                else
	                    local pos, onScreen = Camera:WorldToViewportPoint(tRoot.Position)
	                    if onScreen then
	                        local d = (Vector2.new(Mouse.X, Mouse.Y) - Vector2.new(pos.X, pos.Y)).Magnitude
                        
	                        if Logic.LockSettings.ShowFOV and Logic.LockSettings.FOVRadius > 0 then
	                            if d > Logic.LockSettings.FOVRadius then continue end
	                        end
	                        if d < shortest then shortest = d; best = tChar end
	                    end
	                end
	            end
	        end
	    end
	    return best
	end


	Logic.Connections.LockZoom = UserInputService.InputChanged:Connect(function(input)
	    if input.UserInputType == Enum.UserInputType.MouseWheel and Logic.LockState.CameraLocked then
	        Logic.LockState.ZoomDistance = math.clamp(Logic.LockState.ZoomDistance - (input.Position.Z * 2), 4, 50)
	    end
	end)


	local function hideTargetInfoHUD()
	    if Logic.LockState.TargetInfoName then Logic.LockState.TargetInfoName.Visible = false end
	    if Logic.LockState.TargetInfoHP then Logic.LockState.TargetInfoHP.Visible = false end
	    if Logic.LockState.TargetInfoDist then Logic.LockState.TargetInfoDist.Visible = false end
	    if Logic.LockState.TargetInfoLine then Logic.LockState.TargetInfoLine.Visible = false end
	end


	local function hideFOVCircle()
	    if Logic.LockState.FOVCircle then Logic.LockState.FOVCircle.Visible = false end
	end


	RunService:BindToRenderStep("RazorbillTargetLock", Enum.RenderPriority.Camera.Value + 5, function(dt)
	    local Camera = workspace.CurrentCamera
	    local char = Player.Character
	    local hum  = char and char:FindFirstChildOfClass("Humanoid")
	    local root = char and char:FindFirstChild("HumanoidRootPart")
    
	    local isAlive = (hum and hum.Health > 0 and root)

    
	    if Logic.LockState.FOVCircle then
	        if Logic.LockSettings.ShowFOV and Logic.LockState.Enabled then
	            Logic.LockState.FOVCircle.Position = Vector2.new(Mouse.X, Mouse.Y)
	            Logic.LockState.FOVCircle.Radius = Logic.LockSettings.FOVRadius
	            Logic.LockState.FOVCircle.Color = Options.FOVColor and Options.FOVColor.Value or Color3.fromRGB(255, 255, 255)
	            Logic.LockState.FOVCircle.Filled = Logic.LockSettings.FOVFilled
	            Logic.LockState.FOVCircle.Transparency = 1 - Logic.LockSettings.FOVTransparency
	            Logic.LockState.FOVCircle.NumSides = Logic.LockSettings.FOVSides
	            Logic.LockState.FOVCircle.Visible = true
	        else
	            Logic.LockState.FOVCircle.Visible = false
	        end
	    end

    
	    if not Logic.LockState.Enabled or not isAlive then
	        if Logic.LockState.ESPGui then 
	            Logic.LockState.ESPGui.Adornee = nil 
	            Logic.LockState.ESPGui.Enabled = false 
	        end
        
	        if Logic.LockState.CameraLocked then
	            Camera.CameraType = Enum.CameraType.Custom
	            if hum then Camera.CameraSubject = hum end
	            Logic.LockState.CameraLocked = false
	        end

	        if Logic.LockState.WasLockedBody then
	            if hum then hum.AutoRotate = true end
	            if Logic.LockState.LockBodyGyro then Logic.LockState.LockBodyGyro:Destroy(); Logic.LockState.LockBodyGyro = nil end
	            Logic.LockState.WasLockedBody = false
	        end
        
	        if not Logic.LockState.Enabled then
	            Logic.LockState.CurrentLockTarget = nil
	        end
        
	        hideTargetInfoHUD()
	        return
	    end

    
	    if Logic.LockState.CurrentLockTarget then
	        local eHum = Logic.LockState.CurrentLockTarget:FindFirstChildOfClass("Humanoid")
	        local targetAlive = Logic.LockState.CurrentLockTarget.Parent and eHum and eHum.Health > 0
        
	        if not targetAlive then
	            local deadName = Logic.LockState.LastTargetName
	            Logic.LockState.CurrentLockTarget = nil
	            Logic.LockState.LastTargetName = nil
            
	            if Logic.LockSettings.AutoRetarget then
	                Logic.LockState.LastTargetSearch = 0 
	                if Logic.LockSettings.LockNotification and deadName then
	                    Library:Notify({ Title = "Target Lock", Description = deadName .. " eliminated. Retargeting...", Time = 2 })
	                end
	            elseif Logic.LockSettings.Sticky then
                
	                if Logic.LockSettings.LockNotification and deadName then
	                    Library:Notify({ Title = "Target Lock", Description = deadName .. " eliminated. Target lost.", Time = 2 })
	                end
	            end
	        else
            
	            local tRoot = Logic.LockState.CurrentLockTarget:FindFirstChild("HumanoidRootPart") or Logic.LockState.CurrentLockTarget:FindFirstChild("Torso")
	            if tRoot then
	                local dist = (root.Position - tRoot.Position).Magnitude
	                if dist > Logic.LockSettings.MaxDistance then
	                    if not Logic.LockSettings.Sticky then
	                        Logic.LockState.CurrentLockTarget = nil
	                        if Logic.LockSettings.LockNotification then
	                            Library:Notify({ Title = "Target Lock", Description = "Target out of range. Searching...", Time = 2 })
	                        end
	                    end
	                end
	            end
	        end
	    end

    
	    if not Logic.LockSettings.Sticky and Logic.LockState.CurrentLockTarget == nil then
	        Logic.LockState.CurrentLockTarget = getLockTarget()
	    elseif not Logic.LockState.CurrentLockTarget then
	        Logic.LockState.CurrentLockTarget = getLockTarget()
	    end
    
    
	    if Logic.LockState.CurrentLockTarget then
	        local newName = Logic.LockState.CurrentLockTarget.Name
	        local plrFromChar = Players:GetPlayerFromCharacter(Logic.LockState.CurrentLockTarget)
	        if plrFromChar then newName = plrFromChar.DisplayName .. " (@" .. plrFromChar.Name .. ")" end
        
	        if newName ~= Logic.LockState.LastTargetName then
	            Logic.LockState.LastTargetName = newName
	            if Logic.LockSettings.LockNotification then
	                Library:Notify({ Title = "Target Lock", Description = "Locked onto: " .. newName, Time = 2 })
	            end
	        end
	    end
    
	    if not Logic.LockState.CurrentLockTarget or not root or not hum then 
	        if Logic.LockState.ESPGui then 
	            Logic.LockState.ESPGui.Adornee = nil 
	            Logic.LockState.ESPGui.Enabled = false 
	        end
	        hideTargetInfoHUD()
	        return 
	    end

	    local targetPart = Logic.LockState.CurrentLockTarget:FindFirstChild(Logic.LockSettings.TargetPart)
	        or Logic.LockState.CurrentLockTarget:FindFirstChild("HumanoidRootPart")
        
	    if not targetPart then 
	        if Logic.LockState.ESPGui then 
	            Logic.LockState.ESPGui.Adornee = nil 
	            Logic.LockState.ESPGui.Enabled = false 
	        end
	        hideTargetInfoHUD()
	        return 
	    end

    
	    local targetPos = targetPart.Position
	    if Logic.LockSettings.Prediction > 0 then
	        local tRoot = Logic.LockState.CurrentLockTarget:FindFirstChild("HumanoidRootPart")
	        if tRoot and tRoot:IsA("BasePart") then
	            targetPos = targetPos + (tRoot.AssemblyLinearVelocity * Logic.LockSettings.Prediction)
	        end
	    end

    
	    if Logic.LockSettings.ESPEnabled and Logic.LockState.ESPGui then
	        Logic.LockState.ESPGui.Enabled = true 
	        Logic.LockState.ESPGui.Adornee = targetPart
        
	        local espMain = Logic.LockState.ESPGui:FindFirstChild("Main")
	        if espMain then
	            espMain.Rotation = (tick() * 45) % 360 
	        end
        
	        local espMarker = Logic.LockState.ESPGui:FindFirstChild("Marker")
	        if espMarker then
	            espMarker.Position = UDim2.new(0.5, 0, -0.05, 0)
	        end
	    elseif Logic.LockState.ESPGui then
	        Logic.LockState.ESPGui.Adornee = nil
	        Logic.LockState.ESPGui.Enabled = false
	    end

    
	    if Logic.LockSettings.ShowTargetInfo and Logic.LockState.TargetInfoName then
	        local viewport = Camera.ViewportSize
	        local infoColor = Options.TargetInfoColor and Options.TargetInfoColor.Value or Color3.fromRGB(255, 255, 255)
	        local eHum = Logic.LockState.CurrentLockTarget:FindFirstChildOfClass("Humanoid")
	        local tDist = (root.Position - targetPart.Position).Magnitude
        
        
	        local baseX, baseY
	        if Logic.LockSettings.TargetInfoPos == "Top Center" then
	            baseX = viewport.X / 2
	            baseY = 35
	        elseif Logic.LockSettings.TargetInfoPos == "Bottom Center" then
	            baseX = viewport.X / 2
	            baseY = viewport.Y - 90
	        elseif Logic.LockSettings.TargetInfoPos == "Top Right" then
	            baseX = viewport.X - 150
	            baseY = 35
	        else
	            baseX = viewport.X / 2
	            baseY = 35
	        end
        
        
	        local displayName = Logic.LockState.CurrentLockTarget.Name
	        local plrFromChar = Players:GetPlayerFromCharacter(Logic.LockState.CurrentLockTarget)
	        if plrFromChar then displayName = plrFromChar.DisplayName end
        
	        Logic.LockState.TargetInfoName.Text = "🎯 " .. displayName
	        Logic.LockState.TargetInfoName.Position = Vector2.new(baseX, baseY)
	        Logic.LockState.TargetInfoName.Color = infoColor
	        Logic.LockState.TargetInfoName.Visible = true
        
        
	        Logic.LockState.TargetInfoLine.From = Vector2.new(baseX - 60, baseY + 20)
	        Logic.LockState.TargetInfoLine.To = Vector2.new(baseX + 60, baseY + 20)
	        Logic.LockState.TargetInfoLine.Color = infoColor
	        Logic.LockState.TargetInfoLine.Visible = true
        
        
	        if eHum then
	            local hpFrac = math.clamp(eHum.Health / eHum.MaxHealth, 0, 1)
	            local hpCol = Color3.fromRGB(255 * (1 - hpFrac), 255 * hpFrac, 50)
	            Logic.LockState.TargetInfoHP.Text = string.format("HP: %d / %d (%.0f%%)", math.floor(eHum.Health), math.floor(eHum.MaxHealth), hpFrac * 100)
	            Logic.LockState.TargetInfoHP.Position = Vector2.new(baseX, baseY + 24)
	            Logic.LockState.TargetInfoHP.Color = hpCol
	            Logic.LockState.TargetInfoHP.Visible = true
	        else
	            Logic.LockState.TargetInfoHP.Visible = false
	        end
        
        
	        Logic.LockState.TargetInfoDist.Text = string.format("Distance: %d studs", math.floor(tDist))
	        Logic.LockState.TargetInfoDist.Position = Vector2.new(baseX, baseY + 40)
	        Logic.LockState.TargetInfoDist.Color = infoColor
	        Logic.LockState.TargetInfoDist.Visible = true
	    else
	        hideTargetInfoHUD()
	    end

    
	    if Logic.LockSettings.Method == "Camera" then
	        if Logic.LockState.WasLockedBody then
	            hum.AutoRotate = true
	            if Logic.LockState.LockBodyGyro then Logic.LockState.LockBodyGyro:Destroy(); Logic.LockState.LockBodyGyro = nil end
	            Logic.LockState.WasLockedBody = false
	        end

	        if not Logic.LockState.CameraLocked then
	            Logic.LockState.OrigCamType = Camera.CameraType
	            local dist = (Camera.CFrame.Position - root.Position).Magnitude
	            if dist <= 50 then
	                Logic.LockState.ZoomDistance = math.clamp(dist, 4, 50)
	            else
	                Logic.LockState.ZoomDistance = 10 
	            end
	            Logic.LockState.CameraLocked = true
	        end

	        Camera.CameraType = Enum.CameraType.Scriptable

	        local offsetDir = root.Position - targetPos
	        local flatDir = Vector3.new(offsetDir.X, 0, offsetDir.Z)
        
	        if flatDir.Magnitude < 0.001 then
	            flatDir = -root.CFrame.LookVector
	            flatDir = Vector3.new(flatDir.X, 0, flatDir.Z)
	        end
	        flatDir = flatDir.Unit

	        local baseHeight = Vector3.new(0, 2.5, 0)
	        local camPos = root.Position + (flatDir * Logic.LockState.ZoomDistance) + baseHeight

	        local lookCF = CFrame.lookAt(camPos, targetPos)
	        camPos = camPos + (lookCF.RightVector * Logic.LockSettings.SideOffset)

	        local rayParams = RaycastParams.new()
	        rayParams.FilterDescendantsInstances = {char, Logic.LockState.CurrentLockTarget}
	        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        
	        local rayStart = root.Position + Vector3.new(0, 1.5, 0)
	        local rayResult = workspace:Raycast(rayStart, camPos - rayStart, rayParams)
        
	        if rayResult then
	            camPos = rayResult.Position + (lookCF.LookVector * 0.5)
	        end

	        local desiredCF = CFrame.lookAt(camPos, targetPos)

	        if Logic.LockSettings.Smoothness <= 0 then
	            Camera.CFrame = desiredCF
	        else
	            local rate  = 30 / Logic.LockSettings.Smoothness
	            local alpha = math.clamp(1 - math.exp(-rate * dt), 0, 1)
	            Camera.CFrame = Camera.CFrame:Lerp(desiredCF, alpha)
	        end

    
	    else
	        if Logic.LockState.CameraLocked then
	            Camera.CameraType = Enum.CameraType.Custom
	            Camera.CameraSubject = hum
	            Logic.LockState.CameraLocked = false
	        end

	        hum.AutoRotate = false
	        Logic.LockState.WasLockedBody = true

	        if not Logic.LockState.LockBodyGyro or Logic.LockState.LockBodyGyro.Parent ~= root then
	            if Logic.LockState.LockBodyGyro then Logic.LockState.LockBodyGyro:Destroy() end
	            Logic.LockState.LockBodyGyro = Instance.new("BodyGyro")
	            Logic.LockState.LockBodyGyro.MaxTorque = Vector3.new(0, 400000, 0)
	            Logic.LockState.LockBodyGyro.P = 50000
	            Logic.LockState.LockBodyGyro.D = 500
	            Logic.LockState.LockBodyGyro.Parent = root
	        end
	        Logic.LockState.LockBodyGyro.CFrame = CFrame.lookAt(
	            root.Position,
	            Vector3.new(targetPos.X, root.Position.Y, targetPos.Z)
	        )
	    end
	end)




	local function getClosestTarget(maxDist)
	    local char = Player.Character
	    local root = char and char:FindFirstChild("HumanoidRootPart")
	    if not root then return nil end

	    local closest = nil
	    local minDistance = math.huge

	    local charactersFolder = workspace:FindFirstChild("Characters")
	    local targetsToSearch = charactersFolder and charactersFolder:GetChildren() or workspace:GetChildren()

	    for _, model in ipairs(targetsToSearch) do
	        if model ~= char and model:IsA("Model") then
	            local enemyRoot = model:FindFirstChild("HumanoidRootPart")
	            local enemyHum = model:FindFirstChild("Humanoid")

	            if enemyRoot and enemyHum and enemyHum.Health > 0 then
	                local dist = (enemyRoot.Position - root.Position).Magnitude
	                if dist < minDistance and dist <= maxDist then
	                    minDistance = dist
	                    closest = model
	                end
	            end
	        end
	    end

	    return closest
	end




	Logic.DashAnimLeft.AnimationId = "rbxassetid://75203303352791"
	Logic.DashAnimRight.AnimationId = "rbxassetid://117223862448096"


	local isDashingArc = false

	local function getBezierPoint(t, p0, p1, p2)
	    return (1 - t)^2 * p0 + 2 * (1 - t) * t * p1 + t^2 * p2
	end

	local function executeDashArc(direction)
	    if isDashingArc then return end 
	    isDashingArc = true

	    local character = Player.Character
	    if not character then isDashingArc = false return end
	    local root = character:FindFirstChild("HumanoidRootPart")
	    local humanoid = character:FindFirstChildOfClass("Humanoid")
	    if not root or not humanoid then isDashingArc = false return end

	    local targetChar = getClosestTarget(Logic.DashAssistState.DetectionRange)
	    local target = targetChar and targetChar:FindFirstChild("HumanoidRootPart")

	    if not target then isDashingArc = false return end

	    if Logic.DashAssistState.OnlyIfFacing then
	        local toPlayer = (root.Position - target.Position).Unit
	        local dot = target.CFrame.LookVector:Dot(toPlayer)
	        if dot < -0.1 then isDashingArc = false return end
	    end

    
	    root.Anchored = true
	    humanoid.AutoRotate = false
	    root.AssemblyLinearVelocity = Vector3.zero
	    for _, mover in pairs(root:GetChildren()) do
	        if mover:IsA("BodyVelocity") or mover:IsA("LinearVelocity") or mover:IsA("AlignPosition") or mover:IsA("VectorForce") or mover:IsA("BodyPosition") then
	            mover:Destroy()
	        end
	    end

	    local animator = humanoid:FindFirstChildOfClass("Animator")
	    local dashTrack = nil
	    if animator then
	        for _, track in pairs(animator:GetPlayingAnimationTracks()) do
	            if track.Animation and (track.Animation.AnimationId:match("117223862448096") or track.Animation.AnimationId:match("75203303352791")) then
	                track:Stop(0)
	            end
	        end
	        local animToUse = (direction == "Left") and Logic.DashAnimLeft or Logic.DashAnimRight
	        dashTrack = animator:LoadAnimation(animToUse)
	        dashTrack.Priority = Enum.AnimationPriority.Action4
	        dashTrack:Play(0.05, 1, 1 / Logic.DashAssistState.FlightDuration)
	    end

	    local p0 = root.Position
	    local sideMult = (direction == "Left") and -1 or 1

	    local progress = Instance.new("NumberValue")
	    progress.Value = 0
	    local dashName = "RazorbillFakeDash_" .. tostring(tick())

	    local tween = TweenService:Create(
	        progress,
	        TweenInfo.new(Logic.DashAssistState.FlightDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
	        { Value = 1 }
	    )

	    local Camera = workspace.CurrentCamera
	    local prevCamType = Camera.CameraType

	    RunService:BindToRenderStep(dashName, 20000, function()
	        if not target or not target.Parent or not root then
	            RunService:UnbindFromRenderStep(dashName)
	            if root then root.Anchored = false end
	            if humanoid then humanoid.AutoRotate = true end
	            if dashTrack then dashTrack:Stop() end
	            if Logic.DashAssistState.CameraLock then Camera.CameraType = prevCamType end
	            isDashingArc = false
	            return
	        end

	        root.Anchored = true
	        humanoid.AutoRotate = false
	        root.AssemblyLinearVelocity = Vector3.zero

	        local val = progress.Value

	        local tPos = target.Position
	        local tLook = target.CFrame.LookVector
	        local flatLook = Vector3.new(tLook.X, 0, tLook.Z)
	        if flatLook.Magnitude > 0.001 then flatLook = flatLook.Unit else flatLook = Vector3.new(0, 0, -1) end

	        local tRight = target.CFrame.RightVector
	        local flatRight = Vector3.new(tRight.X, 0, tRight.Z)
	        if flatRight.Magnitude > 0.001 then flatRight = flatRight.Unit else flatRight = Vector3.new(1, 0, 0) end

	        local p2 = tPos + (flatLook * -Logic.DashAssistState.BehindDistance)
	        local midPoint = (p0 + p2) / 2
	        local p1 = midPoint + (flatRight * (Logic.DashAssistState.CurveStrength * sideMult)) + Vector3.new(0, Logic.DashAssistState.ArchHeight, 0)

	        local currentPos = getBezierPoint(val, p0, p1, p2)

	        local lookPos = Vector3.new(tPos.X, currentPos.Y, tPos.Z)
	        if (lookPos - currentPos).Magnitude > 0.1 then
	            root.CFrame = CFrame.lookAt(currentPos, lookPos)
	        else
	            root.CFrame = CFrame.new(currentPos)
	        end

	        if Logic.DashAssistState.CameraLock then
	            Camera.CameraType = Enum.CameraType.Scriptable
	            local dirToEnemy = (tPos - root.Position).Unit
	            local targetCamCF = CFrame.lookAt(root.Position - (dirToEnemy * 11) + Vector3.new(0, 4.5, 0), tPos)
	            Camera.CFrame = Camera.CFrame:Lerp(targetCamCF, 0.35)
	        end
	    end)

	    tween:Play()

	    tween.Completed:Connect(function()
	        RunService:UnbindFromRenderStep(dashName)
	        progress:Destroy()
	        if dashTrack then dashTrack:Stop(0.1) end

	        if Logic.DashAssistState.CameraLock then
	            Camera.CameraType = prevCamType
	        end

	        local lockStart = tick()
	        local lockName = "RazorbillDashLock_" .. tostring(lockStart)
	        RunService:BindToRenderStep(lockName, 20000, function()
	            if tick() - lockStart > Logic.DashAssistState.LockDuration or not target or not target.Parent or not root then
	                RunService:UnbindFromRenderStep(lockName)
	                if root then
	                    root.Anchored = false
	                    root.AssemblyLinearVelocity = Vector3.zero
	                end
	                if humanoid then humanoid.AutoRotate = true end
	                isDashingArc = false 
	                return
	            end
	            root.Anchored = true
	            if humanoid then humanoid.AutoRotate = false end
	            root.AssemblyLinearVelocity = Vector3.zero

	            local lockedPos = root.Position
	            local facePos = Vector3.new(target.Position.X, lockedPos.Y, target.Position.Z)
	            if (facePos - lockedPos).Magnitude > 0.1 then
	                root.CFrame = CFrame.lookAt(lockedPos, facePos)
	            end
	        end)
	    end)
	end


	Options.DashAssistKeybind:OnClick(function()
	    if not Logic.DashAssistState.Enabled then return end

	    local direction = "Right"
	    local char = Player.Character
	    local hum = char and char:FindFirstChildOfClass("Humanoid")
	    if hum and hum.MoveDirection.Magnitude > 0 then
	        local camRight = workspace.CurrentCamera.CFrame.RightVector * Vector3.new(1, 0, 1)
	        if camRight.Magnitude > 0 then
	            camRight = camRight.Unit
	            if hum.MoveDirection:Dot(camRight) < -0.2 then direction = "Left" end
	        end
	    end
	    task.spawn(function() executeDashArc(direction) end)
	end)




	task.spawn(function()
	    Logic.TargetRemote = ReplicatedStorage:WaitForChild("Knit")
	        :WaitForChild("Knit")
	        :WaitForChild("Services")
	        :WaitForChild("DivergentFistService")
	        :WaitForChild("RE")
	        :WaitForChild("Activated")
	end)

	local oldNamecall
	if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" and type(checkcaller) == "function" then
	oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
	    local method = getnamecallmethod()

	    if not checkcaller() and method == "FireServer" and self == Logic.TargetRemote and Toggles.BlackFlashEnabled.Value then
	        Logic.LastFiredTick = tick()
	    end

	    return oldNamecall(self, ...)
	end)
	else
	    Library:Notify({ Title = "BFC", Description = "hookmetamethod/getnamecallmethod/checkcaller missing: Black Flash Chain cannot detect Divergent Fist.", Time = 6 })
	end

	local function autoFireDivergentFist()
	    local character = Player.Character
	    if character and character:FindFirstChild("Moveset") then
	        local divergentFistMove = character.Moveset:FindFirstChild("Divergent Fist")
	        if divergentFistMove and Logic.TargetRemote then
	            Logic.TargetRemote:FireServer(divergentFistMove, nil)
	        end
	    end
	end



	-- Smart Dash: during BFC the movement becomes a side arc (Left/Right) or a straight back dash, but only while the dash cooldown is ready.
	-- Cooldown source: MovementController.DashRequest refuses a new dash for 2s after the last one; Dash() stamps that time and adds an "InDash" flag to Info.
	local SMART_DASH_COOLDOWN = 2
	local smartDashLast = 0
	local smartDashConns = {}

	local function bindSmartDashInfo(char)
	    local info = char and char:WaitForChild("Info", 10)
	    if not info then return end
	    table.insert(smartDashConns, info.ChildAdded:Connect(function(child)
	        if child.Name == "InDash" then
	            smartDashLast = tick() -- a real dash you did yourself also puts the dash on cooldown
	        end
	    end))
	end

	table.insert(smartDashConns, Player.CharacterAdded:Connect(function(char)
	    task.spawn(bindSmartDashInfo, char)
	end))
	if Player.Character then
	    task.spawn(bindSmartDashInfo, Player.Character)
	end
	Library:OnUnload(function()
	    for _, c in ipairs(smartDashConns) do
	        pcall(function() c:Disconnect() end)
	    end
	end)

	-- Control point of the arc: perp is the right-hand normal of the travel direction (Roblox right = look x up).
	local function sideArcControl(startPos, endPos, side)
	    local direction = endPos - startPos
	    local perp = Vector3.new(-direction.Z, 0, direction.X)
	    if perp.Magnitude > 0.001 then
	        perp = perp.Unit
	    else
	        perp = Vector3.new(1, 0, 0)
	    end
	    local archWidth = math.clamp(direction.Magnitude / 1.5, 5, 25)
	    local midPos = (startPos + endPos) / 2
	    return midPos + perp * archWidth * ((side == "Right") and 1 or -1)
	end

	local function pickAutoDashDirection()
	    if not (Toggles.SmartDashEnabled and Toggles.SmartDashEnabled.Value) then return nil end
	    if tick() - smartDashLast < SMART_DASH_COOLDOWN then return nil end -- dash still on cooldown: normal BFC movement

	    local mode = Options.SmartDashDirection.Value
	    if mode == "Left" or mode == "Right" or mode == "Back" then
	        return mode
	    elseif mode == "Side (random L/R)" then
	        return (math.random(2) == 1) and "Left" or "Right"
	    end

	    local pool = { "Left", "Right", "Back" }
	    return pool[math.random(#pool)]
	end

	local function performDashLogic(target, autoDir)
	    local MAX_DASH_DISTANCE = Options.DashDistance.Value
	    local FIRE_DELAY = Options.FireDelay.Value
	    local DASH_DURATION = Options.DashDuration.Value
	    local POST_DASH_LOCK_TIME = Options.LockTime.Value

	    local easingStyleEnum = Enum.EasingStyle[Options.DashEasingStyle.Value] or Enum.EasingStyle.Cubic
	    local easingDirectionEnum = Enum.EasingDirection[Options.DashEasingDirection.Value] or Enum.EasingDirection.Out

	    local char = Player.Character
	    local root = char and char:FindFirstChild("HumanoidRootPart")
	    local humanoid = char and char:FindFirstChild("Humanoid")
	    local enemyRoot = target:FindFirstChild("HumanoidRootPart")

	    if not root or not enemyRoot then
	        task.delay(FIRE_DELAY, autoFireDivergentFist)
	        return
	    end

	    local initialEnemyCFrame = enemyRoot.CFrame
	    local initialEnemyPos = initialEnemyCFrame.Position
	    local startPos = root.Position

	    local objectSpacePos = initialEnemyCFrame:PointToObjectSpace(startPos)
	    local isBehind = objectSpacePos.Z > 0
	    local distanceToEnemy = (startPos - initialEnemyPos).Magnitude

	    local isDash = true
	    local dashType = "Arch"
	    local endPos = startPos
	    local controlPos = startPos

	    if isBehind and distanceToEnemy <= 10 then
	        isDash = false
	    elseif isBehind and distanceToEnemy > 10 then
	        dashType = "Straight"
	        endPos = (initialEnemyCFrame * CFrame.new(0, 0, 5)).Position
	    else
	        dashType = "Arch"
	        endPos = (initialEnemyCFrame * CFrame.new(0, 0, 4)).Position

	        local distance = (endPos - startPos).Magnitude
	        local archWidth = math.clamp(distance / 1.5, 5, 25)

	        local direction = endPos - startPos
	        local perp = Vector3.new(-direction.Z, 0, direction.X)
	        if perp.Magnitude > 0.001 then
	            perp = perp.Unit
	        else
	            perp = Vector3.new(1, 0, 0)
	        end

	        local midPos = (startPos + endPos) / 2
	        local cp1 = midPos + (perp * archWidth)
	        local cp2 = midPos - (perp * archWidth)

	        local enemyRightVector = initialEnemyCFrame.RightVector
	        local playerIsOnRightSide = (startPos - initialEnemyPos):Dot(enemyRightVector) > 0
	        local cp1IsOnRightSide = (cp1 - initialEnemyPos):Dot(enemyRightVector) > 0

	        controlPos = (playerIsOnRightSide == cp1IsOnRightSide) and cp1 or cp2
	    end

	    local autoAnimDir = nil
	    if autoDir and not (isBehind and distanceToEnemy <= 10) then
	        isDash = true
	        endPos = (initialEnemyCFrame * CFrame.new(0, 0, (autoDir == "Back") and 5 or 4)).Position
	        if autoDir == "Back" then
	            dashType = "Straight"
	        else
	            dashType = "Arch"
	            controlPos = sideArcControl(startPos, endPos, autoDir)
	        end
	        autoAnimDir = autoDir
	        smartDashLast = tick()
	    end

	    if humanoid then humanoid.AutoRotate = false end

	    local startTime = tick()
	    local hasFired = false
	    local dashConn

	    local dashTrack = nil
	    if autoAnimDir and humanoid then
	        pcall(function()
	            local animator = humanoid:FindFirstChildOfClass("Animator")
	            local animObj
	            if autoAnimDir == "Left" then
	                animObj = Logic.DashAnimLeft
	            elseif autoAnimDir == "Right" then
	                animObj = Logic.DashAnimRight
	            else
	                local animations = game:GetService("ReplicatedStorage"):FindFirstChild("Animations")
	                local misc = animations and animations:FindFirstChild("Misc")
	                local movement = misc and misc:FindFirstChild("Movement")
	                animObj = movement and movement:FindFirstChild("DashBack")
	            end
	            if animator and animObj then
	                dashTrack = animator:LoadAnimation(animObj)
	                dashTrack.Priority = Enum.AnimationPriority.Action4
	                dashTrack:Play(0.05, 1, 1 / math.max(DASH_DURATION, 0.1))
	            end
	        end)
	    end

	    local function finalizeMovement(finalCFrame)
	        if dashConn then dashConn:Disconnect() end
	        if dashTrack then pcall(function() dashTrack:Stop(0.1) end) end
	        if humanoid then humanoid.AutoRotate = true end
	        if finalCFrame and root and root.Parent then root.CFrame = finalCFrame end

	        if not hasFired then
	            hasFired = true
	            autoFireDivergentFist()
	        end
	    end

	    dashConn = RunService.Heartbeat:Connect(function()
	        if not root or not root.Parent then return finalizeMovement(nil) end

	        local elapsed = tick() - startTime

	        if elapsed >= FIRE_DELAY and not hasFired then
	            hasFired = true
	            autoFireDivergentFist()
	        end

	        local currentPos = startPos
	        if isDash then
	            local alpha = math.clamp(elapsed / DASH_DURATION, 0, 1)
	            local easedAlpha = TweenService:GetValue(alpha, easingStyleEnum, easingDirectionEnum)

	            if dashType == "Straight" then
	                currentPos = startPos:Lerp(endPos, easedAlpha)
	            elseif dashType == "Arch" then
	                currentPos = (1 - easedAlpha)^2 * startPos + 2 * (1 - easedAlpha) * easedAlpha * controlPos + easedAlpha^2 * endPos
	            end
	        end

	        root.CFrame = CFrame.lookAt(currentPos, initialEnemyPos)

	        if Toggles.CameraLockEnabled.Value then
	            local cam = workspace.CurrentCamera
	            if cam then
	                cam.CFrame = CFrame.lookAt(cam.CFrame.Position, initialEnemyPos)
	            end
	        end

	        local totalWaitTime = isDash and (DASH_DURATION + POST_DASH_LOCK_TIME) or (FIRE_DELAY + POST_DASH_LOCK_TIME)

	        if elapsed >= totalWaitTime then
	            finalizeMovement(CFrame.lookAt(currentPos, initialEnemyPos))
	        end
	    end)
	end




	local function onAnimationPlayed(animTrack)
	    local animId = animTrack.Animation and animTrack.Animation.AnimationId or ""

    
    
	    if Logic.DashAssistState.Enabled and not isDashingArc then
	        if animId:match("75203303352791") then
	            task.spawn(function() executeDashArc("Left") end)
	        elseif animId:match("117223862448096") then
	            task.spawn(function() executeDashArc("Right") end)
	        end
	    end

    
	    if Toggles.BlackFlashEnabled.Value then
	        local idMatch = string.match(animId, "%d+")
	        if idMatch and Logic.TargetAnimations[idMatch] then
	            if (tick() - Logic.LastFiredTick) <= Logic.TIME_WINDOW then
	                Logic.LastFiredTick = 0
	                local autoDashDir = pickAutoDashDirection()

	                local closestTarget = getClosestTarget(Options.DashDistance.Value)
	                if closestTarget then
	                    performDashLogic(closestTarget, autoDashDir)
	                else
	                    task.delay(Options.FireDelay.Value, autoFireDivergentFist)
	                end
	            end
	        end
	    end
	end

	local function setupCharacter(character)
	    local humanoid = character:WaitForChild("Humanoid", 10)
	    if humanoid then
	        local animator = humanoid:WaitForChild("Animator", 10)
	        if animator then
	            animator.AnimationPlayed:Connect(onAnimationPlayed)
	        end
	    end
	end

	if Player.Character then task.spawn(setupCharacter, Player.Character) end
	Player.CharacterAdded:Connect(setupCharacter)






	local function w2v(pos)
	    local cam = workspace.CurrentCamera
	    if not cam then return nil, false end
	    local sp, on = cam:WorldToViewportPoint(pos)
	    return Vector2.new(sp.X, sp.Y), on
	end

	local function hpColor(f)
	    f = math.clamp(f, 0, 1)
	    return Color3.fromRGB(255 * (1 - f), 255 * f, 50)
	end

	local function getCharBounds(char)
	    local cam = workspace.CurrentCamera
	    if not cam then return nil end

	    local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	    if not hrp then return nil end

	    local head = char:FindFirstChild("Head")
	    local pos  = hrp.Position

	    local topY = head and (head.Position.Y + 0.5) or (pos.Y + 2.8)
	    local botY = pos.Y - 3.1
	    local topWorld = Vector3.new(pos.X, topY, pos.Z)
	    local botWorld = Vector3.new(pos.X, botY, pos.Z)

	    local topSP, topOn = cam:WorldToViewportPoint(topWorld)
	    local botSP, botOn = cam:WorldToViewportPoint(botWorld)

	    if not topOn or not botOn then return nil end

	    local h  = math.abs(botSP.Y - topSP.Y)
	    local w  = h * 0.5
	    local cx = (topSP.X + botSP.X) / 2
	    local my = math.min(topSP.Y, botSP.Y)

	    return { X = cx - w / 2, Y = my, W = w, H = h, CX = cx, CY = (topSP.Y + botSP.Y) / 2 }
	end

	local function getEntities()
	    local out = {}
	    local folder = workspace:FindFirstChild("Characters")
	    local targetsToSearch = folder and folder:GetChildren() or workspace:GetChildren()

	    for _, char in ipairs(targetsToSearch) do
	        if char:IsA("Model") and char:FindFirstChildOfClass("Humanoid") then
	            local plr = Players:GetPlayerFromCharacter(char)
	            out[#out + 1] = {
	                Model  = char,
	                Player = plr,
	                Name   = plr and plr.DisplayName or char.Name,
	            }
	        end
	    end
	    return out
	end

	local function mkLine(thick)
	    local l = Drawing.new("Line")
	    l.Visible = false
	    l.Thickness = thick or 1
	    return l
	end

	local function mkCircle(thick, filled)
	    local c = Drawing.new("Circle")
	    c.Visible = false
	    c.Thickness = thick or 2
	    c.Filled = filled or false
	    c.NumSides = 30
	    return c
	end

	local function mkText(size)
	    local t = Drawing.new("Text")
	    t.Visible = false
	    t.Size = size or 14
	    t.Center = true
	    t.Outline = true
	    t.OutlineColor = Color3.new(0, 0, 0)
	    t.Font = 2
	    return t
	end




	local function CreateCooldownBillboard(character, player, rootPart)
	    if not player or not rootPart then return nil, nil end

	    local Reveal = Instance.new("BillboardGui")
	    Reveal.Name = "Reveal"
	    Reveal.SizeOffset = Vector2.new(1.1, 0)
	    Reveal.StudsOffset = Vector3.new(0, 1, 0) 
	    Reveal.MaxDistance = 75
	    Reveal.ClipsDescendants = false
	    Reveal.AlwaysOnTop = true
	    Reveal.Size = UDim2.new(2, 0, 4, 0)
	    Reveal.Adornee = rootPart
	    Reveal.Parent = rootPart

	    local Moveset = Instance.new("Frame")
	    Moveset.Name = "Moveset"
	    Moveset.Visible = true
	    Moveset.ClipsDescendants = false
	    Moveset.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	    Moveset.BackgroundTransparency = 1
	    Moveset.BorderSizePixel = 0
	    Moveset.Size = UDim2.new(0.45, 0, 1, 0)
	    Moveset.Parent = Reveal

	    local UIListLayout = Instance.new("UIListLayout")
	    UIListLayout.Name = "UIListLayout"
	    UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	    UIListLayout.Padding = UDim.new(0.04, 0) 
	    UIListLayout.Parent = Moveset

	    local Ult = Instance.new("Frame")
	    Ult.Name = "Ult"
	    Ult.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	    Ult.BackgroundTransparency = 0.5
	    Ult.Position = UDim2.new(0.55, 0, 0, 0)
	    Ult.BorderSizePixel = 0
	    Ult.Size = UDim2.new(0.25, 0, 1, 0)
	    Ult.Parent = Reveal
    
	    local UltStroke = Instance.new("UIStroke")
	    UltStroke.Thickness = 2
	    UltStroke.Transparency = 0.5
	    UltStroke.Color = Color3.fromRGB(0, 0, 0)
	    UltStroke.Parent = Ult

	    local UltFill = Instance.new("Frame")
	    UltFill.Name = "Fill"
	    UltFill.AnchorPoint = Vector2.new(0, 1)
	    UltFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	    UltFill.BackgroundTransparency = 0.25
	    UltFill.Position = UDim2.new(0, 0, 1, 0)
	    UltFill.BorderSizePixel = 0
	    UltFill.Size = UDim2.new(1, 0, 0, 0) 
	    UltFill.Parent = Ult

	    local UltFillGradient = Instance.new("UIGradient")
	    UltFillGradient.Color = Logic.CooldownGradient
	    UltFillGradient.Parent = UltFill

	    local Evasive = Instance.new("Frame")
	    Evasive.Name = "Evasive"
	    Evasive.AnchorPoint = Vector2.new(1, 0)
	    Evasive.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	    Evasive.BackgroundTransparency = 0.5
	    Evasive.Position = UDim2.new(0.95, 0, 0, 0)
	    Evasive.BorderSizePixel = 0
	    Evasive.Size = UDim2.new(0.1, 0, 1, 0)
	    Evasive.Parent = Reveal
    
	    local EvasiveStroke = Instance.new("UIStroke")
	    EvasiveStroke.Thickness = 2
	    EvasiveStroke.Transparency = 0.5
	    EvasiveStroke.Color = Color3.fromRGB(0, 0, 0)
	    EvasiveStroke.Parent = Evasive

	    local EvasiveFill = Instance.new("Frame")
	    EvasiveFill.Name = "Fill"
	    EvasiveFill.AnchorPoint = Vector2.new(0, 1)
	    EvasiveFill.BackgroundColor3 = Color3.fromRGB(0, 85, 127) 
	    EvasiveFill.BackgroundTransparency = 0
	    EvasiveFill.Position = UDim2.new(0, 0, 1, 0)
	    EvasiveFill.BorderSizePixel = 0
	    EvasiveFill.Size = UDim2.new(1, 0, 0, 0)
	    EvasiveFill.Parent = Evasive

	    local EvasiveFillGradient = Instance.new("UIGradient")
	    EvasiveFillGradient.Color = Logic.CooldownGradient
	    EvasiveFillGradient.Parent = EvasiveFill

	    local connections = {}
	    local moveFrames = {}

	    local function addMoveCooldown(moveValue)
	        if moveFrames[moveValue] then return end

	        local Move = Instance.new("Frame")
	        Move.Name = moveValue.Name
	        Move.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
	        Move.BackgroundTransparency = 0.5
	        Move.BorderSizePixel = 0
	        Move.Size = UDim2.new(1, 0, 0.22, 0)
	        Move.Parent = Moveset

	        local MoveStroke = Instance.new("UIStroke")
	        MoveStroke.Thickness = 2
	        MoveStroke.Transparency = 0.5
	        MoveStroke.Color = Color3.fromRGB(0, 0, 0)
	        MoveStroke.Parent = Move

	        local MoveCooldown = Instance.new("Frame")
	        MoveCooldown.Name = "Cooldown"
	        MoveCooldown.AnchorPoint = Vector2.new(0.5, 1)
	        MoveCooldown.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	        MoveCooldown.BackgroundTransparency = 0.25
	        MoveCooldown.Position = UDim2.new(0.5, 0, 1, 0)
	        MoveCooldown.BorderSizePixel = 0
	        MoveCooldown.Size = UDim2.new(1, 0, 0, 0)
	        MoveCooldown.ZIndex = 1 
	        MoveCooldown.Parent = Move

	        local MoveGradient = Instance.new("UIGradient")
	        MoveGradient.Color = Logic.CooldownGradient
	        MoveGradient.Parent = MoveCooldown
        
	        local MoveText = Instance.new("TextLabel")
	        MoveText.Name = "MoveNameText"
	        MoveText.Parent = Move
	        MoveText.Size = UDim2.new(1, -4, 1, -4) 
	        MoveText.Position = UDim2.new(0, 2, 0, 2)
	        MoveText.BackgroundTransparency = 1
	        MoveText.Text = moveValue.Name
	        MoveText.TextColor3 = Color3.fromRGB(255, 255, 255)
	        MoveText.TextScaled = true
	        MoveText.Font = Enum.Font.GothamBold
	        MoveText.ZIndex = 2 
        
	        local TextStroke = Instance.new("UIStroke")
	        TextStroke.Parent = MoveText
	        TextStroke.Thickness = 1.2
	        TextStroke.Color = Color3.fromRGB(0, 0, 0)

	        moveFrames[moveValue] = Move

	        table.insert(connections, moveValue:GetAttributeChangedSignal("ReadyAt"):Connect(function()
	            local maxCd = moveValue.Value or 0
	            local readyAt = moveValue:GetAttribute("ReadyAt")

	            if maxCd <= 0 or not readyAt then
	                if MoveCooldown then MoveCooldown.Size = UDim2.new(1, 0, 0, 0) end
	                return
	            end

	            task.spawn(function()
	                while MoveCooldown and MoveCooldown.Parent and Reveal and Reveal.Parent do
	                    local currentTime = workspace:GetServerTimeNow()
	                    local remaining = readyAt - currentTime
                    
	                    if remaining <= 0 then
	                        MoveCooldown.Size = UDim2.new(1, 0, 0, 0)
	                        break
	                    else
	                        MoveCooldown.Size = UDim2.new(1, 0, math.clamp(remaining / maxCd, 0, 1), 0)
	                    end
	                    task.wait()
	                end
	            end)
	        end))
	    end

	    local function trackMoveset()
	        local moveset = character:FindFirstChild("Moveset")
	        if not moveset then return end

	        for _, child in ipairs(moveset:GetChildren()) do
	            if child:IsA("NumberValue") then addMoveCooldown(child) end
	        end

	        table.insert(connections, moveset.ChildAdded:Connect(function(child)
	            if child:IsA("NumberValue") then addMoveCooldown(child) end
	        end))
	    end

	    table.insert(connections, character.ChildAdded:Connect(function(child)
	        if child.Name == "Moveset" then trackMoveset() end
	    end))
	    trackMoveset()

	    local function updateUltimate()
	        local ultValue = math.clamp((player:GetAttribute("Ultimate") or 0) / 100, 0, 1)
	        if UltFill then UltFill.Size = UDim2.new(1, 0, ultValue, 0) end
	    end

	    local function updateEvade()
	        local evadeValue = math.clamp((character:GetAttribute("Evade") or 0) / 50, 0, 1)
	        if EvasiveFill then EvasiveFill.Size = UDim2.new(1, 0, evadeValue, 0) end
	    end

	    updateUltimate()
	    updateEvade()

	    table.insert(connections, player:GetAttributeChangedSignal("Ultimate"):Connect(updateUltimate))
	    table.insert(connections, character:GetAttributeChangedSignal("Evade"):Connect(updateEvade))

	    local function Cleanup()
	        if Reveal then Reveal:Destroy() end
	        for _, conn in ipairs(connections) do
	            conn:Disconnect()
	        end
	        table.clear(connections)
	    end

	    return Reveal, Cleanup
	end





	local function createESP()
	    local e = {}
	    e.BoxS = {}; e.BoxL = {}
	    for i = 1, 4 do
	        e.BoxS[i] = mkLine(3.5); e.BoxS[i].Color = Logic.ShadowColor
	        e.BoxL[i] = mkLine(1.5)
	    end

	    e.CorS = {}; e.CorL = {}
	    for i = 1, 8 do
	        e.CorS[i] = mkLine(3.5); e.CorS[i].Color = Logic.ShadowColor
	        e.CorL[i] = mkLine(1.5)
	    end

	    e.Skel = {}
	    for i = 1, 14 do e.Skel[i] = mkLine(1.5) end

	    e.HDotS = mkCircle(4, false); e.HDotS.Color = Logic.ShadowColor
	    e.HDot  = mkCircle(2, false)

	    e.TrcS = mkLine(3); e.TrcS.Color = Logic.ShadowColor
	    e.Trc  = mkLine(1.5)

	    e.HPTxt = mkText(13); e.HPTxt.Center = false
	    e.BarO  = mkLine(7);  e.BarO.Color = Logic.ShadowColor
	    e.BarBG = mkLine(5);  e.BarBG.Color = Color3.fromRGB(40, 40, 40)
	    e.BarF  = mkLine(3)

	    e.NameTxt = mkText(14)
	    e.CharTxt = mkText(12)
	    e.DistTxt = mkText(12)
	    e.KillTxt = mkText(12)
	    e.HL = nil
    
	    e.RevealGui = nil
	    e.CooldownCleanup = nil

	    return e
	end

	-- guards every Drawing-object write: an executor can invalidate/GC a Drawing
	-- object out from under live Lua state (object cap eviction, forced cleanup on
	-- teleport/respawn, etc). Not fully root-caused yet -- see status report --
	-- but every ESP write goes through here so a stale handle can't throw mid-frame.
	local function safeSet(obj, prop, value)
	    if not obj then return false end
	    local ok = pcall(function() obj[prop] = value end)
	    return ok
	end

	local function hideAll(e)
	    if not e then return end
	    for i = 1, 4 do safeSet(e.BoxS[i], "Visible", false); safeSet(e.BoxL[i], "Visible", false) end
	    for i = 1, 8 do safeSet(e.CorS[i], "Visible", false); safeSet(e.CorL[i], "Visible", false) end
	    for i = 1, 14 do safeSet(e.Skel[i], "Visible", false) end
	    safeSet(e.HDotS, "Visible", false); safeSet(e.HDot, "Visible", false)
	    safeSet(e.TrcS, "Visible", false); safeSet(e.Trc, "Visible", false)
	    safeSet(e.HPTxt, "Visible", false)
	    safeSet(e.BarO, "Visible", false); safeSet(e.BarBG, "Visible", false); safeSet(e.BarF, "Visible", false)
	    safeSet(e.NameTxt, "Visible", false); safeSet(e.CharTxt, "Visible", false)
	    safeSet(e.DistTxt, "Visible", false); safeSet(e.KillTxt, "Visible", false)
	    if e.RevealGui then pcall(function() e.RevealGui.Enabled = false end) end
	end

	local function safeRM(obj)
	    if not obj then return end
	    pcall(function()
	        if typeof(obj) == "Instance" then obj:Destroy()
	        elseif type(obj) == "userdata" and obj.Remove then obj:Remove() end
	    end)
	end

	local function removeAll(e)
	    if not e then return end
	    for i = 1, 4 do safeRM(e.BoxS[i]); safeRM(e.BoxL[i]) end
	    for i = 1, 8 do safeRM(e.CorS[i]); safeRM(e.CorL[i]) end
	    for i = 1, 14 do safeRM(e.Skel[i]) end
	    safeRM(e.HDotS); safeRM(e.HDot)
	    safeRM(e.TrcS);  safeRM(e.Trc)
	    safeRM(e.HPTxt)
	    safeRM(e.BarO);  safeRM(e.BarBG); safeRM(e.BarF)
	    safeRM(e.NameTxt); safeRM(e.CharTxt)
	    safeRM(e.DistTxt); safeRM(e.KillTxt)
	    safeRM(e.HL)
	    if e.CooldownCleanup then e.CooldownCleanup() end
	end

	local function setLinePair(shadow, line, from, to, vis)
	    safeSet(shadow, "From", from); safeSet(shadow, "To", to); safeSet(shadow, "Visible", vis)
	    safeSet(line, "From", from);   safeSet(line, "To", to);   safeSet(line, "Visible", vis)
	end

	Logic.Connections.ESP = RunService.Heartbeat:Connect(function()
	    local cam = workspace.CurrentCamera
	    if not cam then return end

	    local entities = getEntities()
	    local alive    = {}

	    for _, data in ipairs(entities) do
	        local char  = data.Model
	        local plr   = data.Player
	        local dName = data.Name
	        alive[char] = true

	        if plr == Player then
	            if Logic.ESPObjects[char] then
	                hideAll(Logic.ESPObjects[char])
	                if Logic.ESPObjects[char].HL then Logic.ESPObjects[char].HL.Enabled = false end
	            end
	            continue
	        end

	        local hrp  = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	        local hum  = char:FindFirstChildOfClass("Humanoid")
	        local head = char:FindFirstChild("Head")

	        if not Logic.ESPObjects[char] then
	            Logic.ESPObjects[char] = createESP()
	        end
	        local e = Logic.ESPObjects[char]

	        if not (hrp and hum and hum.Health > 0) then
	            hideAll(e)
	            if e.HL then e.HL.Enabled = false end
	            continue
	        end

	        local dist = (cam.CFrame.Position - hrp.Position).Magnitude
	        local box  = getCharBounds(char)

        
	        if Toggles.ESPBox.Value and box then
	            for i = 1, 4 do e.BoxL[i].Color = Options.ESPBoxColor.Value end
	            local tl = Vector2.new(box.X, box.Y); local tr = Vector2.new(box.X + box.W, box.Y)
	            local bl = Vector2.new(box.X, box.Y + box.H); local br = Vector2.new(box.X + box.W, box.Y + box.H)
	            setLinePair(e.BoxS[1], e.BoxL[1], tl, tr, true); setLinePair(e.BoxS[2], e.BoxL[2], tr, br, true)
	            setLinePair(e.BoxS[3], e.BoxL[3], br, bl, true); setLinePair(e.BoxS[4], e.BoxL[4], bl, tl, true)
	        else
	            for i = 1, 4 do safeSet(e.BoxS[i], "Visible", false); safeSet(e.BoxL[i], "Visible", false) end
	        end

        
	        if Toggles.ESPCorner.Value and box then
	            for i = 1, 8 do e.CorL[i].Color = Options.ESPCornerColor.Value end
	            local x, y, w, h = box.X, box.Y, box.W, box.H
	            local len = math.clamp(math.min(w, h) * 0.25, 5, 9999)
	            local tl = Vector2.new(x, y); local tr = Vector2.new(x + w, y)
	            local bl = Vector2.new(x, y + h); local br = Vector2.new(x + w, y + h)
	            local segs = {
	                {tl, tl + Vector2.new(len, 0)}, {tl, tl + Vector2.new(0, len)},
	                {tr, tr + Vector2.new(-len, 0)}, {tr, tr + Vector2.new(0, len)},
	                {bl, bl + Vector2.new(len, 0)}, {bl, bl + Vector2.new(0, -len)},
	                {br, br + Vector2.new(-len, 0)}, {br, br + Vector2.new(0, -len)},
	            }
	            for i = 1, 8 do setLinePair(e.CorS[i], e.CorL[i], segs[i][1], segs[i][2], true) end
	        else
	            for i = 1, 8 do safeSet(e.CorS[i], "Visible", false); safeSet(e.CorL[i], "Visible", false) end
	        end

        
	        if Toggles.ESPSkeleton.Value then
	            local bones = char:FindFirstChild("UpperTorso") and Logic.R15Bones or Logic.R6Bones
	            local idx = 0
	            for _, b in ipairs(bones) do
	                idx += 1
	                local p1 = char:FindFirstChild(b[1])
	                local p2 = char:FindFirstChild(b[2])
	                if p1 and p2 then
	                    local s1, o1 = w2v(p1.Position)
	                    local s2, o2 = w2v(p2.Position)
	                    if o1 and o2 then
	                        e.Skel[idx].Color   = Options.ESPSkeletonColor.Value
	                        e.Skel[idx].From    = s1
	                        e.Skel[idx].To      = s2
	                        e.Skel[idx].Visible = true
	                    else e.Skel[idx].Visible = false end
	                else e.Skel[idx].Visible = false end
	            end
	            for i = idx + 1, 14 do e.Skel[i].Visible = false end
	        else
	            for i = 1, 14 do e.Skel[i].Visible = false end
	        end

        
	        if Toggles.ESPHeadDot.Value and head then
	            local hs, ho = w2v(head.Position)
	            if ho then
	                local headTop = w2v(head.Position + Vector3.new(0, head.Size.Y * 0.5, 0))
	                local r = headTop and math.abs(hs.Y - headTop.Y) or 5
	                r = math.clamp(r, 3, 50)
	                e.HDot.Color = Options.ESPHeadDotColor.Value
	                e.HDotS.Position = hs; e.HDotS.Radius = r + 1; e.HDotS.Visible = true
	                e.HDot.Position  = hs; e.HDot.Radius  = r;     e.HDot.Visible  = true
	            else
	                e.HDotS.Visible = false; e.HDot.Visible = false
	            end
	        else
	            e.HDotS.Visible = false; e.HDot.Visible = false
	        end

        
	        if Toggles.ESPTracer.Value then
	            local fp, fo = w2v(hrp.Position - Vector3.new(0, 3, 0))
	            if fo then
	                local bot = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
	                e.Trc.Color = Options.ESPTracerColor.Value
	                e.TrcS.From = bot; e.TrcS.To = fp; e.TrcS.Visible = true
	                e.Trc.From  = bot; e.Trc.To  = fp; e.Trc.Visible  = true
	            else
	                e.TrcS.Visible = false; e.Trc.Visible = false
	            end
	        else
	            e.TrcS.Visible = false; e.Trc.Visible = false
	        end

        
	        if Toggles.ESPHPText.Value and box then
	            local f = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
	            e.HPTxt.Position = Vector2.new(box.X + box.W + 4, box.Y)
	            e.HPTxt.Text     = math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
	            e.HPTxt.Color    = hpColor(f)
	            e.HPTxt.Visible  = true
	        else
	            e.HPTxt.Visible = false
	        end

        
	        if Toggles.ESPHPBar.Value and box then
	            local f   = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
	            local bx  = box.X - 6
	            local top = Vector2.new(bx, box.Y)
	            local bot = Vector2.new(bx, box.Y + box.H)
	            local ft  = Vector2.new(bx, box.Y + box.H * (1 - f))

	            e.BarO.From  = top; e.BarO.To  = bot; e.BarO.Visible  = true
	            e.BarBG.From = top; e.BarBG.To = bot; e.BarBG.Visible = true
	            e.BarF.From  = ft;  e.BarF.To  = bot; e.BarF.Color = hpColor(f); e.BarF.Visible = f > 0
	        else
	            e.BarO.Visible = false; e.BarBG.Visible = false; e.BarF.Visible = false
	        end

        
	        if Toggles.ESPOutline.Value then
	            if not e.HL or e.HL.Parent ~= char then
	                safeRM(e.HL)
	                local hl = Instance.new("Highlight")
	                hl.FillTransparency    = 1
	                hl.OutlineColor        = Options.ESPOutlineColor.Value
	                hl.OutlineTransparency = 0
	                hl.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
	                hl.Parent = char
	                e.HL = hl
	            end
	            e.HL.OutlineColor = Options.ESPOutlineColor.Value
	            e.HL.Enabled = true
	        else
	            if e.HL then e.HL.Enabled = false end
	        end

        
	        if Toggles.CooldownRevealer.Value then
	            if not e.CooldownCleanup then
	                e.RevealGui, e.CooldownCleanup = CreateCooldownBillboard(char, plr, hrp)
	            end
	            if e.RevealGui then e.RevealGui.Enabled = true end
	        else
	            if e.CooldownCleanup then
	                e.CooldownCleanup()
	                e.CooldownCleanup = nil
	                e.RevealGui = nil
	            end
	        end

        
	        if box then
	            local ay = box.Y - 2
	            if Toggles.ESPCharacter.Value then
	                ay = ay - 14
	                local ms = char:GetAttribute("Moveset") or (plr and plr:GetAttribute("Moveset")) or "Unknown"
	                e.CharTxt.Color    = Options.ESPCharacterColor.Value
	                e.CharTxt.Position = Vector2.new(box.CX, ay)
	                e.CharTxt.Text     = "[" .. tostring(ms) .. "]"
	                e.CharTxt.Visible  = true
	            else
	                e.CharTxt.Visible = false
	            end

	            if Toggles.ESPName.Value then
	                ay = ay - 16
	                e.NameTxt.Color    = Options.ESPNameColor.Value
	                e.NameTxt.Position = Vector2.new(box.CX, ay)
	                e.NameTxt.Text     = dName
	                e.NameTxt.Visible  = true
	            else
	                e.NameTxt.Visible = false
	            end
            
	            local by = box.Y + box.H + 2
	            if Toggles.ESPDistance.Value then
	                e.DistTxt.Color    = Options.ESPDistanceColor.Value
	                e.DistTxt.Position = Vector2.new(box.CX, by)
	                e.DistTxt.Text     = math.floor(dist) .. " studs"
	                e.DistTxt.Visible  = true
	                by = by + 14
	            else
	                e.DistTxt.Visible = false
	            end

	            if Toggles.ESPKill.Value then
	                local kills = 0
	                if plr then
	                    local ls = plr:FindFirstChild("leaderstats")
	                    if ls then
	                        local ks = ls:FindFirstChild("Kills") or ls:FindFirstChild("kills") or ls:FindFirstChild("KOs") or ls:FindFirstChild("KO")
	                        if ks then kills = ks.Value end
	                    end
	                end
	                e.KillTxt.Color    = Options.ESPKillColor.Value
	                e.KillTxt.Position = Vector2.new(box.CX, by)
	                e.KillTxt.Text     = "Kills: " .. tostring(kills)
	                e.KillTxt.Visible  = true
	            else
	                e.KillTxt.Visible = false
	            end
	        else
	            e.NameTxt.Visible = false
	            e.CharTxt.Visible = false
	            e.DistTxt.Visible = false
	            e.KillTxt.Visible = false
	        end
	    end

    
	    for char, e in pairs(Logic.ESPObjects) do
	        if not alive[char] or not char.Parent then
	            hideAll(e)
	            if e.HL then e.HL.Enabled = false; safeRM(e.HL) end
	            removeAll(e)
	            Logic.ESPObjects[char] = nil
	        end
	    end
	end)





	UI.ServerListGrp = UI.Tabs.Servers:AddLeftGroupbox("Server List", "list")
	UI.ServerInfoGrp = UI.Tabs.Servers:AddRightGroupbox("Server Details", "info")

	Logic.ServerList = {}
	Logic.ServerMap = {}
	Logic.SelectedServerData = nil

	local function estimateRegion(ping)
	    if ping <= 0 then return "Unknown"
	    elseif ping <= 40 then return "US East / Nearby"
	    elseif ping <= 70 then return "US Central"
	    elseif ping <= 100 then return "US West / Regional"
	    elseif ping <= 140 then return "EU West"
	    elseif ping <= 180 then return "EU East / Middle East"
	    elseif ping <= 220 then return "South America"
	    elseif ping <= 270 then return "East Asia"
	    elseif ping <= 320 then return "Southeast Asia / Oceania"
	    elseif ping <= 400 then return "Africa / South Asia"
	    else return "Very Far" end
	end

	local function pingQualityIcon(ping)
	    if ping <= 60 then return "[+++]"
	    elseif ping <= 120 then return "[++ ]"
	    elseif ping <= 200 then return "[+  ]"
	    else return "[!  ]" end
	end

	local function buildServerMap(serverList)
	    Logic.ServerMap = {}
	    local vals = {}
	    for i, entry in ipairs(serverList) do
	        local label = string.format("%s #%d | %d/%d | %dms%s",
	            pingQualityIcon(entry.Ping),
	            i,
	            entry.Playing,
	            entry.MaxPlayers,
	            entry.Ping,
	            entry.IsCurrent and " [YOU]" or ""
	        )
	        Logic.ServerMap[label] = entry
	        vals[#vals + 1] = label
	    end
	    return vals
	end

	local function updateServerInfo(entry)
	    if not UI.SrvInfoLabel then return end
    
	    if not entry then
	        UI.SrvInfoLabel:SetText("No server selected.\n\nClick 'Refresh Server List' to load servers,\nthen select one from the dropdown.")
	        return
	    end

	    local fillPercent = entry.MaxPlayers > 0 and math.floor((entry.Playing / entry.MaxPlayers) * 100) or 0
	    local fillBar = string.rep("|", math.floor(fillPercent / 5)) .. string.rep(".", 20 - math.floor(fillPercent / 5))

	    local info = string.format(
	        "Job ID:\n%s\n\n" ..
	        "Players: %d / %d (%d%%)\n[%s]\n\n" ..
	        "Ping: %d ms  %s\n" ..
	        "Server FPS: %.1f\n\n" ..
	        "Estimated Region: %s\n" ..
	        "%s",
	        entry.JobId,
	        entry.Playing, entry.MaxPlayers, fillPercent,
	        fillBar,
	        entry.Ping, pingQualityIcon(entry.Ping),
	        entry.FPS,
	        entry.Region,
	        entry.IsCurrent and "\n>> This is YOUR current server <<" or ""
	    )
	    UI.SrvInfoLabel:SetText(info)
	end

	local function updateStatsLabel()
	    if not UI.SrvStatsLabel then return end

	    if #Logic.ServerList == 0 then
	        UI.SrvStatsLabel:SetText("No data. Refresh to load servers.")
	        return
	    end
    
	    local totalPlayers, totalPing, minPing, maxPing = 0, 0, math.huge, 0
	    local fullServers, emptyServers = 0, 0
	    for _, srv in ipairs(Logic.ServerList) do
	        totalPlayers += srv.Playing
	        totalPing += srv.Ping
	        if srv.Ping < minPing then minPing = srv.Ping end
	        if srv.Ping > maxPing then maxPing = srv.Ping end
	        if srv.Playing >= srv.MaxPlayers then fullServers += 1 end
	        if srv.Playing == 0 then emptyServers += 1 end
	    end
	    local avgPing = math.floor(totalPing / #Logic.ServerList)
	    UI.SrvStatsLabel:SetText(string.format(
	        "Total Servers: %d\nTotal Players: %d\n\nAvg Ping: %dms\nBest Ping: %dms\nWorst Ping: %dms\n\nFull Servers: %d\nEmpty Servers: %d",
	        #Logic.ServerList, totalPlayers, avgPing, minPing, maxPing, fullServers, emptyServers
	    ))
	end

	local function refreshDropdown()
	    local vals = buildServerMap(Logic.ServerList)
	    if #vals > 0 then
	        Options.ServerDropdown:SetValues(vals)
	        Options.ServerDropdown:SetValue(vals[1])
	    else
	        Options.ServerDropdown:SetValues({ "No servers found" })
	    end
	    updateStatsLabel()
	end

	local function fetchServers()
	    Logic.ServerList = {}
	    Logic.ServerMap = {}
	    local placeId = game.PlaceId
	    local cursor = ""
	    local maxPages = 10
	    local idx = 0

	    Library:Notify({ Title = "Server Browser", Description = "Fetching servers... This may take a moment.", Time = 4 })

	    for page = 1, maxPages do
	        local url = string.format(
	            "https://games.roblox.com/v1/games/%d/servers/0?sortOrder=2&excludeFullGames=false&limit=100%s",
	            placeId, cursor ~= "" and ("&cursor=" .. cursor) or ""
	        )

	        local ok, res = pcall(game.HttpGet, game, url)
	        if not ok or not res then break end

	        local ok2, data = pcall(HttpService.JSONDecode, HttpService, res)
	        if not ok2 or not data or not data.data then break end

	        for _, srv in ipairs(data.data) do
	            idx += 1
	            local entry = {
	                JobId = srv.id or "",
	                Playing = srv.playing or 0,
	                MaxPlayers = srv.maxPlayers or 0,
	                Ping = srv.ping or 0,
	                FPS = srv.fps or 0,
	                Index = idx,
	                Region = estimateRegion(srv.ping or 0),
	                IsCurrent = (srv.id == game.JobId),
	            }
	            table.insert(Logic.ServerList, entry)
	        end

	        cursor = data.nextPageCursor or ""
	        if cursor == "" then break end
	        task.wait(0.4)
	    end

	    Library:Notify({ Title = "Server Browser", Description = "Found " .. tostring(#Logic.ServerList) .. " servers!", Time = 4 })
	    return Logic.ServerList
	end

	UI.SrvInfoLabel = UI.ServerInfoGrp:AddLabel("SrvInfo", {
	    Text = "No server selected.\n\nClick 'Refresh Server List' to load servers,\nthen select one from the dropdown.",
	    DoesWrap = true,
	})

	UI.ServerInfoGrp:AddDivider()

	UI.ServerInfoGrp:AddButton({
	    Text = "Join Selected Server",
	    Func = function()
	        if not Logic.SelectedServerData then
	            Library:Notify({ Title = "Servers", Description = "No server selected!", Time = 3 })
	            return
	        end
	        if Logic.SelectedServerData.IsCurrent then
	            Library:Notify({ Title = "Servers", Description = "You're already in this server!", Time = 3 })
	            return
	        end
	        Library:Notify({ Title = "Servers", Description = "Teleporting...", Time = 3 })
	        TeleportService:TeleportToPlaceInstance(game.PlaceId, Logic.SelectedServerData.JobId, Player)
	    end,
	    DoubleClick = true,
	    Tooltip = "Double-click to teleport to the selected server",
	})

	UI.ServerInfoGrp:AddButton({
	    Text = "Join Lowest Ping Server",
	    Func = function()
	        if #Logic.ServerList == 0 then
	            Library:Notify({ Title = "Servers", Description = "Refresh the server list first!", Time = 3 })
	            return
	        end
	        local best = nil
	        for _, srv in ipairs(Logic.ServerList) do
	            if not srv.IsCurrent and srv.Playing > 0 and srv.Ping > 0 then
	                if not best or srv.Ping < best.Ping then best = srv end
	            end
	        end
	        if best then
	            Library:Notify({ Title = "Servers", Description = "Joining best ping server (" .. best.Ping .. "ms, " .. best.Playing .. " players)...", Time = 3 })
	            TeleportService:TeleportToPlaceInstance(game.PlaceId, best.JobId, Player)
	        else
	            Library:Notify({ Title = "Servers", Description = "No valid server found!", Time = 3 })
	        end
	    end,
	    DoubleClick = true,
	    Tooltip = "Double-click to join the server with lowest ping",
	})

	UI.ServerInfoGrp:AddButton({
	    Text = "Join Smallest Server",
	    Func = function()
	        if #Logic.ServerList == 0 then
	            Library:Notify({ Title = "Servers", Description = "Refresh the server list first!", Time = 3 })
	            return
	        end
	        local smallest = nil
	        for _, srv in ipairs(Logic.ServerList) do
	            if not srv.IsCurrent and srv.Playing > 0 then
	                if not smallest or srv.Playing < smallest.Playing then smallest = srv end
	            end
	        end
	        if smallest then
	            Library:Notify({ Title = "Servers", Description = "Joining smallest server (" .. smallest.Playing .. " players, " .. smallest.Ping .. "ms)...", Time = 3 })
	            TeleportService:TeleportToPlaceInstance(game.PlaceId, smallest.JobId, Player)
	        else
	            Library:Notify({ Title = "Servers", Description = "No valid server found!", Time = 3 })
	        end
	    end,
	    DoubleClick = true,
	    Tooltip = "Double-click to join the server with fewest players",
	})

	UI.ServerInfoGrp:AddButton({
	    Text = "Join Random Server",
	    Func = function()
	        if #Logic.ServerList == 0 then
	            Library:Notify({ Title = "Servers", Description = "Refresh the server list first!", Time = 3 })
	            return
	        end
	        local candidates = {}
	        for _, srv in ipairs(Logic.ServerList) do
	            if not srv.IsCurrent then table.insert(candidates, srv) end
	        end
	        if #candidates > 0 then
	            local pick = candidates[math.random(1, #candidates)]
	            Library:Notify({ Title = "Servers", Description = "Joining random server (" .. pick.Playing .. " players, " .. pick.Ping .. "ms)...", Time = 3 })
	            TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.JobId, Player)
	        else
	            Library:Notify({ Title = "Servers", Description = "No other servers available!", Time = 3 })
	        end
	    end,
	    DoubleClick = true,
	    Tooltip = "Double-click to join a random server",
	})

	UI.ServerInfoGrp:AddButton({
	    Text = "Rejoin Current Server",
	    Func = function()
	        Library:Notify({ Title = "Servers", Description = "Rejoining...", Time = 3 })
	        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Player)
	    end,
	    DoubleClick = true,
	    Tooltip = "Double-click to rejoin your current server",
	})

	UI.ServerInfoGrp:AddDivider()

	UI.SrvStatsLabel = UI.ServerInfoGrp:AddLabel("SrvStats", {
	    Text = "No data. Refresh to load servers.",
	    DoesWrap = true,
	})

	UI.ServerListGrp:AddButton({
	    Text = "Refresh Server List",
	    Func = function()
	        task.spawn(function()
	            fetchServers()
	            refreshDropdown()
	        end)
	    end,
	    DoubleClick = false,
	    Tooltip = "Fetches all available servers (up to ~1000)",
	})

	UI.ServerListGrp:AddDivider()

	UI.ServerListGrp:AddDropdown("ServerDropdown", {
	    Values = { "Click 'Refresh' to load servers" },
	    Default = 1,
	    Multi = false,
	    Text = "Select Server",
	    Searchable = true,
	    MaxVisibleDropdownItems = 10,
	    Tooltip = "[+++] = Great ping | [!  ] = Poor ping",
	    Callback = function(Value)
	        Logic.SelectedServerData = Logic.ServerMap[Value]
	        updateServerInfo(Logic.SelectedServerData)
	    end,
	})

	UI.ServerListGrp:AddDivider()

	UI.ServerListGrp:AddDropdown("ServerSortBy", {
	    Values = { "Default (Roblox)", "Most Players", "Least Players", "Lowest Ping", "Highest Ping", "Highest FPS" },
	    Default = 1,
	    Multi = false,
	    Text = "Sort By",
	    Tooltip = "Re-sorts the server list",
	    Callback = function(Value)
	        if #Logic.ServerList == 0 then return end

	        local sorted = {}
	        for i, v in ipairs(Logic.ServerList) do sorted[i] = v end

	        if Value == "Most Players" then
	            table.sort(sorted, function(a, b) return a.Playing > b.Playing end)
	        elseif Value == "Least Players" then
	            table.sort(sorted, function(a, b) return a.Playing < b.Playing end)
	        elseif Value == "Lowest Ping" then
	            table.sort(sorted, function(a, b) return a.Ping < b.Ping end)
	        elseif Value == "Highest Ping" then
	            table.sort(sorted, function(a, b) return a.Ping > b.Ping end)
	        elseif Value == "Highest FPS" then
	            table.sort(sorted, function(a, b) return a.FPS > b.FPS end)
	        end

	        local vals = buildServerMap(sorted)
	        Options.ServerDropdown:SetValues(vals)
	        if #vals > 0 then Options.ServerDropdown:SetValue(vals[1]) end
	    end,
	})

	UI.ServerListGrp:AddSlider("MinPlayersFilter", {
	    Text = "Min Players Filter",
	    Default = 0,
	    Min = 0,
	    Max = 50,
	    Rounding = 0,
	    Tooltip = "Only show servers with at least this many players",
	})

	UI.ServerListGrp:AddSlider("MaxPingFilter", {
	    Text = "Max Ping Filter",
	    Default = 999,
	    Min = 10,
	    Max = 999,
	    Rounding = 0,
	    Tooltip = "Only show servers with ping below this value (999 = no filter)",
	})

	UI.ServerListGrp:AddButton({
	    Text = "Apply Filters",
	    Func = function()
	        if #Logic.ServerList == 0 then
	            Library:Notify({ Title = "Servers", Description = "Refresh the server list first!", Time = 3 })
	            return
	        end
	        local minP = Options.MinPlayersFilter.Value
	        local maxPing = Options.MaxPingFilter.Value

	        local filtered = {}
	        for _, entry in ipairs(Logic.ServerList) do
	            if entry.Playing >= minP and (maxPing >= 999 or entry.Ping <= maxPing) then
	                table.insert(filtered, entry)
	            end
	        end

	        local vals = buildServerMap(filtered)
	        Options.ServerDropdown:SetValues(#vals > 0 and vals or { "No servers match filters" })
	        if #vals > 0 then Options.ServerDropdown:SetValue(vals[1]) end
	        Library:Notify({ Title = "Servers", Description = "Showing " .. #vals .. " servers after filtering.", Time = 3 })
	    end,
	    Tooltip = "Apply min players and max ping filters",
	})

	task.spawn(function()
	    task.wait(2)
	    fetchServers()
	    refreshDropdown()
	end)





	UI.UnloadGroup = UI.Tabs.UISettings:AddLeftGroupbox("BFC")
	UI.UnloadGroup:AddButton("Unload BFC", function() Library:Unload() end)




	Library:OnUnload(function()
	    if Logic.Connections.ESP then Logic.Connections.ESP:Disconnect() end
	    if Logic.Connections.LockZoom then Logic.Connections.LockZoom:Disconnect() end
	    if Logic.Connections.PlayerAdded then Logic.Connections.PlayerAdded:Disconnect() end
	    if Logic.Connections.PlayerRemoving then Logic.Connections.PlayerRemoving:Disconnect() end
	    if Logic.Connections.DashInput then Logic.Connections.DashInput:Disconnect() end
	    pcall(function() RunService:UnbindFromRenderStep("RazorbillTargetLock") end)
    
	    if Logic.LockState.ESPGui then 
	        pcall(function() Logic.LockState.ESPGui:Destroy() end)
	    end
	    if Logic.LockState.LockBodyGyro then
	        pcall(function() Logic.LockState.LockBodyGyro:Destroy() end)
	    end
    
    
	    if Logic.LockState.FOVCircle then pcall(function() Logic.LockState.FOVCircle:Remove() end) end
	    if Logic.LockState.TargetInfoName then pcall(function() Logic.LockState.TargetInfoName:Remove() end) end
	    if Logic.LockState.TargetInfoHP then pcall(function() Logic.LockState.TargetInfoHP:Remove() end) end
	    if Logic.LockState.TargetInfoDist then pcall(function() Logic.LockState.TargetInfoDist:Remove() end) end
	    if Logic.LockState.TargetInfoLine then pcall(function() Logic.LockState.TargetInfoLine:Remove() end) end
	    stopPathfinding() 
	    if workspace.CurrentCamera then
	        workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	        local char = Player.Character
	        local hum = char and char:FindFirstChildOfClass("Humanoid")
	        if hum then 
	            workspace.CurrentCamera.CameraSubject = hum 
	            hum.AutoRotate = true
	        end
	    end

	    for _, e in pairs(Logic.ESPObjects) do
	        hideAll(e)
	        removeAll(e)
	    end
	    Logic.ESPObjects = {}
	end)
	-- extra config layer: persists every BFC control (Toggles / Options) to TBO_BFC_extra.json, independent of lib config
	do
	    local EXTRA_FILE = "TBO_BFC_extra.json"
	    local save_pending = false

	    local function snapshot()
	        local data = { toggles = {}, options = {} }

	        for id, obj in pairs(Toggles) do
	            if type(obj.Value) == "boolean" then
	                data.toggles[id] = obj.Value
	            end
	        end

	        for id, obj in pairs(Options) do
	            if obj.Type == "Slider" and type(obj.Value) == "number" then
	                data.options[id] = obj.Value
	            elseif obj.Type == "Dropdown" and type(obj.Value) == "string" then
	                data.options[id] = obj.Value
	            end
	        end

	        return data
	    end

	    local function save_extra()
	        if save_pending or not writefile then
	            return
	        end

	        save_pending = true

	        task.delay(1, function()
	            save_pending = false

	            pcall(function()
	                writefile(EXTRA_FILE, HttpService:JSONEncode(snapshot()))
	            end)
	        end)
	    end

	    local function load_extra()
	        if not (isfile and readfile and isfile(EXTRA_FILE)) then
	            return
	        end

	        local ok, data = pcall(function()
	            return HttpService:JSONDecode(readfile(EXTRA_FILE))
	        end)

	        if not ok or type(data) ~= "table" then
	            return
	        end

	        for id, v in pairs(type(data.options) == "table" and data.options or {}) do
	            local obj = Options[id]

	            if obj and obj.Type == "Slider" and type(v) == "number" then
	                pcall(obj.SetValue, obj, v)
	            elseif obj and obj.Type == "Dropdown" and type(v) == "string" and table.find(obj.Values, v) then
	                pcall(obj.SetValue, obj, v)
	            end
	        end

	        for id, v in pairs(type(data.toggles) == "table" and data.toggles or {}) do
	            local obj = Toggles[id]

	            if obj and type(v) == "boolean" then
	                pcall(obj.SetValue, obj, v)
	            end
	        end
	    end

	    load_extra()

	    for _, obj in pairs(Toggles) do
	        obj:OnChanged(save_extra)
	    end

	    for _, obj in pairs(Options) do
	        if obj.Type == "Slider" or obj.Type == "Dropdown" then
	            obj:OnChanged(save_extra)
	        end
	    end

	    save_extra()
	end
	end

	bfc_port(BFC, Notify)
	-- BFC-END

	local autoloadConfig = lib:GetAutoloadConfig()

	if autoloadConfig then
		lib:LoadConfig(autoloadConfig)
	end
end
