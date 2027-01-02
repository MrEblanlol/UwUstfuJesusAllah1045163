-- Realistic Home Defense | silent aim + camera aimbot + legit aim humanizer + chams with name tags + auto sprint + no fall damage + gun mods + touch layout editor | Luau, Roblox executor (RHD UI) | ACS framework as dumped, place_version 4916

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

-- ===== build-dependent data (source: Realistic_Home_defense_Dump, place_version 4916) =====
local GAME = {
    GameId = 10769857262,       -- meta.json game_id
    ConfigFile = "RHD_SilentAim.json",
    -- CastRay (ACS_Framework) raycasts one segment per frame. Ballistics.MAX_RANGE = 7000 and
    -- Config.MinBulletSpeed = 420000 make every bullet segment ~7000 studs; LaserCast uses exactly 1000.
    BulletSegmentMin = 2000,
}

-- Ballistics.Zone name tables: only these parts register damage (HumanoidRootPart has no zone)
local ZONE_PARTS = {
    Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
    ["Right Arm"] = true, ["Left Arm"] = true, RightUpperArm = true, RightLowerArm = true, RightHand = true,
    LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
    ["Right Leg"] = true, ["Left Leg"] = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
    LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
}

local AIM_SETS = {
    Head = { "Head" },
    Torso = { "UpperTorso", "Torso" }, -- R15, R6 (first one found)
    Closest = {
        "Head", "UpperTorso", "Torso", "LowerTorso",
        "Right Arm", "Left Arm", "RightUpperArm", "LeftUpperArm",
        "Right Leg", "Left Leg", "RightUpperLeg", "LeftUpperLeg",
    },
}
AIM_SETS["T/H"] = AIM_SETS.Torso -- placeholder so the saved setting validates; the real part comes from effective_aim_part()
local AIM_ORDER = { "Head", "Torso", "Closest", "T/H" }

-- T/H: torso for 6-8 of your kills, then head for 1-3 of your kills, then it starts over with new random counts.
-- Only kills count (see the KillFeed hook in the UI section), not shots or hits.
local TH_TORSO_KILLS = { 6, 8 }
local TH_HEAD_KILLS = { 1, 3 }
local th_rng = Random.new()
local TH = { phase = "Torso", left = 0 }
local on_th_change = nil -- set to refresh_ui once the UI exists

local function th_reset()
    TH.phase = "Torso"
    TH.left = th_rng:NextInteger(TH_TORSO_KILLS[1], TH_TORSO_KILLS[2])
    if on_th_change then
        on_th_change()
    end
end
th_reset()

local function th_on_kill()
    TH.left = TH.left - 1
    if TH.left <= 0 then
        if TH.phase == "Torso" then
            TH.phase = "Head"
            TH.left = th_rng:NextInteger(TH_HEAD_KILLS[1], TH_HEAD_KILLS[2])
        else
            TH.phase = "Torso"
            TH.left = th_rng:NextInteger(TH_TORSO_KILLS[1], TH_TORSO_KILLS[2])
        end
    end
    if on_th_change then
        on_th_change()
    end
end

local function effective_aim_part(setting)
    if setting == "T/H" then
        return TH.phase
    end
    return setting
end

local DEFAULTS = {
    Enabled = true,
    TeamCheck = true,
    KillCheck = true,
    WallCheck = true, -- not in the UI: always on, also drives the visible/red chams
    Chams = true,
    Names = true, -- small display name above each chams target, follows the chams color
    ShowFov = true,
    FovRadius = 150, -- pixels from screen center, shared by silent aim and aimbot
    Penetrate = true, -- wall check treats breakable glass as open: CastRay lets bullets through it, so targets behind it stay valid
    NoFallDamage = false, -- lands you on a brief client-only platform before a fall gets long enough to hurt, see the no fall damage section
    NoFallState = false, -- second, independent way: keeps the Freefall humanoid state disabled so the game's fall measuring never starts, see the no fall damage section
    AutoSprint = false, -- taps the game's own mobile Sprint button while you move; needs getconnections or firesignal
    ForceAuto = false, -- hold Fire and semi/burst/bolt/pump guns keep firing at the gun's own cycle speed, see the force auto section
    NoRecoil = false, -- ACS Config recoil scales (CameraRecoilScale, GunRecoilScale, CameraShake, CameraJolt, RumbleAngle) times RecoilKeep, see the gun mods section
    RecoilKeep = 0, -- fraction of the game's recoil that stays while No recoil is on (0 = none)
    NoSpread = false, -- live gun settings: MinSpread, MaxSpread, AimInaccuracyStepAmount, WalkMult set to 0
    NoSway = false, -- GunSway.Settings BreathRested, WanderRested, BreathAimed times SwayKeep
    SwayKeep = 0, -- fraction of the idle breathing and wander that stays while No sway is on (0 = none)
    RapidFire = false, -- live gun settings: ShootRate times FireRateMul
    FireRateMul = 1.5, -- uncalibrated
    UnlockAuto = false, -- live gun settings: FireModes.Auto and ChangeFiremode on for semi, burst and auto guns; cycle with the fire mode key
    FastAds = false, -- live gun settings: adsTime times AdsTimeMul
    AdsTimeMul = 0.3, -- uncalibrated
    FastDraw = false, -- TransitionTiming.Settings Pace, Ready.Up/Down, Run.Into/Out times DrawTimeMul; ready times are cached per equip, so re-equip once
    DrawTimeMul = 0.5, -- uncalibrated
    InfAmmo = false, -- keeps the mag counter (an upvalue of Shoot) at mag size and the reserve counter (an upvalue of Reload) at StoredAmmo; each needs a unique HUD match
    FireWhileRunning = false, -- GunControl.TooFast reports false, so Fire is not blocked while running
    NoAirLimits = false, -- GunControl.Airborne reports false: aim, weapon switch and the other in-air refusals are lifted
    Legit = true, -- humanized aim: hit chance, random hitbox offsets, head/body mix, reaction time, speed-capped pull, see the LEGIT block
    LegitHit = 0.78, -- centre of the per-target hit chance (rolled within +-0.08 of it)
    LegitGate = 7, -- degrees: silent aim only corrects a shot when the crosshair is already this close to the target point
    LegitTurn = 480, -- degrees per second: hard cap on the camera pull speed
    LegitReact = 185, -- milliseconds: reaction time on a new target (rolled within +-20% of it)
    Aimbot = false, -- camera aimbot, independent of silent aim
    AimStrength = 0.35, -- fraction of the remaining angle closed per frame at 60 fps (1.0 = hard lock), uncalibrated
    AimPart = "Head",
}

-- ===== legit aim tuning (all values are uncalibrated starting points, not measured on this game) =====
-- Applies only while Cfg.Legit is on. Ranges are { min, max }, rolled fresh each time they are used.
local LEGIT = {
    -- "pro" profile: faster and tighter than a casual player, still far from a perfect lock
    -- hit chance, gate, turn cap and reaction time are menu settings now: Cfg.LegitHit / LegitGate / LegitTurn / LegitReact
    OffsetFrac = 0.24,               -- redirect point is random inside +-this fraction of the part size (stays inside the hitbox)
    HeadShare = { Head = 0.72, Torso = 0.1, Closest = 0.35 }, -- per shot chance of a head hit, by the Aim part setting
    THHeadShare = 0.9,               -- T/H while it is in its head phase
    THTorsoShare = 0.07,             -- T/H while it is in its torso phase
    SwitchDelay = { 0.18, 0.32 },    -- seconds a different target must stay the best one before the lock moves to it
    LoseGrace = 0.25,                -- seconds a blocked or out-of-FOV target is held before the lock is dropped
    DriftEvery = { 0.3, 0.8 },       -- seconds between new drift goals for the camera aim point
    DriftFrac = 0.22,                -- drift goal is random inside +-this fraction of the part size
    DriftRate = 3.5,                 -- how fast the aim point follows its goal (per second)
    NoiseDeg = 0.05,                 -- amplitude of the smooth wobble on the camera aim, degrees
}
local legit_rng = Random.new()

-- ===== environment checks =====
local genv = getgenv and getgenv() or _G
local function warn_msg(text)
    warn("[RHD-SA] " .. text)
end

-- getgenv().RHD_SA_DEBUG = true prints why silent aim / the aimbot did or did not act, once per change of reason
local legit_last_dbg = {}
local function legit_dbg(key, msg)
    if genv.RHD_SA_DEBUG and legit_last_dbg[key] ~= msg then
        legit_last_dbg[key] = msg
        print("[RHD-SA] " .. key .. ": " .. msg)
    end
end

if genv.RHD_SA and type(genv.RHD_SA.unload) == "function" then
    pcall(genv.RHD_SA.unload)
end

if game.GameId ~= GAME.GameId and not genv.RHD_SA_FORCE then
    warn_msg("GameId " .. tostring(game.GameId) .. " is not the dumped game (" .. GAME.GameId .. "). Set getgenv().RHD_SA_FORCE = true to run anyway.")
    return
end
for _, api in ipairs({ "hookmetamethod", "getnamecallmethod", "checkcaller", "newcclosure" }) do
    if type(genv[api]) ~= "function" then
        warn_msg("executor is missing " .. api .. ", silent aim cannot hook Raycast")
        return
    end
end

