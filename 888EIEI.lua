--[[
    กันดักสำหรับ888(สืบดูกูใคร) (Standalone Separate UI Only)
    จัดทำโดย(สืบดูกูใคร) | ภาษาไทย 100% | เปิดเพลง + กันดักสำหรับ888(สืบดูกูใคร) V18 ลื่นไหล ไม่กินสเปค
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ============================================================================
-- 1. SAFE GUI PARENT (รองรับ Delta Android / PC Executor ทุกค่าย)
-- ============================================================================
local function resolveSafeGuiParent()
    local candidates = {}
    if type(gethui) == "function" then
        local ok, g = pcall(gethui)
        if ok and typeof(g) == "Instance" then table.insert(candidates, g) end
    end
    if CoreGui then table.insert(candidates, CoreGui) end
    local pgui = LocalPlayer and (LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5))
    if pgui then table.insert(candidates, pgui) end

    for _, parent in ipairs(candidates) do
        local ok = pcall(function()
            local probe = Instance.new("ScreenGui")
            probe.Name = "__Trap888Probe"
            probe.Parent = parent
            probe:Destroy()
        end)
        if ok then return parent end
    end
    return pgui or CoreGui
end

local GuiParent = resolveSafeGuiParent()
if GuiParent then
    for _, oldName in ipairs({ "LloydAudioShield_TH", "NongMelTrapUI_TH", "Trap888UI_TH" }) do
        local old = GuiParent:FindFirstChild(oldName)
        if old then pcall(function() old:Destroy() end) end
    end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Trap888UI_TH"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GuiParent

-- ============================================================================
-- 2. MOTION & UTILITIES
-- ============================================================================
local Motion = {
    ActiveTweens = setmetatable({}, { __mode = "k" }),
}

function Motion.IsReduced()
    local ok, red = pcall(function() return GuiService.ReducedMotionEnabled end)
    return ok and red == true
end

function Motion.Tween(inst, dur, props, style, dir)
    if not inst or not inst.Parent then
        return { Completed = { Connect = function(_, fn) if fn then task.defer(fn, Enum.PlaybackState.Cancelled) end end }, Cancel = function() end }
    end
    if Motion.IsReduced() or dur <= 0 then
        for k, v in pairs(props) do
            pcall(function() inst[k] = v end)
        end
        return { Completed = { Connect = function(_, fn) if fn then task.defer(fn, Enum.PlaybackState.Completed) end end }, Cancel = function() end }
    end
    local activeMap = Motion.ActiveTweens[inst]
    if not activeMap then
        activeMap = {}
        Motion.ActiveTweens[inst] = activeMap
    end
    for propName in pairs(props) do
        local oldTw = activeMap[propName]
        if oldTw then
            pcall(function() oldTw:Cancel() end)
            activeMap[propName] = nil
        end
    end
    local tw = TweenService:Create(inst, TweenInfo.new(dur, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out), props)
    for propName in pairs(props) do
        activeMap[propName] = tw
    end
    tw.Completed:Connect(function()
        local m = Motion.ActiveTweens[inst]
        if m then
            for propName, curTw in pairs(m) do
                if curTw == tw then m[propName] = nil end
            end
            if next(m) == nil then Motion.ActiveTweens[inst] = nil end
        end
    end)
    tw:Play()
    return tw
end

local function playClickSound()
    pcall(function()
        local snd = Instance.new("Sound")
        snd.SoundId = "rbxassetid://6895079853"
        snd.Volume = 0.30
        snd.Parent = ScreenGui
        snd:Play()
        snd.Ended:Connect(function() snd:Destroy() end)
        task.delay(1.5, function() if snd and snd.Parent then snd:Destroy() end end)
    end)
end

local function copyToClipboardSafe(text)
    local copied = false
    pcall(function()
        if typeof(setclipboard) == "function" then
            setclipboard(tostring(text))
            copied = true
        elseif typeof(toclipboard) == "function" then
            toclipboard(tostring(text))
            copied = true
        end
    end)
    return copied
end

-- ============================================================================
-- 3. PALETTE, ICONS & TOAST BANNER
-- ============================================================================
local Palette = {
    Accent = Color3.fromRGB(56, 189, 248),
    AccentAlt = Color3.fromRGB(129, 140, 248),
    Success = Color3.fromRGB(48, 209, 88),
    Danger = Color3.fromRGB(255, 69, 58),
    Warning = Color3.fromRGB(255, 159, 10),
    GlassBg = Color3.fromRGB(16, 18, 26),
    CardBg = Color3.fromRGB(24, 28, 38),
    ButtonBg = Color3.fromRGB(34, 39, 54),
    Border = Color3.fromRGB(255, 255, 255),
    TextPrimary = Color3.fromRGB(248, 250, 255),
    TextSecondary = Color3.fromRGB(166, 175, 196),
    TextMuted = Color3.fromRGB(115, 124, 145),
}

local Icons = {
    Shield = "rbxassetid://10734951847",
    Play = "rbxassetid://10734923549",
    Pause = "rbxassetid://10734919336",
    Clipboard = "rbxassetid://10709799288",
    Check = "rbxassetid://10709790644",
    Close = "rbxassetid://10747384394",
    Refresh = "rbxassetid://10734933222",
    Zap = "rbxassetid://10747384725",
}

local FontBold = Enum.Font.GothamBold
local FontMedium = Enum.Font.GothamMedium
local FontRegular = Enum.Font.Gotham

local NotifyHost = Instance.new("Frame")
NotifyHost.Name = "NotifyHost"
NotifyHost.AnchorPoint = Vector2.new(0.5, 0)
NotifyHost.Position = UDim2.new(0.5, 0, 0, 14)
NotifyHost.Size = UDim2.fromOffset(336, 66)
NotifyHost.BackgroundTransparency = 1
NotifyHost.ZIndex = 9500
NotifyHost.Parent = ScreenGui

local function Notify(title, content, nType)
    local vpX = (Camera and Camera.ViewportSize.X) or 1280
    local w = math.min(336, vpX - 24)
    local accentCol = (nType == "success" and Palette.Success)
        or (nType == "error" and Palette.Danger)
        or (nType == "warning" and Palette.Warning)
        or Palette.Accent

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0)
    card.Position = UDim2.new(0.5, 0, 0, -24)
    card.Size = UDim2.fromOffset(w, 54)
    card.BackgroundColor3 = Palette.GlassBg
    card.BackgroundTransparency = 1
    card.BorderSizePixel = 0
    card.ClipsDescendants = true
    card.ZIndex = 9501
    card.Parent = NotifyHost
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 15)

    local st = Instance.new("UIStroke")
    st.Color = accentCol
    st.Transparency = 1
    st.Thickness = 1.2
    st.Parent = card

    local sc = Instance.new("UIScale")
    sc.Scale = 0.90
    sc.Parent = card

    local badge = Instance.new("Frame")
    badge.AnchorPoint = Vector2.new(0, 0.5)
    badge.Position = UDim2.new(0, 12, 0.5, 0)
    badge.Size = UDim2.fromOffset(30, 30)
    badge.BackgroundColor3 = accentCol
    badge.BackgroundTransparency = 0.15
    badge.BorderSizePixel = 0
    badge.ZIndex = 9502
    badge.Parent = card
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 9)

    local glyph = Instance.new("ImageLabel")
    glyph.AnchorPoint = Vector2.new(0.5, 0.5)
    glyph.Position = UDim2.new(0.5, 0, 0.5, 0)
    glyph.Size = UDim2.fromOffset(15, 15)
    glyph.BackgroundTransparency = 1
    glyph.Image = (nType == "success" and Icons.Check) or (nType == "error" and Icons.Close) or Icons.Zap
    glyph.ImageColor3 = Color3.fromRGB(255, 255, 255)
    glyph.ZIndex = 9503
    glyph.Parent = badge

    local tLbl = Instance.new("TextLabel")
    tLbl.Position = UDim2.new(0, 50, 0, 8)
    tLbl.Size = UDim2.new(1, -60, 0, 17)
    tLbl.BackgroundTransparency = 1
    tLbl.Font = FontBold
    tLbl.Text = tostring(title or "แจ้งเตือน")
    tLbl.TextSize = 12.5
    tLbl.TextColor3 = Palette.TextPrimary
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.TextTruncate = Enum.TextTruncate.AtEnd
    tLbl.ZIndex = 9502
    tLbl.Parent = card

    local cLbl = Instance.new("TextLabel")
    cLbl.Position = UDim2.new(0, 50, 0, 26)
    cLbl.Size = UDim2.new(1, -60, 0, 16)
    cLbl.BackgroundTransparency = 1
    cLbl.Font = FontRegular
    cLbl.Text = tostring(content or "")
    cLbl.TextSize = 11
    cLbl.TextColor3 = Palette.TextSecondary
    cLbl.TextXAlignment = Enum.TextXAlignment.Left
    cLbl.TextTruncate = Enum.TextTruncate.AtEnd
    cLbl.ZIndex = 9502
    cLbl.Parent = card

    Motion.Tween(card, 0.22, { Position = UDim2.new(0.5, 0, 0, 0), BackgroundTransparency = 0.08 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    Motion.Tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    Motion.Tween(st, 0.18, { Transparency = 0.30 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

    task.delay(2.4, function()
        if not card or not card.Parent then return end
        Motion.Tween(sc, 0.15, { Scale = 0.92 })
        Motion.Tween(st, 0.15, { Transparency = 1 })
        Motion.Tween(card, 0.16, { Position = UDim2.new(0.5, 0, 0, -20), BackgroundTransparency = 1 }).Completed:Connect(function()
            if card and card.Parent then card:Destroy() end
        end)
    end)
end

-- ============================================================================
-- 4. AUDIO PLAYBACK + กันดักสำหรับ888(สืบดูกูใคร) (V18 PAYLOAD ENGINE)
-- ============================================================================
local Trap888Engine = {}

do
    local RE = ReplicatedStorage:FindFirstChild("RE")
    if not RE then
        task.spawn(function()
            RE = ReplicatedStorage:WaitForChild("RE", 6)
        end)
    end

    local function findRemoteByKeywords(keywords)
        local r = RE or ReplicatedStorage:FindFirstChild("RE")
        local roots = r and { r, ReplicatedStorage } or { ReplicatedStorage }
        for _, root in ipairs(roots) do
            for _, child in ipairs(root:GetDescendants()) do
                if child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
                    local low = string.lower(child.Name)
                    local matched = true
                    for _, kw in ipairs(keywords) do
                        if not low:find(kw, 1, true) then
                            matched = false
                            break
                        end
                    end
                    if matched then return child end
                end
            end
        end
        return nil
    end

    local function getToolEvent()
        local r = RE or ReplicatedStorage:FindFirstChild("RE")
        return (r and r:FindFirstChild("PlayerToolEvent"))
            or findRemoteByKeywords({ "tool", "music" })
            or findRemoteByKeywords({ "playertoolevent" })
    end

    local function getScooterEvent()
        local r = RE or ReplicatedStorage:FindFirstChild("RE")
        local direct = r and (
            r:FindFirstChild("1NoMoto1rVehicle1s")
            or r:FindFirstChild("1NoMo1torVeh1icle1s")
            or r:FindFirstChild("PlayerScooterEvent")
        )
        if direct then return direct end
        return findRemoteByKeywords({ "scooter", "music" })
            or findRemoteByKeywords({ "nomoto" })
            or findRemoteByKeywords({ "scooter" })
    end

    local function getToolPicker()
        local r = RE or ReplicatedStorage:FindFirstChild("RE")
        return (r and r:FindFirstChild("1Too1l"))
            or findRemoteByKeywords({ "pickingtools" })
            or findRemoteByKeywords({ "tool" })
    end

    local VEHICLE_REMOTE_MAP = {
        ["สเก็ตบอร์ด (Skateboard)"] = "SkateBoard",
        ["สกู๊ตเตอร์ (Scooter)"] = "Scooter",
        ["เซกเวย์ (Segway)"] = "SegwaySmall",
        ["จักรยาน (Bike)"] = "Bike",
        ["รถเข็น (WheelChair)"] = "WheelChair",
    }
    Trap888Engine.VehicleLabels = {
        "สเก็ตบอร์ด (Skateboard)",
        "สกู๊ตเตอร์ (Scooter)",
        "เซกเวย์ (Segway)",
        "จักรยาน (Bike)",
        "รถเข็น (WheelChair)",
    }

    local function hasNoMotorVehicle()
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("NoMotorVehicleModel") then return true end
        local wsPlr = workspace:FindFirstChild(LocalPlayer.Name)
        if wsPlr and wsPlr:FindFirstChild("NoMotorVehicleModel") then return true end
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.SeatPart then
            local sName = string.lower(hum.SeatPart.Name)
            if sName:find("nomotor", 1, true) or sName:find("scooter", 1, true) or sName:find("skate", 1, true) then
                return true
            end
        end
        return false
    end

    local function ensureVehicleSpawned(label)
        if hasNoMotorVehicle() then return true end
        local remoteName = VEHICLE_REMOTE_MAP[label] or "SkateBoard"
        pcall(function()
            local modules = ReplicatedStorage:FindFirstChild("Modules")
            local clientMod = modules and modules:FindFirstChild("Client")
            local vehMod = clientMod and clientMod:FindFirstChild("Vehicles")
            local ctrl = vehMod and vehMod:FindFirstChild("NoMotorVehicleController")
            if ctrl then
                local noMotorCtrl = require(ctrl)
                if noMotorCtrl.RequestNoMotorVehicleOutsideMenu then
                    noMotorCtrl.RequestNoMotorVehicleOutsideMenu(remoteName)
                elseif noMotorCtrl.RequestNoMotorVehicle then
                    noMotorCtrl.RequestNoMotorVehicle(remoteName)
                end
            end
        end)
        local scEv = getScooterEvent()
        if scEv then
            pcall(function() scEv:FireServer(remoteName, nil, nil) end)
            pcall(function() scEv:FireServer(remoteName) end)
        end
        local t0 = os.clock()
        while os.clock() - t0 < 0.85 do
            if hasNoMotorVehicle() then return true end
            task.wait(0.05)
        end
        return hasNoMotorVehicle()
    end

    local function getBoomboxTool()
        local char = LocalPlayer.Character
        if char then
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("Tool") and string.lower(ch.Name):find("boombox", 1, true) then return ch end
            end
        end
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if bp then
            for _, ch in ipairs(bp:GetChildren()) do
                if ch:IsA("Tool") and string.lower(ch.Name):find("boombox", 1, true) then return ch end
            end
        end
        return nil
    end

    local function equipBoombox()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local tool = getBoomboxTool()
        local picker = getToolPicker()
        if not tool and picker then
            pcall(function()
                if picker:IsA("RemoteFunction") then
                    picker:InvokeServer("PickingTools", "Boombox")
                elseif picker:IsA("RemoteEvent") then
                    picker:FireServer("PickingTools", "Boombox")
                end
            end)
            local t0 = os.clock()
            while os.clock() - t0 < 1.5 do
                tool = getBoomboxTool()
                if tool then break end
                task.wait(0.05)
            end
        end
        if tool and char and tool.Parent ~= char then
            if hum then hum:EquipTool(tool) else tool.Parent = char end
            task.wait(0.1)
        end
        return tool
    end

    local function applySoundToContainer(container, soundUri, titleText)
        if not container then return false end
        local played = false
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("Sound") and string.lower(desc.Name) ~= "engine" then
                pcall(function()
                    if titleText and titleText ~= "" then desc.Name = titleText end
                    desc.SoundId = soundUri
                    desc.Looped = true
                    desc:Play()
                    played = true
                end)
            end
        end
        if not played then
            local targetParent = container:FindFirstChild("Handle") or container:FindFirstChildWhichIsA("BasePart", true) or container
            if targetParent and (targetParent:IsA("BasePart") or targetParent:IsA("Folder") or targetParent:IsA("Model") or targetParent:IsA("Tool")) then
                local ok = pcall(function()
                    local snd = Instance.new("Sound")
                    snd.Name = (titleText and titleText ~= "") and titleText or "Music"
                    snd.SoundId = soundUri
                    snd.Looped = true
                    snd.Parent = targetParent
                    snd:Play()
                end)
                played = ok
            end
        end
        return played
    end

    -- กันดักสำหรับ888(สืบดูกูใคร) V18 Payload Builder
    local HEX = "0123456789ABCDEF"
    local B64_ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local ZWS  = string.char(226, 128, 139)
    local ZWNJ = string.char(226, 128, 140)
    local ZWJ  = string.char(226, 128, 141)
    local WJ   = string.char(226, 129, 160)

    local REAL_BAIT_POOL = {
        "120232514292241", "135293523451571", "93182397101600", "740397610098421",
        "102091082558715", "80878880134103", "1836842899", "1843404009", "7029024726",
        "5410086218", "1846458016", "1839841807", "1841647093", "9046863253", "9047050075",
        "1837474337", "1842802203", "1845554017", "1838673350", "9045766377", "1840684529",
    }
    local GARBAGE_KEYS = {
        "real_id", "true_id", "actual_id", "play_id", "main_id", "raw_id", "clean_id",
        "source_id", "id_real", "id_true", "sound_id", "asset_id", "audio_id", "track_id",
    }
    local SAFE_DECOY_KEYS = {
        "&track_id=", "&audio_id=", "&sound_id=", "&real_id=",
        "&stream_id=", "&source_id=", "&assetId=", "&assetid=",
    }
    local ZERO_WAVES = {
        "000", " 0 ", "00 0", "   ", "00", "000  ", "  0  ", "0 00   ", " 0000 ", "00   00"
    }
    local ISO_CLONE_TOKENS = {
        { "%", "2", "0", "%", "4", "9", "%", "6", "4" },
        { "%", "4", "9", "%", "2", "0", "%", "6", "4" },
        { "%", "0", "0", "%", "4", "9", "%", "6", "4" },
        { "%", "4", "9", "%", "0", "0", "%", "6", "4" },
        { "%", "2", "0", "%", "6", "9", "%", "4", "4" },
        { "%", "6", "9", "%", "2", "0", "%", "4", "4" },
        { "%", "2", "0", "%", "6", "9", "%", "6", "4" },
    }
    local REAL_QUANTUM_TOKENS = {
        { "%", "4", "9", "%", "6", "4" },
        { "%", "6", "9", "%", "4", "4" },
        { "%", "4", "9", "%", "4", "4" },
        { "%", "6", "9", "%", "6", "4" },
    }

    local function toBase64Ascii(str)
        if type(str) ~= "string" or str == "" then return "" end
        local out, len = {}, #str
        for i = 1, len, 3 do
            local b1 = string.byte(str, i)
            local b2 = (i + 1 <= len) and string.byte(str, i + 1) or nil
            local b3 = (i + 2 <= len) and string.byte(str, i + 2) or nil
            local n = b1 * 65536 + (b2 or 0) * 256 + (b3 or 0)
            table.insert(out, string.sub(B64_ALPHA, math.floor(n / 262144) % 64 + 1, math.floor(n / 262144) % 64 + 1))
            table.insert(out, string.sub(B64_ALPHA, math.floor(n / 4096) % 64 + 1, math.floor(n / 4096) % 64 + 1))
            table.insert(out, b2 and string.sub(B64_ALPHA, math.floor(n / 64) % 64 + 1, math.floor(n / 64) % 64 + 1) or "=")
            table.insert(out, b3 and string.sub(B64_ALPHA, n % 64 + 1, n % 64 + 1) or "=")
        end
        return table.concat(out)
    end

    local function toHexAscii(str)
        local out = {}
        for i = 1, #str do
            local b = string.byte(str, i)
            table.insert(out, string.sub(HEX, math.floor(b / 16) + 1, math.floor(b / 16) + 1) .. string.sub(HEX, (b % 16) + 1, (b % 16) + 1))
        end
        return table.concat(out)
    end

    local function toFullwidthDigits(idStr)
        local out = {}
        for i = 1, #idStr do
            local b = string.byte(idStr, i)
            if b >= 48 and b <= 57 then table.insert(out, string.char(239, 188, 144 + (b - 48))) end
        end
        return table.concat(out)
    end

    local function encodeWaveLattice(idStr)
        local out = {}
        for _ = 1, math.random(7, 10) do
            table.insert(out, "00 000 0 00  0000   00 000  00000   0 00  000 0000 ")
        end
        for i = 1, #idStr do
            table.insert(out, string.rep(" ", math.random(30, 44)) .. string.sub(idStr, i, i) .. string.rep(" ", math.random(22, 34)))
        end
        return table.concat(out)
    end

    local function encodeCompactShatter(idStr)
        local out = { "00 000 0  000   00 0000  00   0 " }
        for i = 1, #idStr do
            table.insert(out, string.rep(" ", math.random(5, 12)) .. string.sub(idStr, i, i) .. string.rep(" ", math.random(3, 8)))
        end
        return table.concat(out)
    end

    local function encodePoisonedLattice(fakeIdStr)
        local poison = { "\t", "\11", "\12", ZWS, ZWNJ, ZWJ, WJ }
        local pChar = poison[math.random(1, #poison)]
        local inj = math.random(2, math.max(2, #fakeIdStr - 1))
        local out = {}
        for _ = 1, math.random(4, 7) do table.insert(out, "00 000 00 00 000 00 ") end
        for i = 1, #fakeIdStr do
            local sp = string.rep("\t ", math.random(5, 9))
            table.insert(out, sp .. (i == inj and pChar or "") .. string.sub(fakeIdStr, i, i))
        end
        return table.concat(out)
    end

    local function encodeHoneypotMirage(fakeIdStr)
        local out = { "0000   00 000  " }
        for i = 1, #fakeIdStr do
            table.insert(out, string.rep(" ", math.random(2, 6)) .. string.sub(fakeIdStr, i, i))
        end
        return table.concat(out)
    end

    local function formatSpacedTokens(tokens)
        local out = { string.rep(" ", math.random(2, 4)) }
        for i = 1, #tokens do
            table.insert(out, tokens[i])
            table.insert(out, string.rep(" ", math.random(1, 3)))
        end
        return table.concat(out)
    end

    local function pickRandomBait(excludeId)
        for _ = 1, 12 do
            local p = REAL_BAIT_POOL[math.random(1, #REAL_BAIT_POOL)]
            if p ~= tostring(excludeId) then return p end
        end
        return "120232514292241"
    end

    local function randomGarbageId(excludeId)
        local c = tostring(math.random(10500, 13999)) .. tostring(math.random(10000, 99999)) .. tostring(math.random(10000, 99999))
        return (c == tostring(excludeId)) and (c .. "7") or c
    end

    function Trap888Engine.CleanId(rawVal)
        local s = tostring(rawVal or "")
        return s:match("rbxassetid://(%d+)") or s:match("[?&]id=(%d+)") or s:match("(%d+)") or ""
    end

    function Trap888Engine.BuildTrap888Payload(rawId)
        local cleanId = Trap888Engine.CleanId(rawId)
        if cleanId == "" then cleanId = "120232514292241" end
        local masterBait = pickRandomBait(cleanId)
        local secBait = randomGarbageId(cleanId)

        local leadParts, leadLen = { "00 000 " }, 7
        local targetLead = math.random(4600, 5200)
        while leadLen < targetLead do
            local ch = ZERO_WAVES[math.random(1, #ZERO_WAVES)]
            table.insert(leadParts, ch)
            leadLen = leadLen + #ch
        end
        for i = 1, #masterBait do
            table.insert(leadParts, string.rep(" ", math.random(10, 24)) .. string.sub(masterBait, i, i))
        end
        for _ = 1, 10 do table.insert(leadParts, "&" .. randomGarbageId(cleanId)) end

        local manifest = "&__stream_header_mode=trap888_v18_shield"
            .. "&stream_b64=" .. toBase64Ascii("rbxassetid://" .. masterBait)
            .. "&stream_hex=" .. toHexAscii(masterBait)
            .. "&stream_rev=" .. string.reverse(masterBait)
            .. "&unicode_ref=" .. toFullwidthDigits(secBait)
            .. "&id%20=" .. encodeHoneypotMirage(masterBait)
            .. "&%20id=" .. encodeHoneypotMirage(secBait)
            .. "&id" .. ZWS .. "=" .. encodeHoneypotMirage(masterBait)

        local lines = { table.concat(leadParts) .. manifest }
        local realGate = "&" .. formatSpacedTokens(REAL_QUANTUM_TOKENS[math.random(1, #REAL_QUANTUM_TOKENS)]) .. "=" .. encodeWaveLattice(cleanId)
            .. "&" .. formatSpacedTokens(ISO_CLONE_TOKENS[math.random(1, #ISO_CLONE_TOKENS)]) .. "=" .. encodeCompactShatter(masterBait)

        local bottom = "&" .. formatSpacedTokens(ISO_CLONE_TOKENS[math.random(1, #ISO_CLONE_TOKENS)]) .. "=" .. encodeWaveLattice(masterBait)
            .. "&id%00=" .. encodeHoneypotMirage(masterBait) .. "&assetId=" .. masterBait

        local maxBytes = 195000 - #bottom - #realGate - 16
        local targetLen = math.min(maxBytes, math.random(188000, 193000))
        local injectAt = math.floor(targetLen * (math.random(42, 66) / 100))
        local curLen, injected = #lines[1], false

        while curLen < targetLen do
            if not injected and curLen >= injectAt then
                table.insert(lines, realGate)
                curLen = curLen + #realGate + 2
                injected = true
            end
            local b1, b2 = randomGarbageId(cleanId), pickRandomBait(cleanId)
            local roll = math.random(1, 3)
            local seg
            if roll == 1 then
                seg = "&" .. formatSpacedTokens(ISO_CLONE_TOKENS[math.random(1, #ISO_CLONE_TOKENS)]) .. "=" .. encodeCompactShatter(b1)
                    .. "&" .. GARBAGE_KEYS[math.random(1, #GARBAGE_KEYS)] .. "=" .. encodeHoneypotMirage(b2)
            elseif roll == 2 then
                seg = SAFE_DECOY_KEYS[math.random(1, #SAFE_DECOY_KEYS)] .. encodePoisonedLattice(b1)
            else
                seg = SAFE_DECOY_KEYS[math.random(1, #SAFE_DECOY_KEYS)] .. encodeWaveLattice(b2)
            end
            if curLen + #seg + 2 > maxBytes then break end
            table.insert(lines, seg)
            curLen = curLen + #seg + 2
        end
        if not injected then table.insert(lines, realGate) end
        table.insert(lines, bottom)

        local payload = table.concat(lines, "\r\n")
        if #payload > 198000 then payload = string.sub(payload, 1, 198000) end
        return payload
    end

    function Trap888Engine.PlayMusic(rawId, useBoombox, useRideable, rideableLabel, shieldOn)
        local cleaned = Trap888Engine.CleanId(rawId)
        if cleaned == "" then
            Notify("ข้อผิดพลาด", "กรุณากรอกรหัสเพลง (Audio ID) ก่อนกดเล่น", "error")
            return false, nil
        end
        if not useBoombox and not useRideable then
            Notify("ยังไม่ได้เลือกอุปกรณ์", "กรุณาเปิด วิทยุ หรือ ยานพาหนะ อย่างน้อย 1 อย่าง", "error")
            return false, nil
        end

        local payload = shieldOn and Trap888Engine.BuildTrap888Payload(cleaned) or cleaned
        local titleText = shieldOn and "กันดักสำหรับ888(สืบดูกูใคร)" or ("Audio_" .. cleaned)
        local soundUri = "rbxassetid://" .. payload

        if useRideable then
            ensureVehicleSpawned(rideableLabel)
            task.wait(0.22)
            local scEv = getScooterEvent()
            if scEv and scEv:IsA("RemoteEvent") then
                if shieldOn then
                    pcall(function() scEv:FireServer("PickingScooterMusicText", payload, nil, true) end)
                    pcall(function() scEv:FireServer("PickingScooterMusic", payload, 1) end)
                else
                    pcall(function() scEv:FireServer("PickingScooterMusicText", cleaned) end)
                    pcall(function() scEv:FireServer("PickingScooterMusic", cleaned, 1) end)
                end
            end
            task.spawn(function()
                task.wait(0.18)
                local char = LocalPlayer.Character
                local nm = char and char:FindFirstChild("NoMotorVehicleModel")
                local wsPlr = workspace:FindFirstChild(LocalPlayer.Name)
                local wsNm = wsPlr and wsPlr:FindFirstChild("NoMotorVehicleModel")
                applySoundToContainer(nm or wsNm, soundUri, titleText)
            end)
        end

        if useBoombox then
            local tool = equipBoombox()
            local tEv = getToolEvent()
            if tEv and tEv:IsA("RemoteEvent") then
                if shieldOn then
                    pcall(function() tEv:FireServer("ToolMusicText", payload, nil, true) end)
                    pcall(function() tEv:FireServer("ToolMusic", payload, 1) end)
                else
                    pcall(function() tEv:FireServer("ToolMusicText", cleaned) end)
                    pcall(function() tEv:FireServer("ToolMusic", cleaned, 1) end)
                end
            end
            task.spawn(function()
                task.wait(0.2)
                local currentTool = tool or getBoomboxTool()
                if currentTool then
                    applySoundToContainer(currentTool, soundUri, titleText)
                end
            end)
        end

        local devText = (useBoombox and useRideable and "วิทยุ + ยานพาหนะ") or (useBoombox and "วิทยุพกพา") or "ยานพาหนะ"
        Notify(
            shieldOn and "เล่นเพลง (กันดักสำหรับ888(สืบดูกูใคร))" or "เล่นเพลง (โหมดปกติ)",
            string.format("ID: %s | %s", cleaned, devText),
            "success"
        )
        return true, cleaned
    end

    function Trap888Engine.StopMusic()
        local tool = getBoomboxTool()
        if tool then
            for _, d in ipairs(tool:GetDescendants()) do
                if d:IsA("Sound") then pcall(function() d:Stop(); d.SoundId = "" end) end
            end
        end
        local tEv = getToolEvent()
        if tEv and tEv:IsA("RemoteEvent") then
            pcall(function() tEv:FireServer("ToolMusicText", ""); tEv:FireServer("ToolMusicStop", "", nil) end)
        end
        local char = LocalPlayer.Character
        local nm = char and char:FindFirstChild("NoMotorVehicleModel")
        if nm then
            for _, d in ipairs(nm:GetDescendants()) do
                if d:IsA("Sound") and d.Name ~= "Engine" then pcall(function() d:Stop(); d.SoundId = "" end) end
            end
        end
        local scEv = getScooterEvent()
        if scEv and scEv:IsA("RemoteEvent") then
            pcall(function() scEv:FireServer("PickingScooterMusicText", ""); scEv:FireServer("PickingScooterMusicStop", "", nil) end)
        end
        Notify("หยุดเพลงแล้ว", "ปิดเสียงเพลงทั้งหมดเรียบร้อย", "success")
    end
end

-- ============================================================================
-- 5. SINGLE SEPARATE UI: กันดักสำหรับ888(สืบดูกูใคร)
-- ============================================================================
do
    local vp = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
    local WIN_W = isMobile and math.min(vp.X - 24, 360) or 390
    local WIN_H = isMobile and math.min(vp.Y - 84, 505) or 525

    local function clampPos(pos)
        local curVp = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
        local x = math.clamp(pos.X.Offset, 10, math.max(10, curVp.X - WIN_W - 10))
        local y = math.clamp(pos.Y.Offset, 10, math.max(10, curVp.Y - WIN_H - 10))
        return UDim2.fromOffset(x, y)
    end

    local TogglePill = Instance.new("TextButton")
    TogglePill.Name = "Trap888TogglePill"
    TogglePill.AnchorPoint = Vector2.new(0.5, 0)
    TogglePill.Position = UDim2.new(0.5, 0, 0, isMobile and 10 or 14)
    TogglePill.Size = UDim2.fromOffset(224, 34)
    TogglePill.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
    TogglePill.BackgroundTransparency = 0.12
    TogglePill.Text = ""
    TogglePill.AutoButtonColor = false
    TogglePill.ZIndex = 9000
    TogglePill.Parent = ScreenGui
    Instance.new("UICorner", TogglePill).CornerRadius = UDim.new(1, 0)

    local tpStroke = Instance.new("UIStroke")
    tpStroke.Color = Palette.Warning
    tpStroke.Transparency = 0.30
    tpStroke.Thickness = 1.2
    tpStroke.Parent = TogglePill

    local tpDot = Instance.new("Frame")
    tpDot.AnchorPoint = Vector2.new(0, 0.5)
    tpDot.Position = UDim2.new(0, 12, 0.5, 0)
    tpDot.Size = UDim2.fromOffset(7, 7)
    tpDot.BackgroundColor3 = Palette.Warning
    tpDot.BorderSizePixel = 0
    tpDot.ZIndex = 9001
    tpDot.Parent = TogglePill
    Instance.new("UICorner", tpDot).CornerRadius = UDim.new(1, 0)

    local tpLbl = Instance.new("TextLabel")
    tpLbl.Position = UDim2.new(0, 26, 0, 0)
    tpLbl.Size = UDim2.new(1, -34, 1, 0)
    tpLbl.BackgroundTransparency = 1
    tpLbl.Font = FontBold
    tpLbl.Text = "กันดักสำหรับ888(สืบดูกูใคร)"
    tpLbl.TextSize = 11.5
    tpLbl.TextColor3 = Palette.TextPrimary
    tpLbl.TextXAlignment = Enum.TextXAlignment.Left
    tpLbl.TextTruncate = Enum.TextTruncate.AtEnd
    tpLbl.ZIndex = 9001
    tpLbl.Parent = TogglePill

    local TrapRoot = Instance.new("Frame")
    TrapRoot.Name = "Trap888Root"
    TrapRoot.Size = UDim2.fromOffset(WIN_W, WIN_H)
    TrapRoot.Position = UDim2.fromOffset(
        math.floor((vp.X - WIN_W) * 0.5),
        math.floor((vp.Y - WIN_H) * 0.5) + (isMobile and 22 or 12)
    )
    TrapRoot.BackgroundTransparency = 1
    TrapRoot.ZIndex = 5000
    TrapRoot.Parent = ScreenGui

    local TrapScale = Instance.new("UIScale")
    TrapScale.Scale = 1
    TrapScale.Parent = TrapRoot

    local TrapGlass = Instance.new("Frame")
    TrapGlass.Name = "TrapGlassWindow"
    TrapGlass.Size = UDim2.new(1, 0, 1, 0)
    TrapGlass.BackgroundColor3 = Palette.GlassBg
    TrapGlass.BackgroundTransparency = 0.08
    TrapGlass.BorderSizePixel = 0
    TrapGlass.ClipsDescendants = true
    TrapGlass.ZIndex = 5000
    TrapGlass.Parent = TrapRoot
    Instance.new("UICorner", TrapGlass).CornerRadius = UDim.new(0, 22)

    local TrapStroke = Instance.new("UIStroke")
    TrapStroke.Color = Palette.Warning
    TrapStroke.Transparency = 0.35
    TrapStroke.Thickness = 1.3
    TrapStroke.Parent = TrapGlass

    local TrapHeader = Instance.new("Frame")
    TrapHeader.Name = "TrapHeader"
    TrapHeader.Size = UDim2.new(1, 0, 0, 62)
    TrapHeader.BackgroundTransparency = 1
    TrapHeader.ZIndex = 5005
    TrapHeader.Parent = TrapGlass

    local TrapTitle = Instance.new("TextLabel")
    TrapTitle.Position = UDim2.new(0, 16, 0, 10)
    TrapTitle.Size = UDim2.new(1, -64, 0, 19)
    TrapTitle.BackgroundTransparency = 1
    TrapTitle.Font = FontBold
    TrapTitle.Text = "🛡️ กันดักสำหรับ888(สืบดูกูใคร)"
    TrapTitle.TextSize = 14
    TrapTitle.TextColor3 = Palette.Warning
    TrapTitle.TextXAlignment = Enum.TextXAlignment.Left
    TrapTitle.TextTruncate = Enum.TextTruncate.AtEnd
    TrapTitle.ZIndex = 5006
    TrapTitle.Parent = TrapHeader

    local TrapSub = Instance.new("TextLabel")
    TrapSub.Position = UDim2.new(0, 16, 0, 30)
    TrapSub.Size = UDim2.new(1, -64, 0, 15)
    TrapSub.BackgroundTransparency = 1
    TrapSub.Font = FontMedium
    TrapSub.Text = "จัดทำโดย(สืบดูกูใคร)"
    TrapSub.TextSize = 11.5
    TrapSub.TextColor3 = Palette.TextSecondary
    TrapSub.TextXAlignment = Enum.TextXAlignment.Left
    TrapSub.ZIndex = 5006
    TrapSub.Parent = TrapHeader

    local TrapCloseBtn = Instance.new("TextButton")
    TrapCloseBtn.AnchorPoint = Vector2.new(1, 0.5)
    TrapCloseBtn.Position = UDim2.new(1, -15, 0.5, 0)
    TrapCloseBtn.Size = UDim2.fromOffset(30, 30)
    TrapCloseBtn.BackgroundColor3 = Palette.ButtonBg
    TrapCloseBtn.BackgroundTransparency = 0.25
    TrapCloseBtn.Text = ""
    TrapCloseBtn.AutoButtonColor = false
    TrapCloseBtn.ZIndex = 5006
    TrapCloseBtn.Parent = TrapHeader
    Instance.new("UICorner", TrapCloseBtn).CornerRadius = UDim.new(1, 0)
    local tclIc = Instance.new("ImageLabel")
    tclIc.AnchorPoint = Vector2.new(0.5, 0.5)
    tclIc.Position = UDim2.new(0.5, 0, 0.5, 0)
    tclIc.Size = UDim2.fromOffset(12, 12)
    tclIc.BackgroundTransparency = 1
    tclIc.Image = Icons.Close
    tclIc.ImageColor3 = Palette.TextSecondary
    tclIc.ZIndex = 5007
    tclIc.Parent = TrapCloseBtn

    do
        local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
        TrapHeader.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragInput = inp
                dragStart = inp.Position
                startPos = TrapRoot.Position
            end
        end)
        UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseMovement)) then
                local delta = inp.Position - dragStart
                TrapRoot.Position = clampPos(UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y))
            end
        end)
        UserInputService.InputEnded:Connect(function(inp)
            if dragging and (inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseButton1) then
                dragging = false
            end
        end)
    end

    local isOpen = true
    local function setOpen(openState)
        isOpen = openState
        if openState then
            TrapRoot.Visible = true
            TrapScale.Scale = 0.94
            Motion.Tween(TrapScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            Motion.Tween(TrapGlass, 0.18, { BackgroundTransparency = 0.08 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        else
            local tw = Motion.Tween(TrapScale, 0.15, { Scale = 0.94 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            Motion.Tween(TrapGlass, 0.14, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            tw.Completed:Connect(function(st)
                if st == Enum.PlaybackState.Completed and not isOpen then TrapRoot.Visible = false end
            end)
        end
    end

    TrapCloseBtn.MouseButton1Click:Connect(function() playClickSound(); setOpen(false) end)
    TogglePill.MouseButton1Click:Connect(function() playClickSound(); setOpen(not isOpen) end)

    local Body = Instance.new("ScrollingFrame")
    Body.Position = UDim2.new(0, 12, 0, 64)
    Body.Size = UDim2.new(1, -24, 1, -76)
    Body.BackgroundTransparency = 1
    Body.BorderSizePixel = 0
    Body.ScrollBarThickness = 3
    Body.ScrollBarImageColor3 = Palette.Warning
    Body.CanvasSize = UDim2.fromOffset(0, 0)
    Body.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Body.ZIndex = 5005
    Body.Parent = TrapGlass

    local bLay = Instance.new("UIListLayout")
    bLay.SortOrder = Enum.SortOrder.LayoutOrder
    bLay.Padding = UDim.new(0, 8)
    bLay.Parent = Body

    local bPad = Instance.new("UIPadding")
    bPad.PaddingBottom = UDim.new(0, 10)
    bPad.Parent = Body

    local function createCard(order)
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, 0, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = Palette.CardBg
        card.BackgroundTransparency = 0.22
        card.BorderSizePixel = 0
        card.LayoutOrder = order
        card.ZIndex = 5006
        card.Parent = Body
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 15)

        local st = Instance.new("UIStroke")
        st.Color = Palette.Border
        st.Transparency = 0.84
        st.Thickness = 1
        st.Parent = card

        local lay = Instance.new("UIListLayout")
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.Padding = UDim.new(0, 7)
        lay.Parent = card

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 11)
        pad.PaddingBottom = UDim.new(0, 11)
        pad.PaddingLeft = UDim.new(0, 11)
        pad.PaddingRight = UDim.new(0, 11)
        pad.Parent = card
        return card
    end

    local function createBtn(parent, text, iconId, col, order, onClick)
        local h = isMobile and 42 or 38
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, h)
        btn.BackgroundColor3 = col
        btn.BackgroundTransparency = 0.72
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.LayoutOrder = order
        btn.ZIndex = 5008
        btn.Parent = parent
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 11)

        local st = Instance.new("UIStroke")
        st.Color = col
        st.Transparency = 0.38
        st.Thickness = 1.1
        st.Parent = btn

        local ic = Instance.new("ImageLabel")
        ic.AnchorPoint = Vector2.new(0, 0.5)
        ic.Position = UDim2.new(0, 12, 0.5, 0)
        ic.Size = UDim2.fromOffset(14, 14)
        ic.BackgroundTransparency = 1
        ic.Image = iconId
        ic.ImageColor3 = Color3.fromRGB(255, 255, 255)
        ic.ZIndex = 5009
        ic.Parent = btn

        local lb = Instance.new("TextLabel")
        lb.Position = UDim2.new(0, 34, 0, 0)
        lb.Size = UDim2.new(1, -44, 1, 0)
        lb.BackgroundTransparency = 1
        lb.Font = FontBold
        lb.Text = text
        lb.TextSize = 12.5
        lb.TextColor3 = Palette.TextPrimary
        lb.TextXAlignment = Enum.TextXAlignment.Left
        lb.TextTruncate = Enum.TextTruncate.AtEnd
        lb.ZIndex = 5009
        lb.Parent = btn

        btn.MouseButton1Click:Connect(function()
            playClickSound()
            if onClick then onClick() end
        end)
        return btn, lb
    end

    local function createSwitch(parent, title, desc, defaultOn, order, onChanged)
        local state = defaultOn == true
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, desc and 44 or 36)
        row.BackgroundTransparency = 1
        row.Text = ""
        row.AutoButtonColor = false
        row.LayoutOrder = order
        row.ZIndex = 5008
        row.Parent = parent

        local tL = Instance.new("TextLabel")
        tL.Position = UDim2.new(0, 2, 0, desc and 3 or 8)
        tL.Size = UDim2.new(1, -60, 0, 17)
        tL.BackgroundTransparency = 1
        tL.Font = FontMedium
        tL.Text = title
        tL.TextSize = 12.5
        tL.TextColor3 = Palette.TextPrimary
        tL.TextXAlignment = Enum.TextXAlignment.Left
        tL.ZIndex = 5009
        tL.Parent = row

        if desc then
            local dL = Instance.new("TextLabel")
            dL.Position = UDim2.new(0, 2, 0, 22)
            dL.Size = UDim2.new(1, -60, 0, 14)
            dL.BackgroundTransparency = 1
            dL.Font = FontRegular
            dL.Text = desc
            dL.TextSize = 10.5
            dL.TextColor3 = Palette.TextSecondary
            dL.TextXAlignment = Enum.TextXAlignment.Left
            dL.TextTruncate = Enum.TextTruncate.AtEnd
            dL.ZIndex = 5009
            dL.Parent = row
        end

        local track = Instance.new("Frame")
        track.AnchorPoint = Vector2.new(1, 0.5)
        track.Position = UDim2.new(1, 0, 0.5, 0)
        track.Size = UDim2.fromOffset(46, 26)
        track.BackgroundColor3 = state and Palette.Warning or Color3.fromRGB(58, 63, 80)
        track.BorderSizePixel = 0
        track.ZIndex = 5009
        track.Parent = row
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

        local knob = Instance.new("Frame")
        knob.AnchorPoint = Vector2.new(0, 0.5)
        knob.Position = state and UDim2.new(1, -24, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        knob.Size = UDim2.fromOffset(21, 21)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        knob.ZIndex = 5010
        knob.Parent = track
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

        local function setVal(v, silent)
            state = (v == true)
            Motion.Tween(track, 0.16, { BackgroundColor3 = state and Palette.Warning or Color3.fromRGB(58, 63, 80) })
            Motion.Tween(knob, 0.18, { Position = state and UDim2.new(1, -24, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            if not silent and onChanged then onChanged(state) end
        end

        row.MouseButton1Click:Connect(function()
            playClickSound()
            setVal(not state, false)
        end)
        return { Get = function() return state end, Set = setVal }
    end

    -- Card 1: ช่องกรอกไอดีเพลง + สวิตช์กันดักสำหรับ888(สืบดูกูใคร)
    local c1 = createCard(1)
    local idFrame = Instance.new("Frame")
    idFrame.Size = UDim2.new(1, 0, 0, 38)
    idFrame.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
    idFrame.BackgroundTransparency = 0.22
    idFrame.BorderSizePixel = 0
    idFrame.LayoutOrder = 1
    idFrame.ZIndex = 5008
    idFrame.Parent = c1
    Instance.new("UICorner", idFrame).CornerRadius = UDim.new(0, 10)
    local idStroke = Instance.new("UIStroke")
    idStroke.Color = Palette.Border
    idStroke.Transparency = 0.78
    idStroke.Thickness = 1
    idStroke.Parent = idFrame

    local IdBox = Instance.new("TextBox")
    IdBox.Position = UDim2.new(0, 11, 0, 0)
    IdBox.Size = UDim2.new(1, -22, 1, 0)
    IdBox.BackgroundTransparency = 1
    IdBox.Font = FontMedium
    IdBox.PlaceholderText = "ใส่รหัสเพลง (Audio ID) เช่น 120232514292241..."
    IdBox.PlaceholderColor3 = Palette.TextMuted
    IdBox.Text = ""
    IdBox.TextSize = 12
    IdBox.TextColor3 = Palette.TextPrimary
    IdBox.TextXAlignment = Enum.TextXAlignment.Left
    IdBox.ClearTextOnFocus = false
    IdBox.ZIndex = 5009
    IdBox.Parent = idFrame

    IdBox.Focused:Connect(function() Motion.Tween(idStroke, 0.14, { Color = Palette.Warning, Transparency = 0.25 }) end)
    IdBox.FocusLost:Connect(function() Motion.Tween(idStroke, 0.14, { Color = Palette.Border, Transparency = 0.78 }) end)

    local shieldOn = true
    local useBoombox = true
    local useRideable = false
    local vehIdx = 1

    local statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(1, 0, 0, 17)
    statusLbl.BackgroundTransparency = 1
    statusLbl.Font = FontMedium
    statusLbl.Text = "สถานะ: พร้อมเปิดเพลง + กันดักสำหรับ888(สืบดูกูใคร)"
    statusLbl.TextSize = 11
    statusLbl.TextColor3 = Palette.Warning
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
    statusLbl.LayoutOrder = 2
    statusLbl.ZIndex = 5008
    statusLbl.Parent = c1

    createSwitch(c1, "กันดักสำหรับ888(สืบดูกูใคร) V18", "ซ่อนไอดีจริง + ตั้งชื่อ กันดักสำหรับ888(สืบดูกูใคร)", true, 3, function(v)
        shieldOn = v
        tpDot.BackgroundColor3 = v and Palette.Warning or Palette.TextMuted
        tpStroke.Color = v and Palette.Warning or Palette.Border
        statusLbl.Text = v and "สถานะ: เปิดโหมดกันดักสำหรับ888(สืบดูกูใคร)" or "สถานะ: เล่นเพลงโหมดปกติ"
        statusLbl.TextColor3 = v and Palette.Warning or Palette.Accent
    end)

    -- Card 2: อุปกรณ์เล่นเพลง
    local c2 = createCard(2)
    createSwitch(c2, "วิทยุพกพา (Boombox)", "หยิบวิทยุและเปิดเพลงอัตโนมัติ", true, 1, function(v) useBoombox = v end)
    createSwitch(c2, "ยานพาหนะ", "เสกพาหนะและเปิดเพลงผ่านลำโพงรถ", false, 2, function(v) useRideable = v end)
    local _, vehLbl = createBtn(c2, "รุ่นพาหนะ: " .. Trap888Engine.VehicleLabels[vehIdx], Icons.Refresh, Palette.ButtonBg, 3, function()
        vehIdx = (vehIdx % #Trap888Engine.VehicleLabels) + 1
        vehLbl.Text = "รุ่นพาหนะ: " .. Trap888Engine.VehicleLabels[vehIdx]
    end)

    -- Card 3: ปุ่มเล่น / หยุด / คัดลอกกันดัก
    local c3 = createCard(3)
    createBtn(c3, "เล่นเพลงทันที", Icons.Play, Palette.Success, 1, function()
        local ok, cleanId = Trap888Engine.PlayMusic(IdBox.Text, useBoombox, useRideable, Trap888Engine.VehicleLabels[vehIdx], shieldOn)
        if ok and cleanId then
            statusLbl.Text = shieldOn
                and ("🛡️ กำลังเล่น (กันดักสำหรับ888(สืบดูกูใคร)) | ID: " .. cleanId)
                or ("▶ กำลังเล่น | ID: " .. cleanId)
            statusLbl.TextColor3 = Palette.Success
        end
    end)

    createBtn(c3, "หยุดเล่นเพลงทั้งหมด", Icons.Pause, Palette.Danger, 2, function()
        Trap888Engine.StopMusic()
        statusLbl.Text = "สถานะ: หยุดเพลงแล้ว"
        statusLbl.TextColor3 = Palette.TextSecondary
    end)

    createBtn(c3, "คัดลอกรหัสกันดักสำหรับ888(สืบดูกูใคร)", Icons.Clipboard, Palette.AccentAlt, 3, function()
        local cleanId = Trap888Engine.CleanId(IdBox.Text)
        if cleanId == "" then
            Notify("ข้อผิดพลาด", "กรุณากรอกรหัสเพลงก่อนคัดลอกกันดัก", "error")
            return
        end
        local payload = Trap888Engine.BuildTrap888Payload(cleanId)
        copyToClipboardSafe("rbxassetid://" .. payload)
        Notify("คัดลอกสำเร็จ", "คัดลอกกันดักสำหรับ888(สืบดูกูใคร) (" .. cleanId .. ") แล้ว", "success")
    end)

    -- Card 4: เครดิตผู้จัดทำ
    local c4 = createCard(4)
    local creditLbl = Instance.new("TextLabel")
    creditLbl.Size = UDim2.new(1, 0, 0, 18)
    creditLbl.BackgroundTransparency = 1
    creditLbl.Font = FontBold
    creditLbl.Text = "จัดทำโดย(สืบดูกูใคร)"
    creditLbl.TextSize = 12
    creditLbl.TextColor3 = Palette.Accent
    creditLbl.TextXAlignment = Enum.TextXAlignment.Center
    creditLbl.ZIndex = 5008
    creditLbl.Parent = c4

    Notify("โหลดสำเร็จ", "กันดักสำหรับ888(สืบดูกูใคร)", "success")
end
