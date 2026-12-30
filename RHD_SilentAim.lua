-- Realistic Home Defense | silent aim + camera aimbot + legit aim humanizer + chams with name tags + auto sprint + no fall damage + touch layout editor | Luau, Roblox executor (touch UI) | ACS framework as dumped, place_version 4916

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
    AutoSprint = false, -- taps the game's own mobile Sprint button while you move; needs getconnections or firesignal
    ForceAuto = false, -- hold Fire and semi/burst/bolt/pump guns keep firing at the gun's own cycle speed, see the force auto section
    Legit = true, -- humanized aim: hit chance, random hitbox offsets, head/body mix, reaction time, speed-capped pull, see the LEGIT block
    LegitHit = 0.78, -- centre of the per-target hit chance (rolled within +-0.08 of it)
    LegitGate = 7, -- degrees: silent aim only corrects a shot when the crosshair is already this close to the target point
    LegitTurn = 480, -- degrees per second: hard cap on the camera pull speed
    LegitReact = 185, -- milliseconds: reaction time on a new target (rolled within +-20% of it)
    Aimbot = false, -- camera aimbot, independent of silent aim
    AimStrength = 0.35, -- fraction of the remaining angle closed per frame at 60 fps (1.0 = hard lock), uncalibrated
    AimPart = "Head",
    ButtonX = -1,
    ButtonY = -1,
    PanelSet = false, -- true once the menu was placed by dragging its top bar, false = it follows the SA button
    PanelX = 0, -- screen position of the menu's top-left while PanelSet is true
    PanelY = 0,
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

local COLOR_ON = Color3.fromRGB(46, 190, 110)
local COLOR_OFF = Color3.fromRGB(190, 60, 70)
local COLOR_PANEL = Color3.fromRGB(24, 24, 30)
local COLOR_ROW = Color3.fromRGB(40, 40, 50)
local BUTTON_SIZE = 40

local gui = new("ScreenGui", {
    Name = "RHD_SA",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, ui_parent)
-- on phones with a notch or rounded corners the default safe-area inset shifts the whole UI, so the menu could not reach the real top edge
pcall(function()
    gui.ScreenInsets = Enum.ScreenInsets.None
end)

-- usable UI size: the ScreenGui's own size once it has one (it matches what the clamps below are measured in), else the camera viewport
local function ui_size()
    local size = gui.AbsoluteSize
    if size.X > 0 and size.Y > 0 then
        return size
    end
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(800, 400)
end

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

local holder = new("Frame", {
    BackgroundTransparency = 1,
    Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE),
}, gui)

local toggle_btn = new("TextButton", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = COLOR_ON,
    BackgroundTransparency = 0.15,
    AutoButtonColor = false,
    Text = "SA",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
}, holder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, toggle_btn)
new("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(15, 15, 20), Transparency = 0.2 }, toggle_btn)

local PANEL_WIDTH = 312 -- two columns of equal width
local PANEL_MAX_HEIGHT = 360 -- upper limit; layout_panel lowers it to what the screen can hold, the menu scrolls past it
local panel = new("ScrollingFrame", {
    Visible = false,
    BackgroundColor3 = COLOR_PANEL,
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
    Size = UDim2.fromOffset(PANEL_WIDTH, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 3,
}, holder)
local panel_limit = new("UISizeConstraint", { MaxSize = Vector2.new(PANEL_WIDTH, PANEL_MAX_HEIGHT) }, panel)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
new("UIPadding", {
    PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5),
    PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5),
}, panel)
new("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Top,
}, panel)

-- drag bar above the menu: drag it to move the whole menu (the panel itself scrolls, so it can't be the handle)
local HANDLE_H = 20
local panel_handle = new("TextButton", {
    Visible = false,
    Size = UDim2.fromOffset(PANEL_WIDTH, HANDLE_H),
    BackgroundColor3 = Color3.fromRGB(58, 58, 72),
    BackgroundTransparency = 0.05,
    AutoButtonColor = false,
    Text = "::::  drag to move  ::::",
    TextColor3 = Color3.fromRGB(200, 200, 212),
    TextSize = 11,
    Font = Enum.Font.GothamMedium,
}, holder)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, panel_handle)