-- ===== RHD UI =====
-- The menu is built here, no download. Look and layout come from RHD_UI.lua (dark window, blue accent, drag bar with - and X,
-- footer with timezone and @name, round "pill" button while minimized, button on the right edge). Method names match what the
-- menu code needs: CreateWindow / CreateTab / CreateSection / CreateToggle / CreateSlider / CreateDropdown / CreateLabel /
-- CreateButton, plus CreateProfile (avatar card) and CreateLockButton (side button). Element:Set(value, silent) updates the
-- visuals and runs the callback unless silent is true. Creating an element never runs its callback.
local function create_ui_lib()
    local TweenService = game:GetService("TweenService")

    local COLOR = {
        window = Color3.fromRGB(11, 13, 19),
        window_stroke = Color3.fromRGB(40, 54, 84),
        bar = Color3.fromRGB(15, 18, 26),
        row = Color3.fromRGB(23, 28, 40),
        card = Color3.fromRGB(18, 22, 32),
        footer = Color3.fromRGB(13, 16, 23),
        off = Color3.fromRGB(36, 43, 58),
        on = Color3.fromRGB(34, 78, 196),
        accent = Color3.fromRGB(122, 166, 255),
        edge = Color3.fromRGB(64, 118, 240),
        text = Color3.fromRGB(236, 241, 250),
        dim = Color3.fromRGB(138, 150, 174),
        close = Color3.fromRGB(235, 86, 98),
    }
    local WINDOW_SIZE = Vector2.new(520, 340)

    local function make(class, props, parent)
        local inst = Instance.new(class)
        for k, v in pairs(props) do
            inst[k] = v
        end
        inst.Parent = parent
        return inst
    end

    local function round(radius, parent)
        return make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
    end

    local function pad(top, bottom, left, right, parent)
        return make("UIPadding", {
            PaddingTop = UDim.new(0, top),
            PaddingBottom = UDim.new(0, bottom),
            PaddingLeft = UDim.new(0, left),
            PaddingRight = UDim.new(0, right),
        }, parent)
    end

    local function tween(inst, seconds, props)
        TweenService:Create(inst, TweenInfo.new(seconds), props):Play()
    end

    local function run_callback(fn, ...)
        if type(fn) ~= "function" then
            return
        end
        local ok, err = pcall(fn, ...)
        if not ok then
            warn_msg("menu callback failed: " .. tostring(err))
        end
    end

    local function decimals_of(step)
        local d = 0
        while d < 3 and math.abs(step * 10 ^ d - math.floor(step * 10 ^ d + 0.5)) > 1e-6 do
            d = d + 1
        end
        return d
    end

    local function snap(value, lo, hi, step, dec)
        local snapped = math.clamp(lo + math.floor((value - lo) / step + 0.5) * step, lo, hi)
        return tonumber(string.format("%." .. dec .. "f", snapped)) or snapped
    end

    local function pick_parent()
        local ok, hui = pcall(function()
            return gethui and gethui() or nil
        end)
        if ok and typeof(hui) == "Instance" then
            return hui
        end
        local ok_core = pcall(function()
            return CoreGui.Name
        end)
        return ok_core and CoreGui or LocalPlayer:WaitForChild("PlayerGui")
    end

    local Lib = {}
    local current = nil -- { sg, conns, set_open }

    function Lib:CreateWindow(opts)
        opts = opts or {}
        if current then
            Lib:Destroy()
        end
        if genv.RHD_SA_UI then
            pcall(function()
                genv.RHD_SA_UI:Destroy()
            end)
            genv.RHD_SA_UI = nil
        end

        local conns = {}
        local function connect(signal, fn)
            local c = signal:Connect(fn)
            conns[#conns + 1] = c
            return c
        end

        local sg = make("ScreenGui", {
            Name = "RHD_SA_Menu",
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            DisplayOrder = 1000,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        }, nil)
        -- same reason as the overlay gui: a notch inset would shift what InputObject.Position is measured against
        pcall(function()
            sg.ScreenInsets = Enum.ScreenInsets.None
        end)
        sg.Parent = pick_parent()
        genv.RHD_SA_UI = sg

        -- window
        local win = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(WINDOW_SIZE.X, WINDOW_SIZE.Y),
            BackgroundColor3 = COLOR.window,
            BorderSizePixel = 0,
            Active = true,
        }, sg)
        round(10, win)
        make("UIStroke", { Color = COLOR.window_stroke, Thickness = 1.2 }, win)

        local top = make("Frame", {
            Size = UDim2.new(1, 0, 0, 42),
            BackgroundColor3 = COLOR.bar,
            BorderSizePixel = 0,
        }, win)
        round(10, top)

        make("TextLabel", {
            Size = UDim2.new(1, -90, 1, 0),
            Position = UDim2.fromOffset(14, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = COLOR.text,
            Text = tostring(opts.Name or ""),
        }, top)

        local minb = make("TextButton", {
            Size = UDim2.fromOffset(26, 24),
            Position = UDim2.new(1, -64, 0.5, -12),
            BackgroundColor3 = COLOR.row,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            TextColor3 = COLOR.text,
            Text = "-",
        }, top)
        round(6, minb)

        local clsb = make("TextButton", {
            Size = UDim2.fromOffset(26, 24),
            Position = UDim2.new(1, -34, 0.5, -12),
            BackgroundColor3 = COLOR.row,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = COLOR.close,
            Text = "X",
        }, top)
        round(6, clsb)

        local tab_strip = make("Frame", {
            Position = UDim2.fromOffset(10, 48),
            Size = UDim2.new(1, -20, 0, 26),
            BackgroundTransparency = 1,
        }, win)
        make("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, tab_strip)

        -- footer
        local foot = make("Frame", {
            Size = UDim2.new(1, 0, 0, 22),
            Position = UDim2.new(0, 0, 1, -22),
            BackgroundColor3 = COLOR.footer,
            BorderSizePixel = 0,
        }, win)
        round(10, foot)
        make("TextLabel", {
            Size = UDim2.new(0.55, -10, 1, 0),
            Position = UDim2.fromOffset(10, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = COLOR.dim,
            Text = os.date("%Z") or "UTC",
        }, foot)
        make("TextLabel", {
            Size = UDim2.new(0.45, -10, 1, 0),
            Position = UDim2.new(0.55, 0, 0, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextColor3 = COLOR.accent,
            Text = "@" .. LocalPlayer.Name,
        }, foot)

        -- pill: shown instead of the window while it is minimized
        local pill = make("TextButton", {
            Size = UDim2.fromOffset(96, 34),
            Position = UDim2.new(0, 14, 0.5, -17),
            BackgroundColor3 = COLOR.bar,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = COLOR.text,
            Text = tostring(opts.PillText or opts.Name or ""),
            Visible = false,
        }, sg)
        round(17, pill)
        make("UIStroke", { Color = COLOR.edge, Thickness = 1.4 }, pill)

        local function set_open(open)
            win.Visible = open
            pill.Visible = not open
        end
        minb.MouseButton1Click:Connect(function()
            set_open(false)
        end)
        pill.MouseButton1Click:Connect(function()
            set_open(true)
        end)
        clsb.MouseButton1Click:Connect(function()
            if opts.OnClose then
                run_callback(opts.OnClose)
            else
                Lib:Destroy()
            end
        end)

        local ok_key, toggle_key = pcall(function()
            return Enum.KeyCode[opts.ToggleUIKeybind or "K"]
        end)
        if not ok_key or toggle_key == nil then
            toggle_key = Enum.KeyCode.K
        end
        connect(UserInputService.InputBegan, function(input, processed)
            if not processed and input.KeyCode == toggle_key then
                set_open(not win.Visible)
            end
        end)

        -- drag: the window by its bar, a slider by its track (one active drag at a time)
        local drag_from, drag_pos = nil, nil
        local slider_drag = nil -- { apply = function(x), release = function() }
        top.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                drag_from, drag_pos = input.Position, win.Position
            end
        end)
        connect(UserInputService.InputChanged, function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if slider_drag then
                slider_drag.apply(input.Position.X)
            elseif drag_from then
                local d = input.Position - drag_from
                win.Position = UDim2.new(drag_pos.X.Scale, drag_pos.X.Offset + d.X, drag_pos.Y.Scale, drag_pos.Y.Offset + d.Y)
            end
        end)
        connect(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                drag_from = nil
                if slider_drag then
                    local d = slider_drag
                    slider_drag = nil
                    d.release()
                end
            end
        end)

        current = { sg = sg, conns = conns, set_open = set_open }

        local Window = {}
        local tabs = {}

        local function select_tab(entry)
            for _, t in ipairs(tabs) do
                local active = t == entry
                t.page.Visible = active
                tween(t.button, 0.14, {
                    BackgroundColor3 = active and COLOR.on or COLOR.row,
                    TextColor3 = active and COLOR.text or COLOR.dim,
                })
            end
        end

        function Window:CreateTab(name)
            local Tab = {}
            local button = make("TextButton", {
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.new(0, 0, 1, 0),
                BackgroundColor3 = COLOR.row,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                TextColor3 = COLOR.dim,
                Text = tostring(name),
                LayoutOrder = #tabs + 1,
            }, tab_strip)
            round(6, button)
            pad(0, 0, 12, 12, button)

            local page = make("ScrollingFrame", {
                Position = UDim2.fromOffset(10, 80),
                Size = UDim2.new(1, -20, 1, -110),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = COLOR.edge,
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.new(),
                Visible = false,
            }, win)
            make("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, page)

            local entry = { button = button, page = page }
            tabs[#tabs + 1] = entry
            button.MouseButton1Click:Connect(function()
                select_tab(entry)
            end)
            if #tabs == 1 then
                select_tab(entry)
            end

            local order = 0
            local function next_order()
                order = order + 1
                return order
            end
            local function row_frame(height, color)
                local row = make("Frame", {
                    Size = UDim2.new(1, -4, 0, height),
                    BackgroundColor3 = color or COLOR.row,
                    BorderSizePixel = 0,
                    LayoutOrder = next_order(),
                }, page)
                round(6, row)
                return row
            end
            local function row_label(row, text)
                return make("TextLabel", {
                    Size = UDim2.new(1, -60, 1, 0),
                    Position = UDim2.fromOffset(10, 0),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham,
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = COLOR.text,
                    Text = tostring(text),
                }, row)
            end

            function Tab:CreateSection(text)
                make("TextLabel", {
                    Size = UDim2.new(1, -4, 0, 16),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = COLOR.accent,
                    Text = string.upper(tostring(text)),
                    LayoutOrder = next_order(),
                }, page)
            end

            function Tab:CreateProfile()
                local card = row_frame(54, COLOR.card)
                local avatar = make("ImageLabel", {
                    Size = UDim2.fromOffset(40, 40),
                    Position = UDim2.fromOffset(7, 7),
                    BackgroundColor3 = COLOR.window,
                    Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LocalPlayer.UserId),
                }, card)
                round(999, avatar)
                make("TextLabel", {
                    Size = UDim2.new(1, -56, 1, 0),
                    Position = UDim2.fromOffset(54, 0),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = COLOR.text,
                    Text = LocalPlayer.DisplayName .. "  (@" .. LocalPlayer.Name .. ")",
                }, card)
            end

            function Tab:CreateToggle(o)
                local row = row_frame(32)
                row_label(row, o.Name)
                local sw = make("TextButton", {
                    Size = UDim2.fromOffset(38, 20),
                    Position = UDim2.new(1, -46, 0.5, -10),
                    BackgroundColor3 = COLOR.off,
                    Text = "",
                }, row)
                round(999, sw)
                local knob = make("Frame", {
                    Size = UDim2.fromOffset(16, 16),
                    Position = UDim2.fromOffset(2, 2),
                    BackgroundColor3 = COLOR.text,
                    BorderSizePixel = 0,
                }, sw)
                round(999, knob)

                local element = { Value = false }
                local function paint(animate)
                    local props_sw = { BackgroundColor3 = element.Value and COLOR.on or COLOR.off }
                    local props_knob = { Position = element.Value and UDim2.new(1, -18, 0.5, -8) or UDim2.fromOffset(2, 2) }
                    if animate then
                        tween(sw, 0.14, props_sw)
                        tween(knob, 0.14, props_knob)
                    else
                        sw.BackgroundColor3 = props_sw.BackgroundColor3
                        knob.Position = props_knob.Position
                    end
                end
                function element:Set(value, silent)
                    element.Value = value == true
                    paint(true)
                    if not silent then
                        run_callback(o.Callback, element.Value)
                    end
                end
                sw.MouseButton1Click:Connect(function()
                    element:Set(not element.Value)
                end)
                element.Value = o.CurrentValue == true
                paint(false)
                return element
            end

            function Tab:CreateSlider(o)
                local lo, hi = o.Range[1], o.Range[2]
                local step = o.Increment or 1
                local dec = decimals_of(step)
                local suffix = o.Suffix or ""

                local row = row_frame(46)
                make("TextLabel", {
                    Size = UDim2.new(1, -110, 0, 20),
                    Position = UDim2.fromOffset(10, 4),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham,
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextColor3 = COLOR.text,
                    Text = tostring(o.Name),
                }, row)
                local value_label = make("TextLabel", {
                    Size = UDim2.fromOffset(96, 20),
                    Position = UDim2.new(1, -106, 0, 4),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextColor3 = COLOR.accent,
                    Text = "",
                }, row)
                -- tall transparent hit area so a finger can grab the thin track
                local hit = make("TextButton", {
                    Size = UDim2.new(1, -20, 0, 18),
                    Position = UDim2.fromOffset(10, 25),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                }, row)
                local track = make("Frame", {
                    Size = UDim2.new(1, 0, 0, 4),
                    Position = UDim2.fromOffset(0, 7),
                    BackgroundColor3 = COLOR.off,
                    BorderSizePixel = 0,
                }, hit)
                round(999, track)
                local fill = make("Frame", {
                    Size = UDim2.fromScale(0, 1),
                    BackgroundColor3 = COLOR.on,
                    BorderSizePixel = 0,
                }, track)
                round(999, fill)
                local knob = make("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Size = UDim2.fromOffset(12, 12),
                    Position = UDim2.fromScale(0, 0.5),
                    BackgroundColor3 = COLOR.text,
                    BorderSizePixel = 0,
                }, track)
                round(999, knob)

                local element = { Value = lo }
                local function paint()
                    local ratio = hi > lo and math.clamp((element.Value - lo) / (hi - lo), 0, 1) or 0
                    fill.Size = UDim2.fromScale(ratio, 1)
                    knob.Position = UDim2.fromScale(ratio, 0.5)
                    local text = string.format("%." .. dec .. "f", element.Value)
                    if suffix == "%" then
                        text = text .. "%"
                    elseif suffix ~= "" then
                        text = text .. " " .. suffix
                    end
                    value_label.Text = text
                end
                function element:Set(value, silent)
                    if type(value) ~= "number" or value ~= value then
                        return
                    end
                    local snapped = snap(value, lo, hi, step, dec)
                    local changed = snapped ~= element.Value
                    element.Value = snapped
                    paint()
                    if changed and not silent then
                        run_callback(o.Callback, snapped)
                    end
                end

                hit.InputBegan:Connect(function(input)
                    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                        return
                    end
                    local function apply(x)
                        local width = math.max(track.AbsoluteSize.X, 1)
                        local ratio = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
                        element:Set(lo + ratio * (hi - lo))
                    end
                    page.ScrollingEnabled = false
                    slider_drag = {
                        apply = apply,
                        release = function()
                            page.ScrollingEnabled = true
                        end,
                    }
                    apply(input.Position.X)
                end)

                element.Value = snap(type(o.CurrentValue) == "number" and o.CurrentValue or lo, lo, hi, step, dec)
                paint()
                return element
            end

            function Tab:CreateDropdown(o)
                local container = make("Frame", {
                    Size = UDim2.new(1, -4, 0, 32),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = next_order(),
                }, page)
                make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, container)

                local header = make("Frame", {
                    Size = UDim2.new(1, 0, 0, 32),
                    BackgroundColor3 = COLOR.row,
                    BorderSizePixel = 0,
                    LayoutOrder = 1,
                }, container)
                round(6, header)
                row_label(header, o.Name)
                local field = make("TextButton", {
                    Size = UDim2.fromOffset(120, 22),
                    Position = UDim2.new(1, -130, 0.5, -11),
                    BackgroundColor3 = COLOR.off,
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    TextColor3 = COLOR.text,
                    Text = "",
                }, header)
                round(6, field)

                local options_frame = make("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = COLOR.card,
                    BorderSizePixel = 0,
                    Visible = false,
                    LayoutOrder = 2,
                }, container)
                round(6, options_frame)
                pad(4, 4, 4, 4, options_frame)
                make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, options_frame)

                local element = { Value = nil }
                local option_buttons = {}
                local function paint()
                    field.Text = tostring(element.Value or "")
                    for option, ob in pairs(option_buttons) do
                        ob.TextColor3 = option == element.Value and COLOR.accent or COLOR.text
                    end
                end
                function element:Set(choice, silent)
                    if type(choice) == "table" then
                        choice = choice[1]
                    end
                    if option_buttons[choice] == nil then
                        return
                    end
                    element.Value = choice
                    paint()
                    if not silent then
                        run_callback(o.Callback, choice)
                    end
                end
                for index, option in ipairs(o.Options or {}) do
                    local ob = make("TextButton", {
                        Size = UDim2.new(1, 0, 0, 26),
                        BackgroundColor3 = COLOR.row,
                        Font = Enum.Font.GothamMedium,
                        TextSize = 11,
                        TextColor3 = COLOR.text,
                        Text = tostring(option),
                        LayoutOrder = index,
                    }, options_frame)
                    round(5, ob)
                    option_buttons[option] = ob
                    ob.MouseButton1Click:Connect(function()
                        options_frame.Visible = false
                        element:Set(option)
                    end)
                end
                field.MouseButton1Click:Connect(function()
                    options_frame.Visible = not options_frame.Visible
                end)

                local initial = o.CurrentOption
                if type(initial) == "table" then
                    initial = initial[1]
                end
                element.Value = option_buttons[initial] and initial or nil
                paint()
                return element
            end

            function Tab:CreateLabel(text)
                local row = make("Frame", {
                    Size = UDim2.new(1, -4, 0, 28),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = COLOR.card,
                    BorderSizePixel = 0,
                    LayoutOrder = next_order(),
                }, page)
                round(6, row)
                pad(7, 7, 10, 10, row)
                local lbl = make("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.Gotham,
                    TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextWrapped = true,
                    TextColor3 = COLOR.dim,
                    Text = tostring(text),
                }, row)
                local element = {}
                function element:Set(new_text)
                    lbl.Text = tostring(new_text)
                end
                return element
            end

            function Tab:CreateButton(o)
                local btn = make("TextButton", {
                    Size = UDim2.new(1, -4, 0, 32),
                    BackgroundColor3 = COLOR.row,
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    TextColor3 = COLOR.text,
                    Text = tostring(o.Name),
                    LayoutOrder = next_order(),
                }, page)
                round(6, btn)
                btn.MouseButton1Click:Connect(function()
                    run_callback(o.Callback)
                end)
                return btn
            end

            return Tab
        end

        -- side button on the right edge, a quick toggle that lives outside the window (visible while the window is minimized)
        function Window:CreateLockButton(o)
            o = o or {}
            local btn = make("TextButton", {
                Size = UDim2.fromOffset(88, 32),
                Position = UDim2.new(1, -102, 0.5, -16),
                BackgroundColor3 = COLOR.bar,
                Font = Enum.Font.GothamBold,
                TextSize = 11,
                TextColor3 = COLOR.text,
                Text = "",
            }, sg)
            round(8, btn)
            make("UIStroke", { Color = COLOR.window_stroke, Thickness = 1.4 }, btn)
            local element = { Value = false }
            local function paint()
                btn.Text = (o.Name and (o.Name .. " ") or "") .. (element.Value and "ON" or "OFF")
                btn.BackgroundColor3 = element.Value and COLOR.on or COLOR.bar
            end
            function element:Set(value, silent)
                element.Value = value == true
                paint()
                if not silent then
                    run_callback(o.Callback, element.Value)
                end
            end
            btn.MouseButton1Click:Connect(function()
                element:Set(not element.Value)
            end)
            paint()
            return element
        end

        return Window
    end

    -- false hides the whole menu (window, pill, side button), true brings the window back
    function Lib:SetVisibility(visible)
        if not current then
            return
        end
        current.sg.Enabled = visible == true
        if visible then
            current.set_open(true)
        end
    end

    function Lib:Destroy()
        local cur = current
        current = nil
        if not cur then
            return
        end
        for _, c in ipairs(cur.conns) do
            c:Disconnect()
        end
        if genv.RHD_SA_UI == cur.sg then
            genv.RHD_SA_UI = nil
        end
        cur.sg:Destroy()
    end

    return Lib
end
local UILib = create_ui_lib()

-- ===== config =====
local Cfg = {}
for k, v in pairs(DEFAULTS) do
    Cfg[k] = v
end

local function load_config()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then
        return
    end
    local ok, raw = pcall(function()
        if isfile(GAME.ConfigFile) then
            return readfile(GAME.ConfigFile)
        end
        return nil
    end)
    if not ok or type(raw) ~= "string" then
        return
    end
    local decoded_ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
    if not decoded_ok or type(data) ~= "table" then
        return
    end
    for k, default in pairs(DEFAULTS) do
        if type(data[k]) == type(default) then
            Cfg[k] = data[k]
        end
    end
    if not AIM_SETS[Cfg.AimPart] then
        Cfg.AimPart = DEFAULTS.AimPart
    end
    Cfg.FovRadius = math.clamp(Cfg.FovRadius, 20, 600)
    Cfg.AimStrength = math.clamp(Cfg.AimStrength, 0.05, 1)
    Cfg.LegitHit = math.clamp(Cfg.LegitHit, 0.2, 1)
    Cfg.LegitGate = math.clamp(Cfg.LegitGate, 1, 30)
    Cfg.LegitTurn = math.clamp(Cfg.LegitTurn, 60, 1500)
    Cfg.LegitReact = math.clamp(Cfg.LegitReact, 0, 600)
    Cfg.RecoilKeep = math.clamp(Cfg.RecoilKeep, 0, 1)
    Cfg.SwayKeep = math.clamp(Cfg.SwayKeep, 0, 1)
    Cfg.FireRateMul = math.clamp(Cfg.FireRateMul, 1, 3)
    Cfg.AdsTimeMul = math.clamp(Cfg.AdsTimeMul, 0.1, 1)
    Cfg.DrawTimeMul = math.clamp(Cfg.DrawTimeMul, 0.2, 1)
end

local save_token = 0
local function save_config()
    if type(writefile) ~= "function" then
        return
    end
    save_token = save_token + 1
    local token = save_token
    task.delay(0.4, function()
        if token ~= save_token then
            return
        end
        pcall(writefile, GAME.ConfigFile, HttpService:JSONEncode(Cfg))
    end)
end

load_config()
Cfg.WallCheck = true

-- ===== game modules (optional, fall back to the dumped rules when missing) =====
local Ballistics
do
    local engine = ReplicatedStorage:FindFirstChild("ACS_Engine")
    local modules = engine and engine:FindFirstChild("Modules")
    local script_ref = modules and modules:FindFirstChild("Ballistics")
    if script_ref and script_ref:IsA("ModuleScript") then
        local ok, mod = pcall(require, script_ref)
        if ok and type(mod) == "table" and type(mod.PassesThrough) == "function" and type(mod.Zone) == "function" then
            Ballistics = mod
        end
    end
end

-- same rule CastRay applies before PassesThrough: Config.BreakGlass panes are shot through
local BreakableGlass
local GLASS_FALLBACK = { Glass = true, DoorPane = true, WindowGlass = true } -- Config.GlassName = "Glass", dumped
do
    local engine = ReplicatedStorage:FindFirstChild("ACS_Engine")
    local modules = engine and engine:FindFirstChild("Modules")
    local script_ref = modules and modules:FindFirstChild("BreakableGlass")
    if script_ref and script_ref:IsA("ModuleScript") then
        local ok, mod = pcall(require, script_ref)
        if ok and type(mod) == "table" and type(mod.Is) == "function" then
            BreakableGlass = mod
        end
    end
end

local function is_breakable_glass(inst)
    if BreakableGlass then
        local ok, result = pcall(BreakableGlass.Is, inst)
        if ok then
            return result == true
        end
    end
    return inst:IsA("BasePart") and GLASS_FALLBACK[inst.Name] == true
end

local BotList
local next_bot_probe = 0
local function probe_botlist()
    local now = os.clock()
    if BotList or now < next_bot_probe then
        return
    end
    next_bot_probe = now + 3
    local custom = ReplicatedStorage:FindFirstChild("CustomServers")
    if not custom or custom:GetAttribute("Custom") ~= true then
        return
    end
    local module_script = custom:FindFirstChild("BotList")
    if module_script and module_script:IsA("ModuleScript") then
        local ok, mod = pcall(require, module_script)
        if ok and type(mod) == "table" and type(mod.Get) == "function" then
            BotList = mod
        end
    end
end

-- ===== gun mods: probes =====
-- Client-side and reversible: every value that gets changed is saved first and put back when the toggle goes off or the
-- script unloads. Three places are touched, all taken from the dump (place_version 4916):
--   * ACS_Engine.GameRules.Config   frozen module table; CameraRecoilScale, GunRecoilScale, CameraShake, CameraJolt and
--                                   RumbleAngle scale the recoil in ACS_Framework Recoil() (all read as `Config.X or default`)
--   * the live gun settings table   ACS_Framework copies ACS_Settings into a plain table per equipped tool (copySettings,
--                                   upvalue v6 of Shoot). ShootRate, adsTime, the spread fields and the hit stats live there
--   * ACS_Engine.Modules.GunControl TooFast() gates firing while the character moves faster than its walk limit, and
--                                   Airborne() gates aiming, weapon switching and most other actions while jumping
--   * ACS_Engine.Modules.GunSway    Settings.BreathRested / WanderRested / BreathAimed drive the idle weapon movement
--   * ACS_Engine.Modules.TransitionTiming  Settings.Pace, Ready and Run set how long equip, ready stance and sprint
--                                   transitions take (read at call time; the ready times are cached at equip)
-- Damage values are deliberately not touched: the hit stats sent with Events.Damage did not change damage on this server.
local GM = {
    active = true,
    config = nil, -- the game's Config table
    gunctl = nil, -- GunControl module table
    sway = nil, -- GunSway module table
    timing = nil, -- TransitionTiming module table
    config_saved = {}, -- key -> value before the mod touched it
    sway_saved = {}, -- "path" -> value before the mod touched it
    timing_saved = {},
    wraps = {}, -- GunControl function name -> { orig, wrap }
    live_saved = setmetatable({}, { __mode = "k" }), -- live settings table -> snapshot of every key the mods can write
    tool = nil,
    live = nil,
    env = nil,
    ammo_fn = nil,
    ammo_idx = nil,
    res_fn = nil,
    res_idx = nil,
    gc_tries = 0,
    gc_next = 0,
    hud_at = 0,
    next_tick = 0,
    warned = {},
    text = "Gun mods: no gun equipped",
    label = nil,
}
local GM_UP_GET = (type(debug) == "table" and type(debug.getupvalues) == "function" and debug.getupvalues) or genv.getupvalues
local GM_UP_SET = (type(debug) == "table" and type(debug.setupvalue) == "function" and debug.setupvalue) or genv.setupvalue

do
    local engine = ReplicatedStorage:FindFirstChild("ACS_Engine")
    local rules = engine and engine:FindFirstChild("GameRules")
    local config_script = rules and rules:FindFirstChild("Config")
    if config_script and config_script:IsA("ModuleScript") then
        local ok, mod = pcall(require, config_script)
        if ok and type(mod) == "table" and type(mod.CameraRecoilScale) == "number" and type(mod.GunRecoilScale) == "number" then
            GM.config = mod
        end
    end
    local modules = engine and engine:FindFirstChild("Modules")
    local control_script = modules and modules:FindFirstChild("GunControl")
    if control_script and control_script:IsA("ModuleScript") then
        local ok, mod = pcall(require, control_script)
        if ok and type(mod) == "table" and type(mod.TooFast) == "function" and type(mod.Airborne) == "function" then
            GM.gunctl = mod
        end
    end
    local sway_script = modules and modules:FindFirstChild("GunSway")
    if sway_script and sway_script:IsA("ModuleScript") then
        local ok, mod = pcall(require, sway_script)
        if ok and type(mod) == "table" and type(mod.Settings) == "table" and type(mod.Settings.BreathRested) == "number" then
            GM.sway = mod
        end
    end
    local timing_script = modules and modules:FindFirstChild("TransitionTiming")
    if timing_script and timing_script:IsA("ModuleScript") then
        local ok, mod = pcall(require, timing_script)
        local s = ok and type(mod) == "table" and mod.Settings
        if s and type(s.Pace) == "number" and type(s.Ready) == "table" and type(s.Run) == "table" then
            GM.timing = mod
        end
    end
end

local function gm_make_writable(t)
    if not table.isfrozen(t) then
        return true
    end
    if type(genv.setreadonly) == "function" then
        pcall(genv.setreadonly, t, false)
    end
    if table.isfrozen(t) and type(genv.make_writeable) == "function" then
        pcall(genv.make_writeable, t)
    end
    return not table.isfrozen(t)
end

GM.can_config = GM.config ~= nil
    and (not table.isfrozen(GM.config) or type(genv.setreadonly) == "function" or type(genv.make_writeable) == "function")
GM.can_live = (type(genv.getsenv) == "function" and type(GM_UP_GET) == "function") or type(genv.getgc) == "function"
GM.can_ammo = type(genv.getsenv) == "function" and type(GM_UP_GET) == "function" and type(GM_UP_SET) == "function"
GM.can_run = GM.gunctl ~= nil
GM.can_sway = GM.sway ~= nil
GM.can_timing = GM.timing ~= nil

-- ===== target logic =====
local Current = nil -- { part, char, hum, t, eng }
local Engaged = nil -- legit mode lock on one character, see legit_pick: { char, ready_at, hit_chance, drift state }