-- left column: aiming. right column: visuals and utilities
local function make_column(order)
    local col = new("Frame", {
        LayoutOrder = order,
        BackgroundTransparency = 1,
        Size = UDim2.new(0.5, -3, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, panel)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, col)
    return col
end
local left_col = make_column(1)
local right_col = make_column(2)

local function row_button(order, text, column)
    local btn = new("TextButton", {
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundColor3 = COLOR_ROW,
        AutoButtonColor = true,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
    }, column)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
    return btn
end

local btn_enabled = row_button(1, "", left_col)
local btn_aimbot = row_button(2, "", left_col)
local btn_part = row_button(3, "", left_col)
local btn_team = row_button(4, "", left_col)
local btn_kill = row_button(5, "", left_col)
-- FOV row = 6, Pull row = 7 (both in left_col)
local btn_legit = row_button(8, "", left_col)

-- small "- value +" row for the legit settings
local function step_row(order)
    local row = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, left_col)
    local minus = new("TextButton", {
        Size = UDim2.new(0.24, 0, 1, 0), BackgroundColor3 = COLOR_ROW, Text = "-",
        TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Font = Enum.Font.GothamBold,
    }, row)
    local label = new("TextLabel", {
        Position = UDim2.fromScale(0.26, 0), Size = UDim2.new(0.48, 0, 1, 0), BackgroundTransparency = 1,
        Text = "", TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamMedium,
    }, row)
    local plus = new("TextButton", {
        Position = UDim2.fromScale(0.76, 0), Size = UDim2.new(0.24, 0, 1, 0), BackgroundColor3 = COLOR_ROW, Text = "+",
        TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Font = Enum.Font.GothamBold,
    }, row)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, minus)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, plus)
    return label, minus, plus
end
local hit_label, hit_minus, hit_plus = step_row(9)
local gate_label, gate_minus, gate_plus = step_row(10)
local turn_label, turn_minus, turn_plus = step_row(11)
local react_label, react_minus, react_plus = step_row(12)

local btn_chams = row_button(1, "", right_col)
local btn_names = row_button(2, "", right_col)
local btn_show = row_button(3, "", right_col)
local btn_pierce = row_button(4, "", right_col)
local btn_sprint = row_button(5, "", right_col)
local btn_layout = row_button(6, "Edit buttons", right_col)
local btn_nofall = row_button(7, "", right_col)
local btn_forceauto = row_button(8, "", right_col)

local fov_row = new("Frame", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, left_col)
local btn_fov_minus = new("TextButton", {
    Size = UDim2.new(0.24, 0, 1, 0), BackgroundColor3 = COLOR_ROW, Text = "-",
    TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Font = Enum.Font.GothamBold,
}, fov_row)
local fov_label = new("TextLabel", {
    Position = UDim2.fromScale(0.26, 0), Size = UDim2.new(0.48, 0, 1, 0), BackgroundTransparency = 1,
    Text = "", TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamMedium,
}, fov_row)
local btn_fov_plus = new("TextButton", {
    Position = UDim2.fromScale(0.76, 0), Size = UDim2.new(0.24, 0, 1, 0), BackgroundColor3 = COLOR_ROW, Text = "+",
    TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Font = Enum.Font.GothamBold,
}, fov_row)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn_fov_minus)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn_fov_plus)

local str_row = new("Frame", { LayoutOrder = 7, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, left_col)
local btn_str_minus = new("TextButton", {
    Size = UDim2.new(0.24, 0, 1, 0), BackgroundColor3 = COLOR_ROW, Text = "-",
    TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Font = Enum.Font.GothamBold,
}, str_row)
local str_label = new("TextLabel", {
    Position = UDim2.fromScale(0.26, 0), Size = UDim2.new(0.48, 0, 1, 0), BackgroundTransparency = 1,
    Text = "", TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamMedium,
}, str_row)
local btn_str_plus = new("TextButton", {
    Position = UDim2.fromScale(0.76, 0), Size = UDim2.new(0.24, 0, 1, 0), BackgroundColor3 = COLOR_ROW, Text = "+",
    TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Font = Enum.Font.GothamBold,
}, str_row)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn_str_minus)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn_str_plus)