-- the roster changes rarely: rebuild it twice a second, read characters live
local entity_cache, entity_cache_t = {}, 0
local function entity_list()
    local now = os.clock()
    if now - entity_cache_t < 0.5 then
        return entity_cache
    end
    entity_cache_t = now
    local list = Players:GetPlayers()
    probe_botlist()
    if BotList then
        local ok, bots = pcall(BotList.Get)
        if ok and type(bots) == "table" then
            for _, bot in ipairs(bots) do
                list[#list + 1] = bot
            end
        end
    end
    entity_cache = list
    return list
end

-- mirrors GameModes.SameSide(entity, LocalPlayer)
local function is_teammate(entity)
    local my_team = LocalPlayer.Team
    if LocalPlayer.Neutral or my_team == nil then
        return false
    end
    local team = entity.Team
    if team == nil or entity.Neutral or team ~= my_team then
        return false
    end
    return my_team:GetAttribute("FreeForAll") ~= true
end

local function is_alive(char, hum)
    return hum.Health > 0 and not char:FindFirstAncestor("Corpses")
end

local function passes_through(inst)
    if Ballistics then
        local ok, result = pcall(Ballistics.PassesThrough, inst)
        if ok then
            return result == true
        end
    end
    return inst.Transparency >= 1 or not inst.CanCollide
end

local los_params = RaycastParams.new()
los_params.FilterType = Enum.RaycastFilterType.Exclude
los_params.IgnoreWater = true

-- true when nothing solid sits between `from` and `to` (the target's own zone parts count as reached)
-- pierce = also treat breakable glass as open, as CastRay does for real bullets
local ignore = {}
local acs_folder
local function line_clear(from, to, target_char, pierce)
    table.clear(ignore)
    ignore[1] = workspace.CurrentCamera
    local my_char = LocalPlayer.Character
    if my_char then
        ignore[#ignore + 1] = my_char
    end
    if not acs_folder or not acs_folder.Parent then
        acs_folder = workspace:FindFirstChild("ACS_WorkSpace")
    end
    if acs_folder then
        ignore[#ignore + 1] = acs_folder
    end
    local delta = to - from
    for _ = 1, 12 do
        los_params.FilterDescendantsInstances = ignore
        local hit = workspace:Raycast(from, delta, los_params)
        if not hit then
            return true
        end
        local inst = hit.Instance
        if passes_through(inst) or (pierce and is_breakable_glass(inst)) then
            ignore[#ignore + 1] = inst
        else
            return inst:IsDescendantOf(target_char)
        end
    end
    return false
end

local function candidate_parts(char)
    local names = AIM_SETS[effective_aim_part(Cfg.AimPart)] or AIM_SETS.Head
    local out = {}
    for _, name in ipairs(names) do
        local part = char:FindFirstChild(name)
        if part and part:IsA("BasePart") and ZONE_PARTS[name] then
            out[#out + 1] = part
            if Cfg.AimPart ~= "Closest" then
                break
            end
        end
    end
    return out
end

-- ----- legit mode: one sticky lock with a reaction delay -----
local function new_engagement(char, now)
    return {
        char = char,
        ready_at = now + legit_rng:NextNumber(Cfg.LegitReact * 0.0008, Cfg.LegitReact * 0.0012),
        hit_chance = legit_rng:NextNumber(math.max(0.05, Cfg.LegitHit - 0.08), math.min(1, Cfg.LegitHit + 0.08)),
        pending = nil, pending_at = 0, lost_at = nil,
        seed = legit_rng:NextNumber(1, 1000) + 0.37,
        drift = Vector3.zero, drift_goal = Vector3.zero, next_drift = 0,
    }
end

-- best = nearest-to-center target with a clear line, cands = every in-FOV candidate sorted by distance.
-- Keeps the current lock while it stays valid; another target has to stay "best" for SwitchDelay before the lock
-- moves; a lost target is held for LoseGrace (no jump to someone else, no new reaction delay if it comes back).
local function legit_pick(best, cands, cam_pos)
    local now = os.clock()
    local eng = Engaged
    if eng and not eng.char.Parent then
        eng, Engaged = nil, nil
    end
    local keep
    if eng then
        for _, c in ipairs(cands) do
            if c.char == eng.char then
                if not Cfg.WallCheck or line_clear(cam_pos, c.part.Position, c.char, Cfg.Penetrate) then
                    keep = c
                end
                break
            end
        end
    end
    local chosen
    if keep then
        eng.lost_at = nil
        chosen = keep
        if best and best.char ~= eng.char then
            if eng.pending ~= best.char then
                eng.pending = best.char
                eng.pending_at = now + legit_rng:NextNumber(LEGIT.SwitchDelay[1], LEGIT.SwitchDelay[2])
            elseif now >= eng.pending_at then
                Engaged = new_engagement(best.char, now)
                chosen = best
            end
        else
            eng.pending = nil
        end
    elseif eng then
        eng.lost_at = eng.lost_at or now
        if now - eng.lost_at > LEGIT.LoseGrace then
            Engaged = nil
            if best then
                Engaged = new_engagement(best.char, now)
                chosen = best
            end
        end
    elseif best then
        Engaged = new_engagement(best.char, now)
        chosen = best
    end
    if chosen then
        chosen.t = now
        chosen.eng = Engaged
    end
    return chosen
end

local function select_target()
    local cam = workspace.CurrentCamera
    local my_char = LocalPlayer.Character
    if not cam or not my_char then
        return nil
    end
    local viewport = cam.ViewportSize
    local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
    local cands = {}
    for _, entity in ipairs(entity_list()) do
        if entity ~= LocalPlayer and not (Cfg.TeamCheck and is_teammate(entity)) then
            local char = entity.Character
            if char and char.Parent and char ~= my_char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and (not Cfg.KillCheck or is_alive(char, hum)) then
                    for _, part in ipairs(candidate_parts(char)) do
                        local screen = cam:WorldToViewportPoint(part.Position)
                        if screen.Z > 0 then
                            local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                            if dist <= Cfg.FovRadius then
                                cands[#cands + 1] = { part = part, char = char, hum = hum, dist = dist }
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(cands, function(a, b)
        return a.dist < b.dist
    end)
    local cam_pos = cam.CFrame.Position
    local best
    for _, cand in ipairs(cands) do
        if not Cfg.WallCheck or line_clear(cam_pos, cand.part.Position, cand.char, Cfg.Penetrate) then
            best = cand
            break
        end
    end
    if not Cfg.Legit then
        Engaged = nil
        if best then
            best.t = os.clock()
        end
        return best
    end
    return legit_pick(best, cands, cam_pos)
end

-- ===== Raycast hook =====
local function contains(list, value)
    for i = 1, #list do
        if list[i] == value then
            return true
        end
    end
    return false
end

-- legit mode: per shot, the Aim part setting only decides how likely a head hit is, the rest of the shots go to the body
local function legit_head_share()
    if Cfg.AimPart == "T/H" then
        return TH.phase == "Head" and LEGIT.THHeadShare or LEGIT.THTorsoShare
    end
    return LEGIT.HeadShare[Cfg.AimPart] or LEGIT.HeadShare.Head
end

local function legit_shot_part(target)
    local char = target.char
    local part
    if legit_rng:NextNumber() < legit_head_share() then
        part = char:FindFirstChild("Head")
    else
        for _, name in ipairs(AIM_SETS.Torso) do
            local found = char:FindFirstChild(name)
            if found and found:IsA("BasePart") then
                part = found
                break
            end
        end
    end
    if part and part:IsA("BasePart") and ZONE_PARTS[part.Name] then
        return part
    end
    return target.part
end

-- random point inside the part's box, away from its exact center
local function legit_shot_point(part)
    local s = part.Size * LEGIT.OffsetFrac
    return part.CFrame:PointToWorldSpace(Vector3.new(
        legit_rng:NextNumber(-1, 1) * s.X,
        legit_rng:NextNumber(-1, 1) * s.Y,
        legit_rng:NextNumber(-1, 1) * s.Z
    ))
end

-- returns a replacement direction for the local player's bullet segment, or nil to leave it alone
local function on_raycast(origin, direction, params)
    if not Cfg.Enabled then
        return nil
    end
    if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" or typeof(params) ~= "RaycastParams" then
        return nil
    end
    local length = direction.Magnitude
    if length < GAME.BulletSegmentMin then
        return nil
    end
    if params.FilterType ~= Enum.RaycastFilterType.Exclude or not params.IgnoreWater then
        return nil
    end
    local my_char = LocalPlayer.Character
    local filter = params.FilterDescendantsInstances
    if not my_char or not contains(filter, my_char) or not contains(filter, workspace.CurrentCamera) then
        return nil
    end
    if type(getcallingscript) == "function" then
        local ok, caller = pcall(getcallingscript)
        if ok and typeof(caller) == "Instance" and not caller:IsDescendantOf(my_char) and not caller:IsDescendantOf(ReplicatedStorage) then
            return nil
        end
    end

    local target = Current
    if not target or os.clock() - target.t > 0.25 then
        legit_dbg("silent", "no target (nobody in the FOV ring with a clear line)")
        return nil
    end
    if not target.part.Parent or not target.char.Parent then
        return nil
    end
    if Cfg.KillCheck and not is_alive(target.char, target.hum) then
        return nil
    end
    if Cfg.Legit and target.eng then
        local eng = target.eng
        if os.clock() < eng.ready_at then
            legit_dbg("silent", "skipped, reaction time")
            return nil -- reaction time: this target only just showed up
        end
        local aim_part = legit_shot_part(target)
        local aim_point = legit_shot_point(aim_part)
        local to_point = aim_point - origin
        if to_point.Magnitude < 0.5 then
            return nil
        end
        -- only a shot with the crosshair already close to the point gets corrected (measured from the camera, so
        -- the muzzle/head offset and weapon spread don't count against it)
        local cam = workspace.CurrentCamera
        local to_cam = aim_point - cam.CFrame.Position
        if to_cam.Magnitude < 0.5 then
            return nil
        end
        local angle = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(to_cam.Unit), -1, 1)))
        if angle > Cfg.LegitGate then
            legit_dbg("silent", string.format("skipped, crosshair %.1f deg off, gate is %d", angle, Cfg.LegitGate))
            return nil
        end
        if legit_rng:NextNumber() > eng.hit_chance then
            legit_dbg("silent", "skipped, hit chance roll failed (this shot flies where you aimed)")
            return nil -- this one flies where you aimed
        end
        if Cfg.WallCheck and not line_clear(origin, aim_point, target.char, Cfg.Penetrate) then
            legit_dbg("silent", "skipped, no clear line to the point")
            return nil
        end
        legit_dbg("silent", string.format("redirected to %s, crosshair %.1f deg off", aim_part.Name, angle))
        return to_point.Unit * length
    end
    local aim = target.part.Position
    local to_target = aim - origin
    if to_target.Magnitude < 0.5 then
        return nil
    end
    if Cfg.WallCheck and not line_clear(origin, aim, target.char, Cfg.Penetrate) then
        return nil
    end
    return to_target.Unit * length
end

local raw_raycast = workspace.Raycast
if not genv.RHD_SA_HOOKED then
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if getnamecallmethod() == "Raycast" and self == workspace and not checkcaller() then
            local handler = genv.RHD_SA_HANDLER
            if handler then
                local origin, direction, params = ...
                local ok, new_direction = pcall(handler, origin, direction, params)
                if ok and new_direction then
                    return raw_raycast(self, origin, new_direction, params)
                end
            end
            return raw_raycast(self, ...)
        end
        return old(self, ...)
    end))
    genv.RHD_SA_HOOKED = true
end
genv.RHD_SA_HANDLER = on_raycast

-- ===== UI =====
-- Overlay pieces (FOV ring, target badge, chams, name tags) stay plain Instances under `gui`; the menu itself is the RHD UI (create_ui_lib).
local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do
        inst[k] = v
    end
    inst.Parent = parent
    return inst
end

local ui_parent
do
    local ok, hui = pcall(function()
        return gethui and gethui() or nil
    end)
    if ok and typeof(hui) == "Instance" then
        ui_parent = hui
    else
        local ok_core = pcall(function()
            return CoreGui.Name
        end)
        ui_parent = ok_core and CoreGui or LocalPlayer:WaitForChild("PlayerGui")
    end
end

local gui = new("ScreenGui", {
    Name = "RHD_SA",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, ui_parent)
-- on phones with a notch or rounded corners the default safe-area inset shifts the overlay, so the FOV ring would not sit on the real screen center
pcall(function()
    gui.ScreenInsets = Enum.ScreenInsets.None
end)

local fov_ring = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(Cfg.FovRadius * 2, Cfg.FovRadius * 2),
    Visible = false,
}, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, fov_ring)
new("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1), Transparency = 0.35 }, fov_ring)

-- top-right "Target locked" badge, shown only while the crosshair sits on a valid enemy (see crosshair_on_enemy)
local lock_badge = new("Frame", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -18, 0, 16),
    Size = UDim2.fromOffset(176, 36),
    BackgroundColor3 = Color3.fromRGB(14, 14, 18),
    BackgroundTransparency = 0.4,
    Visible = false,
}, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, lock_badge)
local lock_dot = new("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 14, 0.5, 0),
    Size = UDim2.fromOffset(12, 12),
    BackgroundColor3 = Color3.fromRGB(255, 40, 40),
}, lock_badge)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, lock_dot)
new("TextLabel", {
    Position = UDim2.fromOffset(34, 0),
    Size = UDim2.new(1, -40, 1, 0),
    BackgroundTransparency = 1,
    Text = "Target locked",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 18,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
}, lock_badge)

local conns = {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    conns[#conns + 1] = c
    return c
end

-- auto sprint state (logic lives in the auto sprint section below)
local AutoSprint = { suspended = false, retry_at = 0, fails = 0, awaiting = false, last_tap = 0, resume_at = 0, move_since = nil, user_override = false, last_dbg = nil }
local HAS_TAP_API = type(genv.getconnections) == "function" or type(genv.firesignal) == "function"

-- the game's own fall rule (ReplicatedStorage.FallDamageConfig: SafeHeight 11, LethalHeight 24, Curve 1.4, ReferenceGravity 80
-- as dumped). The client only plays the shake and sound for a hard landing; the health loss itself is applied server-side.
local FallRule
do
    local mod = ReplicatedStorage:FindFirstChild("FallDamageConfig")
    if mod and mod:IsA("ModuleScript") then
        local ok, result = pcall(require, mod)
        if ok and type(result) == "table" and type(result.Damage) == "function" then
            FallRule = result
        end
    end
end

-- menu labels that show state driven by code (T/H phase, auto sprint health); filled in by build_menu
local th_label, sprint_label
local ui_text = {}
local function set_ui_text(key, element, text)
    if element and ui_text[key] ~= text then
        ui_text[key] = text
        pcall(function()
            element:Set(text)
        end)
    end
end

local function th_status_text()
    if Cfg.AimPart ~= "T/H" then
        return "T/H: not selected"
    end
    return string.format("T/H: %s phase, %d kill%s left", TH.phase, TH.left, TH.left == 1 and "" or "s")
end

local function sprint_status_text()
    if not HAS_TAP_API then
        return "Auto sprint: N/A (needs getconnections or firesignal)"
    elseif AutoSprint.suspended then
        return "Auto sprint: STUCK, taps did not start a sprint (toggle off and on to retry)"
    end
    return "Auto sprint: " .. (Cfg.AutoSprint and "active" or "off")
end

local function refresh_ui()
    fov_ring.Size = UDim2.fromOffset(Cfg.FovRadius * 2, Cfg.FovRadius * 2)
    fov_ring.Visible = (Cfg.Enabled or Cfg.Aimbot) and Cfg.ShowFov
    set_ui_text("th", th_label, th_status_text())
    set_ui_text("sprint", sprint_label, sprint_status_text())
end

on_th_change = refresh_ui

local function changed()
    refresh_ui()
    save_config()
end

-- ===== touch layout editor =====
-- The game has its own editor for the mobile buttons (ReplicatedStorage.TouchLayout.OpenEditor: drag, resize, hide,
-- SAVE -> ShopRequest "SetTouchLayout", stored in the player's TouchLayout attribute). The game only offers it from
-- the lobby settings menu; this opens the same editor from our menu. Positions are the game's, not re-implemented here.
-- The editor modal sits under CoreGui, so the menu is hidden while it is open and brought back afterwards.
local TouchLayoutModule
local hidden_for_editor = false
local function set_menu_for_editor(editing)
    if editing then
        hidden_for_editor = true
        pcall(function()
            UILib:SetVisibility(false)
        end)
    elseif hidden_for_editor then
        hidden_for_editor = false
        pcall(function()
            UILib:SetVisibility(true)
        end)
    end
end

local function open_layout_editor()
    if not TouchLayoutModule then
        local mod = ReplicatedStorage:FindFirstChild("TouchLayout")
        if not mod or not mod:IsA("ModuleScript") then
            warn_msg("edit buttons: ReplicatedStorage.TouchLayout not found")
            return
        end
        local ok, result = pcall(require, mod)
        if not ok or type(result) ~= "table" or type(result.OpenEditor) ~= "function" then
            warn_msg("edit buttons: TouchLayout has no OpenEditor on this build")
            return
        end
        TouchLayoutModule = result
        if typeof(result.Changed) == "RBXScriptSignal" and type(result.Editing) == "function" then
            connect(result.Changed, function()
                local ok_edit, editing = pcall(result.Editing)
                set_menu_for_editor(ok_edit and editing == true)
            end)
        end
    end
    if type(TouchLayoutModule.Editing) == "function" and TouchLayoutModule.Editing() then
        return
    end
    set_menu_for_editor(true)
    task.spawn(function()
        local ok, err = pcall(TouchLayoutModule.OpenEditor)
        if not ok then
            warn_msg("edit buttons: " .. tostring(err))
            set_menu_for_editor(false)
        end
    end)
end

-- ReplicatedStorage.KillFeed (RemoteEvent) is what the game's own kill feed listens to: data.KillerId / data.VictimId
-- as dumped. Only kills made by the local player advance T/H. Read-only connection, nothing is sent.
local last_kill_victim, last_kill_t = nil, 0
local kill_feed = ReplicatedStorage:FindFirstChild("KillFeed")
if kill_feed and kill_feed:IsA("RemoteEvent") then
    connect(kill_feed.OnClientEvent, function(data)
        if typeof(data) ~= "table" or data.KillerId ~= LocalPlayer.UserId or data.VictimId == LocalPlayer.UserId then
            return
        end
        local now = os.clock()
        if data.VictimId ~= nil and data.VictimId == last_kill_victim and now - last_kill_t < 1 then
            return -- same kill reported twice
        end
        last_kill_victim, last_kill_t = data.VictimId, now
        if Cfg.AimPart == "T/H" then
            th_on_kill()
        end
    end)
else
    warn_msg("T/H: ReplicatedStorage.KillFeed not found on this build, kills cannot be counted")
end

-- ===== RHD UI menu =====
-- Tabs: Aim / Legit / Visuals / Gun mods / Misc. Our JSON (GAME.ConfigFile) is the only source of saved settings.
-- Keyboard: K hides or shows the window. Touch: the - button minimizes to the pill, tap the pill to bring it back.
-- The button on the right edge is a quick toggle for the Aimbot and stays in sync with the Aimbot switch in the Aim tab.
-- X unloads the whole script (hooks included), so there is never a running script without a menu.
local request_unload = nil -- set to unload() once it exists

local function build_menu()
    local Window = UILib:CreateWindow({
        Name = "RHD Silent Aim",
        PillText = "RHD SA",
        ToggleUIKeybind = "K",
        OnClose = function()
            if request_unload then
                request_unload()
            end
        end,
    })
    local tab_aim = Window:CreateTab("Aim")
    local tab_legit = Window:CreateTab("Legit")
    local tab_vis = Window:CreateTab("Visuals")
    local tab_gun = Window:CreateTab("Gun mods")
    local tab_misc = Window:CreateTab("Misc")

    local function add_toggle(tab, name, key, after)
        return tab:CreateToggle({
            Name = name,
            CurrentValue = Cfg[key] == true,
            Callback = function(value)
                Cfg[key] = value == true
                if after then
                    after(Cfg[key])
                end
                changed()
            end,
        })
    end

    -- feature that depends on an executor API or a game module: greyed to "(N/A)" and bounces back to off when unavailable
    local function add_guarded_toggle(tab, name, key, available, why, after)
        local element
        element = tab:CreateToggle({
            Name = available and name or (name .. " (N/A)"),
            CurrentValue = available and Cfg[key] == true or false,
            Callback = function(value)
                if not available then
                    if value == true then
                        warn_msg(why)
                        if element then
                            element:Set(false)
                        end
                    end
                    return
                end
                Cfg[key] = value == true
                if after then
                    after(Cfg[key])
                end
                changed()
            end,
        })
        return element
    end

    -- scale: UI units per config unit (Pull and Hit are fractions in Cfg, percent in the menu)
    local function add_slider(tab, name, key, lo, hi, step, suffix, scale)
        scale = scale or 1
        return tab:CreateSlider({
            Name = name,
            Range = { lo, hi },
            Increment = step,
            Suffix = suffix,
            CurrentValue = math.clamp(Cfg[key] * scale, lo, hi),
            Callback = function(value)
                if type(value) ~= "number" then
                    return
                end
                Cfg[key] = math.clamp(value / scale, lo / scale, hi / scale)
                changed()
            end,
        })
    end

    -- Aim
    tab_aim:CreateProfile()
    tab_aim:CreateSection("Targeting")
    add_toggle(tab_aim, "Silent aim", "Enabled")
    local aim_toggle
    local lock_button = Window:CreateLockButton({
        Name = "AIM",
        Callback = function(value)
            if aim_toggle then
                aim_toggle:Set(value)
            end
        end,
    })
    aim_toggle = add_toggle(tab_aim, "Aimbot", "Aimbot", function(value)
        lock_button:Set(value, true)
    end)
    lock_button:Set(Cfg.Aimbot, true)
    tab_aim:CreateDropdown({
        Name = "Aim part",
        Options = table.clone(AIM_ORDER),
        CurrentOption = { Cfg.AimPart },
        MultipleOptions = false,
        Callback = function(option)
            local choice = type(option) == "table" and option[1] or option
            if not AIM_SETS[choice] or choice == Cfg.AimPart then
                return
            end
            Cfg.AimPart = choice
            if choice == "T/H" then
                th_reset()
            end
            changed()
        end,
    })
    th_label = tab_aim:CreateLabel(th_status_text())
    ui_text.th = th_status_text()
    add_toggle(tab_aim, "Team check", "TeamCheck")
    add_toggle(tab_aim, "Kill check", "KillCheck")
    add_toggle(tab_aim, "Pierce glass", "Penetrate")
    tab_aim:CreateSection("Strength")
    add_slider(tab_aim, "FOV radius", "FovRadius", 20, 600, 10, "px")
    add_slider(tab_aim, "Aimbot pull", "AimStrength", 5, 100, 5, "%", 100)

    -- Legit
    tab_legit:CreateSection("Humanizer")
    add_toggle(tab_legit, "Legit aim", "Legit", function()
        Engaged = nil
    end)
    add_slider(tab_legit, "Hit chance", "LegitHit", 20, 100, 5, "%", 100)
    add_slider(tab_legit, "Gate", "LegitGate", 1, 30, 1, "deg")
    add_slider(tab_legit, "Turn cap", "LegitTurn", 60, 1500, 20, "deg/s")
    add_slider(tab_legit, "Reaction", "LegitReact", 0, 600, 20, "ms")

    -- Visuals
    tab_vis:CreateSection("ESP")
    add_toggle(tab_vis, "Chams", "Chams")
    add_toggle(tab_vis, "Names", "Names")
    add_toggle(tab_vis, "Show FOV ring", "ShowFov")

    -- Gun mods
    tab_gun:CreateSection("Recoil and spread")
    add_guarded_toggle(tab_gun, "No recoil", "NoRecoil", GM.can_config,
        "no recoil needs ACS_Engine.GameRules.Config plus setreadonly or make_writeable")
    add_slider(tab_gun, "Recoil kept", "RecoilKeep", 0, 100, 5, "%", 100)
    add_guarded_toggle(tab_gun, "No spread", "NoSpread", GM.can_live,
        "no spread needs getsenv with getupvalues, or getgc, to reach the live gun settings")
    add_guarded_toggle(tab_gun, "No sway", "NoSway", GM.can_sway,
        "no sway: ACS_Engine.Modules.GunSway not found on this build")
    add_slider(tab_gun, "Sway kept", "SwayKeep", 0, 100, 5, "%", 100)
    tab_gun:CreateSection("Handling")
    add_guarded_toggle(tab_gun, "Rapid fire", "RapidFire", GM.can_live,
        "rapid fire needs getsenv with getupvalues, or getgc, to reach the live gun settings")
    add_slider(tab_gun, "Fire rate", "FireRateMul", 1, 3, 0.1, "x")
    add_guarded_toggle(tab_gun, "Unlock auto fire mode", "UnlockAuto", GM.can_live,
        "unlock auto needs getsenv with getupvalues, or getgc, to reach the live gun settings")
    add_guarded_toggle(tab_gun, "Fast ADS", "FastAds", GM.can_live,
        "fast ADS needs getsenv with getupvalues, or getgc, to reach the live gun settings")
    add_slider(tab_gun, "ADS time", "AdsTimeMul", 0.1, 1, 0.05, "x")
    add_guarded_toggle(tab_gun, "Fast draw and ready", "FastDraw", GM.can_timing,
        "fast draw: ACS_Engine.Modules.TransitionTiming not found on this build")
    add_slider(tab_gun, "Draw and ready time", "DrawTimeMul", 0.2, 1, 0.05, "x")
    add_guarded_toggle(tab_gun, "Infinite ammo", "InfAmmo", GM.can_ammo,
        "infinite ammo needs getsenv, getupvalues and setupvalue")
    tab_gun:CreateSection("Movement gates")
    add_guarded_toggle(tab_gun, "Fire while running", "FireWhileRunning", GM.can_run,
        "fire while running: ACS_Engine.Modules.GunControl not found on this build")
    add_guarded_toggle(tab_gun, "No airborne limits", "NoAirLimits", GM.can_run,
        "no airborne limits: ACS_Engine.Modules.GunControl not found on this build")
    GM.label = tab_gun:CreateLabel(GM.text)
    ui_text.gm = GM.text

    -- Misc
    tab_misc:CreateSection("Movement")
    add_guarded_toggle(tab_misc, "Auto sprint", "AutoSprint", HAS_TAP_API,
        "auto sprint needs getconnections or firesignal, this executor has neither",
        function()
            AutoSprint.suspended, AutoSprint.fails, AutoSprint.awaiting = false, 0, false
        end)
    sprint_label = tab_misc:CreateLabel(sprint_status_text())
    ui_text.sprint = sprint_status_text()
    add_guarded_toggle(tab_misc, "No fall damage", "NoFallDamage", FallRule ~= nil,
        "no fall damage: ReplicatedStorage.FallDamageConfig not found on this build")
    add_toggle(tab_misc, "No fall: Freefall state off", "NoFallState")
    tab_misc:CreateSection("Weapons")
    add_guarded_toggle(tab_misc, "Force auto", "ForceAuto", type(genv.getsenv) == "function",
        "force auto needs getsenv, this executor does not have it")
    tab_misc:CreateSection("Other")
    tab_misc:CreateButton({
        Name = "Edit touch buttons",
        Callback = open_layout_editor,
    })
    tab_misc:CreateButton({
        Name = "Unload",
        Callback = function()
            if request_unload then
                request_unload()
            end
        end,
    })
end

local menu_ok, menu_err = pcall(build_menu)

-- ===== chams: team color, red while nothing blocks the view =====
local VISIBLE_COLOR = Color3.fromRGB(255, 45, 45)
local NO_TEAM_COLOR = Color3.fromRGB(150, 150, 160)
local VISIBILITY_PARTS = { "Head", "UpperTorso", "Torso" }
local CHAMS_MAX = 16 -- nearest N get a Highlight; Highlights are the heaviest thing here on mobile GPUs
local chams = {} -- [character] = Highlight
local chams_folder = new("Folder", { Name = "chams" }, gui)
-- name tags: BillboardGuis are parented straight to the hidden UI container, not under our ScreenGui, because a
-- BillboardGui only renders from a PlayerGui/CoreGui-type root. Fixed pixel size, so they stay small at any distance.
local names_folder = new("Folder", { Name = "RHD_SA_names" }, ui_parent)
local labels = {} -- [character] = { gui = BillboardGui, label = TextLabel }
local NAME_SIZE = Vector2.new(110, 14)
local NAME_TEXT_SIZE = 11
local NAME_RISE = 3.2 -- studs above HumanoidRootPart, clears the head on R6 and R15
local next_chams = 0
local next_select = 0.02 -- offset so the two jobs rarely land on the same frame

local function team_color(entity)
    local team = entity.Team
    if team then
        local ok, color = pcall(function()
            return team.TeamColor.Color
        end)
        if ok then
            return color
        end
    end
    return NO_TEAM_COLOR
end

-- Player.DisplayName when present, then Name; bot entries from BotList have an unknown shape, so every read is guarded
-- and the character's own name is the last resort
local function entity_name(entity, char)
    for _, field in ipairs({ "DisplayName", "Name" }) do
        local ok, value = pcall(function()
            return entity[field]
        end)
        if ok and type(value) == "string" and value ~= "" then
            return value
        end
    end
    return char.Name
end

local function make_label(root)
    local tag = new("BillboardGui", {
        Name = "name",
        Adornee = root,
        AlwaysOnTop = true,
        LightInfluence = 0,
        ResetOnSpawn = false,
        Size = UDim2.fromOffset(NAME_SIZE.X, NAME_SIZE.Y),
        StudsOffsetWorldSpace = Vector3.new(0, NAME_RISE, 0),
    }, names_folder)
    local label = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = NAME_TEXT_SIZE,
        TextColor3 = Color3.new(1, 1, 1),
        TextStrokeTransparency = 0.45,
        TextStrokeColor3 = Color3.new(0, 0, 0),
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "",
    }, tag)
    return { gui = tag, label = label }
end

-- stops at the first visible part, so a fully exposed player costs one raycast
local function char_visible(cam_pos, char)
    for _, name in ipairs(VISIBILITY_PARTS) do
        local part = char:FindFirstChild(name)
        if part and part:IsA("BasePart") and line_clear(cam_pos, part.Position, char) then
            return true
        end
    end
    return false
end

local function update_chams()
    local cam = workspace.CurrentCamera
    local seen = {}
    if Cfg.Chams and cam then
        local cam_pos = cam.CFrame.Position
        local alive = {}
        for _, entity in ipairs(entity_list()) do
            if entity ~= LocalPlayer then
                local char = entity.Character
                local hum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
                local root = hum and char:FindFirstChild("HumanoidRootPart")
                if hum and root and is_alive(char, hum) then
                    alive[#alive + 1] = { entity = entity, char = char, root = root, dist = (root.Position - cam_pos).Magnitude }
                end
            end
        end
        table.sort(alive, function(a, b)
            return a.dist < b.dist
        end)
        for i = 1, math.min(#alive, CHAMS_MAX) do
            local info = alive[i]
            local char = info.char
            seen[char] = true
            local hl = chams[char]
            if not hl or not hl.Parent then
                hl = new("Highlight", {
                    Name = "cham",
                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                    FillTransparency = 0.5,
                    OutlineTransparency = 1, -- fill only, no outline
                    Adornee = char,
                }, chams_folder)
                chams[char] = hl
            end
            local color = team_color(info.entity)
            if not is_teammate(info.entity) and char_visible(cam_pos, char) then
                color = VISIBLE_COLOR
            end
            if hl.FillColor ~= color then
                hl.FillColor = color
            end
            if Cfg.Names then
                local tag = labels[char]
                if not tag or not tag.gui.Parent then
                    tag = make_label(info.root)
                    labels[char] = tag
                end
                if tag.gui.Adornee ~= info.root then
                    tag.gui.Adornee = info.root
                end
                local text = entity_name(info.entity, char)
                if tag.label.Text ~= text then
                    tag.label.Text = text
                end
                if tag.label.TextColor3 ~= color then
                    tag.label.TextColor3 = color
                end
            end
        end
    end
    for char, hl in pairs(chams) do
        if not seen[char] then
            hl:Destroy()
            chams[char] = nil
        end
    end
    for char, tag in pairs(labels) do
        if not (Cfg.Names and seen[char]) then
            tag.gui:Destroy()
            labels[char] = nil
        end
    end
end

-- ===== camera aimbot =====
-- Rotates workspace.CurrentCamera toward the selected target after Roblox's camera script has run this frame.
-- Position is untouched, only orientation. The target part's position is read live every frame; the target
-- itself comes from select_target (20 Hz) and expires after 0.25 s, same as silent aim.
local AIM_BIND = "RHD_SA_Aimbot"
local AIM_STALE = 0.25

-- legit mode: pull only while a Fire or Aim input is down. Mobile reads the game's own MobileControls buttons, which
-- it paints BackgroundTransparency 0.1 while pressed (0.45 when off), the same signal auto sprint uses; mouse and
-- gamepad are read from UserInputService.
local function mobile_button_on(controls, name)
    local btn = controls:FindFirstChild(name)
    return btn ~= nil and btn:IsA("GuiObject") and btn.Visible and btn.BackgroundTransparency < 0.3
end

local fire_hold_probe = nil -- set in the force auto section: the game's own FireHold, the most direct "Fire is down" signal

local function fire_or_aim_held()
    if fire_hold_probe and fire_hold_probe() then
        return true
    end
    local player_gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local controls = player_gui and player_gui:FindFirstChild("MobileControls")
    if controls and controls:IsA("ScreenGui") and controls.Enabled then
        if mobile_button_on(controls, "Fire") or mobile_button_on(controls, "Aim") then
            return true
        end
    end
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        return true
    end
    local ok, pad = pcall(function()
        return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2)
            or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL2)
    end)
    return ok and pad == true