local btn_unload = row_button(9, "Unload", right_col)
btn_unload.BackgroundColor3 = Color3.fromRGB(110, 40, 48)

local function on_off(flag)
    return flag and "ON" or "OFF"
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

local function refresh_ui()
    toggle_btn.BackgroundColor3 = (Cfg.Enabled or Cfg.Aimbot) and COLOR_ON or COLOR_OFF
    btn_enabled.Text = "Silent aim: " .. on_off(Cfg.Enabled)
    btn_aimbot.Text = "Aimbot: " .. on_off(Cfg.Aimbot)
    btn_legit.Text = "Legit aim: " .. on_off(Cfg.Legit)
    hit_label.Text = string.format("Hit %d%%", math.floor(Cfg.LegitHit * 100 + 0.5))
    gate_label.Text = string.format("Gate %d\u{00B0}", math.floor(Cfg.LegitGate + 0.5))
    turn_label.Text = string.format("Turn %d", math.floor(Cfg.LegitTurn + 0.5))
    react_label.Text = string.format("React %d", math.floor(Cfg.LegitReact + 0.5))
    btn_chams.Text = "Chams: " .. on_off(Cfg.Chams)
    btn_names.Text = "Names: " .. on_off(Cfg.Names)
    btn_team.Text = "Team check: " .. on_off(Cfg.TeamCheck)
    btn_kill.Text = "Kill check: " .. on_off(Cfg.KillCheck)
    if Cfg.AimPart == "T/H" then
        btn_part.Text = string.format("Aim: T/H %s %d", TH.phase == "Head" and "Head" or "Torso", TH.left)
    else
        btn_part.Text = "Aim part: " .. Cfg.AimPart
    end
    btn_show.Text = "Show FOV: " .. on_off(Cfg.ShowFov)
    btn_pierce.Text = "Pierce glass: " .. on_off(Cfg.Penetrate)
    btn_nofall.Text = FallRule and ("No fall dmg: " .. on_off(Cfg.NoFallDamage)) or "No fall dmg: N/A"
    btn_forceauto.Text = type(genv.getsenv) == "function" and ("Force auto: " .. on_off(Cfg.ForceAuto)) or "Force auto: N/A"
    if not HAS_TAP_API then
        btn_sprint.Text = "Auto sprint: N/A"
    elseif AutoSprint.suspended then
        btn_sprint.Text = "Auto sprint: STUCK"
    else
        btn_sprint.Text = "Auto sprint: " .. on_off(Cfg.AutoSprint)
    end
    fov_label.Text = "FOV " .. tostring(Cfg.FovRadius)
    fov_ring.Size = UDim2.fromOffset(Cfg.FovRadius * 2, Cfg.FovRadius * 2)
    str_label.Text = string.format("Pull %d%%", math.floor(Cfg.AimStrength * 100 + 0.5))
    fov_ring.Visible = (Cfg.Enabled or Cfg.Aimbot) and Cfg.ShowFov
end