end

-- the camera's aim point: the target part, plus a slowly drifting offset inside the part, plus a small smooth wobble
local function legit_aim_point(eng, part, cf, dt, now)
    if now >= eng.next_drift then
        local s = part.Size * LEGIT.DriftFrac
        eng.drift_goal = Vector3.new(
            legit_rng:NextNumber(-1, 1) * s.X,
            legit_rng:NextNumber(-1, 1) * s.Y,
            legit_rng:NextNumber(-1, 1) * s.Z
        )
        eng.next_drift = now + legit_rng:NextNumber(LEGIT.DriftEvery[1], LEGIT.DriftEvery[2])
    end
    eng.drift = eng.drift:Lerp(eng.drift_goal, 1 - math.exp(-LEGIT.DriftRate * dt))
    local point = part.CFrame:PointToWorldSpace(eng.drift)
    local scale = (point - cf.Position).Magnitude * math.tan(math.rad(LEGIT.NoiseDeg))
    local nx = math.noise(now * 2.3 + 0.17, eng.seed, 0.37)
    local ny = math.noise(now * 1.9 + 0.29, eng.seed, 7.53)
    return point + (cf.RightVector * nx + cf.UpVector * ny) * (scale * 2)
end

-- returns true while the camera is being pulled toward a valid target ("locked")
local function aimbot_step(dt)
    if not Cfg.Aimbot then
        return false
    end
    local target = Current
    if not target or os.clock() - target.t > AIM_STALE then
        legit_dbg("pull", "no target (nobody in the FOV ring with a clear line)")
        return false
    end
    local part, char = target.part, target.char
    if not part.Parent or not char.Parent then
        return false
    end
    if Cfg.KillCheck and not is_alive(char, target.hum) then
        return false
    end
    local cam = workspace.CurrentCamera
    if not cam then
        return false
    end
    local cf = cam.CFrame
    dt = math.clamp(dt, 0, 0.1)
    local legit = Cfg.Legit and target.eng ~= nil
    local now = os.clock()
    if legit then
        if now < target.eng.ready_at then
            legit_dbg("pull", "waiting, reaction time")
            return false
        end
        if not fire_or_aim_held() then
            legit_dbg("pull", "idle, no Fire or Aim input detected")
            return false
        end
        legit_dbg("pull", "pulling")
    end
    local aim = legit and legit_aim_point(target.eng, part, cf, dt, now) or part.Position
    local to_aim = aim - cf.Position
    if to_aim.Magnitude < 0.5 then
        return false
    end
    -- frame-rate independent: closes the same fraction of the angle per second at any fps
    local alpha = 1 - (1 - Cfg.AimStrength) ^ (dt * 60)
    if not legit then
        cam.CFrame = cf:Lerp(CFrame.lookAt(cf.Position, aim), alpha)
        return true
    end
    -- legit: the step is proportional to the remaining angle (slows down near the target), capped in degrees per second
    local err_deg = math.deg(math.acos(math.clamp(cf.LookVector:Dot(to_aim.Unit), -1, 1)))
    if err_deg < 0.02 then
        return true
    end
    local step_deg = math.min(err_deg * alpha, Cfg.LegitTurn * dt)
    cam.CFrame = cf:Lerp(CFrame.lookAt(cf.Position, aim), math.clamp(step_deg / err_deg, 0, 1))
    return true
end

local function set_locked(locked)
    if lock_badge.Visible ~= locked then
        lock_badge.Visible = locked
    end
end

-- true when the center-of-screen ray, after the camera moved this frame, first lands on a living enemy.
-- Same pass-through rules as line_clear (non-solid parts, and breakable glass when Penetrate is on), so an enemy
-- behind a wall does not count. Teammates and the dead are skipped according to TeamCheck and KillCheck.
local CROSSHAIR_RANGE = 2000 -- studs
local function crosshair_on_enemy()
    local cam = workspace.CurrentCamera
    local my_char = LocalPlayer.Character
    if not cam or not my_char then
        return false
    end
    local viewport = cam.ViewportSize
    local ray = cam:ViewportPointToRay(viewport.X * 0.5, viewport.Y * 0.5)
    table.clear(ignore)
    ignore[1] = cam
    ignore[2] = my_char
    if not acs_folder or not acs_folder.Parent then
        acs_folder = workspace:FindFirstChild("ACS_WorkSpace")
    end
    if acs_folder then
        ignore[#ignore + 1] = acs_folder
    end
    local hit_inst
    for _ = 1, 12 do
        los_params.FilterDescendantsInstances = ignore
        local hit = workspace:Raycast(ray.Origin, ray.Direction * CROSSHAIR_RANGE, los_params)
        if not hit then
            return false
        end
        local inst = hit.Instance
        if passes_through(inst) or (Cfg.Penetrate and is_breakable_glass(inst)) then
            ignore[#ignore + 1] = inst
        else
            hit_inst = inst
            break
        end
    end
    if not hit_inst then
        return false
    end
    for _, entity in ipairs(entity_list()) do
        if entity ~= LocalPlayer and not (Cfg.TeamCheck and is_teammate(entity)) then
            local char = entity.Character
            if char and char.Parent and hit_inst:IsDescendantOf(char) then
                local hum = char:FindFirstChildOfClass("Humanoid")
                return hum ~= nil and (not Cfg.KillCheck or is_alive(char, hum))
            end
        end
    end
    return false
end

pcall(RunService.UnbindFromRenderStep, RunService, AIM_BIND) -- leftover from a crashed previous run
RunService:BindToRenderStep(AIM_BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
    pcall(aimbot_step, dt)
    local ok, on_enemy = false, false
    if Cfg.Enabled or Cfg.Aimbot then
        ok, on_enemy = pcall(crosshair_on_enemy)
    end
    set_locked(ok and on_enemy == true)
end)

-- ===== no fall damage =====
-- The game's rule (ReplicatedStorage.FallDamageConfig) measures drop height over one Freefall, and the client only plays
-- the hurt effect. The server script that really removes health is not in the dump, so this works from outside: it never
-- lets one uninterrupted fall get long. Before the drop reaches FALL_RESET_FRACTION of the game's own safe limit, a
-- transparent client-only platform is placed just under the feet for a moment. The humanoid then genuinely lands (state,
-- floor contact and vertical speed all reset), the platform goes away and the fall starts over from that height. The safe
-- limit comes from FallDamageConfig.Damage itself, so gravity, max health and the JumpScale rule are included.
-- getgenv().RHD_SA_DEBUG = true prints each cushion and any health lost on landing, with the total airborne drop.
-- The server script that removes health is not in the dump, so these two are guesses to tune, not measured values.
-- The server sees the character through replication, a little late: at ~36 studs/s a 100 ms lag adds ~3.6 studs to the
-- drop it measures, which is why the cushion goes in well before the safe limit. And a landing shorter than a few
-- replication ticks may never reach the server at all, which is why the platform is held for a while.
-- Override without editing: getgenv().RHD_SA_FALL_FRACTION = 0.4, getgenv().RHD_SA_FALL_HOLD = 0.5
local FALL_RESET_FRACTION = math.clamp(tonumber(genv.RHD_SA_FALL_FRACTION) or 0.5, 0.1, 0.9) -- cushion at this share of the safe drop
local FALL_SCAN_STEP = 0.25
local FALL_SCAN_MAX = 200 -- studs
local CUSHION_MIN_TIME = math.clamp(tonumber(genv.RHD_SA_FALL_HOLD) or 0.35, 0.1, 1.5) -- seconds the platform stays after contact so the landing registers
local CUSHION_MAX_TIME = CUSHION_MIN_TIME + 0.65 -- never keep it longer than this
local CUSHION_SIZE = Vector3.new(14, 4, 14) -- thick, so a fast fall can't tunnel through it
local CUSHION_GAP = 0.3 -- studs between the feet and the platform top
local fall_state = {
    peak_y = nil, gravity = nil, max_health = nil, safe_drop = nil,
    cushion = nil, cushion_t = 0, segments = 0, air_peak_y = nil, health = nil, grounded_t = 0, last_drop = 0,
}

local function safe_drop_for(max_health)
    local gravity = workspace.Gravity
    if fall_state.gravity ~= gravity or fall_state.max_health ~= max_health then
        local drop = 0
        while drop < FALL_SCAN_MAX and FallRule.Damage(drop + FALL_SCAN_STEP, max_health) <= 0 do
            drop = drop + FALL_SCAN_STEP
        end
        fall_state.gravity, fall_state.max_health, fall_state.safe_drop = gravity, max_health, drop
    end
    return fall_state.safe_drop
end

local function remove_cushion()
    if fall_state.cushion then
        fall_state.cushion:Destroy()
        fall_state.cushion = nil
    end
end

local function place_cushion(hum, root, now)
    local feet = hum.RigType == Enum.HumanoidRigType.R15 and (hum.HipHeight + root.Size.Y / 2) or (2 + root.Size.Y / 2)
    local top = root.Position.Y - feet - CUSHION_GAP
    remove_cushion()
    fall_state.cushion = new("Part", {
        Name = "RHD_cushion",
        Anchored = true,
        CanCollide = true,
        CanTouch = false,
        Transparency = 1,
        Size = CUSHION_SIZE,
        Position = Vector3.new(root.Position.X, top - CUSHION_SIZE.Y / 2, root.Position.Z),
    }, workspace) -- created on the client, never replicated
    fall_state.cushion_t = now
    fall_state.segments = fall_state.segments + 1
end

local function no_fall_step()
    local now = os.clock()
    if not Cfg.NoFallDamage or not FallRule then
        remove_cushion()
        fall_state.peak_y, fall_state.air_peak_y = nil, nil
        return
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 or hum.MaxHealth <= 0 then
        remove_cushion()
        fall_state.peak_y, fall_state.air_peak_y = nil, nil
        return
    end

    -- debug: health lost right after touching ground, next to the airborne drop it followed
    if genv.RHD_SA_DEBUG then
        if fall_state.health and hum.Health < fall_state.health and now - fall_state.grounded_t < 0.6 then
            print(string.format("[RHD-SA] no fall: health -%.1f right after landing, last airborne drop %.1f studs, %d cushions, state %s, Freefall enabled %s",
                fall_state.health - hum.Health, fall_state.last_drop, fall_state.segments, tostring(hum:GetState()),
                tostring(hum:GetStateEnabled(Enum.HumanoidStateType.Freefall))))
        end
        fall_state.health = hum.Health
    end

    local airborne = hum.FloorMaterial == Enum.Material.Air
    if fall_state.air_peak_y then
        if airborne then
            fall_state.air_peak_y = math.max(fall_state.air_peak_y, root.Position.Y)
        end
    elseif airborne then
        fall_state.air_peak_y = root.Position.Y
    end

    if fall_state.cushion then
        local held = now - fall_state.cushion_t
        if (held >= CUSHION_MIN_TIME and not airborne) or held >= CUSHION_MAX_TIME then
            if genv.RHD_SA_DEBUG then
                print(string.format("[RHD-SA] no fall: cushion released after %.2f s, state %s, floor %s, health %.1f/%.1f",
                    held, tostring(hum:GetState()), tostring(hum.FloorMaterial), hum.Health, hum.MaxHealth))
            end
            remove_cushion()
            fall_state.peak_y = nil
        end
        return
    end

    if not airborne then
        if fall_state.air_peak_y then
            fall_state.last_drop = fall_state.air_peak_y - root.Position.Y
            fall_state.grounded_t = now
            fall_state.air_peak_y, fall_state.segments = nil, 0
        end
        fall_state.peak_y = nil
        return
    end

    if hum:GetState() ~= Enum.HumanoidStateType.Freefall then
        fall_state.peak_y = nil
        return
    end
    -- same exemption the game uses (lobby team, FallDamage server rule)
    local ok_applies, applies = pcall(FallRule.Applies, LocalPlayer)
    if ok_applies and applies == false then
        fall_state.peak_y = nil
        return
    end
    local y = root.Position.Y
    fall_state.peak_y = math.max(fall_state.peak_y or y, y)
    local safe = safe_drop_for(hum.MaxHealth)
    if safe >= FALL_SCAN_MAX then
        return -- the rule never hurts at any height we scan
    end
    if fall_state.peak_y - y >= safe * FALL_RESET_FRACTION then
        if genv.RHD_SA_DEBUG then
            print(string.format("[RHD-SA] no fall: cushion at drop %.1f (safe %.2f)", fall_state.peak_y - y, safe))
        end
        place_cushion(hum, root, now)
    end
end

connect(RunService.Heartbeat, function()
    pcall(no_fall_step)
end)

-- Second way, independent of the cushion. ACS_Framework's own copy of the rule starts measuring a fall when the humanoid
-- enters the Freefall state and only counts the landing when the state afterwards is Landed, Running or RunningNoPhysics.
-- The server script that really removes health is not in the dump, so that the server works the same way is a guess.
-- With the Freefall state disabled the humanoid never enters it, so a measurement keyed on it never starts. Side effects:
-- no falling animation, and the framework's "no jump while in Freefall" check no longer stops a jump in the air (the
-- jump cooldown still applies). The state is switched back on when the toggle goes off, on death and on unload.
local fall_hum = nil
local function fall_state_restore()
    local hum = fall_hum
    fall_hum = nil
    if hum and hum.Parent then
        pcall(hum.SetStateEnabled, hum, Enum.HumanoidStateType.Freefall, true)
    end
end

local function no_fall_state_step()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not Cfg.NoFallState or not hum or hum.Health <= 0 then
        fall_state_restore()
        return
    end
    if fall_hum ~= hum then
        fall_state_restore()
        fall_hum = hum
    end
    if hum:GetStateEnabled(Enum.HumanoidStateType.Freefall) then
        hum:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
    end
end

connect(RunService.Heartbeat, function()
    pcall(no_fall_state_step)
end)

-- ===== auto sprint =====
-- Drives the game's own Sprint button (PlayerGui.MobileControls.Sprint) instead of touching framework locals.
-- MobileControls paints each button BackgroundTransparency 0.1 when on and 0.45 when off, and that is the only
-- readable sprint state. Sprint button on = sprinting, or the 1.5 s "start sprint once I move" latch.
-- A tap on that button is a toggle, so we only tap while it is off. The game ends a sprint itself on fire, aim,
-- reload and crouch; we wait for those buttons to go off, then resume.
local SPRINT_TICK = 0.1
local SPRINT_MOVE_MIN = 0.12 -- seconds of continuous movement before the first tap
local SPRINT_RESUME_DELAY = 0.5 -- seconds after fire/aim/reload/crouch ends
local SPRINT_TAP_GAP = 0.5
local SPRINT_MAX_FAILS = 3 -- taps in a row that did not light the button before auto sprint parks itself
local SPRINT_PARK_TIME = 10 -- seconds parked before it tries again on its own
local BLOCKING_BUTTONS = { "Fire", "Aim", "Reload", "Crouch" }
local TAP_INPUT = {
    UserInputType = Enum.UserInputType.Touch,
    UserInputState = Enum.UserInputState.Begin,
    KeyCode = Enum.KeyCode.Unknown,
    Position = Vector3.zero,
}

local function button_on(btn)
    return btn.BackgroundTransparency < 0.3
end

local function get_sprint_controls()
    local player_gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local controls = player_gui and player_gui:FindFirstChild("MobileControls")
    if not controls or not controls:IsA("ScreenGui") or not controls.Enabled then
        return nil
    end
    local sprint = controls:FindFirstChild("Sprint")
    if not sprint or not sprint:IsA("TextButton") or not sprint.Visible then
        return nil
    end
    return controls, sprint
end

-- runs the game's InputBegan handler on the button with a touch-begin input; true if something was fired
local function tap_button(btn)
    if type(genv.getconnections) == "function" then
        local ok, list = pcall(genv.getconnections, btn.InputBegan)
        if ok and type(list) == "table" then
            local fired = false
            for _, c in ipairs(list) do
                if c.Enabled ~= false and pcall(c.Fire, c, TAP_INPUT) then
                    fired = true
                end
            end
            if fired then
                return true
            end
        end
    end
    if type(genv.firesignal) == "function" then
        return (pcall(genv.firesignal, btn.InputBegan, TAP_INPUT))
    end
    return false
end

-- getgenv().RHD_SA_DEBUG = true prints why auto sprint is waiting or tapping, once per change
local function sprint_dbg(msg)
    if genv.RHD_SA_DEBUG and AutoSprint.last_dbg ~= msg then
        AutoSprint.last_dbg = msg
        print("[RHD-SA] auto sprint: " .. msg)
    end
end

-- a real finger on the Sprint button means the player decided: leave sprint alone until they stop moving.
-- tap_button runs every InputBegan connection on the button, this watcher included, so our own taps are filtered:
-- they arrive as a plain table (real input is an Instance) and right after last_tap
local watched_buttons = setmetatable({}, { __mode = "k" })
local function watch_user_taps(btn)
    if watched_buttons[btn] then
        return
    end
    watched_buttons[btn] = true
    connect(btn.InputBegan, function(input)
        if typeof(input) ~= "Instance" or os.clock() - AutoSprint.last_tap < 0.25 then
            return
        end
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            AutoSprint.user_override = true
            sprint_dbg("you tapped Sprint yourself, paused until you stop moving")
        end
    end)
end

local function auto_sprint_step(now)
    local st = AutoSprint
    if not Cfg.AutoSprint then
        st.move_since = nil
        return
    end
    if st.suspended then
        if now < st.retry_at then
            st.move_since = nil
            return
        end
        st.suspended, st.fails, st.awaiting = false, 0, false -- parked state expires, try again
        refresh_ui()
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or hum.Sit or char:GetAttribute("Injured") then
        st.move_since = nil
        return
    end
    local controls, sprint = get_sprint_controls()
    if not controls then
        st.move_since = nil
        return
    end
    watch_user_taps(sprint)

    if hum.MoveDirection.Magnitude <= 0.1 then
        st.move_since = nil
        st.user_override = false
        sprint_dbg("not moving")
        return
    end
    st.move_since = st.move_since or now

    for _, name in ipairs(BLOCKING_BUTTONS) do
        local btn = controls:FindFirstChild(name)
        if btn and btn:IsA("GuiObject") and btn.Visible and button_on(btn) then
            st.resume_at = now + SPRINT_RESUME_DELAY
            sprint_dbg("waiting, " .. name .. " is on")
            return
        end
    end
    if st.user_override then
        return
    end
    if button_on(sprint) then
        st.awaiting, st.fails = false, 0
        sprint_dbg("sprinting")
        return
    end
    if now < st.resume_at or now - st.move_since < SPRINT_MOVE_MIN or now - st.last_tap < SPRINT_TAP_GAP then
        return
    end

    if st.awaiting then
        st.fails = st.fails + 1 -- the previous tap never lit the button
        if st.fails >= SPRINT_MAX_FAILS then
            st.suspended, st.retry_at = true, now + SPRINT_PARK_TIME
            warn_msg("auto sprint: " .. SPRINT_MAX_FAILS .. " taps did not start a sprint, parked for " .. SPRINT_PARK_TIME .. " s (toggle it in the menu to retry now).")
            refresh_ui()
            return
        end
    end
    st.last_tap = now
    st.awaiting = tap_button(sprint)
    sprint_dbg(st.awaiting and "tapped Sprint" or "tap failed")
    if not st.awaiting then
        st.suspended, st.retry_at = true, now + SPRINT_PARK_TIME
        warn_msg("auto sprint: could not fire the Sprint button handler (getconnections/firesignal failed).")
        refresh_ui()
    end
end

local next_sprint = 0
connect(RunService.Heartbeat, function()
    local now = os.clock()
    if now < next_sprint then
        return
    end
    next_sprint = now + SPRINT_TICK
    pcall(auto_sprint_step, now)
end)

-- ===== force auto =====
-- The game already has a hold-to-fire buffer (ACS_Framework FireHold, a global of that script): while the Fire input is
-- held, FireHold.Update (Heartbeat) fires again as soon as the gun is idle, but only while FireHold.Used is false, and
-- every shot sets it to true, so semi, burst, bolt and pump guns fire once per press. This clears Used again while the
-- finger is still down. The game's own rules still decide when the next shot is allowed (cycle time, bolt/pump
-- animation, reload, sprint, running too fast), so the fire rate is the gun's own, not faster.
-- Nothing is hooked or wrapped. To keep an empty or jammed gun from clicking every frame, Used is only cleared while
-- the HUD ammo label (StatusUI.GunHUD.SAText, "mag / reserve") shows rounds and the jam color is not showing.
-- getgenv().RHD_SA_DEBUG = true prints what force auto found and how often it re-armed.
local JAM_COLOR = Color3.fromRGB(228, 72, 58) -- GunHUD.B color while v6.Jammed, as dumped
local ForceAuto = { fw = nil, env = nil, warned = false, rearms = 0, last_print = 0, seen_hold = false }

local function fa_dbg(msg)
    if genv.RHD_SA_DEBUG then
        print("[RHD-SA] force auto: " .. msg)
    end
end

local function force_auto_env()
    local st = ForceAuto
    if st.fw and st.fw.Parent and st.env then
        return st.env
    end
    st.fw, st.env, st.seen_hold = nil, nil, false
    local char = LocalPlayer.Character
    local client = char and char:FindFirstChild("ACS_Client")
    local fw = client and client:FindFirstChild("ACS_Framework")
    if not fw then
        return nil
    end
    local ok, env = pcall(genv.getsenv, fw)
    if not ok or type(env) ~= "table" then
        if not st.warned then
            st.warned = true
            warn_msg("force auto: getsenv could not read ACS_Framework (" .. tostring(env) .. ")")
        end
        return nil
    end
    local hold = env.FireHold
    if type(hold) ~= "table" or type(hold.Down) ~= "function" then
        if not st.warned then
            st.warned = true
            warn_msg("force auto: ACS_Framework has no global FireHold on this build, force auto stays off")
        end
        return nil
    end
    st.fw, st.env = fw, env
    fa_dbg("found ACS_Framework environment and FireHold")
    return env
end

-- true when the HUD says there is at least one round and the gun is not jammed; nil when the HUD can't be read
local function fa_has_ammo()
    local player_gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local status = player_gui and player_gui:FindFirstChild("StatusUI")
    local gun_hud = status and status:FindFirstChild("GunHUD")
    local label = gun_hud and gun_hud:FindFirstChild("SAText")
    if not label or not label:IsA("TextLabel") then
        return nil
    end
    local rounds = tonumber(string.match(label.Text, "^%s*(%d+)"))
    if rounds == nil then
        return nil
    end
    local jam = gun_hud:FindFirstChild("B")
    if jam and jam:IsA("GuiObject") and jam.BackgroundColor3 == JAM_COLOR then
        return false
    end
    return rounds > 0
end

local function force_auto_step()
    if not Cfg.ForceAuto or type(genv.getsenv) ~= "function" then
        return
    end
    local st = ForceAuto
    local env = force_auto_env()
    if not env then
        return
    end
    local hold = env.FireHold
    if type(hold) ~= "table" then
        return
    end
    local input = hold.Input
    if not input then
        st.seen_hold = false
        return
    end
    local ok, down = pcall(hold.Down, input)
    if not ok or down ~= true then
        return
    end
    if not st.seen_hold then
        st.seen_hold = true
        fa_dbg("fire held, ammo check = " .. tostring(fa_has_ammo()))
    end
    if hold.Used == true and fa_has_ammo() == true then
        hold.Used = false
        st.rearms = st.rearms + 1
        local now = os.clock()
        if genv.RHD_SA_DEBUG and now - st.last_print > 1 then
            st.last_print = now
            fa_dbg("re-armed " .. st.rearms .. " times so far")
        end
    end
end

connect(RunService.Heartbeat, function()
    pcall(force_auto_step)
end)

-- lets the legit aimbot ask the game itself whether a Fire input is down (mobile, mouse or gamepad alike)
fire_hold_probe = function()
    if type(genv.getsenv) ~= "function" then
        return false
    end
    local ok, result = pcall(function()
        local env = force_auto_env()
        local hold = env and env.FireHold
        if type(hold) ~= "table" or type(hold.Down) ~= "function" or not hold.Input then
            return false
        end
        return hold.Down(hold.Input) == true
    end)
    return ok and result == true
end

-- ===== gun mods =====
-- See the probes block above for what is touched. One step runs at 10 Hz (config, live settings, TooFast wrapper,
-- status text); the infinite mag top-up runs every Heartbeat because a fast gun spends several rounds per 100 ms.
-- Sway and draw/ready timing are plain module Settings tables, scaled from saved originals like the Config keys.
-- Live settings are found through the upvalues of ACS_Framework's global Shoot (the same getsenv path force auto uses);
-- when that fails, one getgc scan for a non-frozen table with Type "Gun" and the equipped tool's name is the fallback and
-- is accepted only when exactly one table matches. getgenv().RHD_SA_DEBUG = true prints what was found.
local GM_LIVE_KEYS = {
    "MinSpread", "MaxSpread", "AimInaccuracyStepAmount", "WalkMult",
    "ShootRate", "adsTime", "FireModes",
}
local GM_SWAY_PATHS = { { "BreathRested" }, { "WanderRested" }, { "BreathAimed" } }
local GM_TIMING_PATHS = { { "Pace" }, { "Ready", "Up" }, { "Ready", "Down" }, { "Run", "Into" }, { "Run", "Out" } }
local GM_RECOIL_KEYS = { "CameraRecoilScale", "GunRecoilScale", "CameraShake", "CameraJolt", "RumbleAngle" }
local GM_UNSET = {}

local function gm_dbg(msg)
    legit_dbg("gun mods", msg)
end

local function gm_warn_once(key, msg)
    if not GM.warned[key] then
        GM.warned[key] = true
        warn_msg(msg)
    end
end

local function gm_deep_copy(v)
    if type(v) ~= "table" then
        return v
    end
    local out = {}
    for k, x in pairs(v) do
        out[k] = gm_deep_copy(x)
    end
    return out
end

local function gm_same(a, b)
    if a == b then
        return true
    end
    if type(a) ~= "table" or type(b) ~= "table" then
        return false
    end
    for k, v in pairs(a) do
        if not gm_same(v, b[k]) then
            return false
        end
    end
    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end
    return true
end

local function gm_equipped_tool()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Tool")
end

-- the copy ACS_Framework works on: a plain (not frozen) table named after the tool, so the frozen ACS_Settings module
-- table itself never matches
local function gm_is_live(t, tool)
    return type(t) == "table"
        and not table.isfrozen(t)
        and rawget(t, "Type") == "Gun"
        and rawget(t, "gunName") == tool.Name
        and type(rawget(t, "ShootRate")) == "number"
end

-- the HUD ammo label reads "mag / reserve" (ACS_Framework UpdateGui), the same label force auto reads
local function gm_hud_ammo()
    local player_gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local status = player_gui and player_gui:FindFirstChild("StatusUI")
    local gun_hud = status and status:FindFirstChild("GunHUD")
    local label = gun_hud and gun_hud:FindFirstChild("SAText")
    if not label or not label:IsA("TextLabel") then
        return nil, nil
    end
    local mag, reserve = string.match(label.Text, "^%s*(%d+)%s*/%s*(%d+)")
    return tonumber(mag), tonumber(reserve)
end