local conns = {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    conns[#conns + 1] = c
    return c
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
local TouchLayoutModule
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
        -- the editor modal sits under CoreGui, so hide our own button while it is open
        if typeof(result.Changed) == "RBXScriptSignal" and type(result.Editing) == "function" then
            connect(result.Changed, function()
                local ok_edit, editing = pcall(result.Editing)
                holder.Visible = not (ok_edit and editing == true)
            end)
        end
    end
    if type(TouchLayoutModule.Editing) == "function" and TouchLayoutModule.Editing() then
        return
    end
    panel.Visible = false
    task.spawn(function()
        local ok, err = pcall(TouchLayoutModule.OpenEditor)
        if not ok then
            warn_msg("edit buttons: " .. tostring(err))
        end
    end)
end

connect(btn_team.Activated, function() Cfg.TeamCheck = not Cfg.TeamCheck; changed() end)
connect(btn_kill.Activated, function() Cfg.KillCheck = not Cfg.KillCheck; changed() end)
connect(btn_enabled.Activated, function() Cfg.Enabled = not Cfg.Enabled; changed() end)
connect(btn_aimbot.Activated, function() Cfg.Aimbot = not Cfg.Aimbot; changed() end)
connect(btn_legit.Activated, function() Cfg.Legit = not Cfg.Legit; Engaged = nil; changed() end)
-- legit settings: hit chance +-5%, gate +-1 degree, turn cap +-40 deg/s, reaction +-20 ms (existing targets keep their roll)
connect(hit_minus.Activated, function() Cfg.LegitHit = math.clamp(math.floor(Cfg.LegitHit * 20 + 0.5) / 20 - 0.05, 0.2, 1); changed() end)
connect(hit_plus.Activated, function() Cfg.LegitHit = math.clamp(math.floor(Cfg.LegitHit * 20 + 0.5) / 20 + 0.05, 0.2, 1); changed() end)
connect(gate_minus.Activated, function() Cfg.LegitGate = math.clamp(math.floor(Cfg.LegitGate + 0.5) - 1, 1, 30); changed() end)
connect(gate_plus.Activated, function() Cfg.LegitGate = math.clamp(math.floor(Cfg.LegitGate + 0.5) + 1, 1, 30); changed() end)
connect(turn_minus.Activated, function() Cfg.LegitTurn = math.clamp(math.floor(Cfg.LegitTurn / 40 + 0.5) * 40 - 40, 60, 1500); changed() end)
connect(turn_plus.Activated, function() Cfg.LegitTurn = math.clamp(math.floor(Cfg.LegitTurn / 40 + 0.5) * 40 + 40, 60, 1500); changed() end)
connect(react_minus.Activated, function() Cfg.LegitReact = math.clamp(math.floor(Cfg.LegitReact / 20 + 0.5) * 20 - 20, 0, 600); changed() end)
connect(react_plus.Activated, function() Cfg.LegitReact = math.clamp(math.floor(Cfg.LegitReact / 20 + 0.5) * 20 + 20, 0, 600); changed() end)
connect(btn_chams.Activated, function() Cfg.Chams = not Cfg.Chams; changed() end)
connect(btn_names.Activated, function() Cfg.Names = not Cfg.Names; changed() end)
connect(btn_show.Activated, function() Cfg.ShowFov = not Cfg.ShowFov; changed() end)
connect(btn_pierce.Activated, function() Cfg.Penetrate = not Cfg.Penetrate; changed() end)
connect(btn_sprint.Activated, function()
    if not HAS_TAP_API then
        warn_msg("auto sprint needs getconnections or firesignal, this executor has neither")
        return
    end
    Cfg.AutoSprint = not Cfg.AutoSprint
    AutoSprint.suspended, AutoSprint.fails, AutoSprint.awaiting = false, 0, false
    changed()
end)
connect(btn_layout.Activated, open_layout_editor)
connect(btn_nofall.Activated, function()
    if not FallRule then
        warn_msg("no fall damage: ReplicatedStorage.FallDamageConfig not found on this build")
        return
    end
    Cfg.NoFallDamage = not Cfg.NoFallDamage
    changed()
end)
connect(btn_forceauto.Activated, function()
    if type(genv.getsenv) ~= "function" then
        warn_msg("force auto needs getsenv, this executor does not have it")
        return
    end
    Cfg.ForceAuto = not Cfg.ForceAuto
    changed()
end)
connect(btn_part.Activated, function()
    local idx = table.find(AIM_ORDER, Cfg.AimPart) or 1
    Cfg.AimPart = AIM_ORDER[idx % #AIM_ORDER + 1]
    if Cfg.AimPart == "T/H" then
        th_reset()
    end
    changed()
end)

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
connect(btn_fov_minus.Activated, function() Cfg.FovRadius = math.clamp(Cfg.FovRadius - 10, 20, 600); changed() end)
connect(btn_fov_plus.Activated, function() Cfg.FovRadius = math.clamp(Cfg.FovRadius + 10, 20, 600); changed() end)
connect(btn_str_minus.Activated, function() Cfg.AimStrength = math.clamp(math.floor(Cfg.AimStrength * 20 + 0.5) / 20 - 0.05, 0.05, 1); changed() end)
connect(btn_str_plus.Activated, function() Cfg.AimStrength = math.clamp(math.floor(Cfg.AimStrength * 20 + 0.5) / 20 + 0.05, 0.05, 1); changed() end)

local function clamp_holder(x, y)
    local viewport = ui_size()
    return math.clamp(x, 0, math.max(0, viewport.X - BUTTON_SIZE)), math.clamp(y, 0, math.max(0, viewport.Y - BUTTON_SIZE))
end

local function place_holder(x, y)
    local cx, cy = clamp_holder(x, y)
    holder.Position = UDim2.fromOffset(cx, cy)
end

-- keeps the whole menu on screen: the height is capped to the viewport (the menu scrolls inside it), it opens below
-- the SA button when that fits, otherwise above, otherwise it is pushed to fit; sideways it is pulled back inside too
local SCREEN_MARGIN = 8
local HANDLE_KEEP = 60 -- px of the drag bar that always stay on screen when the menu is dragged by hand
local function layout_panel()
    local viewport = ui_size()
    local max_h = math.clamp(viewport.Y - SCREEN_MARGIN * 2 - HANDLE_H, 100, PANEL_MAX_HEIGHT)
    local width = math.min(PANEL_WIDTH, viewport.X - SCREEN_MARGIN * 2)
    panel_limit.MaxSize = Vector2.new(width, max_h)
    local height = panel.AbsoluteSize.Y > 0 and math.min(panel.AbsoluteSize.Y, max_h) or max_h
    local block = height + HANDLE_H -- drag bar + panel
    local abs = holder.AbsolutePosition

    local left, top
    if Cfg.PanelSet then
        left, top = Cfg.PanelX, Cfg.PanelY -- placed by dragging the bar
    else
        left = abs.X
        if left + width > viewport.X - SCREEN_MARGIN then
            left = abs.X + BUTTON_SIZE - width
        end
        top = abs.Y + BUTTON_SIZE + 4
        if top + block > viewport.Y - SCREEN_MARGIN then
            top = abs.Y - 4 - block
        end
    end
    if Cfg.PanelSet then
        -- placed by hand: any direction, even partly off screen, as long as HANDLE_KEEP pixels of the bar stay reachable
        left = math.clamp(left, HANDLE_KEEP - width, viewport.X - HANDLE_KEEP)
        top = math.clamp(top, 0, viewport.Y - HANDLE_H - 12)
        Cfg.PanelX, Cfg.PanelY = left, top
    else
        left = math.clamp(left, SCREEN_MARGIN, math.max(SCREEN_MARGIN, viewport.X - width - SCREEN_MARGIN))
        top = math.clamp(top, SCREEN_MARGIN, math.max(SCREEN_MARGIN, viewport.Y - block - SCREEN_MARGIN))
    end

    panel_handle.Size = UDim2.fromOffset(width, HANDLE_H)
    panel_handle.Position = UDim2.fromOffset(left - abs.X, top - abs.Y)
    panel.AnchorPoint = Vector2.new(0, 0)
    panel.Position = UDim2.fromOffset(left - abs.X, top - abs.Y + HANDLE_H)
end

local function set_panel(visible)
    if visible then
        layout_panel()
    end
    panel.Visible = visible
    if visible then
        -- the real content height is only known after the first layout pass, so place it once more
        task.defer(function()
            if panel.Visible then
                layout_panel()
            end
        end)
    end
end

do
    local viewport = ui_size()
    local x = Cfg.ButtonX >= 0 and Cfg.ButtonX or viewport.X - BUTTON_SIZE - 24
    local y = Cfg.ButtonY >= 0 and Cfg.ButtonY or viewport.Y * 0.3
    place_holder(x, y)
end

-- tap = open/close the panel, drag = move
local drag = { input = nil, start = Vector2.zero, origin = Vector2.zero, moved = false }
local function is_pointer(input)
    return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

connect(toggle_btn.InputBegan, function(input)
    if drag.input or not is_pointer(input) then
        return
    end
    drag.input = input
    drag.start = Vector2.new(input.Position.X, input.Position.Y)
    drag.origin = Vector2.new(holder.AbsolutePosition.X, holder.AbsolutePosition.Y)
    drag.moved = false
end)

connect(UserInputService.InputChanged, function(input)
    local active = drag.input
    if not active then
        return
    end
    local tracks = input == active
        or (input.UserInputType == Enum.UserInputType.MouseMovement and active.UserInputType == Enum.UserInputType.MouseButton1)
    if not tracks then
        return
    end
    local delta = Vector2.new(input.Position.X, input.Position.Y) - drag.start
    if not drag.moved and delta.Magnitude > 8 then
        drag.moved = true
        panel.Visible = false
    end
    if drag.moved then
        place_holder(drag.origin.X + delta.X, drag.origin.Y + delta.Y)
    end
end)

connect(UserInputService.InputEnded, function(input)
    if input ~= drag.input then
        return
    end
    local moved = drag.moved
    drag.input = nil
    if moved then
        Cfg.ButtonX = holder.AbsolutePosition.X
        Cfg.ButtonY = holder.AbsolutePosition.Y
        Cfg.PanelSet = false -- moving the SA button makes the menu follow it again
        save_config()
    else
        set_panel(not panel.Visible)
    end
end)

-- the bar follows the panel's visibility, whoever hides the panel
connect(panel:GetPropertyChangedSignal("Visible"), function()
    panel_handle.Visible = panel.Visible
end)

-- drag the bar to move the whole menu; the spot is saved
local pdrag = { input = nil, start = Vector2.zero, origin = Vector2.zero }
connect(panel_handle.InputBegan, function(input)
    if pdrag.input or not is_pointer(input) then
        return
    end
    pdrag.input = input
    pdrag.start = Vector2.new(input.Position.X, input.Position.Y)
    pdrag.origin = Vector2.new(panel_handle.AbsolutePosition.X, panel_handle.AbsolutePosition.Y)
end)

connect(UserInputService.InputChanged, function(input)
    local active = pdrag.input
    if not active then
        return
    end
    local tracks = input == active
        or (input.UserInputType == Enum.UserInputType.MouseMovement and active.UserInputType == Enum.UserInputType.MouseButton1)
    if not tracks then
        return
    end
    local delta = Vector2.new(input.Position.X, input.Position.Y) - pdrag.start
    Cfg.PanelSet = true
    Cfg.PanelX, Cfg.PanelY = pdrag.origin.X + delta.X, pdrag.origin.Y + delta.Y
    layout_panel() -- keeps the bar reachable and writes the clamped spot back
end)

connect(UserInputService.InputEnded, function(input)
    if input ~= pdrag.input then
        return
    end
    pdrag.input = nil
    save_config()
end)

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
            print(string.format("[RHD-SA] no fall: health -%.1f right after landing, last airborne drop %.1f studs, %d cushions",
                fall_state.health - hum.Health, fall_state.last_drop, fall_state.segments))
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

-- ===== main loop and teardown =====
local unloaded = false
local function unload()
    if unloaded then
        return
    end
    unloaded = true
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
    genv.RHD_SA = nil
end
genv.RHD_SA = { unload = unload, config = Cfg }

connect(btn_unload.Activated, unload)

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
print("[RHD-SA] loaded. tap SA = open/close menu, drag SA = move. Aimbot and auto sprint are OFF by default, enable them in the menu.")