-- returns live table, environment, Shoot, mag upvalue index, Reload, reserve upvalue index (any may be nil)
local function gm_resolve(tool)
    local env = type(genv.getsenv) == "function" and force_auto_env() or nil
    local shoot = env and env.Shoot
    if type(shoot) ~= "function" or type(GM_UP_GET) ~= "function" then
        return nil, env, nil, nil
    end
    local ok, ups = pcall(GM_UP_GET, shoot)
    if not ok or type(ups) ~= "table" then
        return nil, env, nil, nil
    end
    local live, numeric = nil, {}
    for idx, value in pairs(ups) do
        if gm_is_live(value, tool) then
            live = value
        elseif type(value) == "number" then
            numeric[#numeric + 1] = idx
        end
    end
    if not live then
        return nil, env, shoot, nil
    end
    -- the mag counter is the numeric upvalue that equals the HUD mag count; unique match only
    local ammo_idx
    local mag, reserve = gm_hud_ammo()
    if mag then
        local hits = {}
        for _, idx in ipairs(numeric) do
            if ups[idx] == mag then
                hits[#hits + 1] = idx
            end
        end
        if #hits == 1 then
            ammo_idx = hits[1]
        end
    end
    -- the reserve counter is a numeric upvalue of Reload; it needs the HUD reserve to differ from the HUD mag so the two
    -- cannot be confused, and each must match exactly one upvalue
    local reload, reserve_idx = nil, nil
    local reload_fn = env.Reload
    if type(reload_fn) == "function" and mag and reserve and mag ~= reserve then
        local ok_r, rups = pcall(GM_UP_GET, reload_fn)
        if ok_r and type(rups) == "table" then
            local mags, reserves = {}, {}
            for idx, value in pairs(rups) do
                if value == mag then
                    mags[#mags + 1] = idx
                elseif value == reserve then
                    reserves[#reserves + 1] = idx
                end
            end
            if #mags == 1 and #reserves == 1 then
                reload, reserve_idx = reload_fn, reserves[1]
            end
        end
    end
    return live, env, shoot, ammo_idx, reload, reserve_idx
end

local function gm_scan_gc(tool)
    local ok, list = pcall(genv.getgc, true)
    if not ok or type(list) ~= "table" then
        return nil
    end
    local found, count = nil, 0
    for _, t in ipairs(list) do
        if gm_is_live(t, tool) then
            found = t
            count = count + 1
        end
    end
    if count == 1 then
        return found
    end
    gm_dbg("getgc found " .. count .. " candidate tables for " .. tool.Name .. ", needs exactly 1")
    return nil
end

local function gm_snapshot(live)
    local saved = {}
    for _, key in ipairs(GM_LIVE_KEYS) do
        local v = rawget(live, key)
        saved[key] = v == nil and GM_UNSET or gm_deep_copy(v)
    end
    return saved
end

-- what each live key should hold right now, from the snapshot; keys not listed get their original back
local function gm_wanted(live, saved)
    local function orig(key)
        local v = saved[key]
        if v == GM_UNSET then
            return nil
        end
        return v
    end
    local want = {}
    if Cfg.NoSpread then
        want.MinSpread, want.MaxSpread, want.AimInaccuracyStepAmount, want.WalkMult = 0, 0, 0, 0
    end
    if Cfg.RapidFire and type(orig("ShootRate")) == "number" then
        want.ShootRate = orig("ShootRate") * Cfg.FireRateMul
    end
    if Cfg.FastAds and type(orig("adsTime")) == "number" then
        want.adsTime = orig("adsTime") * Cfg.AdsTimeMul
    end
    -- the V key cycles through the modes the table lists (ACS_Framework ChangeFiremode); bolt and pump guns (ShootType 4, 5) are left alone
    local shoot_type = rawget(live, "ShootType")
    if Cfg.UnlockAuto and type(orig("FireModes")) == "table" and (shoot_type == 1 or shoot_type == 2 or shoot_type == 3) then
        local modes = gm_deep_copy(orig("FireModes"))
        modes.Auto = true
        modes.ChangeFiremode = true
        want.FireModes = modes
    end
    return want
end

-- true when something was written
local function gm_sync_live(live, saved)
    local want = gm_wanted(live, saved)
    local wrote = false
    for _, key in ipairs(GM_LIVE_KEYS) do
        local target = want[key]
        if target == nil and saved[key] ~= GM_UNSET then
            target = saved[key]
        end
        local current = rawget(live, key)
        if not gm_same(current, target) then
            rawset(live, key, gm_deep_copy(target))
            wrote = true
        end
    end
    return wrote
end

-- HitStats() builds its table from the live settings once and reuses it while HitStatsCache.Of is the same table;
-- clearing Of makes the next hit rebuild it from the current values
local function gm_invalidate_hit_stats()
    local env = GM.env
    local cache = env and env.HitStatsCache
    if type(cache) == "table" then
        cache.Of = nil
    end
end

local function gm_wants_live()
    return Cfg.NoSpread or Cfg.RapidFire or Cfg.FastAds or Cfg.UnlockAuto or Cfg.InfAmmo
end

local function gm_config_step()
    local cfg = GM.config
    if not cfg then
        return
    end
    local keep = Cfg.NoRecoil and Cfg.RecoilKeep or nil
    if keep == nil and next(GM.config_saved) == nil then
        return
    end
    if not gm_make_writable(cfg) then
        if keep ~= nil then
            gm_warn_once("config", "gun mods: could not unfreeze the ACS Config table, no recoil stays off")
        end
        return
    end
    for _, key in ipairs(GM_RECOIL_KEYS) do
        local saved = GM.config_saved[key]
        if keep ~= nil then
            if saved == nil then
                local current = rawget(cfg, key)
                if type(current) == "number" then
                    saved = current
                    GM.config_saved[key] = current
                end
            end
            if saved ~= nil then
                local value = saved * keep
                if rawget(cfg, key) ~= value then
                    cfg[key] = value
                end
            end
        elseif saved ~= nil then
            cfg[key] = saved
            GM.config_saved[key] = nil
        end
    end
end

-- GunControl functions are looked up through the module table at call time, so a replaced field takes effect at once
local function gm_wrap_step(name, enabled)
    local mod = GM.gunctl
    if not mod or GM.wraps[name] or not enabled() then
        return
    end
    if not gm_make_writable(mod) then
        gm_warn_once("wrap_" .. name, "gun mods: could not unfreeze GunControl, " .. name .. " mods stay off")
        return
    end
    local original = mod[name]
    if type(original) ~= "function" then
        return
    end
    local function wrap(...)
        if GM.active and enabled() then
            return false
        end
        return original(...)
    end
    GM.wraps[name] = { orig = original, wrap = wrap }
    mod[name] = wrap
end

-- scale the numbers at `paths` inside `settings` by `mul` from their saved originals; mul = nil puts the originals back
local function gm_scale_settings(settings, paths, saved, mul, label)
    for _, path in ipairs(paths) do
        local holder = settings
        for i = 1, #path - 1 do
            holder = type(holder) == "table" and holder[path[i]] or nil
        end
        local key = path[#path]
        local id = table.concat(path, ".")
        if type(holder) == "table" then
            local original = saved[id]
            if mul ~= nil and original == nil and type(rawget(holder, key)) == "number" then
                original = rawget(holder, key)
                saved[id] = original
            end
            local target = (mul ~= nil and original ~= nil) and original * mul or original
            if target ~= nil and rawget(holder, key) ~= target then
                if gm_make_writable(holder) then
                    holder[key] = target
                else
                    gm_warn_once("settings_" .. label, "gun mods: could not unfreeze " .. label .. " settings")
                    return
                end
            end
            if mul == nil then
                saved[id] = nil
            end
        end
    end
end

local function gm_settings_step()
    if GM.sway and (Cfg.NoSway or next(GM.sway_saved) ~= nil) then
        gm_scale_settings(GM.sway.Settings, GM_SWAY_PATHS, GM.sway_saved, Cfg.NoSway and Cfg.SwayKeep or nil, "GunSway")
    end
    if GM.timing and (Cfg.FastDraw or next(GM.timing_saved) ~= nil) then
        gm_scale_settings(GM.timing.Settings, GM_TIMING_PATHS, GM.timing_saved, Cfg.FastDraw and Cfg.DrawTimeMul or nil, "TransitionTiming")
    end
end

local function gm_live_step(now)
    local tool = gm_equipped_tool()
    if tool ~= GM.tool then
        GM.tool, GM.live, GM.env, GM.ammo_fn, GM.ammo_idx, GM.gc_tries = tool, nil, nil, nil, nil, 0
        GM.res_fn, GM.res_idx = nil, nil
    end
    local note = "Gun mods: no gun equipped"
    if tool then
        note = "Gun mods: " .. tool.Name .. " (not resolved yet)"
        if gm_wants_live() then
            local live, env, shoot, ammo_idx, reload, reserve_idx = gm_resolve(tool)
            if not live and GM.gc_tries < 4 and now >= GM.gc_next and type(genv.getgc) == "function" then
                GM.gc_next = now + 1.5
                GM.gc_tries = GM.gc_tries + 1
                live = gm_scan_gc(tool)
            end
            if live ~= GM.live then
                GM.live, GM.ammo_idx, GM.res_fn, GM.res_idx = live, nil, nil, nil
                gm_dbg("live settings " .. (live and ("found for " .. tool.Name) or "lost"))
            end
            if env then
                GM.env = env
            end
            if live then
                if shoot then
                    GM.ammo_fn = shoot
                end
                if ammo_idx and not GM.ammo_idx then
                    GM.ammo_idx = ammo_idx
                    gm_dbg("mag counter is upvalue " .. ammo_idx .. " of Shoot (HUD mag matched)")
                end
                if reserve_idx and not GM.res_idx then
                    GM.res_fn, GM.res_idx = reload, reserve_idx
                    gm_dbg("reserve counter is upvalue " .. reserve_idx .. " of Reload (HUD reserve matched)")
                end
            end
        end
        if GM.live then
            note = "Gun mods: " .. tool.Name .. " ok"
            if Cfg.InfAmmo then
                note = note .. (GM.ammo_idx and ", mag counter matched" or ", mag counter NOT matched (infinite ammo idle)")
                note = note .. (GM.res_idx and ", reserve matched" or ", reserve not matched")
            end
        elseif gm_wants_live() then
            note = "Gun mods: " .. tool.Name .. ", live settings not found"
        else
            note = "Gun mods: " .. tool.Name .. ", no live mod enabled"
        end
    end
    if GM.live and not GM.live_saved[GM.live] then
        GM.live_saved[GM.live] = gm_snapshot(GM.live)
    end
    local wrote = false
    for live, saved in pairs(GM.live_saved) do
        if gm_sync_live(live, saved) then
            wrote = true
        end
    end
    if wrote then
        gm_invalidate_hit_stats()
    end
    if GM.text ~= note then
        GM.text = note
        set_ui_text("gm", GM.label, note)
    end
end

local function gm_ammo_step(now)
    if not Cfg.InfAmmo or not GM.live then
        return
    end
    local env = GM.env
    local refresh = false
    if GM.ammo_idx and GM.ammo_fn then
        local ok, ups = pcall(GM_UP_GET, GM.ammo_fn)
        local current = ok and type(ups) == "table" and ups[GM.ammo_idx] or nil
        local mag = rawget(GM.live, "Ammo")
        -- plausibility: a real mag counter is a whole number from 0 to the mag size (+1 with a round in the chamber)
        if type(current) ~= "number" or type(mag) ~= "number" or current ~= current or current < 0 or current > mag + 1 then
            gm_warn_once("ammo", "gun mods: the matched upvalue no longer looks like the mag counter, infinite mag stopped")
            GM.ammo_idx = nil
        elseif current < mag then
            pcall(GM_UP_SET, GM.ammo_fn, GM.ammo_idx, mag)
            refresh = true
        end
    end
    if GM.res_idx and GM.res_fn then
        local ok, ups = pcall(GM_UP_GET, GM.res_fn)
        local current = ok and type(ups) == "table" and ups[GM.res_idx] or nil
        local cap = rawget(GM.live, "StoredAmmo")
        if type(current) ~= "number" or type(cap) ~= "number" or current ~= current or current < 0 then
            gm_warn_once("reserve", "gun mods: the matched upvalue no longer looks like the reserve counter, infinite reserve stopped")
            GM.res_idx = nil
        elseif current < cap then
            pcall(GM_UP_SET, GM.res_fn, GM.res_idx, cap)
            refresh = true
        end
    end
    if refresh and env and type(env.UpdateGui) == "function" and now - GM.hud_at > 0.25 then
        GM.hud_at = now
        pcall(env.UpdateGui)
    end
end

local function gm_restore()
    GM.active = false
    local cfg = GM.config
    if cfg and next(GM.config_saved) ~= nil and gm_make_writable(cfg) then
        for key, value in pairs(GM.config_saved) do
            cfg[key] = value
        end
        table.clear(GM.config_saved)
    end
    local wrote = false
    for live, saved in pairs(GM.live_saved) do
        for _, key in ipairs(GM_LIVE_KEYS) do
            local original = saved[key]
            if original == GM_UNSET then
                original = nil
            end
            if not gm_same(rawget(live, key), original) then
                rawset(live, key, gm_deep_copy(original))
                wrote = true
            end
        end
    end
    if wrote then
        gm_invalidate_hit_stats()
    end
    local mod = GM.gunctl
    if mod then
        for name, w in pairs(GM.wraps) do
            if mod[name] == w.wrap then
                mod[name] = w.orig
            end
        end
    end
    if GM.sway then
        gm_scale_settings(GM.sway.Settings, GM_SWAY_PATHS, GM.sway_saved, nil, "GunSway")
    end
    if GM.timing then
        gm_scale_settings(GM.timing.Settings, GM_TIMING_PATHS, GM.timing_saved, nil, "TransitionTiming")
    end
end

connect(RunService.Heartbeat, function()
    local now = os.clock()
    pcall(gm_ammo_step, now)
    if now < GM.next_tick then
        return
    end
    GM.next_tick = now + 0.1
    pcall(gm_config_step)
    pcall(gm_wrap_step, "TooFast", function() return Cfg.FireWhileRunning end)
    pcall(gm_wrap_step, "Airborne", function() return Cfg.NoAirLimits end)
    pcall(gm_settings_step)
    pcall(gm_live_step, now)
end)

-- ===== main loop and teardown =====
local unloaded = false
local function unload()
    if unloaded then
        return
    end
    unloaded = true
    pcall(gm_restore)
    pcall(fall_state_restore)
    pcall(RunService.UnbindFromRenderStep, RunService, AIM_BIND)
    if genv.RHD_SA_HANDLER == on_raycast then
        genv.RHD_SA_HANDLER = nil
    end
    Current, Engaged = nil, nil
    remove_cushion()
    for _, c in ipairs(conns) do
        c:Disconnect()
    end
    table.clear(conns)
    names_folder:Destroy()
    table.clear(labels)
    gui:Destroy()
    pcall(function()
        UILib:Destroy()
    end)
    genv.RHD_SA = nil
end
genv.RHD_SA = { unload = unload, config = Cfg }
request_unload = unload

if not menu_ok then
    warn_msg("menu failed to build (" .. tostring(menu_err) .. "), unloading")
    unload()
    return
end

connect(RunService.RenderStepped, function()
    local now = os.clock()
    if now >= next_chams then
        next_chams = now + 0.15
        pcall(update_chams)
    end
    if not (Cfg.Enabled or Cfg.Aimbot) then
        Current, Engaged = nil, nil
        return
    end
    if now >= next_select then
        next_select = now + 0.05
        local ok, result = pcall(select_target)
        Current = ok and result or nil
    end
end)

refresh_ui()
print("[RHD-SA] loaded. RHD UI: K on keyboard, the RHD SA pill on touch (minimize with -), AIM button on the right edge. Aimbot, auto sprint and all gun mods are OFF by default, enable them in the menu.")
