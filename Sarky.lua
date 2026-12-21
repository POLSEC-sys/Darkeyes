--[[ DARKEYE v4.0  |  mobile first, PC supported ]]
if not game:IsLoaded() then game.Loaded:Wait() end

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local UIS                = game:GetService("UserInputService")
local SoundService       = game:GetService("SoundService")
local HttpService        = game:GetService("HttpService")
local CollectionService  = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting           = game:GetService("Lighting")
local CoreGui            = game:GetService("CoreGui")
local RS                 = game:GetService("ReplicatedStorage")

local LP      = Players.LocalPlayer
local PG      = LP:WaitForChild("PlayerGui")
local env     = (getgenv and getgenv()) or _G
local VERSION = "2.8.9"

------------------------------------------------------------------ settings you can edit
local LINKS = {
	click   = "https://files.catbox.moe/qnmx9r.mp3",
	discord = "https://discord.gg/6zmuCFNXb",   -- <- replace this when the invite expires
	dm      = "dm @r9qbx or @truefraudd for the new link if expired",
}

------------------------------------------------------------------ tiny ui helpers (used before the hub exists)
local function corner(o, r) return nil end   -- square gui: no rounded corners
local function round(o, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 6); c.Parent = o; return c
end
local function stroke(o, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = col or Color3.fromRGB(42, 44, 56); s.Thickness = th or 1; s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o
	return s
end
local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1; l.BorderSizePixel = 0; l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.fromRGB(232, 234, 242); l.TextSize = 10
	for k, v in pairs(props) do l[k] = v end
	l.Parent = parent
	return l
end
local function tw(o, t, p, style, dir)
	local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p)
	tween:Play()
	return tween
end
local function guiParent(g)
	local ok = pcall(function() g.Parent = (gethui and gethui()) or CoreGui end)
	if not ok or not g.Parent then g.Parent = PG end
end
local function makeGui(name, order)
	local g = Instance.new("ScreenGui")
	g.Name = name; g.ResetOnSpawn = false; g.IgnoreGuiInset = true
	g.DisplayOrder = order or 10; g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	guiParent(g)
	return g
end
local function flash(text, sub, secs, col)
	local g = makeGui("DarkeyeFlash", 1000001)
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0.5); pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromOffset(310, 56); pill.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	pill.BorderSizePixel = 0; pill.Parent = g
	corner(pill, 10); stroke(pill, col or Color3.fromRGB(255, 65, 65), 1.4, 0.1)
	label(pill, { Text = text, Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = col or Color3.fromRGB(255, 65, 65),
		Position = UDim2.new(0, 0, 0, 10), Size = UDim2.new(1, 0, 0, 16) })
	label(pill, { Text = sub or "", Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = Color3.fromRGB(130, 135, 155),
		Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 14) })
	task.delay(secs or 1.5, function() pcall(function() g:Destroy() end) end)
end

------------------------------------------------------------------ guards: already loaded / kill switch
if type(env.__DarkeyeHub) == "table" and env.__DarkeyeHub.alive then
	flash("ALREADY LOADED", "unload to re-execute", 1.8, Color3.fromRGB(255, 65, 65))
	return
end

local function httpGet(url)
	local ok, body = pcall(function() return game:HttpGet(url, true) end)
	if ok and type(body) == "string" and #body > 0 then return body end
	local req = (syn and syn.request) or http_request or request
	if req then
		local ok2, res = pcall(function() return req({ Url = url, Method = "GET" }) end)
		if ok2 and type(res) == "table" and type(res.Body) == "string" then return res.Body end
	end
	return nil
end

local hub = { alive = true }
env.__DarkeyeHub = hub

-- stop features that were kept alive after a previous unload
if type(env.__DarkeyeKept) == "table" then
	for _, fn in ipairs(env.__DarkeyeKept) do pcall(fn) end
	env.__DarkeyeKept = nil
end

------------------------------------------------------------------ saved config
local CFG_FILE = "DarkeyeHub7.json"
local DeviceMode = "Mobile"
local Cfg = {
	-- aim lock
	lockEnable = false, lockMode = "Toggle", aimMethod = "Camera", targetMode = "Crosshair", targetPart = "Head",
	fovOn = true, fovRadius = 130, fovShow = true, fovColor = "#FFFFFF", fovFill = false, fovThick = 1.5,
	smooth = 0.25, predict = false, predictAmt = 0.12, sticky = true, autoSwitch = false,
	unlockButton = true, holdUnlock = true, unlockHold = 0.8,
	deathLock = true, deathStuds = 60,
	chkKnocked = true, chkRagdoll = true, chkWall = false, chkDist = true, maxDist = 250, chkFF = false, orbit = false, orbitUseLock = false, radar3dMap = true, orbitRadius = 8, orbitSpeed = 90, orbitPause = true,
	autoLockTargets = false, pingComp = true, dynSmooth = true, preset = "Balanced", hideOthersOnTarget = false, resolver = true,
	-- triggerbot
	triggerbot = false, triggerDelay = 60, triggerInterval = 120, triggerFov = 14, triggerPart = "Any", triggerWall = true, triggerOnlyTargets = false, triggerBtn = false, autoAir = false, autoAirInterval = 140, autoAirMax = 1.6,
	-- esp extras
	boxBright = 1, boxAlpha = 0, espCornerLen = 28, nameColor = "#FFFFFF", nameBright = 1, nameFont = "GothamMedium", nameOutline = true, nameAlpha = 0, nameCase = "Normal",
	infoColor = "#C8CDDC", infoSize = 9, hpColLow = "#FF3C3C", hpColHigh = "#3CFF50", tracerAlpha = 0,
	espFill = false, espFillColor = "#6E96FF", espFillT = 0.8, headDot = false, headDotColor = "#FFFFFF", lookLine = false, lookLineColor = "#FFE650",
	-- movement extras
	speedBtn = false, jumpBtn = false, speedMethod = "WalkSpeed", jumpMethod = "JumpPower", float = false, desync = false,
	-- radar / hud / alerts
	radar = false, radarSize = 130, radarRange = 200, radarRotate = true, radar3d = false, watermark = true,
	lagNotify = false, lagPing = 250, lagFps = 20,
	equipBtn = false, equipGun = "Revolver", macroBtn = false, macroTool = "Knife", macroEmote = "Default emote", macroRemote = "", macroArg1 = "AnimationPack", macroArg2 = "Greet",
	-- visuals
	esp = true, espBoxType = "Full", espThick = 1, espColor = "#FFFFFF", espGlow = false, espGlowColor = "#FFFFFF", espGlowSpeed = 3, lockNoBodyTurn = false, bgImgOn = true, bgImgDim = 0.75, blackout = true, cfgVer = 0,
	names = true, usernames = false, espDist = false, espTool = false, espTextSize = 11,
	health = false, espHealthThick = 2, espHealthPos = "Left",
	tracers = true, tracerThick = 1, tracerColor = "#FFFFFF", tracerOrigin = "Bottom",
	skeleton = false, skelColor = "#FFFFFF",
	chams = false, chamsFill = "#6E96FF", chamsOutline = "#FFFFFF", chamsFillT = 0.6, meshFill = true, chamsShader = "Flat",
	hideWhitelisted = true,
	trail = false, trailParticles = true, trailColor = "#FFFFFF", trailThick = 0.5, trailFade = 0.7,
	oov = false, oovColor = "#FF5050", oovSize = 18, oovOffset = 60,
	espRenderDist = 1500, korblox = false, headless = false,
	-- hit effects
	hitSound = "Off", hitVol = 0.8, hitCustomId = "",
	hitLogs = false, hitNotif = false, hitNotifTime = 3,
	hitParticles = false, hitPartColor = "#FF3C3C", hitPartCount = 15, hitPartSize = 1, hitPartDur = 1.2,
	screenFlash = false, flashColor = "#FF3C3C",
	dmgNums = false, dmgScale = 1, dmgDur = 1.15, dmgFloat = 4.2, dmgScatter = 1.35, dmgOutline = true,
	dmgColLow = "#78FF78", dmgColMid = "#FFE650", dmgColHigh = "#FF4646", dmgFlow = "Vertical",
	hitTracers = false, hitTracerStyle = "Line", hitTracerDur = 2, hitTracerThick = 1.5, hitTracerRainbow = false, hitTracerColor = "#9EDBFF",
	hitmarker = false, hmColor = "#FFFFFF", hmSize = 16,
	bulletTracers = false, btColor = "#9EDBFF", btTime = 1,
	worldFx = false, wfxStyle = "Black Hole", wfxColor = "#B040FF", wfxScale = 1, wfxSpeed = 1,
	-- shop
	buyStuds = 100, buyAsk = true, autoArmor = false, autoStim = false, armorBelow = 1, stimBelow = 40,
	autoUseStim = false, useStimBelow = 40,
	-- shoot sfx
	sfxOn = false, sfxChoice = 1, sfxVol = 0.7, sfxMute = false, sfxMuteAll = false, sfxCustomId = "", sfxCuts = {},
	-- movement
	fly = false, flyMode = "Toggle", flyMethod = "CFrame", flySpeed = 50, speedOn = false, walkSpeed = 32, jumpOn = false, jumpPower = 80, infJump = false,
	gravityOn = false, gravity = 100, wallJump = false, wallPower = 45, noclip = false, noJumpCd = false,
	hitbox = false, hitboxSize = 6, hitboxShow = true, hitboxPart = "HumanoidRootPart", tapUnlocks = false, floatShow = true, loadTime = 6, stickStop = true, barMode = "Both", barStyle = "Bars", triggerRangeOn = false, triggerRange = 150,
	autoStompOn = false, autoStompUserId = nil, autoStompRadius = 7, autoStompCd = 0.4,
	autoCarryOn = false, autoCarryUserId = nil, autoCarryRadius = 6, autoCarryCd = 0.4,
	silentAim = false, silentPart = "Head", silentFov = 120, silentFovShow = true, silentDist = 600, silentWall = true, infRange = false, infRangeDist = 5000, noSpread = false, rageOn = false, rageDist = 3, rageAntiHit = true, rageJitter = 40, rageReload = true, rageReloadTime = 0.6, rageShoot = true, rageSwitch = true, rageStompLink = true, macroUnequip = false, customKey = "", customDiscord = "", quickScale = 0.8, quickAlpha = 0.1, quickRow = false, quickShowProfiles = true, perfMode = false, quickPanel = true, pins = { "lockEnable", "esp", "fly", "radar", "orbit", "trail", "autoAir", "speedOn" }, stickDist = 4, orbitHeight = 0, hitLogPos = "Top Center", logoId = "", rapidFire = false, stompAnimId = "", autoAirPart = "Same as aimbot", chatShow = false, chatLog = false, userColor = "#B8B8C8", gunTarget = "Both", dockOn = true, dockAlways = false,
	lockButton = true, flyPanel = true, menuScale = 1, deviceAsked = false, uiRound = 3, bgFx = false, floatStep = 6, floatFall = true, centerMenu = true,
	btnBg = "#0E0E12", btnOutline = "#3A3A46", btnText = "#FFFFFF", btnScale = 1, btnRound = 2, btnAlpha = 0.05,
	watermarkPos = "Bottom Left", watermarkText = "DARKEYE | rzbxq | r9qbx",
	radarColor = "#FFFFFF", radarSelf = "#46FF78", radarAir = "#FFD23C", radarBg = "#08080B", radarRing = "#EBEBF5", radarAlpha = 0.18, radarDot = 6, radar3dSize = 160, radar3dTilt = 48,
	trailStyle = "Gradient", trailSelf = false, trailOthers = true, trailRainbow = false, trailColor2 = "#FFFFFF", trailSparks = true, trailAlpha = 0.1,
	chamsTarget = "Both", chamsDepth = "AlwaysOnTop", gunChams = false, gunFill = "#FF5050", gunOutline = "#FFFFFF", gunFillT = 0.5, gunShader = "Flat",
	stompFx = false, stompStyle = "Spirit", stompColor = "#B040FF", stompScale = 1, stompRange = 14, stompSound = "", stompVol = 1,
	weather = "Off", weatherAmount = 700, weatherSpeed = 45, weatherWind = 0, weatherSize = 1, weatherColor = "#BFD9FF",
	hud = false, hudHealthColor = "#3CDC5A", hudHealthText = "", hudArmorColor = "#3C8CFF", hudArmorText = "", hudEnergyColor = "#E6D23C", hudEnergyText = "", hudTextOn = false, hudTextColor = "#FFFFFF",
	skySaveName = "", skyLib = {},
	headDotShape = "Dot", headDotSize = 1, headDotThick = 2, lookSource = "Gun", lookFlip = false, lookThick = 1.5, lookLen = 8,
	spin = false, spinMode = "Spin", spinSpeed = 1200, antiFling = false, afCollide = true, afSnap = true, afVel = 220,
	-- safety / privacy
	modDetect = false, modAction = "Warn", modRank = 200, anon = false, antiAfk = true, autoUncap = true,
	-- intro song
	introSong = 1, introVol = 0.75, songCustomId = "", introStyle = "Eye",
		-- misc / theme
	opt = false, optExtreme = false, fpsCap = 0, barOn = true,
	accent = "#FFFFFF", bgTone = "Black", winAlpha = 0, notifPos = "Bottom Left", clockTime = -1, worldBright = -1, skyPreset = "None", skyCustom = "",
	-- window
	guiLocked = false,
	binds = {}, autoMaskBuy = false, autoMaskEquip = false, maskName = "Surgeon",
	cycleBtn = true, cycleMode = "Fast", cycleSpeed = 0.08, cycleRevolver = true, cycleDouble = true, cycleTactical = true, cycleOn = false,
	antiVoid = false, avMargin = 150, autoStompMode = "Stand", autoStompHover = 5, autoStompMove = false,
	oneTap = false, oneTapExtra = 3, zhdBypass = false, menuBlur = false, menuBlurAmt = 16, killFeed = false, hitMeFeed = false, startOld = false, startClean = false, velDesync = false, velDesyncMode = "Random", velDesyncPower = 2500, hintSeen = false, wallbang = false, noJumpCd = false, infJump = false, njcGap = 0.12, autoRejoin = false, rejoinSame = true, uiClassic = false, silentKO = false, targetBtn = true, rageAway = 70, rageAwayMode = "Up", rageGap = 0.35, rageShots = 1,
	autoFoodBuy = false, foodName = "", autoEat = false, eatStat = "Health", eatBelow = 60, eatTo = 100,
	jumpCircle = false, jcCount = 2, jcColor1 = "#B8A4FF", jcColor2 = "#6FD3FF", jcColor3 = "#FFFFFF", jcSize = 12, jcTime = 0.7,
	autoJump = false, autoJumpCd = 0.6, hitGhost = false, hitGhostTime = 1.5, hitGhostColor = "#FF3C3C", hitGhostAlpha = 0.45,
	rageGun = "Any", rageTargetMode = "Closest", rageTargetId = "", rageStance = "Stand above", rageHover = 6, rageSpinSpeed = 360, rageSpinRadius = 6, rageShift = true, rageLockCam = true, rageForce = true,
	pos = {}, songCuts = {}, whitelist = {}, targets = {}, animSlots = {},
	keys = { menu = "RightShift", closeMenu = "None", lock = "Q", unlock = "X", esp = "Z", opt = "B", armor = "H", stim = "J", both = "K",
		equip = "G", macro = "V", fly = "F", trigger = "T", unload = "None", gunCycle = "C", mask = "None", speed = "None", jump = "None", target = "None" },
}
pcall(function()
	if isfile and readfile and isfile(CFG_FILE) then
		local ok, t = pcall(HttpService.JSONDecode, HttpService, readfile(CFG_FILE))
		if ok and type(t) == "table" then
			LINKS.hadCfg = true
			for k, v in pairs(t) do
				local d = Cfg[k]
				if k ~= "targets" and k ~= "whitelist" and k ~= "flashbackCF" and k ~= "stickUserId" and k ~= "orbitUserId" and d ~= nil and type(d) == type(v) then
					if type(d) == "table" then
						for k2, v2 in pairs(v) do d[k2] = v2 end
					else
						Cfg[k] = v
					end
				end
			end
		end
	end
end)

if (Cfg.cfgVer or 0) < 289 then   -- one-time move to the new defaults for people with an older saved config
	Cfg.bgImgOn = true; Cfg.blackout = true; Cfg.uiRound = 3; Cfg.bgFx = false; Cfg.btnRound = 2
	Cfg.btnBg = "#0E0E12"; Cfg.btnOutline = "#3A3A46"
	Cfg.cfgVer = 289
end
if (Cfg.cfgVer or 0) < 290 then
	Cfg.oneTap = true; Cfg.oneTapExtra = 3; Cfg.rageAntiHit = false
	Cfg.cfgVer = 290
end
if (Cfg.cfgVer or 0) < 291 then
	if tostring(Cfg.maskName or "") == "" then Cfg.maskName = "Surgeon" end
	Cfg.oneTapExtra = 3; Cfg.rageTargetMode = "Closest"
	Cfg.cfgVer = 291
end
if (Cfg.cfgVer or 0) < 295 then
	Cfg.fovFollowMouse = false; Cfg.hitbox = false
	Cfg.cfgVer = 295
end
if (Cfg.cfgVer or 0) < 294 then   -- auto stomp goes back to the old behaviour (no teleport), ghost is a real body now
	Cfg.autoStompMove = false; Cfg.hitGhostAlpha = 0.5
	Cfg.cfgVer = 294
end
if (Cfg.cfgVer or 0) < 292 then
	Cfg.hitGhostColor = "#FFFFFF"; Cfg.hitGhostAlpha = 0.05; Cfg.hitGhostTime = 4
	Cfg.cfgVer = 292
end
LINKS.logoB64 = [==[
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
]==]
LINKS.oldGui = [====[
--[[ DARKEYE v4.0  |  mobile first, PC supported ]]
if not game:IsLoaded() then game.Loaded:Wait() end

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local UIS                = game:GetService("UserInputService")
local SoundService       = game:GetService("SoundService")
local HttpService        = game:GetService("HttpService")
local CollectionService  = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting           = game:GetService("Lighting")
local CoreGui            = game:GetService("CoreGui")
local RS                 = game:GetService("ReplicatedStorage")

local LP      = Players.LocalPlayer
local PG      = LP:WaitForChild("PlayerGui")
local env     = (getgenv and getgenv()) or _G
local VERSION = "4.0"

------------------------------------------------------------------ settings you can edit
local LINKS = {
	click   = "https://files.catbox.moe/qnmx9r.mp3",
	discord = "https://discord.gg/6zmuCFNXb",   -- <- replace this when the invite expires
	dm      = "dm @r9qbx or @truefraudd for the new link if expired",
}

------------------------------------------------------------------ tiny ui helpers (used before the hub exists)
local function corner(o, r) return nil end   -- square gui: no rounded corners
local function round(o, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 6); c.Parent = o; return c
end
local function stroke(o, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = col or Color3.fromRGB(42, 44, 56); s.Thickness = th or 1; s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o
	return s
end
local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1; l.BorderSizePixel = 0; l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.fromRGB(232, 234, 242); l.TextSize = 10
	for k, v in pairs(props) do l[k] = v end
	l.Parent = parent
	return l
end
local function tw(o, t, p, style, dir)
	local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p)
	tween:Play()
	return tween
end
local function guiParent(g)
	local ok = pcall(function() g.Parent = (gethui and gethui()) or CoreGui end)
	if not ok or not g.Parent then g.Parent = PG end
end
local function makeGui(name, order)
	local g = Instance.new("ScreenGui")
	g.Name = name; g.ResetOnSpawn = false; g.IgnoreGuiInset = true
	g.DisplayOrder = order or 10; g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	guiParent(g)
	return g
end
local function flash(text, sub, secs, col)
	local g = makeGui("DarkeyeFlash", 1000001)
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0.5); pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromOffset(310, 56); pill.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	pill.BorderSizePixel = 0; pill.Parent = g
	corner(pill, 10); stroke(pill, col or Color3.fromRGB(255, 65, 65), 1.4, 0.1)
	label(pill, { Text = text, Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = col or Color3.fromRGB(255, 65, 65),
		Position = UDim2.new(0, 0, 0, 10), Size = UDim2.new(1, 0, 0, 16) })
	label(pill, { Text = sub or "", Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = Color3.fromRGB(130, 135, 155),
		Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 14) })
	task.delay(secs or 1.5, function() pcall(function() g:Destroy() end) end)
end

------------------------------------------------------------------ guards: already loaded / kill switch
if type(env.__DarkeyeHub) == "table" and env.__DarkeyeHub.alive then
	flash("ALREADY LOADED", "unload to re-execute", 1.8, Color3.fromRGB(255, 65, 65))
	return
end

local function httpGet(url)
	local ok, body = pcall(function() return game:HttpGet(url, true) end)
	if ok and type(body) == "string" and #body > 0 then return body end
	local req = (syn and syn.request) or http_request or request
	if req then
		local ok2, res = pcall(function() return req({ Url = url, Method = "GET" }) end)
		if ok2 and type(res) == "table" and type(res.Body) == "string" then return res.Body end
	end
	return nil
end

local hub = { alive = true }
env.__DarkeyeHub = hub

-- stop features that were kept alive after a previous unload
if type(env.__DarkeyeKept) == "table" then
	for _, fn in ipairs(env.__DarkeyeKept) do pcall(fn) end
	env.__DarkeyeKept = nil
end

------------------------------------------------------------------ saved config
local CFG_FILE = "DarkeyeOldGui.json"
local DeviceMode = "Mobile"
local Cfg = {
	-- aim lock
	lockEnable = false, lockMode = "Toggle", aimMethod = "Camera", targetMode = "Crosshair", targetPart = "Head",
	fovOn = true, fovRadius = 130, fovShow = true, fovColor = "#FFFFFF", fovFill = false, fovThick = 1.5, fovFollowMouse = true,
	smooth = 0.25, predict = false, predictAmt = 0.12, sticky = true, autoSwitch = false,
	unlockButton = true, holdUnlock = true, unlockHold = 0.8,
	deathLock = true, deathStuds = 60,
	chkKnocked = true, chkRagdoll = true, chkWall = false, chkDist = true, maxDist = 250, chkFF = false, orbit = false, orbitUseLock = false, radar3dMap = true, orbitRadius = 8, orbitSpeed = 90, orbitPause = true,
	autoLockTargets = false, pingComp = true, dynSmooth = true, preset = "Balanced", hideOthersOnTarget = false, resolver = true,
	-- triggerbot
	triggerbot = false, triggerDelay = 60, triggerInterval = 120, triggerFov = 14, triggerPart = "Any", triggerWall = true, triggerOnlyTargets = false, triggerBtn = false, autoAir = false, autoAirInterval = 140, autoAirMax = 1.6,
	-- esp extras
	boxBright = 1, boxAlpha = 0, espCornerLen = 28, nameColor = "#FFFFFF", nameBright = 1, nameFont = "GothamMedium", nameOutline = true, nameAlpha = 0, nameCase = "Normal",
	infoColor = "#C8CDDC", infoSize = 9, hpColLow = "#FF3C3C", hpColHigh = "#3CFF50", tracerAlpha = 0,
	espFill = false, espFillColor = "#6E96FF", espFillT = 0.8, headDot = false, headDotColor = "#FFFFFF", lookLine = false, lookLineColor = "#FFE650",
	-- movement extras
	speedBtn = false, jumpBtn = false, speedMethod = "WalkSpeed", jumpMethod = "JumpPower", float = false, desync = false,
	-- radar / hud / alerts
	radar = false, radarSize = 130, radarRange = 200, radarRotate = true, radar3d = false, watermark = true,
	lagNotify = false, lagPing = 250, lagFps = 20,
	equipBtn = false, equipGun = "Revolver", macroBtn = false, macroTool = "Knife", macroEmote = "Default emote", macroRemote = "", macroArg1 = "AnimationPack", macroArg2 = "Greet",
	-- visuals
	esp = true, espBoxType = "Full", espThick = 1, espColor = "#FFFFFF", espGlow = false, espGlowColor = "#FFFFFF", espGlowSpeed = 3, lockNoBodyTurn = false, bgImgOn = false, bgImgDim = 0.75,
	names = true, usernames = false, espDist = false, espTool = false, espTextSize = 11,
	health = false, espHealthThick = 2, espHealthPos = "Left",
	tracers = true, tracerThick = 1, tracerColor = "#FFFFFF", tracerOrigin = "Bottom",
	skeleton = false, skelColor = "#FFFFFF",
	chams = false, chamsFill = "#6E96FF", chamsOutline = "#FFFFFF", chamsFillT = 0.6, meshFill = true, chamsShader = "Flat",
	hideWhitelisted = true,
	trail = false, trailParticles = true, trailColor = "#FFFFFF", trailThick = 0.5, trailFade = 0.7,
	oov = false, oovColor = "#FF5050", oovSize = 18, oovOffset = 60,
	espRenderDist = 1500, korblox = false, headless = false,
	-- hit effects
	hitSound = "Off", hitVol = 0.8, hitCustomId = "",
	hitLogs = false, hitNotif = false, hitNotifTime = 3,
	hitParticles = false, hitPartColor = "#FF3C3C", hitPartCount = 15, hitPartSize = 1, hitPartDur = 1.2,
	screenFlash = false, flashColor = "#FF3C3C",
	dmgNums = false, dmgScale = 1, dmgDur = 1.15, dmgFloat = 4.2, dmgScatter = 1.35, dmgOutline = true,
	dmgColLow = "#78FF78", dmgColMid = "#FFE650", dmgColHigh = "#FF4646", dmgFlow = "Vertical",
	hitTracers = false, hitTracerStyle = "Line", hitTracerDur = 2, hitTracerThick = 1.5, hitTracerRainbow = false, hitTracerColor = "#9EDBFF",
	hitmarker = false, hmColor = "#FFFFFF", hmSize = 16,
	bulletTracers = false, btColor = "#9EDBFF", btTime = 1,
	worldFx = false, wfxStyle = "Black Hole", wfxColor = "#B040FF", wfxScale = 1, wfxSpeed = 1,
	-- shop
	buyStuds = 100, buyAsk = true, autoArmor = false, autoStim = false, armorBelow = 1, stimBelow = 40,
	autoUseStim = false, useStimBelow = 40,
	-- shoot sfx
	sfxOn = false, sfxChoice = 1, sfxVol = 0.7, sfxMute = false, sfxMuteAll = false, sfxCustomId = "", sfxCuts = {},
	-- movement
	fly = false, flyMode = "Toggle", flyMethod = "CFrame", flySpeed = 50, speedOn = false, walkSpeed = 32, jumpOn = false, jumpPower = 80, infJump = false,
	gravityOn = false, gravity = 100, wallJump = false, wallPower = 45, noclip = false, noJumpCd = false,
	hitbox = false, hitboxSize = 6, hitboxShow = true, hitboxPart = "HumanoidRootPart", tapUnlocks = false, floatShow = true, loadTime = 6, stickStop = true, barMode = "Both", barStyle = "Bars", triggerRangeOn = false, triggerRange = 150,
	autoStompOn = false, autoStompUserId = nil, autoStompRadius = 7, autoStompCd = 0.4,
	autoCarryOn = false, autoCarryUserId = nil, autoCarryRadius = 6, autoCarryCd = 0.4,
	silentAim = false, silentPart = "Head", silentFov = 120, silentFovShow = true, silentDist = 600, silentWall = true, infRange = false, infRangeDist = 5000, noSpread = false, rageOn = false, rageDist = 3, rageAntiHit = true, rageJitter = 40, rageReload = true, rageReloadTime = 0.6, rageShoot = true, rageSwitch = true, rageStompLink = true, macroUnequip = false, customKey = "", customDiscord = "", quickScale = 0.8, quickAlpha = 0.1, quickRow = false, quickShowProfiles = true, perfMode = false, quickPanel = true, pins = { "lockEnable", "esp", "fly", "radar", "orbit", "trail", "autoAir", "speedOn" }, stickDist = 4, orbitHeight = 0, hitLogPos = "Top Center", logoId = "", rapidFire = false, stompAnimId = "", autoAirPart = "Same as aimbot", chatShow = false, chatLog = false, userColor = "#B8B8C8", gunTarget = "Both", dockOn = true, dockAlways = false,
	lockButton = true, flyPanel = true, menuScale = 1, deviceAsked = false, uiRound = 10, bgFx = true, floatStep = 6, floatFall = true, centerMenu = true,
	btnBg = "#0A0A0C", btnOutline = "#FFFFFF", btnText = "#FFFFFF", btnScale = 1, btnRound = 14, btnAlpha = 0.05,
	watermarkPos = "Bottom Left", watermarkText = "DARKEYE | rzbxq | r9qbx",
	radarColor = "#FFFFFF", radarSelf = "#46FF78", radarAir = "#FFD23C", radarBg = "#08080B", radarRing = "#EBEBF5", radarAlpha = 0.18, radarDot = 6, radar3dSize = 160, radar3dTilt = 48,
	trailStyle = "Gradient", trailSelf = false, trailOthers = true, trailRainbow = false, trailColor2 = "#FFFFFF", trailSparks = true, trailAlpha = 0.1,
	chamsTarget = "Both", chamsDepth = "AlwaysOnTop", gunChams = false, gunFill = "#FF5050", gunOutline = "#FFFFFF", gunFillT = 0.5, gunShader = "Flat",
	stompFx = false, stompStyle = "Spirit", stompColor = "#B040FF", stompScale = 1, stompRange = 14, stompSound = "", stompVol = 1,
	weather = "Off", weatherAmount = 700, weatherSpeed = 45, weatherWind = 0, weatherSize = 1, weatherColor = "#BFD9FF",
	hud = false, hudHealthColor = "#3CDC5A", hudHealthText = "", hudArmorColor = "#3C8CFF", hudArmorText = "", hudEnergyColor = "#E6D23C", hudEnergyText = "", hudTextOn = false, hudTextColor = "#FFFFFF",
	skySaveName = "", skyLib = {},
	headDotShape = "Dot", headDotSize = 1, headDotThick = 2, lookSource = "Gun", lookFlip = false, lookThick = 1.5, lookLen = 8,
	spin = false, spinMode = "Spin", spinSpeed = 1200, antiFling = false, afCollide = true, afSnap = true, afVel = 220,
	-- safety / privacy
	modDetect = false, modAction = "Warn", modRank = 200, anon = false, antiAfk = true, autoUncap = true,
	-- intro song
	introSong = 1, introVol = 0.75, songCustomId = "", introStyle = "Eye",
		-- misc / theme
	opt = false, optExtreme = false, fpsCap = 0, barOn = true,
	accent = "#FFFFFF", bgTone = "Black", winAlpha = 0, notifPos = "Bottom Left", clockTime = -1, worldBright = -1, skyPreset = "None", skyCustom = "",
	-- window
	guiLocked = false,
	pos = {}, songCuts = {}, whitelist = {}, targets = {}, animSlots = {},
	keys = { menu = "RightShift", closeMenu = "None", lock = "Q", unlock = "X", esp = "Z", opt = "B", armor = "H", stim = "J", both = "K",
		equip = "G", macro = "V", fly = "F", trigger = "T", unload = "None" },
}
pcall(function()
	if isfile and readfile and isfile(CFG_FILE) then
		local ok, t = pcall(HttpService.JSONDecode, HttpService, readfile(CFG_FILE))
		if ok and type(t) == "table" then
			for k, v in pairs(t) do
				local d = Cfg[k]
				if k ~= "targets" and k ~= "whitelist" and k ~= "flashbackCF" and k ~= "stickUserId" and k ~= "orbitUserId" and d ~= nil and type(d) == type(v) then
					if type(d) == "table" then
						for k2, v2 in pairs(v) do d[k2] = v2 end
					else
						Cfg[k] = v
					end
				end
			end
		end
	end
end)

local savePending = false
local saveWarned = false
local function doSave()
	local copy = {}
	for k, v in pairs(Cfg) do if k ~= "targets" and k ~= "whitelist" and k ~= "flashbackCF" and k ~= "stickUserId" and k ~= "orbitUserId" then copy[k] = v end end
	if not writefile then
		if not saveWarned then saveWarned = true; warn("[DARKEYE] your executor has no writefile, settings can't be saved") end
		return false
	end
	local ok, json = pcall(HttpService.JSONEncode, HttpService, copy)
	if not ok then warn("[DARKEYE] couldn't encode settings: " .. tostring(json)); return false end
	local ok2, err = pcall(writefile, CFG_FILE, json)
	if not ok2 then warn("[DARKEYE] couldn't write settings: " .. tostring(err)); return false end
	return true
end
local function saveCfg()
	if savePending then return end
	savePending = true
	task.delay(0.3, function() savePending = false; doSave() end)
end
local C3   -- hex string -> Color3 (cached)
do
	local colCache = {}
	local function hex2c(h)
		if type(h) ~= "string" then return Color3.new(1, 1, 1) end
		h = (h:gsub("#", ""))
		if #h ~= 6 then return Color3.new(1, 1, 1) end
		local r, g, b = tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)
		if not (r and g and b) then return Color3.new(1, 1, 1) end
		return Color3.fromRGB(r, g, b)
	end
	C3 = function(h)
		local c = colCache[h]
		if not c then c = hex2c(h); colCache[h] = c end
		return c
	end
end

------------------------------------------------------------------ module system (so features can survive an unload)
local modules = {}
local urlAssetCache = {}
local function urlAsset(url, cacheName)   -- downloads a plain mp3 link once (cached after that) and hands back a playable asset id. retries the download if the file is missing or came back too small (a cut-off / failed download)
	if urlAssetCache[url] then return urlAssetCache[url] end
	if not (writefile and isfile and getcustomasset) then return nil end
	for _ = 1, 3 do
		local ok, res = pcall(function()
			if not isfile(cacheName) or #readfile(cacheName) < 2000 then
				local body = game:HttpGet(url)
				if not body or #body < 2000 then error("short download") end
				writefile(cacheName, body)
			end
			return getcustomasset(cacheName)
		end)
		if ok and res then urlAssetCache[url] = res; return res end
		pcall(function() if delfile and isfile(cacheName) then delfile(cacheName) end end)
		task.wait(0.3)
	end
	return nil
end

local function newModule(name)
	local m = { name = name, alive = true, conns = {}, threads = {}, guis = {} }
	function m.track(c) m.conns[#m.conns + 1] = c; return c end
	function m.launch(fn) local t = task.spawn(fn); m.threads[#m.threads + 1] = t; return t end
	function m.gui(gname, order) local g = makeGui(gname, order); m.guis[#m.guis + 1] = g; return g end
	function m.stop()
		if not m.alive then return end
		m.alive = false
		for _, c in ipairs(m.conns) do pcall(function() c:Disconnect() end) end
		for _, t in ipairs(m.threads) do pcall(task.cancel, t) end
		for _, g in ipairs(m.guis) do pcall(function() g:Destroy() end) end
		if m.onStop then pcall(m.onStop) end
	end
	modules[name] = m
	return m
end
local core = newModule("core")
function core.click()   -- the little click sound on the key screen: downloads once, cached after that
	task.spawn(function()
		pcall(function()
			if not (writefile and isfile and getcustomasset) then return end
			if not core.clickAsset then
				local fn = "DarkeyeClick.mp3"
				if not isfile(fn) then writefile(fn, game:HttpGet(LINKS.click)) end
				core.clickAsset = getcustomasset(fn)
			end
			local snd = Instance.new("Sound")
			snd.SoundId = core.clickAsset; snd.Volume = 0.7; snd.Parent = game:GetService("SoundService")
			snd:Play()
			game:GetService("Debris"):AddItem(snd, 5)
		end)
	end)
end

local unloadAll   -- assigned near the end
local ResetPos = {}   -- modules put their own "move me back" function here
local Hits = {}   -- filled in by the hit effects module (declared here so the preview can reach it)
local SilentAim = { target = nil, GunHandler = nil, aimFnName = nil, origAim = nil, foundModule = nil }   -- forward declared: the Gear floating button needs it before its module is built below
local showInfo = function() end
local openColor = function() end
local openList = function() end

------------------------------------------------------------------ shared game helpers
local function myChar() return LP.Character end
local function myRoot() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function myHum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function CAM() return workspace.CurrentCamera end
local function isPC() return DeviceMode == "PC" end   -- what you pick at the start decides, not what the executor reports

local function aliveP(p)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

local function knockedP(p)
	local c = p.Character
	if not c then return true end
	local be = c:FindFirstChild("BodyEffects")
	if be then
		for _, v in ipairs(be:GetChildren()) do
			if v:IsA("BoolValue") and v.Value == true then
				local n = string.lower(v.Name)
				if n == "k.o" or n == "ko" or n == "dead" or string.find(n, "knock", 1, true) or string.find(n, "down", 1, true) then return true end
			end
		end
	end
	for _, inst in ipairs({ c, c:FindFirstChildOfClass("Humanoid") or c }) do
		local ok, attrs = pcall(function() return inst:GetAttributes() end)
		if ok then
			for k, v in pairs(attrs) do
				local n = string.lower(k)
				if (n == "ko" or n == "k.o" or n == "knocked" or n == "downed" or n == "dead") and v == true then return true end
			end
		end
	end
	local h = c:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 and h.Health <= 1 then return true end
	return false
end

local isRagdolled
do
local function flagged(inst)
	local ok, attrs = pcall(function() return inst:GetAttributes() end)
	if not ok then return false end
	for k, v in pairs(attrs) do
		if string.find(string.lower(k), "ragdoll", 1, true) then
			if v == true or (type(v) == "number" and v > 0) then return true end
		end
	end
	return false
end

local function computeRagdoll(p)
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return true end
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll
	or st == Enum.HumanoidStateType.FallingDown or hum.PlatformStand then
		return true
	end
	if flagged(char) or flagged(hum) or flagged(p) then return true end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("BoolValue") and string.find(string.lower(c.Name), "ragdoll", 1, true) and c.Value then return true end
	end
	local okT, tags = pcall(function() return CollectionService:GetTags(char) end)
	if okT then
		for _, tg in ipairs(tags) do
			if string.find(string.lower(tg), "ragdoll", 1, true) then return true end
		end
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") and not d.Enabled then return true end
	end
	return false
end

local ragCache = setmetatable({}, { __mode = "k" })
isRagdolled = function(p, fresh)
	local now = tick()
	local c = ragCache[p]
	if c and not fresh and now - c.t < 0.2 then return c.v end
	local v = computeRagdoll(p)
	ragCache[p] = { t = now, v = v }
	return v
end
end

------------------------------------------------------------------ shot events (shared by hit effects and shoot sfx)
local Shots = env.__DarkeyeShots
if type(Shots) ~= "table" then
	Shots = { listeners = {}, last = nil, hooked = false, installed = true }
	env.__DarkeyeShots = Shots
end
function Shots.add(fn)
	Shots.listeners[#Shots.listeners + 1] = fn
	return function()
		for i, f in ipairs(Shots.listeners) do
			if f == fn then table.remove(Shots.listeners, i); break end
		end
	end
end
function Shots.fire(info)
	Shots.last = info
	for _, fn in ipairs(Shots.listeners) do task.spawn(fn, info) end
end

------------------------------------------------------------------ theme
local T = {
	bg = Color3.fromRGB(10, 10, 15), card = Color3.fromRGB(17, 17, 25), line = Color3.fromRGB(38, 38, 54),
	text = Color3.fromRGB(232, 232, 244), dim = Color3.fromRGB(130, 130, 154), acc = Color3.fromRGB(230, 230, 238),
	off = Color3.fromRGB(30, 30, 42), ring = Color3.fromRGB(235, 235, 245),
}
local ACCENT_ORDER = { "Mono", "Ice", "Violet", "Crimson", "Emerald", "Amber", "Pink" }
local ACCENTS = { Mono = "#E6E6EE", Ice = "#78B4FF", Violet = "#A078FF", Crimson = "#FF4B5C", Emerald = "#3CDC8C", Amber = "#FFB432", Pink = "#FF78C8" }
local BG_ORDER = { "Black", "Graphite", "Navy", "Wine", "Forest", "Plum", "Slate", "Midnight", "Ocean", "Mocha", "Crimson", "Teal" }
local BGTONES = {
	Black    = { bg = Color3.fromRGB(10, 10, 15),  card = Color3.fromRGB(17, 17, 25) },
	Graphite = { bg = Color3.fromRGB(22, 22, 26), card = Color3.fromRGB(34, 34, 39) },
	Navy     = { bg = Color3.fromRGB(10, 13, 24),  card = Color3.fromRGB(18, 22, 38) },
	Wine     = { bg = Color3.fromRGB(20, 10, 13),  card = Color3.fromRGB(34, 18, 22) },
	Forest   = { bg = Color3.fromRGB(8, 16, 11),  card = Color3.fromRGB(16, 30, 21) },
	Plum     = { bg = Color3.fromRGB(16, 9, 22),  card = Color3.fromRGB(30, 18, 40) },
	Slate    = { bg = Color3.fromRGB(14, 17, 22), card = Color3.fromRGB(26, 31, 39) },
	Midnight = { bg = Color3.fromRGB(5, 7, 18),   card = Color3.fromRGB(12, 16, 34) },
	Ocean    = { bg = Color3.fromRGB(6, 15, 22),  card = Color3.fromRGB(13, 29, 41) },
	Mocha    = { bg = Color3.fromRGB(20, 14, 11), card = Color3.fromRGB(36, 26, 20) },
	Crimson  = { bg = Color3.fromRGB(22, 6, 8),   card = Color3.fromRGB(40, 12, 15) },
	Teal     = { bg = Color3.fromRGB(7, 18, 18),  card = Color3.fromRGB(14, 33, 33) },
}
local themed, renderers = {}, {}
local function paint(obj, prop, key)
	obj[prop] = T[key]
	themed[#themed + 1] = { obj = obj, prop = prop, key = key }
	return obj
end
local function applyTheme()
	T.acc = C3(Cfg.accent)
	local tone = BGTONES[Cfg.bgTone] or BGTONES.Black
	T.bg = tone.bg; T.card = tone.card
	for _, e in ipairs(themed) do pcall(function() e.obj[e.prop] = T[e.key] end) end
	for _, fn in ipairs(renderers) do pcall(fn) end
end
applyTheme()

------------------------------------------------------------------ positions
local function applyPos(obj, key, default)
	local p = Cfg.pos[key]
	if type(p) == "table" and #p == 4 then
		obj.Position = UDim2.new(p[1], p[2], p[3], p[4])
	else
		obj.Position = default
	end
end

------------------------------------------------------------------ black/white fading outline + glitch text
local function slosh(m, st, speed)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C3(Cfg.btnOutline)),
		ColorSequenceKeypoint.new(0.5, C3(Cfg.btnOutline):Lerp(Color3.new(0.08, 0.08, 0.1), 0.85)),
		ColorSequenceKeypoint.new(1, C3(Cfg.btnOutline)),
	})
	g.Parent = st
	m.launch(function()
		local t = 0
		while m.alive and g.Parent do
			t = t + 0.02
			g.Rotation = (g.Rotation + (speed or 1.5)) % 360
			local mid = math.clamp(math.sin(t) * 0.5 + 0.5, 0.05, 0.95)
			g.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(mid, 0.45),
				NumberSequenceKeypoint.new(1, 0),
			})
			task.wait(0.03)
		end
	end)
end

local GLITCH_CHARS = "#@%&$!01/<>"
local function glitchLabel(m, parent, props)
	local function mk(col, z)
		local l = label(parent, props)
		l.TextColor3 = col; l.ZIndex = z
		return l
	end
	local ghostR = mk(Color3.fromRGB(255, 60, 90), 1)
	local ghostC = mk(Color3.fromRGB(60, 230, 255), 1)
	ghostR.TextTransparency = 1; ghostC.TextTransparency = 1
	local main = mk(props.TextColor3 or Color3.new(1, 1, 1), 2)
	local basePos, baseText = main.Position, main.Text

	local function scramble()
		local chars = {}
		for i = 1, #baseText do chars[i] = baseText:sub(i, i) end
		for _ = 1, math.random(1, 2) do
			local i = math.random(1, #chars)
			local r = math.random(1, #GLITCH_CHARS)
			chars[i] = GLITCH_CHARS:sub(r, r)
		end
		return table.concat(chars)
	end

	m.launch(function()
		while m.alive and main.Parent do
			task.wait(0.25 + math.random() * 0.55)
			if main.Parent and math.random() < 0.6 then
				for _ = 1, math.random(2, 4) do
					if not (m.alive and main.Parent) then return end
					local ox, oy = math.random(-2, 2), math.random(-1, 1)
					ghostR.Position = basePos + UDim2.fromOffset(ox, oy)
					ghostC.Position = basePos + UDim2.fromOffset(-ox, -oy)
					ghostR.TextTransparency = 0.35; ghostC.TextTransparency = 0.35
					local s = scramble()
					main.Text = s; ghostR.Text = s; ghostC.Text = s
					task.wait(0.045)
				end
				ghostR.TextTransparency = 1; ghostC.TextTransparency = 1
				ghostR.Position = basePos; ghostC.Position = basePos
				main.Text = baseText; ghostR.Text = baseText; ghostC.Text = baseText
			end
		end
	end)
	return main
end

------------------------------------------------------------------ draggable + tap / hold
local function makeDraggable(m, obj, handle, key, o)
	o = o or {}
	local mine = {}
	local dragging, dragInput, startPos, startObj, travel, firedHold, downAt = false, nil, nil, nil, 0, false, 0

	mine[#mine + 1] = handle.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
		dragging = true; dragInput = input
		startPos = input.Position; startObj = obj.Position; travel = 0; firedHold = false
		local stamp = tick(); downAt = stamp
		if o.down then o.down() end
		local ht = (o.holdFn and o.holdFn()) or o.hold
		if ht and o.onHold then
			task.delay(ht, function()
				if dragging and downAt == stamp and travel < 10 and not firedHold then
					firedHold = true
					o.onHold()
				end
			end)
		end
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				conn:Disconnect()
				dragging = false
				if o.up then o.up() end
				if firedHold then return end
				if travel < 10 then
					if o.tap then o.tap() end
				elseif key and not Cfg.guiLocked then
					local p = obj.Position
					Cfg.pos[key] = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }
					saveCfg()
				end
			end
		end)
	end)

	mine[#mine + 1] = UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local d = input.Position - startPos
		travel = math.max(travel, d.Magnitude)
		if travel >= 10 and not Cfg.guiLocked then
			obj.Position = UDim2.new(startObj.X.Scale, startObj.X.Offset + d.X, startObj.Y.Scale, startObj.Y.Offset + d.Y)
		end
	end)

	for _, c in ipairs(mine) do m.track(c) end
	return function() for _, c in ipairs(mine) do pcall(function() c:Disconnect() end) end end
end

-- shared slider drag
local activeDrag = nil
core.track(UIS.InputChanged:Connect(function(i)
	if activeDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		activeDrag(i.Position.X)
	end
end))
core.track(UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then activeDrag = nil end
end))

------------------------------------------------------------------ toast (notification log) + popup
local NOTIF_POS = { "Top Left", "Top Right", "Bottom Left", "Bottom Right", "Top Center", "Bottom Center" }
local placeNotifs, toast
do
local notifGui, notifList, notifLayout, notifN = nil, nil, nil, 0
local function notifAlign()
	local p = tostring(Cfg.notifPos)
	if p:find("Center", 1, true) then return Enum.TextXAlignment.Center end
	if p:find("Right", 1, true) then return Enum.TextXAlignment.Right end
	return Enum.TextXAlignment.Left
end
placeNotifs = function()
	if not notifList then return end
	local p = tostring(Cfg.notifPos)
	local right, center, top = p:find("Right", 1, true) ~= nil, p:find("Center", 1, true) ~= nil, p:find("Top", 1, true) ~= nil
	local ax = center and 0.5 or (right and 1 or 0)
	notifList.AnchorPoint = Vector2.new(ax, top and 0 or 1)
	notifList.Position = UDim2.new(ax, center and 0 or (right and -10 or 10), top and 0 or 1, top and 74 or -70)
	notifLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
	notifLayout.HorizontalAlignment = center and Enum.HorizontalAlignment.Center or (right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left)
	for _, c in ipairs(notifList:GetChildren()) do
		if c:IsA("TextLabel") then c.TextXAlignment = notifAlign() end
	end
end
local lastCard = nil
toast = function(text, secs, col)
	if not hub.alive then return end
	if not notifGui or not notifGui.Parent then
		notifGui = core.gui("DarkeyeNotifs", 1000)
		notifList = Instance.new("Frame")
		notifList.Size = UDim2.fromOffset(340, 0); notifList.AutomaticSize = Enum.AutomaticSize.Y
		notifList.BackgroundTransparency = 1; notifList.Parent = notifGui
		notifLayout = Instance.new("UIListLayout")
		notifLayout.SortOrder = Enum.SortOrder.LayoutOrder; notifLayout.Padding = UDim.new(0, 3); notifLayout.Parent = notifList
		placeNotifs()
	end
	local accent = col or Color3.fromRGB(215, 220, 235)
	local pos = tostring(Cfg.notifPos)
	local dx = pos:find("Right", 1, true) and 46 or (pos:find("Left", 1, true) and -46 or 0)
	local dy = pos:find("Center", 1, true) and (pos:find("Top", 1, true) and -18 or 18) or 0
	local dur = secs or 3.5
	local function runTimer(st)
		st.token = st.token + 1
		local my = st.token
		st.bar.Size = UDim2.new(1, -24, 0, 2)
		tw(st.bar, dur, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
		task.delay(dur, function()
			if st.token ~= my or not st.slot.Parent then return end
			pcall(function()
				tw(st.body, 0.3, { BackgroundTransparency = 1, Position = UDim2.fromOffset(dx, dy) }, Enum.EasingStyle.Quint)
				tw(st.l, 0.25, { TextTransparency = 1 }); tw(st.dot, 0.25, { BackgroundTransparency = 1 }); tw(st.bar, 0.25, { BackgroundTransparency = 1 })
			end)
			task.delay(0.35, function() pcall(function() st.slot:Destroy() end) end)
		end)
	end
	if lastCard and lastCard.slot.Parent and lastCard.text == text and tick() - lastCard.t < 3 then   -- the same message again: count it instead of stacking it
		lastCard.count = lastCard.count + 1; lastCard.t = tick()
		lastCard.l.Text = text .. "  x" .. lastCard.count
		runTimer(lastCard)
		return
	end
	local slots = {}
	for _, c in ipairs(notifList:GetChildren()) do if c:IsA("Frame") then slots[#slots + 1] = c end end
	if #slots >= 6 then table.sort(slots, function(x, y) return x.LayoutOrder < y.LayoutOrder end); slots[1]:Destroy() end   -- never more than 6 at once
	notifN = notifN + 1
	local slot = Instance.new("Frame")
	slot.AutomaticSize = Enum.AutomaticSize.XY; slot.Size = UDim2.fromOffset(0, 0); slot.BackgroundTransparency = 1
	slot.LayoutOrder = notifN; slot.Parent = notifList
	local body = Instance.new("Frame")
	body.AutomaticSize = Enum.AutomaticSize.XY; body.Size = UDim2.fromOffset(0, 0)
	body.BackgroundColor3 = Color3.fromRGB(15, 15, 18); body.BackgroundTransparency = 1; body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(dx, dy); body.Parent = slot
	do
		local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 10); bc.Parent = body
		local bp = Instance.new("UIPadding")
		bp.PaddingLeft = UDim.new(0, 24); bp.PaddingRight = UDim.new(0, 12); bp.PaddingTop = UDim.new(0, 6); bp.PaddingBottom = UDim.new(0, 9); bp.Parent = body
	end
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(6, 6); dot.Position = UDim2.new(0, -14, 0.5, -6); dot.BackgroundColor3 = accent; dot.BackgroundTransparency = 1; dot.BorderSizePixel = 0; dot.Parent = body
	do local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(1, 0); dc.Parent = dot end
	local l = label(body, { Text = text, Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Color3.fromRGB(232, 232, 238), TextTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 14) })
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, 1); bar.Position = UDim2.new(0, -12, 1, 6); bar.Size = UDim2.new(1, -24, 0, 2)
	bar.BackgroundColor3 = accent; bar.BackgroundTransparency = 0.45; bar.BorderSizePixel = 0; bar.Parent = body
	do local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = bar end
	tw(body, 0.32, { BackgroundTransparency = 0.04, Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
	tw(l, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Quint)
	tw(dot, 0.3, { BackgroundTransparency = 0 }, Enum.EasingStyle.Back)
	local st = { slot = slot, body = body, l = l, dot = dot, bar = bar, text = text, count = 1, t = tick(), token = 0 }
	lastCard = st
	runTimer(st)
end
end

local function popup(text, yes, no)
	if not hub.alive then return false end
	local g = core.gui("DarkeyePopup", 1001)
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1); dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.5; dim.BorderSizePixel = 0; dim.Active = true; dim.Parent = g
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5); card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(270, 100); card.BackgroundColor3 = T.bg; card.BorderSizePixel = 0; card.Parent = dim
	stroke(card, T.ring, 1, 0.4)
	do local pcc = Instance.new("UICorner"); pcc.CornerRadius = UDim.new(0, 12); pcc.Parent = card end
	label(card, { Text = text, TextSize = 10, TextWrapped = true, Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -24, 0, 44) })
	local res = nil
	local function mkBtn(txt, x, col, val)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0.5, -18, 0, 26); b.Position = UDim2.new(x, x == 0 and 12 or 6, 1, -34)
		b.BackgroundColor3 = T.card; b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = txt; b.TextSize = 10; b.Font = Enum.Font.GothamBold; b.TextColor3 = col; b.Parent = card
		stroke(b, col, 1, 0.5)
		do local pbc = Instance.new("UICorner"); pbc.CornerRadius = UDim.new(0, 8); pbc.Parent = b end
		b.Activated:Connect(function() res = val end)
	end
	mkBtn(yes or "Yes", 0, Color3.fromRGB(70, 255, 120), true)
	mkBtn(no or "No", 0.5, Color3.fromRGB(255, 90, 90), false)
	while res == nil and hub.alive do task.wait(0.05) end
	pcall(function() g:Destroy() end)
	return res == true
end

------------------------------------------------------------------ row builders: boxes in two columns, hold a row ~1s to see what it does
local listening = nil   -- set by keybind rows
local ROW = 20
local pageState = setmetatable({}, { __mode = "k" })

local function initPage(page)
	local wrap = Instance.new("Frame")
	wrap.Size = UDim2.new(1, 0, 0, 0); wrap.AutomaticSize = Enum.AutomaticSize.Y; wrap.BackgroundTransparency = 1; wrap.Parent = page
	local st = { cols = {}, h = { 0, 0 }, cur = nil, boxN = 0 }
	for i = 1, 2 do
		local c = Instance.new("Frame")
		c.BackgroundTransparency = 1; c.AutomaticSize = Enum.AutomaticSize.Y
		c.Size = UDim2.new(0.5, -3, 0, 0); c.Position = UDim2.new((i - 1) * 0.5, (i - 1) * 3, 0, 0); c.Parent = wrap
		local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 6); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = c
		st.cols[i] = c
	end
	st.newBox = function(title)
		local idx = (st.h[1] <= st.h[2]) and 1 or 2
		st.boxN = st.boxN + 1
		local box = Instance.new("Frame")
		box.Size = UDim2.new(1, 0, 0, 0); box.AutomaticSize = Enum.AutomaticSize.Y; box.BorderSizePixel = 0
		box.LayoutOrder = st.boxN; box.Parent = st.cols[idx]
		paint(box, "BackgroundColor3", "card")
		box:SetAttribute("box", true)
		box.BackgroundTransparency = 0.1
		local _bc = Instance.new("UICorner"); _bc.CornerRadius = UDim.new(0, math.max(Cfg.uiRound - 3, 0)); _bc.Parent = box
		local lay = Instance.new("UIListLayout"); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Padding = UDim.new(0, 1); lay.Parent = box
		local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 3); pad.PaddingBottom = UDim.new(0, 4); pad.Parent = box
		st.cur = { frame = box, col = idx, n = 0 }
		if title then
			label(box, { Text = string.upper(title), TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, -12, 0, 14), LayoutOrder = 0 }).Position = UDim2.new(0, 6, 0, 0)
			st.h[idx] = st.h[idx] + 22
		else
			st.h[idx] = st.h[idx] + 10
		end
	end
	pageState[page] = st
end

local function slotIn(page, h)   -- returns the frame to parent into, and a layout order
	local st = pageState[page]
	if not st then return page, 0 end
	if st.isSub then st.n = st.n + 1; return st.frame, st.n end
	if not st.cur then st.newBox(nil) end
	st.cur.n = st.cur.n + 1
	st.h[st.cur.col] = st.h[st.cur.col] + h + 1
	return st.cur.frame, st.cur.n
end

local function attachHold(target, help, row, onFire)
	if not help then return end
	local n = 0
	core.track(target.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		n = n + 1
		local my = n
		local start = i.Position
		task.delay(0.85, function()
			if my == n and i.UserInputState ~= Enum.UserInputState.End and (i.Position - start).Magnitude < 12 then
				if onFire then onFire() end
				showInfo(help, row)
			end
		end)
	end))
	core.track(target.InputEnded:Connect(function() n = n + 1 end))
end

local function newRow(page, h)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, h or ROW); row.BorderSizePixel = 0; row.BackgroundTransparency = 1
	local parent, order = slotIn(page, h or ROW)
	row.LayoutOrder = order; row.Parent = parent
	return row
end

local function rowLabel(row, text, rightPad, h, active)
	row:SetAttribute("n", string.lower(text))
	return label(row, { Text = text, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 7, 0, 0), Size = UDim2.new(1, -(7 + (rightPad or 8)), 0, h or ROW),
		TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Active = (active ~= false) })
end

local function addSection(page, text)
	local st = pageState[page]
	if st and st.newBox then st.newBox(text) end
end

local function addNote(page, text, h)
	local parent, order = slotIn(page, h or 22)
	local l = label(parent, { Text = text, Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, h or 22), LayoutOrder = order })
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 7); pad.PaddingRight = UDim.new(0, 6); pad.Parent = l
	l:SetAttribute("n", string.lower(text))
	return l
end

local function addToggle(page, text, key, help, onChange, subFn)
	local row = newRow(page)
	local hit = Instance.new("TextButton")
	hit.Size = UDim2.fromScale(1, 1); hit.BackgroundTransparency = 1; hit.Text = ""; hit.ZIndex = 1; hit.Parent = row
	local lab = rowLabel(row, text, subFn and 58 or 36, nil, false)
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(1, 0.5); pill.Position = UDim2.new(1, -7, 0.5, 0)
	pill.Size = UDim2.fromOffset(28, 14); pill.BorderSizePixel = 0; pill.ZIndex = 2; pill.Parent = row
	do local pc2 = Instance.new("UICorner"); pc2.CornerRadius = UDim.new(1, 0); pc2.Parent = pill end
	local pscale = Instance.new("UIScale"); pscale.Parent = pill
	local rscale = Instance.new("UIScale"); rscale.Parent = row
	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(10, 10); knob.BorderSizePixel = 0; knob.ZIndex = 3; knob.Parent = pill
	do local kc2 = Instance.new("UICorner"); kc2.CornerRadius = UDim.new(1, 0); kc2.Parent = knob end
	local function render()
		local on = Cfg[key]
		local pc, kp, kc, lc = on and T.acc or T.off, on and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5), on and T.bg or T.dim, on and T.text or T.dim
		if pill:GetAttribute("shown") then   -- the switch slides and fades
			tw(pill, 0.18, { BackgroundColor3 = pc }, Enum.EasingStyle.Quint)
			tw(knob, 0.2, { Position = kp, BackgroundColor3 = kc }, Enum.EasingStyle.Back)
			tw(lab, 0.18, { TextColor3 = lc }, Enum.EasingStyle.Quint)
		else
			pill.BackgroundColor3 = pc; knob.Position = kp; knob.BackgroundColor3 = kc; lab.TextColor3 = lc
			pill:SetAttribute("shown", true)
		end
	end
	render()
	renderers[#renderers + 1] = render
	local fired = false
	core.track(hit.InputBegan:Connect(function() fired = false end))
	core.track(hit.Activated:Connect(function()
		if fired then fired = false; return end
		Cfg[key] = not Cfg[key]
		pscale.Scale = 0.72; tw(pscale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)   -- the switch pops
		render(); saveCfg()
		if onChange then onChange(Cfg[key]) end
	end))
	core.track(hit.MouseButton1Down:Connect(function() tw(rscale, 0.08, { Scale = 0.985 }, Enum.EasingStyle.Quint) end))
	core.track(hit.MouseButton1Up:Connect(function() tw(rscale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end))
	core.track(hit.MouseLeave:Connect(function() tw(rscale, 0.15, { Scale = 1 }, Enum.EasingStyle.Quint) end))
	attachHold(hit, help, row, function() fired = true end)
	if subFn then   -- settings that belong to this toggle fold away under an arrow
		local arrow = Instance.new("TextButton")
		arrow.Size = UDim2.fromOffset(20, ROW); arrow.Position = UDim2.new(1, -52, 0, 0); arrow.BackgroundTransparency = 1
		arrow.Text = "v"; arrow.TextSize = 9; arrow.Font = Enum.Font.GothamBold; arrow.TextColor3 = T.dim; arrow.ZIndex = 4; arrow.Parent = row
		local subFrame = Instance.new("Frame")
		subFrame.Size = UDim2.new(1, 0, 0, 0); subFrame.AutomaticSize = Enum.AutomaticSize.Y; subFrame.BackgroundTransparency = 1
		subFrame.BorderSizePixel = 0; subFrame.Visible = false
		subFrame:SetAttribute("sub", true); subFrame:SetAttribute("open", false)
		local parent, order = slotIn(page, 0)
		subFrame.LayoutOrder = order; subFrame.Parent = parent
		local lay = Instance.new("UIListLayout"); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Padding = UDim.new(0, 1); lay.Parent = subFrame
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 9); pad.PaddingBottom = UDim.new(0, 3); pad.Parent = subFrame
		pageState[subFrame] = { isSub = true, frame = subFrame, n = 0 }
		subFn(subFrame)
		core.track(arrow.Activated:Connect(function()
			local on = not subFrame.Visible
			subFrame.Visible = on; subFrame:SetAttribute("open", on)
			arrow.Text = on and "^" or "v"
		end))
	end
	return row, render
end

local function addSlider(page, text, key, mn, mx, step, help, onChange, deferApply)
	local row = newRow(page, 28)
	local lab = rowLabel(row, text, 54, 14)
	local dec, s = 0, step
	while s < 1 and dec < 3 do s = s * 10; dec = dec + 1 end
	local fmt = "%." .. dec .. "f"
	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(42, 13); box.Position = UDim2.new(1, -48, 0, 1)
	box.BackgroundColor3 = T.off; box.BorderSizePixel = 0; box.ClearTextOnFocus = false
	box.TextSize = 9; box.Font = Enum.Font.GothamBold; box.ZIndex = 2; box.Parent = row
	paint(box, "TextColor3", "acc")
	local bar = Instance.new("Frame")
	bar.Position = UDim2.new(0, 7, 0, 20); bar.Size = UDim2.new(1, -14, 0, 4)
	bar.BackgroundColor3 = T.off; bar.BorderSizePixel = 0; bar.ZIndex = 2; bar.Parent = row
	do local bc2 = Instance.new("UICorner"); bc2.CornerRadius = UDim.new(1, 0); bc2.Parent = bar end
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0); fill.BorderSizePixel = 0; fill.ZIndex = 2; fill.Parent = bar
	paint(fill, "BackgroundColor3", "acc")
	do local fc2 = Instance.new("UICorner"); fc2.CornerRadius = UDim.new(1, 0); fc2.Parent = fill end
	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(11, 11); knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1); knob.BorderSizePixel = 0; knob.ZIndex = 3; knob.Parent = bar
	do local kc3 = Instance.new("UICorner"); kc3.CornerRadius = UDim.new(1, 0); kc3.Parent = knob end
	attachHold(lab, help, row)
	local function show()
		local v = Cfg[key]
		local f = math.clamp((v - mn) / (mx - mn), 0, 1)
		fill.Size = UDim2.new(f, 0, 1, 0); knob.Position = UDim2.new(f, 0, 0.5, 0)
		box.Text = string.format(fmt, v)
	end
	local function setV(v, fire)
		v = math.clamp(math.floor(v / step + 0.5) * step, mn, mx)
		Cfg[key] = v; show(); saveCfg()
		if onChange and (fire or not deferApply) then onChange(v) end
	end
	show()
	renderers[#renderers + 1] = show
	local dragging = false
	core.track(bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			-- while deferApply is set, the fraction is computed once per drag start (not every frame),
			-- so a slider that resizes its own container (like menu size) can't feed back into itself mid-drag
			local bx, bw = bar.AbsolutePosition.X, math.max(bar.AbsoluteSize.X, 1)
			local function upd(x)
				local f = math.clamp((x - bx) / bw, 0, 1)
				setV(mn + (mx - mn) * f, false)
			end
			upd(i.Position.X)
			activeDrag = upd
		end
	end))
	if deferApply then
		core.track(UIS.InputEnded:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				if onChange then onChange(Cfg[key]) end
			end
		end))
	end
	core.track(box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n then setV(n, true) else show() end
	end))
	return row
end

local function addDrop(page, text, key, options, help, onChange, asIndex)
	local row = newRow(page)
	local lab = rowLabel(row, text, 86)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(78, 15); btn.Position = UDim2.new(1, -84, 0.5, -7)
	btn.BackgroundColor3 = T.off; btn.BorderSizePixel = 0; btn.AutoButtonColor = false
	btn.TextSize = 8; btn.Font = Enum.Font.GothamBold; btn.ZIndex = 2; btn.TextTruncate = Enum.TextTruncate.AtEnd; btn.Parent = row
	paint(btn, "TextColor3", "acc")
	attachHold(lab, help, row)
	local function curIndex()
		if asIndex then return math.clamp(tonumber(Cfg[key]) or 1, 1, #options) end
		for i, o in ipairs(options) do if o == Cfg[key] then return i end end
		return 1
	end
	local function refresh() btn.Text = tostring(options[curIndex()]) .. "  v" end
	refresh()
	renderers[#renderers + 1] = refresh
	core.track(btn.Activated:Connect(function()
		openList(text, options, function(choice)
			if asIndex then
				for i, o in ipairs(options) do if o == choice then Cfg[key] = i end end
			else
				Cfg[key] = choice
			end
			refresh(); saveCfg()
			if onChange then onChange(Cfg[key]) end
		end)
	end))
	return row, refresh
end

local function addColor(page, text, key, help, onChange)
	local row = newRow(page)
	local lab = rowLabel(row, text, 40)
	local sw = Instance.new("TextButton")
	sw.Size = UDim2.fromOffset(24, 11); sw.Position = UDim2.new(1, -31, 0.5, -5)
	sw.BackgroundColor3 = C3(Cfg[key]); sw.BorderSizePixel = 0; sw.AutoButtonColor = false
	sw.Text = ""; sw.ZIndex = 2; sw.Parent = row
	attachHold(lab, help, row)
	core.track(sw.Activated:Connect(function()
		openColor(Cfg[key], function(hex)
			Cfg[key] = hex; sw.BackgroundColor3 = C3(hex); saveCfg()
			if onChange then onChange(hex) end
		end)
	end))
	return row
end

local function addButton(page, text, fn, col)
	local parent, order = slotIn(page, ROW + 2)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -10, 0, ROW); b.BorderSizePixel = 0; b.AutoButtonColor = false; b.LayoutOrder = order
	b.Text = text; b.TextSize = 9; b.Font = Enum.Font.GothamBold; b.TextColor3 = col or T.text; b.Parent = parent
	b.BackgroundColor3 = T.off
	b:SetAttribute("n", string.lower(text))
	local pad = Instance.new("UIPadding"); pad.Parent = b
	local bscale = Instance.new("UIScale"); bscale.Parent = b
	core.track(b.MouseButton1Down:Connect(function() tw(bscale, 0.08, { Scale = 0.96 }, Enum.EasingStyle.Quint) end))
	core.track(b.MouseButton1Up:Connect(function() tw(bscale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back) end))
	core.track(b.MouseLeave:Connect(function() tw(bscale, 0.15, { Scale = 1 }, Enum.EasingStyle.Quint) end))
	core.track(b.Activated:Connect(function()
		b.BackgroundColor3 = T.card
		task.delay(0.1, function() b.BackgroundColor3 = T.off end)
		fn(b)
	end))
	return b
end

local function addInput(page, text, key, placeholder, help, onChange, numeric, width)
	local row = newRow(page)
	local w = width or 78
	local lab = rowLabel(row, text, w + 10)
	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(w, 15); box.Position = UDim2.new(1, -(w + 6), 0.5, -7)
	box.BackgroundColor3 = T.off; box.BorderSizePixel = 0; box.ClearTextOnFocus = false
	box.PlaceholderText = placeholder or ""; box.PlaceholderColor3 = T.dim
	box.Text = tostring(Cfg[key] or ""); box.TextSize = 9; box.Font = Enum.Font.GothamBold; box.ZIndex = 2; box.Parent = row
	paint(box, "TextColor3", "acc")
	attachHold(lab, help, row)
	core.track(box.FocusLost:Connect(function()
		if numeric then
			local n = tonumber(box.Text)
			if n then Cfg[key] = n end
			box.Text = tostring(Cfg[key])
		else
			Cfg[key] = box.Text
		end
		saveCfg()
		if onChange then onChange(Cfg[key]) end
	end))
	return row, box
end

local function addKeybind(page, text, action)
	local row = newRow(page)
	rowLabel(row, text, 78)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(70, 15); btn.Position = UDim2.new(1, -76, 0.5, -7)
	btn.BackgroundColor3 = T.off; btn.BorderSizePixel = 0; btn.AutoButtonColor = false
	btn.TextSize = 9; btn.Font = Enum.Font.GothamBold; btn.ZIndex = 2; btn.Parent = row
	paint(btn, "TextColor3", "acc")
	local function refresh() btn.Text = tostring(Cfg.keys[action] or "None") end
	refresh()
	core.track(btn.Activated:Connect(function()
		if not isPC() then toast("can't edit this, you're not on pc", 2.2, Color3.fromRGB(255, 120, 120)); return end
		btn.Text = "press a key..."
		listening = function(kc)
			if kc == Enum.KeyCode.Escape then
				-- cancel
			elseif kc == Enum.KeyCode.Backspace then
				Cfg.keys[action] = "None"
			else
				Cfg.keys[action] = kc.Name
			end
			saveCfg(); refresh()
		end
	end))
	return row
end

------------------------------------------------------------------ songs (intro + previews)
local SONGS = {
	{ name = "Darkeye Default", mode = "url", url = "https://files.catbox.moe/qhpfe5.mp3", file = "DarkeyeIntro1.mp3", pos = 0, len = 0 },
	{ name = "Nameless",        mode = "id",  id = "rbxassetid://126107591945718", pos = 34, len = 0 },
	{ name = "Truth Yandere",   mode = "id",  id = "rbxassetid://107290461972054", pos = 0, len = 0 },
	{ name = "Custom ID",       mode = "custom", pos = 0, len = 0 },
}
local SONG_NAMES = {}
for i, s in ipairs(SONGS) do SONG_NAMES[i] = s.name end

local function songCut(i)
	local c = Cfg.songCuts[tostring(i)]
	if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2] or 0 end
	return SONGS[i].pos, SONGS[i].len
end

local playSong
do
local function resolveSong(i)
	local s = SONGS[i]
	if s.mode == "id" then return s.id end
	if s.mode == "custom" then
		local d = tostring(Cfg.songCustomId or ""):match("%d+")
		return d and ("rbxassetid://" .. d) or nil
	end
	if s.asset then return s.asset end
	local asset
	pcall(function()
		if isfile and getcustomasset and isfile(s.file) then asset = getcustomasset(s.file) end
	end)
	if not asset then
		local ok, data = pcall(function() return game:HttpGet(s.url) end)
		if ok and type(data) == "string" and #data > 1000 then
			pcall(function() writefile(s.file, data) end)
			pcall(function() asset = getcustomasset(s.file) end)
		end
	end
	s.asset = asset
	return asset
end

-- plays song i from its cut start for its cut length. returns a handle with :stop(fade)
playSong = function(m, i, vol)
	local sound = Instance.new("Sound")
	sound.Name = "DarkeyeSong"; sound.Volume = vol; sound.Looped = false; sound.Parent = SoundService
	local pos, len = songCut(i)
	local stopped = false
	m.launch(function()
		local asset = resolveSong(i)
		if not asset or stopped then return end
		sound.SoundId = asset
		local t = 0
		while not sound.IsLoaded and t < 1.5 and not stopped do task.wait(0.05); t = t + 0.05 end
		if stopped then return end
		sound.TimePosition = pos
		pcall(function() sound:Play() end)
		if len and len > 0 then
			task.wait(len)
			if not stopped then pcall(function() sound:Stop() end) end
		end
	end)
	return {
		sound = sound,
		stop = function(fade)
			stopped = true
			pcall(function() tw(sound, fade or 0.2, { Volume = 0 }) end)
			task.delay((fade or 0.2) + 0.05, function() pcall(function() sound:Stop(); sound:Destroy() end) end)
		end,
	}
end
end

------------------------------------------------------------------ terms of service

local function soften(root, r)   -- gives every control the same soft corners so the whole hub blends together
	r = r or 6
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("TextButton") or d:IsA("TextBox") or d:IsA("Frame")) and not d:FindFirstChildOfClass("UICorner") then
			local sz = d.Size
			if d.BackgroundTransparency < 1 and sz.Y.Scale == 0 and sz.Y.Offset >= 10 and sz.Y.Offset <= 64 and d.ClassName ~= "ScrollingFrame" then
				local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = d
			end
		end
	end
end

local Logo = {}   -- your darkeye logo (transparent image written next to the executor), falls back to a line-drawn crown
do
	local LOGO_URL = "https://files.catbox.moe/6wwqtn.jpg"   -- old jpg with a black square: only used if the built-in transparent logo can't be written
	local LOGO_B64 = (getgenv and getgenv().__DarkeyeLogoB64) or ""   -- the darkeye logo as a transparent png, built into the script
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local function b64decode(s)
		local lut = {}
		for i = 1, 64 do lut[string.byte(B64, i)] = i - 1 end
		local out, n, buf, bits = {}, 0, 0, 0
		for i = 1, #s do
			local v = lut[string.byte(s, i)]
			if v then
				buf = buf * 64 + v; bits = bits + 6
				if bits >= 8 then
					bits = bits - 8
					local pw = 2 ^ bits
					local byte = math.floor(buf / pw)
					buf = buf % pw
					n = n + 1; out[n] = string.char(byte)
				end
			end
		end
		return table.concat(out)
	end
	local logoAsset, logoFallback = nil, false
	local function embeddedLogo()
		if not (writefile and getcustomasset) then return nil end
		local ok, res = pcall(function()
			local name = "DarkeyeLogoV3.png"
			if not (isfile and isfile(name)) or #readfile(name) < 1000 then
				local data = (LOGO_B64:gsub("%s", ""))
				local bytes
				local f = (crypt and crypt.base64decode) or (crypt and crypt.base64 and (crypt.base64.decode or crypt.base64.Decode)) or base64_decode or (base64 and (base64.decode or base64.Decode))
				if f then local ok2, r = pcall(f, data); if ok2 and type(r) == "string" and #r > 1000 then bytes = r end end
				writefile(name, bytes or b64decode(data))
			end
			return getcustomasset(name)
		end)
		return ok and res or nil
	end
	local function logoImage()
		if logoAsset ~= nil then return logoAsset, logoFallback end
		logoAsset = embeddedLogo()
		if not logoAsset then logoAsset = urlAsset(LOGO_URL, "DarkeyeLogo.jpg") or false; logoFallback = true end
		return logoAsset, logoFallback
	end
	function Logo.new(parent, w, h, kind)
		local holder = Instance.new("Frame")
		holder.AnchorPoint = Vector2.new(0.5, 0.5); holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Size = UDim2.fromOffset(w, h); holder.BackgroundTransparency = 1; holder.Parent = parent
		local custom = tostring(Cfg.logoId or ""):match("%d+")
		if custom == "119498269551532" then custom = nil end   -- that old id has the black square baked in
		local ASPECT = 380 / 227
		local dw = math.min(w, h * ASPECT)
		local dh = dw / ASPECT
		local N = 24
		local strips = {}
		for i = 1, N do   -- the picture is cut into N vertical slices. each slice is squeezed and scaled on its own, so the whole thing really turns around the Y axis (near edge bigger, far edge smaller, mirrored on the back)
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0, 0.5); f.BackgroundColor3 = Color3.new(0, 0, 0); f.BackgroundTransparency = 1
			f.BorderSizePixel = 0; f.ClipsDescendants = true; f.Parent = holder
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1; im.BorderSizePixel = 0; im.ScaleType = Enum.ScaleType.Stretch; im.Parent = f
			strips[i] = { f = f, im = im }
		end
		local function setImage(a, fb)
			for _, s in ipairs(strips) do
				s.im.Image = a
				if fb then s.f.BackgroundTransparency = 0 end   -- only the old jpg needs a black backing
			end
		end
		if custom then
			setImage("rbxassetid://" .. custom)
			task.spawn(function()
				local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. custom) end)
				local d = ok and objs and objs[1]
				if d and (d:IsA("Decal") or d:IsA("Texture")) and d.Texture ~= "" and holder.Parent then setImage(d.Texture) end
			end)
		else
			task.spawn(function()
				local asset, fb = logoImage()
				if asset and holder.Parent then setImage(asset, fb) end
			end)
		end
		local obj = { frame = holder }
		function obj.step(angle)
			local c, sn = math.cos(angle), math.sin(angle)
			for i = 1, N do
				local u0, u1 = -1 + 2 * (i - 1) / N, -1 + 2 * i / N
				local p0, p1 = 1 / (1 - 0.22 * u0 * sn), 1 / (1 - 0.22 * u1 * sn)
				local x0, x1 = u0 * c * p0 * dw / 2, u1 * c * p1 * dw / 2
				local pm = (p0 + p1) / 2
				local wd = math.abs(x1 - x0)
				local s = strips[i]
				s.f.Position = UDim2.fromOffset(w / 2 + math.min(x0, x1), h / 2)
				s.f.Size = UDim2.fromOffset(wd + 0.8, dh * pm)
				s.im.Size = UDim2.fromOffset(math.max(wd * N, 1), dh * pm)
				s.im.Position = UDim2.fromOffset(-(i - 1) * wd, 0)
				local sh = 0.55 + 0.45 * math.clamp((pm - 0.8) / 0.4, 0, 1)
				s.im.ImageColor3 = Color3.new(sh, sh, sh)
			end
		end
		function obj.setAlpha(a3) for _, s in ipairs(strips) do s.im.ImageTransparency = 1 - a3 end end
		obj.step(0)
		return obj
	end
end

------------------------------------------------------------------ spinner (starts only after the intro is gone)
local function runSpinner(onDone)
	local g = core.gui("DarkeyeLoad", 999998)
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1); dim.BackgroundColor3 = Color3.new(1, 1, 1); dim.BackgroundTransparency = 1; dim.BorderSizePixel = 0; dim.Parent = g
	local dg = Instance.new("UIGradient")
	dg.Rotation = 90; dg.Color = ColorSequence.new(Color3.fromRGB(14, 14, 14), Color3.fromRGB(3, 3, 3)); dg.Parent = dim
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5); box.Position = UDim2.fromScale(0.5, 0.5); box.Size = UDim2.fromOffset(560, 230); box.BackgroundTransparency = 1; box.Parent = g

	-- left: welcome, your avatar, your display name, then the same client info the key screen used to show
	local avatar = Instance.new("ImageLabel")
	avatar.Position = UDim2.fromOffset(0, 16); avatar.Size = UDim2.fromOffset(64, 64); avatar.BackgroundColor3 = Color3.fromRGB(24, 24, 24); avatar.BorderSizePixel = 0; avatar.Parent = box
	do local ac = Instance.new("UICorner"); ac.CornerRadius = UDim.new(1, 0); ac.Parent = avatar end
	task.spawn(function()
		local ok, url = pcall(function() return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok and url then avatar.Image = url end
	end)
	label(box, { Text = "welcome back", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.fromRGB(145, 145, 145), TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(94, 20), Size = UDim2.fromOffset(190, 14) })
	label(box, { Text = LP.DisplayName, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(235, 235, 235), TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(94, 36), Size = UDim2.fromOffset(190, 20) })
	if LP.DisplayName ~= LP.Name then
		label(box, { Text = "@" .. LP.Name, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.fromRGB(135, 135, 135), TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(94, 58), Size = UDim2.fromOffset(190, 14) })
	end
	local info = label(box, { Text = "", Font = Enum.Font.Code, TextSize = 9, RichText = true, TextColor3 = Color3.fromRGB(130, 130, 130),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(0, 96), Size = UDim2.fromOffset(250, 110) })
	task.spawn(function()
		local exe = "unknown"
		pcall(function() if identifyexecutor then exe = (identifyexecutor()) end end)
		local gname = "unknown"
		pcall(function() gname = MarketplaceService:GetProductInfo(game.PlaceId).Name end)
		local lines = {
			"roblox client / " .. tostring(exe),
			"user: " .. LP.Name,
			"game: " .. tostring(gname),
			"game id: " .. tostring(game.GameId),
			"place id: " .. tostring(game.PlaceId),
		}
		info.Text = table.concat(lines, "\n")
	end)

	-- middle: the turning crown + progress bar
	local logo = Logo.new(box, 90, 46, "crown")
	logo.frame.Position = UDim2.fromOffset(280, 36)
	local barBg = Instance.new("Frame")
	barBg.Position = UDim2.fromOffset(190, 96); barBg.Size = UDim2.fromOffset(180, 5); barBg.BackgroundColor3 = Color3.fromRGB(32, 32, 32); barBg.BorderSizePixel = 0; barBg.Parent = box
	do local c1 = Instance.new("UICorner"); c1.CornerRadius = UDim.new(1, 0); c1.Parent = barBg end
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0); fill.BorderSizePixel = 0; fill.BackgroundColor3 = Color3.fromRGB(235, 235, 235); fill.Parent = barBg
	do local c2 = Instance.new("UICorner"); c2.CornerRadius = UDim.new(1, 0); c2.Parent = fill end
	local status = label(box, { Text = "starting up", Font = Enum.Font.Code, TextSize = 9, TextColor3 = Color3.fromRGB(135, 135, 135),
		Position = UDim2.fromOffset(190, 108), Size = UDim2.fromOffset(180, 14) })

	-- right: thanks for using darkeye, share it
	label(box, { Text = "thanks for using darkeye", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(235, 235, 235), TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -210, 0, 20), Size = UDim2.fromOffset(210, 20) })
	label(box, { Text = "share it if you can!", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(150, 150, 150), TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -210, 0, 42), Size = UDim2.fromOffset(210, 16) })

	local STEPS = { "starting up", "loading modules", "building the interface", "applying your settings", "almost there" }
	tw(dim, 0.3, { BackgroundTransparency = 0 })
	core.launch(function()
		local dur = math.clamp(Cfg.loadTime, 3, 12)
		local t0, prog = tick(), 0
		while hub.alive and tick() - t0 < dur do
			local f = (tick() - t0) / dur
			prog = math.max(prog, math.clamp(f + math.sin(f * 11) * 0.025, 0, 1))
			logo.step((tick() - t0) * 3.2)
			fill.Size = UDim2.new(prog, 0, 1, 0)
			status.Text = STEPS[math.clamp(math.floor(prog * #STEPS) + 1, 1, #STEPS)] .. "  " .. math.floor(prog * 100) .. "%"
			task.wait()
		end
		fill.Size = UDim2.new(1, 0, 1, 0)
		if not hub.alive then return end
		tw(dim, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.35)
		if not hub.alive then return end
		pcall(function() g:Destroy() end)
		onDone()
	end)
end
------------------------------------------------------------------ fps / ping / opt / time bar
local function buildBar()
	local m = newModule("bar")
	local g = m.gui("DarkeyeBar", 700)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(252, 20); f.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
	f.BackgroundTransparency = 0.1; f.BorderSizePixel = 0; f.Parent = g
	stroke(f, Color3.fromRGB(70, 70, 78), 1, 0)
	applyPos(f, "bar", UDim2.new(0.6, 0, 1, -32))

	local function seg(x, w, text, col)
		return label(f, { Text = text, TextSize = 9, TextColor3 = col or Color3.fromRGB(215, 220, 235),
			Position = UDim2.new(0, x, 0, 0), Size = UDim2.new(0, w, 1, 0) })
	end
	seg(4, 52, "DARKEYE", Color3.fromRGB(150, 155, 170))
	local fpsL = seg(58, 44, "fps 0")
	local pingL = seg(104, 54, "ping 0")
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(7, 7); dot.Position = UDim2.new(0, 164, 0, 6); dot.BorderSizePixel = 0
	dot.BackgroundColor3 = Color3.fromRGB(255, 70, 70); dot.Parent = f
	round(dot, 4)
	seg(174, 28, "opt")
	local timeL = seg(200, 52, "00:00")

	local acc, frames = 0, 0
	m.track(RunService.RenderStepped:Connect(function(dt) acc = acc + dt; frames = frames + 1 end))
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			local fps = math.floor(frames / math.max(acc, 0.001) + 0.5)
			acc, frames = 0, 0
			local ping = 0
			pcall(function() ping = math.floor(LP:GetNetworkPing() * 1000 + 0.5) end)
			fpsL.Text = "fps " .. fps
			fpsL.TextColor3 = fps < 30 and Color3.fromRGB(255, 90, 90) or (fps < 50 and Color3.fromRGB(255, 200, 70) or Color3.fromRGB(110, 255, 150))
			pingL.Text = "ping " .. ping
			dot.BackgroundColor3 = (Cfg.opt or Cfg.optExtreme) and Color3.fromRGB(70, 255, 120) or Color3.fromRGB(255, 70, 70)
			timeL.Text = os.date("%I:%M %p")
			f.Visible = Cfg.barOn
		end
	end)
	makeDraggable(m, f, f, "bar")
	return m
end

------------------------------------------------------------------ shared esp helpers
-- the lock also uses this: same name rules (names / usernames / both, falls back to the display name)
local function nameText(p)
	if Cfg.names and Cfg.usernames then return p.DisplayName .. " (@" .. p.Name .. ")" end
	if Cfg.usernames then return "@" .. p.Name end
	return p.DisplayName
end
local function espNameText(p)   -- ESP text only shows when names or usernames is on
	if not (Cfg.names or Cfg.usernames) then return "" end
	return nameText(p)
end
local function isTargeted(p) return Cfg.targets[tostring(p.UserId)] == true end
local function isWhitelisted(p) return Cfg.whitelist[tostring(p.UserId)] == true end
local function hexOf(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local function espRich(p, force)   -- name and username in their own colors (force = one colour for both, used for targets)
	local function br(c, k) if k == 1 then return c end return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1)) end
	local dn, un = p.DisplayName, p.Name
	local cs = Cfg.nameCase
	if cs == "UPPER" then dn, un = dn:upper(), un:upper() elseif cs == "lower" then dn, un = dn:lower(), un:lower() end
	local parts, plain = {}, {}
	if Cfg.names then
		parts[#parts + 1] = '<font color="' .. hexOf(force or br(C3(Cfg.nameColor), Cfg.nameBright)) .. '">' .. dn .. '</font>'
		plain[#plain + 1] = dn
	end
	if Cfg.usernames then
		local t = Cfg.names and ("(@" .. un .. ")") or ("@" .. un)
		parts[#parts + 1] = '<font color="' .. hexOf(force or br(C3(Cfg.userColor), Cfg.nameBright)) .. '">' .. t .. '</font>'
		plain[#plain + 1] = t
	end
	return table.concat(parts, " "), table.concat(plain, " ")
end

local function targetsActive()   -- true only while at least one targeted player is really in the server
	for uid in pairs(Cfg.targets) do
		if Players:GetPlayerByUserId(tonumber(uid) or 0) then return true end
	end
	return false
end

local function espAllowed(p)
	if isWhitelisted(p) then return not Cfg.hideWhitelisted end   -- hidden, or shown tagged "whitelisted"
	if targetsActive() and not isTargeted(p) and Cfg.hideOthersOnTarget then return false end
	return true
end
local RED_TARGET = Color3.fromRGB(255, 70, 70)
local WL_COLOR = Color3.fromRGB(110, 255, 150)
local function bright(c, k)
	if k == 1 then return c end
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local FONT_NAMES = { "Gotham", "GothamMedium", "GothamBold", "GothamBlack", "Code", "RobotoMono", "Arial", "SourceSans", "Fantasy", "Bangers", "SciFi", "Oswald", "Ubuntu", "FredokaOne" }
local function fontOf(n)
	local ok, f = pcall(function() return Enum.Font[n] end)
	return (ok and f) or Enum.Font.GothamMedium
end

local BONES = {}
BONES.R15 = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
BONES.R6 = {
	{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function setLine(f, ax, ay, bx, by, th)
	local dx, dy = bx - ax, by - ay
	f.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
	f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), th)
	f.Rotation = math.deg(math.atan2(dy, dx))
end

local function setCorners(frames, x, y, w, h, t, col)
	t = math.min(t, math.max(1, w / 4))
	local cw, ch = math.max(t, w * (Cfg.espCornerLen / 100)), math.max(t, h * (Cfg.espCornerLen / 100) * 0.72)
	local segs = {
		{ x, y, cw, t }, { x, y, t, ch },
		{ x + w - cw, y, cw, t }, { x + w - t, y, t, ch },
		{ x, y + h - t, cw, t }, { x, y + h - ch, t, ch },
		{ x + w - cw, y + h - t, cw, t }, { x + w - t, y + h - ch, t, ch },
	}
	for i, s in ipairs(segs) do
		local f = frames[i]
		f.Visible = true; f.BackgroundColor3 = col; f.BackgroundTransparency = Cfg.boxAlpha
		f.Position = UDim2.fromOffset(s[1], s[2]); f.Size = UDim2.fromOffset(s[3], s[4])
	end
end

-- health bar: red to green, on any side of the box
local function layoutHealth(bg, fill, x, y, w, h, ratio, pos, t, off, col)
	off = off or 0
	ratio = math.clamp(ratio, 0, 1)
	bg.Visible = true; fill.Visible = true
	fill.BackgroundColor3 = col or C3(Cfg.hpColLow):Lerp(C3(Cfg.hpColHigh), ratio)
	if pos == "Top" or pos == "Bottom" then
		local by = (pos == "Top") and (y - 3 - t - off) or (y + h + 3 + off)
		bg.Position = UDim2.fromOffset(x, by); bg.Size = UDim2.fromOffset(w, t)
		fill.Position = UDim2.fromOffset(x, by); fill.Size = UDim2.fromOffset(math.max(w * ratio, 0), t)
	else
		local bx = (pos == "Right") and (x + w + 3 + off) or (x - 3 - t - off)
		bg.Position = UDim2.fromOffset(bx, y); bg.Size = UDim2.fromOffset(t, h)
		fill.Position = UDim2.fromOffset(bx, y + h * (1 - ratio)); fill.Size = UDim2.fromOffset(t, math.max(h * ratio, 0))
	end
end

local EspBar = {
	col = Color3.fromRGB(70, 150, 255),
	armor = function(ch)
		local be = ch and ch:FindFirstChild("BodyEffects")
		local a = be and be:FindFirstChild("Armor")
		return a and type(a.Value) == "number" and a.Value or nil
	end,
}

------------------------------------------------------------------ visuals module
local function buildEsp()
	local m = newModule("esp")
	local g = m.gui("DarkeyeESP", 5)
	local objs = {}

	local function mkFrame(col)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = col or Color3.new(1, 1, 1); f.BorderSizePixel = 0; f.Visible = false; f.Parent = g
		return f
	end

	local function makeFor(p)
		if p == LP or objs[p] then return end
		local o = { corners = {}, skel = {} }
		o.box = mkFrame(); o.box.BackgroundTransparency = 1
		o.boxStroke = stroke(o.box, Color3.new(1, 1, 1), 1, 0)
		o.glow = mkFrame(); o.glow.ZIndex = 0; o.glow.BackgroundTransparency = 1
		do local gc = Instance.new("UICorner"); gc.CornerRadius = UDim.new(0, 6); gc.Parent = o.glow end
		for i = 1, 8 do o.corners[i] = mkFrame() end
		o.name = label(g, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(260, 12), TextSize = 11,
			Font = Enum.Font.GothamMedium, TextStrokeTransparency = 0.35, Visible = false, ZIndex = 4 })
		o.info = label(g, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(200, 11), TextSize = 9,
			Font = Enum.Font.Gotham, TextStrokeTransparency = 0.4, Visible = false, ZIndex = 4 })
		o.hbBg = mkFrame(Color3.fromRGB(35, 35, 38))
		o.hb = mkFrame(Color3.fromRGB(50, 255, 80))
		o.abBg = mkFrame(Color3.fromRGB(35, 35, 38))
		o.ab = mkFrame(EspBar.col)
		o.hpText = label(g, { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(40, 10), TextSize = 8,
			Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 4 })
		o.tracer = mkFrame(); o.tracer.AnchorPoint = Vector2.new(0.5, 0.5)
		o.oov1 = mkFrame(); o.oov1.AnchorPoint = Vector2.new(0.5, 0.5)
		o.oov2 = mkFrame(); o.oov2.AnchorPoint = Vector2.new(0.5, 0.5)
		o.cube = {}
		o.fill = mkFrame()
		o.headDot = mkFrame(); round(o.headDot, 99); o.headDot.AnchorPoint = Vector2.new(0.5, 0.5)
		o.look = mkFrame(); o.look.AnchorPoint = Vector2.new(0.5, 0.5)
		objs[p] = o
	end
	local function killTrail(o)
		for _, k in ipairs({ "trail", "a0", "a1", "pe" }) do
			if o[k] then pcall(function() o[k]:Destroy() end); o[k] = nil end
		end
	end
	local function drop(p)
		local o = objs[p]
		if not o then return end
		killTrail(o)
		for _, v in pairs(o) do
			if typeof(v) == "Instance" then pcall(function() v:Destroy() end) end
		end
		for _, v in ipairs(o.corners) do pcall(function() v:Destroy() end) end
		for _, v in ipairs(o.skel) do pcall(function() v:Destroy() end) end
		for _, v in ipairs(o.cube or {}) do pcall(function() v:Destroy() end) end
		objs[p] = nil
	end
	local function hideAll(o)
		o.box.Visible = false; o.glow.Visible = false; o.name.Visible = false; o.info.Visible = false
		o.hbBg.Visible = false; o.hb.Visible = false; o.abBg.Visible = false; o.ab.Visible = false; o.tracer.Visible = false
		o.oov1.Visible = false; o.oov2.Visible = false
		for _, c in ipairs(o.corners) do c.Visible = false end
		for _, s in ipairs(o.skel) do s.Visible = false end
		for _, c in ipairs(o.cube) do c.Visible = false end
		o.fill.Visible = false; o.headDot.Visible = false; o.look.Visible = false
	end

	local CUBE_EDGES = { { 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 }, { 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
	local function hideCube(o) for _, c in ipairs(o.cube) do c.Visible = false end end
	local function drawCube(o, hrp, cam, col, th)   -- a real 3D box around the player
		local cf = hrp.CFrame
		local pts, idx = {}, 0
		for xi = -1, 1, 2 do
			for yi = -1, 1, 2 do
				for zi = -1, 1, 2 do
					idx = idx + 1
					pts[idx] = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(xi * 1.6, yi * 3, zi * 1.1)))
				end
			end
		end
		for i, e in ipairs(CUBE_EDGES) do
			local line = o.cube[i]
			if not line then line = mkFrame(); line.AnchorPoint = Vector2.new(0.5, 0.5); o.cube[i] = line end
			local a, b = pts[e[1]], pts[e[2]]
			if a.Z > 0 and b.Z > 0 then
				line.Visible = true; line.BackgroundColor3 = col; line.BackgroundTransparency = Cfg.boxAlpha
				setLine(line, a.X, a.Y, b.X, b.Y, th)
			else
				line.Visible = false
			end
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do makeFor(p) end
	m.track(Players.PlayerAdded:Connect(makeFor))
	m.track(Players.PlayerRemoving:Connect(drop))
	m.launch(function()   -- keeps every player covered, even if an event was missed
		while m.alive do
			task.wait(1)
			for _, p in ipairs(Players:GetPlayers()) do makeFor(p) end
		end
	end)

	local wireFolder = Instance.new("Folder")
	wireFolder.Parent = g

	local function updChams(o, char, on, t)
		if on and char then
			if not o.hl then
				o.hl = Instance.new("Highlight")
				o.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				o.hl.Parent = g
			end
			local fillT = Cfg.meshFill and Cfg.chamsFillT or 1
			local fillC = C3(Cfg.chamsFill)
			local sh = Cfg.chamsShader
			if sh == "Pulse" then
				fillT = math.clamp(fillT + math.sin(t * 3) * 0.25, 0, 1)
			elseif sh == "Rainbow" then
				fillC = Color3.fromHSV((t * 0.3) % 1, 0.8, 1)
			elseif sh == "Glow" then
				fillT = math.clamp(fillT * 0.5, 0, 1)
			end
			o.hl.Adornee = char
			o.hl.FillColor = fillC; o.hl.OutlineColor = (sh == "Rainbow") and fillC or C3(Cfg.chamsOutline)
			o.hl.FillTransparency = fillT; o.hl.OutlineTransparency = 0
			o.hl.Enabled = true
		elseif o.hl then
			o.hl.Enabled = false
		end
	end

	-- short smooth trail behind players (a real Trail object on their root part, only you see it)
	local function updTrail(o, hrp, on)
		if on and hrp then
			if not o.trail or o.trail.Parent ~= hrp then
				killTrail(o)
				o.a0 = Instance.new("Attachment"); o.a0.Parent = hrp
				o.a1 = Instance.new("Attachment"); o.a1.Parent = hrp
				o.trail = Instance.new("Trail")
				o.trail.Attachment0 = o.a0; o.trail.Attachment1 = o.a1
				o.trail.FaceCamera = true; o.trail.LightEmission = 0.4; o.trail.MinLength = 0.05
				o.trail.Parent = hrp
			end
			local th = Cfg.trailThick
			o.a0.Position = Vector3.new(0, th / 2 - 1.2, 0); o.a1.Position = Vector3.new(0, -th / 2 - 1.2, 0)
			o.trail.Lifetime = Cfg.trailFade
			o.trail.Color = ColorSequence.new(C3(Cfg.trailColor))
			o.trail.Transparency = NumberSequence.new(0.1, 1)
			o.trail.WidthScale = NumberSequence.new(1, 0.2)
			o.trail.Enabled = true
			if Cfg.trailParticles then   -- little glowing sparks that drift off the trail while they move
				if not o.pe or o.pe.Parent ~= hrp then
					if o.pe then pcall(function() o.pe:Destroy() end) end
					o.pe = Instance.new("ParticleEmitter")
					o.pe.Rate = 26; o.pe.Lifetime = NumberRange.new(0.4, 0.9); o.pe.Speed = NumberRange.new(0.5, 2.5)
					o.pe.SpreadAngle = Vector2.new(180, 180); o.pe.LightEmission = 1; o.pe.Drag = 2
					o.pe.Size = NumberSequence.new(0.28, 0); o.pe.Transparency = NumberSequence.new(0.15, 1)
					o.pe.Parent = hrp
				end
				o.pe.Color = ColorSequence.new(C3(Cfg.trailColor))
				o.pe.Enabled = hrp.AssemblyLinearVelocity.Magnitude > 2
			elseif o.pe then
				o.pe.Enabled = false
			end
		else
			if o.trail then o.trail.Enabled = false end
			if o.pe then o.pe.Enabled = false end
		end
	end

	local function declutter(list)
		table.sort(list, function(a, b) return a.dist < b.dist end)
		local placed = {}
		for _, e in ipairs(list) do
			local w = #(e.plain or e.text) * e.size * 0.56 + 6
			local h = e.size + 3
			local cy = e.y - h / 2
			local shifts, hit = 0, true
			while hit and shifts < 6 do
				hit = false
				for _, r in ipairs(placed) do
					if math.abs(e.x - r.x) < (w + r.w) / 2 and math.abs(cy - r.y) < (h + r.h) / 2 then
						hit = true; cy = r.y - (r.h + h) / 2 - 1; shifts = shifts + 1
						break
					end
				end
			end
			if hit then
				e.o.name.Visible = false
			else
				e.o.name.Visible = true; e.o.name.Text = e.text; e.o.name.TextSize = e.size
				e.o.name.TextTransparency = math.clamp(e.fade + Cfg.nameAlpha, 0, 1)
				e.o.name.Position = UDim2.fromOffset(e.x, cy + h / 2)
				placed[#placed + 1] = { x = e.x, y = cy, w = w, h = h }
			end
		end
	end

	local espFrame, espErr = 0, nil
	local function espStep()
		espFrame = espFrame + 1
		if Cfg.perfMode and espFrame % 2 == 0 then return end   -- smooth mode: every other frame
		if DeviceMode == "Mobile" and espFrame % 2 ~= 0 then return end   -- phones: esp always updates at half rate, smooth mode or not
		local cam = CAM()
		if not cam then return end
		local vp = cam.ViewportSize
		local root = myRoot()
		local myPos = root and root.Position or cam.CFrame.Position
		local any = Cfg.esp or Cfg.names or Cfg.usernames or Cfg.espDist or Cfg.espTool or Cfg.health
			or Cfg.tracers or Cfg.skeleton or Cfg.chams or Cfg.trail or Cfg.oov
		local labels = {}
		local t = tick()

		for p, o in pairs(objs) do
			local char = p.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local valid = any and hum ~= nil and hrp ~= nil and hum.Health > 0 and espAllowed(p)
			local dist = 0
			if valid then
				dist = (hrp.Position - myPos).Magnitude
				if dist > Cfg.espRenderDist then valid = false end
			end
			updChams(o, char, false, t)
			updTrail(o, hrp, false)

			local top, bot, onScreen = nil, nil, false
			if valid then
				top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0))
				bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.5, 0))
				onScreen = top.Z > 0 and bot.Z > 0 and top.X > -50 and top.X < vp.X + 50 and top.Y > -50 and top.Y < vp.Y + 50
			end

			if not valid then
				hideAll(o)
			elseif not onScreen then
				hideAll(o)
				if Cfg.oov then   -- arrow at the edge pointing to players you can't see
					local rel = cam.CFrame:PointToObjectSpace(hrp.Position)
					local dir = Vector2.new(rel.X, -rel.Y)
					if dir.Magnitude < 0.001 then dir = Vector2.new(0, 1) end
					dir = dir.Unit
					local r = math.max(math.min(vp.X, vp.Y) / 2 - Cfg.oovOffset, 40)
					local tip = Vector2.new(vp.X / 2 + dir.X * r, vp.Y / 2 + dir.Y * r)
					local s = Cfg.oovSize
					local base = tip - dir * s
					local perp = Vector2.new(-dir.Y, dir.X)
					local a, b = base + perp * (s * 0.6), base - perp * (s * 0.6)
					local col = isTargeted(p) and RED_TARGET or C3(Cfg.oovColor)
					o.oov1.Visible = true; o.oov2.Visible = true
					o.oov1.BackgroundColor3 = col; o.oov2.BackgroundColor3 = col
					setLine(o.oov1, tip.X, tip.Y, a.X, a.Y, 2); setLine(o.oov2, tip.X, tip.Y, b.X, b.Y, 2)
				end
			else
				o.oov1.Visible = false; o.oov2.Visible = false
				local h = math.max(math.abs(bot.Y - top.Y), 4)
				local w = h * 0.55
				local cx = (top.X + bot.X) / 2
				local x, y = cx - w / 2, top.Y
				local targeted = isTargeted(p)
				local wl = isWhitelisted(p)

				local bcol = wl and WL_COLOR or (targeted and RED_TARGET or bright(C3(Cfg.espColor), Cfg.boxBright))
				if Cfg.esp and Cfg.espGlow then   -- a soft pulsing glow sitting behind the box, like the sloshing outline on buttons
					local pad = 6
					o.glow.Position = UDim2.fromOffset(x - pad, y - pad); o.glow.Size = UDim2.fromOffset(w + pad * 2, h + pad * 2)
					o.glow.BackgroundColor3 = C3(Cfg.espGlowColor)
					o.glow.BackgroundTransparency = 0.6 + 0.3 * math.sin(tick() * Cfg.espGlowSpeed + (p.UserId % 10))
					o.glow.Visible = true
				else
					o.glow.Visible = false
				end
				if Cfg.esp then
					local bt = Cfg.espBoxType
					if bt == "Corner" then
						o.box.Visible = false
						setCorners(o.corners, x, y, w, h, Cfg.espThick, bcol)
						hideCube(o)
					elseif bt == "Cube" then
						o.box.Visible = false
						for _, c in ipairs(o.corners) do c.Visible = false end
						drawCube(o, hrp, cam, bcol, Cfg.espThick)
					else   -- Full / Filled
						for _, c in ipairs(o.corners) do c.Visible = false end
						hideCube(o)
						o.box.Visible = (bt ~= "Filled")
						o.box.Position = UDim2.fromOffset(x, y); o.box.Size = UDim2.fromOffset(w, h)
						o.boxStroke.Color = bcol; o.boxStroke.Thickness = Cfg.espThick; o.boxStroke.Transparency = Cfg.boxAlpha
					end
				else
					o.box.Visible = false
					for _, c in ipairs(o.corners) do c.Visible = false end
					hideCube(o)
					o.glow.Visible = false
				end
				if Cfg.esp and (Cfg.espFill or Cfg.espBoxType == "Filled") then
					o.fill.Visible = true
					o.fill.Position = UDim2.fromOffset(x, y); o.fill.Size = UDim2.fromOffset(w, h)
					o.fill.BackgroundColor3 = wl and WL_COLOR or (targeted and RED_TARGET or C3(Cfg.espFillColor))
					o.fill.BackgroundTransparency = Cfg.espFillT
				else
					o.fill.Visible = false
				end

				local text, plain
				if wl then
					text = "whitelisted"; plain = text
				else
					text, plain = espRich(p, targeted and RED_TARGET or nil)
					if targeted then text = '<font color="#FF5050">TARGET</font>  ' .. text; plain = "TARGET  " .. plain end
				end
				if text ~= "" then
					local scale = math.clamp(90 / math.max(dist, 1), 0.6, 1)
					labels[#labels + 1] = {
						o = o, text = text, plain = plain, x = cx, y = y - 2 - ((Cfg.health and Cfg.espHealthPos == "Top") and (Cfg.espHealthThick + 3) or 0),
						dist = dist, size = math.max(7, math.floor(Cfg.espTextSize * scale)),
						fade = math.clamp((dist - 300) / 900, 0, 0.6),
					}
					o.name.TextColor3 = wl and WL_COLOR or (targeted and RED_TARGET or bright(C3(Cfg.nameColor), Cfg.nameBright))
					o.name.RichText = true; o.name.Font = fontOf(Cfg.nameFont); o.name.TextStrokeTransparency = Cfg.nameOutline and 0.35 or 1
				else
					o.name.Visible = false
				end

				local parts = {}
				if Cfg.espDist then parts[#parts + 1] = math.floor(dist) .. " studs" end
				if Cfg.espTool then
					local tool = char:FindFirstChildOfClass("Tool")
					if tool then parts[#parts + 1] = tool.Name end
				end
				if #parts > 0 then
					o.info.Visible = true; o.info.Text = table.concat(parts, "  |  ")
					o.info.TextColor3 = C3(Cfg.infoColor); o.info.TextSize = Cfg.infoSize
					o.info.Position = UDim2.fromOffset(cx, y + h + 1 + ((Cfg.health and Cfg.espHealthPos == "Bottom") and (Cfg.espHealthThick + 3) or 0))
				else
					o.info.Visible = false
				end

				if Cfg.health then
					local mh = hum.MaxHealth
					if mh ~= mh or mh <= 0 then mh = 100 end
					local hp = hum.Health
					if hp ~= hp then hp = 0 end
					local showH, showA = Cfg.barMode ~= "Armor", Cfg.barMode ~= "Health"
					local showBars, showText = Cfg.barStyle ~= "Text", Cfg.barStyle ~= "Bars"
					local av = showA and EspBar.armor(hum.Parent) or nil
					if showH and showBars then
						layoutHealth(o.hbBg, o.hb, x, y, w, h, hp / mh, Cfg.espHealthPos, Cfg.espHealthThick)
					else
						o.hbBg.Visible = false; o.hb.Visible = false
					end
					if av and showBars then
						layoutHealth(o.abBg, o.ab, x, y, w, h, av / 100, Cfg.espHealthPos, Cfg.espHealthThick, (showH and showBars) and (Cfg.espHealthThick + 2) or 0, EspBar.col)
					else
						o.abBg.Visible = false; o.ab.Visible = false
					end
					if showText then   -- the numbers as plain text, next to the box, instead of (or alongside) the bars
						local bits = {}
						if showH then bits[#bits + 1] = math.floor(hp) .. "hp" end
						if av then bits[#bits + 1] = math.floor(av) .. "ar" end
						if #bits > 0 then
							o.hpText.Visible = true; o.hpText.Text = table.concat(bits, " ")
							o.hpText.TextColor3 = showH and C3(Cfg.hpColHigh):Lerp(C3(Cfg.hpColLow), 1 - hp / mh) or EspBar.col
							local tx = (Cfg.espHealthPos == "Right") and (x + w + (showBars and 7 or 3)) or (x - (showBars and 44 or 40))
							o.hpText.Position = UDim2.fromOffset(tx, y + h / 2)
						else
							o.hpText.Visible = false
						end
					else
						o.hpText.Visible = false
					end
				else
					o.hbBg.Visible = false; o.hb.Visible = false; o.abBg.Visible = false; o.ab.Visible = false; o.hpText.Visible = false
				end

				if Cfg.tracers or targeted then   -- a target always gets a red tracer
					local sx, sy = vp.X / 2, vp.Y
					if Cfg.tracerOrigin == "Center" then sy = vp.Y / 2 elseif Cfg.tracerOrigin == "Top" then sy = 0 end
					o.tracer.Visible = true
					o.tracer.BackgroundColor3 = targeted and RED_TARGET or C3(Cfg.tracerColor)
					o.tracer.BackgroundTransparency = Cfg.tracerAlpha
					setLine(o.tracer, sx, sy, cx, y + h, Cfg.tracerThick)
				else
					o.tracer.Visible = false
				end

				if Cfg.skeleton then
					local bones = char:FindFirstChild("UpperTorso") and BONES.R15 or BONES.R6
					local scol = C3(Cfg.skelColor)
					for i, b in ipairs(bones) do
						local a, c = char:FindFirstChild(b[1]), char:FindFirstChild(b[2])
						local line = o.skel[i]
						if not line then
							line = mkFrame(); line.AnchorPoint = Vector2.new(0.5, 0.5); o.skel[i] = line
						end
						if a and c then
							local pa, pb = cam:WorldToViewportPoint(a.Position), cam:WorldToViewportPoint(c.Position)
							if pa.Z > 0 and pb.Z > 0 then
								line.Visible = true; line.BackgroundColor3 = scol
								setLine(line, pa.X, pa.Y, pb.X, pb.Y, 1)
							else
								line.Visible = false
							end
						else
							line.Visible = false
						end
					end
				else
					for _, s in ipairs(o.skel) do s.Visible = false end
				end

				local headPart = (Cfg.headDot or Cfg.lookLine) and char:FindFirstChild("Head")
				if Cfg.headDot and headPart then
					local hs = cam:WorldToViewportPoint(headPart.Position)
					if hs.Z > 0 then
						local r = math.max(3, h * 0.07) * Cfg.headDotSize
						local shape = Cfg.headDotShape
						local dot = o.headDot
						local cr = dot:FindFirstChildOfClass("UICorner")
						if cr then cr.CornerRadius = (shape == "Square") and UDim.new(0, 0) or UDim.new(0, 99) end
						local st = dot:FindFirstChildOfClass("UIStroke")
						local col = C3(Cfg.headDotColor)
						dot.Visible = true
						dot.Position = UDim2.fromOffset(hs.X, hs.Y); dot.Size = UDim2.fromOffset(r * 2, r * 2)
						if shape == "Ring" then
							dot.BackgroundTransparency = 1
							if not st then st = stroke(dot, col, Cfg.headDotThick, 0) end
							st.Transparency = 0; st.Color = col; st.Thickness = Cfg.headDotThick
						else
							dot.BackgroundTransparency = 0; dot.BackgroundColor3 = col
							if st then st.Transparency = 1 end
						end
					else
						o.headDot.Visible = false
					end
				else
					o.headDot.Visible = false
				end
				if Cfg.lookLine and headPart then   -- aim viewer: where they are really aiming (their camera / mouse), ending on what it hits
					local dir
					local be = char:FindFirstChild("BodyEffects")
					local mp = be and be:FindFirstChild("MousePos")
					local mpv = mp and mp:IsA("ValueBase") and mp.Value
					if typeof(mpv) == "Vector3" then
						local d = mpv - headPart.Position
						if d.Magnitude > 0.5 then dir = d.Unit end
					end
					local holding = char:FindFirstChildOfClass("Tool")
					if not dir then
						if Cfg.lookSource == "Gun" and holding and holding:FindFirstChild("Handle") then dir = holding.Handle.CFrame.LookVector end
						if not dir then dir = headPart.CFrame.LookVector end
					end
					if Cfg.lookSource == "Gun" and not holding then dir = nil end
					if dir then
						if Cfg.lookFlip then dir = -dir end
						local origin = headPart.Position
						local tNow = tick()
						if tNow - (o.lookT or 0) > 0.07 or not o.lookEnd then   -- the aim viewer's raycast runs ~14x a second, not every frame
							o.lookT = tNow
							local rp = RaycastParams.new()
							rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { char }
							local res = workspace:Raycast(origin, dir * Cfg.lookLen, rp)
							o.lookEnd = res and res.Position or (origin + dir * Cfg.lookLen)
						end
						local endPos = o.lookEnd
						local a0 = cam:WorldToViewportPoint(origin)
						local a1 = cam:WorldToViewportPoint(endPos)
						if a0.Z > 0 and a1.Z > 0 then
							o.look.Visible = true; o.look.BackgroundColor3 = C3(Cfg.lookLineColor)
							setLine(o.look, a0.X, a0.Y, a1.X, a1.Y, Cfg.lookThick)
						else
							o.look.Visible = false
						end
					else
						o.look.Visible = false
					end
				else
					o.look.Visible = false
				end
			end
		end
		declutter(labels)
	end
	m.track(RunService.RenderStepped:Connect(function()
		local ok, err = pcall(espStep)
		if not ok and err ~= espErr then espErr = err; warn("[DARKEYE] esp: " .. tostring(err)) end
	end))

	-- local-only cosmetics
	local korbOrig, headOrig = {}, {}
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			local c = LP.Character
			if c then
				for _, n in ipairs({ "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }) do
					local p = c:FindFirstChild(n)
					if p and p:IsA("BasePart") then
						if Cfg.korblox then
							if korbOrig[p] == nil then korbOrig[p] = p.Transparency end
							p.Transparency = 1
						elseif korbOrig[p] ~= nil then
							p.Transparency = korbOrig[p]; korbOrig[p] = nil
						end
					end
				end
				local head = c:FindFirstChild("Head")
				if head and head:IsA("BasePart") then
					local face = head:FindFirstChildOfClass("Decal")
					if Cfg.headless then
						if headOrig[head] == nil then headOrig[head] = head.Transparency end
						head.Transparency = 1
						if face then
							if headOrig[face] == nil then headOrig[face] = face.Transparency end
							face.Transparency = 1
						end
					else
						if headOrig[head] ~= nil then head.Transparency = headOrig[head]; headOrig[head] = nil end
						if face and headOrig[face] ~= nil then face.Transparency = headOrig[face]; headOrig[face] = nil end
					end
				end
			end
		end
	end)
	m.onStop = function()
		for p, v in pairs(korbOrig) do pcall(function() p.Transparency = v end) end
		for p, v in pairs(headOrig) do pcall(function() p.Transparency = v end) end
		for p in pairs(objs) do drop(p) end
	end
	return m
end

------------------------------------------------------------------ esp preview (your own character, updates live, drag to rotate)
local previewGui = nil
local PreviewHost = nil
local PreviewFx = {}   -- trail and test effects inside the preview window   -- set by the hub window so the preview can dock beside it
local function closePreview()
	if previewGui then pcall(function() previewGui:Destroy() end); previewGui = nil end
end

local function openPreview(onlyOpen)
	if previewGui and previewGui.Parent then
		if not onlyOpen then closePreview() end
		return
	end
	local char = LP.Character
	if not char then toast("no character yet", 2); return end
	local ok, cl = pcall(function()
		local old = char.Archivable
		char.Archivable = true
		local c = char:Clone()
		char.Archivable = old
		return c
	end)
	if not ok or not cl then toast("couldn't clone your character", 2); return end
	for _, d in ipairs(cl:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then pcall(function() d:Destroy() end) end
	end

	local host = nil
	local g = host and host.win or core.gui("DarkeyePreview", 850)
	local W, H = 170, 212
	local win = Instance.new("Frame")
	win.Size = UDim2.fromOffset(184, 262)
	win.BorderSizePixel = 0; win.Active = true; win.Parent = g
	previewGui = host and win or g
	if host then
		win.Position = UDim2.fromOffset(host.w + 6, 0)   -- sits right beside the menu and moves with it
		host.shift()
	else
		applyPos(win, "preview", UDim2.new(1, -226, 0, 70))
	end
	paint(win, "BackgroundColor3", "bg"); stroke(win, T.line, 1, 0)
	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(1, 0, 0, 22); hdr.BackgroundTransparency = 1; hdr.Active = true; hdr.Parent = win
	label(hdr, { Text = "ESP PREVIEW", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -76, 1, 0) })
	local testB = Instance.new("TextButton")
	testB.Size = UDim2.fromOffset(38, 16); testB.Position = UDim2.new(1, -66, 0, 3)
	testB.BackgroundColor3 = T.off; testB.BorderSizePixel = 0; testB.AutoButtonColor = false
	testB.Text = "TEST"; testB.TextSize = 8; testB.Font = Enum.Font.GothamBold; testB.TextColor3 = T.text; testB.Parent = win
	testB.Activated:Connect(function() Hits.test(); if PreviewFx.run then PreviewFx.run() end end)
	local x = Instance.new("TextButton")
	x.Size = UDim2.fromOffset(22, 20); x.Position = UDim2.new(1, -24, 0, 1); x.BackgroundTransparency = 1
	x.Text = "x"; x.TextSize = 12; x.Font = Enum.Font.GothamBold; x.TextColor3 = T.dim; x.Parent = win
	x.Activated:Connect(closePreview)
	makeDraggable(core, win, hdr, "preview", nil)

	local vf = Instance.new("ViewportFrame")
	vf.Position = UDim2.new(0, 6, 0, 24); vf.Size = UDim2.fromOffset(W, H)
	vf.BackgroundColor3 = Color3.fromRGB(14, 14, 17); vf.BorderSizePixel = 0; vf.Parent = win
	local cam = Instance.new("Camera")
	cam.FieldOfView = 50; cam.CFrame = CFrame.lookAt(Vector3.new(0, 5.5, 12), Vector3.new(0, 5, 0)); cam.Parent = vf
	vf.CurrentCamera = cam
	local angle = math.pi   -- faces the camera, stays still (drag to turn it)
	local origColor, curChar, lastSigText = {}, nil, nil
	local poseMap = {}
	local function pose() pcall(function() cl:PivotTo(CFrame.new(0, 5, 0) * CFrame.Angles(0, angle, 0)) end) end
	local function setupClone(c)
		if cl and cl ~= c then pcall(function() cl:Destroy() end) end
		cl = c
		for _, d in ipairs(cl:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then pcall(function() d:Destroy() end) end
		end
		cl.Parent = vf
		local r = cl:FindFirstChild("HumanoidRootPart")
		if r then r.Anchored = true; r.Transparency = 1 end
		origColor = {}
		poseMap = {}
		local src = LP.Character
		for _, d in ipairs(cl:GetDescendants()) do
			if d:IsA("BasePart") and d ~= r then
				origColor[d] = { d.Color, d.Material, d.Transparency }
				if src then   -- find the matching part on your real character so its animation can be copied
					local path, cur = {}, d
					while cur and cur ~= cl do table.insert(path, 1, cur.Name); cur = cur.Parent end
					local o = src
					for _, n in ipairs(path) do o = o and o:FindFirstChild(n) end
					if o and o:IsA("BasePart") then poseMap[d] = o end
				end
			end
		end
	end
	setupClone(cl)
	local function syncClone()   -- re-clones when you equip / unequip a tool, change accessories or respawn
		local c = LP.Character
		if not c then return end
		local list = {}
		for _, ch in ipairs(c:GetChildren()) do
			if ch:IsA("Tool") or ch:IsA("Accessory") or ch:IsA("Shirt") or ch:IsA("Pants") then list[#list + 1] = ch.ClassName .. ch.Name end
		end
		table.sort(list)
		local sig = table.concat(list, "|")
		if c ~= curChar or sig ~= lastSigText then
			curChar, lastSigText = c, sig
			local okc, nc = pcall(function()
				local old = c.Archivable
				c.Archivable = true
				local x = c:Clone()
				c.Archivable = old
				return x
			end)
			if okc and nc then setupClone(nc) end
		end
	end

	local function proj(p)
		local rel = cam.CFrame:PointToObjectSpace(p)
		local d = math.max(-rel.Z, 0.01)
		local f = 1 / math.tan(math.rad(cam.FieldOfView / 2))
		return Vector2.new((0.5 + (rel.X / d) * f / (W / H) / 2) * W, (0.5 - (rel.Y / d) * f / 2) * H)
	end

	local function ov(col)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = col or Color3.new(1, 1, 1); f.BorderSizePixel = 0; f.Visible = false; f.ZIndex = 5; f.Parent = vf
		return f
	end
	local box = ov(); box.BackgroundTransparency = 1
	local boxStroke = stroke(box, Color3.new(1, 1, 1), 1, 0)
	local corners = {}
	for i = 1, 8 do corners[i] = ov() end
	local nameL = label(vf, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(190, 12), TextSize = 10,
		Font = Enum.Font.GothamMedium, TextStrokeTransparency = 0.35, ZIndex = 6 })
	local infoL = label(vf, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(190, 11), TextSize = 9,
		Font = Enum.Font.Gotham, TextStrokeTransparency = 0.4, ZIndex = 6, TextColor3 = Color3.fromRGB(200, 205, 220) })
	local hbBg, hb = ov(Color3.fromRGB(35, 35, 38)), ov(Color3.fromRGB(50, 255, 80))
	local tracer = ov(); tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	local skel = {}
	for i = 1, 14 do skel[i] = ov(); skel[i].AnchorPoint = Vector2.new(0.5, 0.5) end
	local trailLines = {}
	for i = 1, 16 do trailLines[i] = ov(); trailLines[i].AnchorPoint = Vector2.new(0.5, 0.5); trailLines[i].ZIndex = 4 end
	local oovA, oovB = ov(), ov()
	oovA.AnchorPoint = Vector2.new(0.5, 0.5); oovB.AnchorPoint = Vector2.new(0.5, 0.5)
	local fillF = ov(); fillF.ZIndex = 3
	local cubeL = {}
	for i = 1, 12 do cubeL[i] = ov(); cubeL[i].AnchorPoint = Vector2.new(0.5, 0.5) end
	local headDotF = ov(); round(headDotF, 99); headDotF.AnchorPoint = Vector2.new(0.5, 0.5)
	local lookF = ov(); lookF.AnchorPoint = Vector2.new(0.5, 0.5)
	local PCUBE = { { 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 }, { 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
	local hist = {}

	local trailF = {}
	for i = 1, 16 do
		local f = ov(); f.AnchorPoint = Vector2.new(0.5, 0.5); f.ZIndex = 2; round(f, 99); trailF[i] = f
	end
	PreviewFx.trail = function(t)   -- your trail settings, drawn behind the model
		for i, f in ipairs(trailF) do
			if Cfg.trail then
				local k = i / #trailF
				local sz = math.max(2, Cfg.trailThick * 7 * (1 - k * 0.8))
				f.Visible = true
				f.Position = UDim2.fromOffset(W * 0.5 - k * W * 0.42 + math.sin(t * 4 + i * 0.6) * 3, H * 0.86 + math.sin(t * 3 + i) * 2)
				f.Size = UDim2.fromOffset(sz, sz)
				f.BackgroundColor3 = Cfg.trailRainbow and Color3.fromHSV((t * 0.3 + k) % 1, 0.8, 1) or C3(Cfg.trailColor):Lerp(C3(Cfg.trailColor2), k)
				f.BackgroundTransparency = math.clamp(Cfg.trailAlpha + k * 0.9, 0, 1)
			else
				f.Visible = false
			end
		end
	end
	PreviewFx.run = function()   -- TEST: shows the hit effects you turned on inside the preview
		local cx, cy = W * 0.5, H * 0.38
		if Cfg.dmgNums then
			local d = label(vf, { Text = "-27", Font = Enum.Font.GothamBlack, TextSize = math.floor(20 * Cfg.dmgScale), ZIndex = 30,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(80, 28) })
			local gr = Instance.new("UIGradient")
			gr.Color = ColorSequence.new(C3(Cfg.dmgColHigh), C3(Cfg.dmgColLow)); gr.Rotation = (Cfg.dmgFlow == "Vertical") and 90 or 0; gr.Parent = d
			tw(d, Cfg.dmgDur, { Position = UDim2.fromOffset(cx, cy - 36), TextTransparency = 1 })
			task.delay(Cfg.dmgDur + 0.1, function() d:Destroy() end)
		end
		if Cfg.hitParticles then
			for i = 1, math.min(Cfg.hitPartCount, 24) do
				local pnt = ov(C3(Cfg.hitPartColor)); pnt.ZIndex = 28; pnt.Size = UDim2.fromOffset(4, 4); pnt.Position = UDim2.fromOffset(cx, cy); pnt.Visible = true
				local ang, dist = math.random() * 6.28, math.random(20, 60) * Cfg.hitPartSize
				tw(pnt, Cfg.hitPartDur, { Position = UDim2.fromOffset(cx + math.cos(ang) * dist, cy + math.sin(ang) * dist), BackgroundTransparency = 1 })
				task.delay(Cfg.hitPartDur + 0.1, function() pnt:Destroy() end)
			end
		end
		if Cfg.hitmarker then
			for i = 1, 4 do
				local sx, sy = (i % 2 == 1) and -1 or 1, (i <= 2) and -1 or 1
				local b = ov(C3(Cfg.hmColor)); b.ZIndex = 29; b.Visible = true; b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Size = UDim2.fromOffset(Cfg.hmSize * 0.6, 3); b.Rotation = (sx * sy == 1) and 45 or -45
				b.Position = UDim2.fromOffset(cx + sx * Cfg.hmSize * 0.4, cy + sy * Cfg.hmSize * 0.4)
				tw(b, 0.3, { BackgroundTransparency = 1, Position = UDim2.fromOffset(cx + sx * Cfg.hmSize * 0.8, cy + sy * Cfg.hmSize * 0.8) })
				task.delay(0.35, function() b:Destroy() end)
			end
		end
		if Cfg.worldFx then
			local ring = ov(); ring.BackgroundTransparency = 1; ring.ZIndex = 27; ring.Visible = true; ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromOffset(cx, cy); ring.Size = UDim2.fromOffset(6, 6); round(ring, 99)
			local st = stroke(ring, C3(Cfg.wfxColor), 2, 0)
			tw(ring, 0.6 / math.max(Cfg.wfxSpeed, 0.1), { Size = UDim2.fromOffset(70 * Cfg.wfxScale, 70 * Cfg.wfxScale) })
			tw(st, 0.6 / math.max(Cfg.wfxSpeed, 0.1), { Transparency = 1 })
			task.delay(0.8, function() ring:Destroy() end)
		end
		if Cfg.screenFlash then
			local fl = ov(C3(Cfg.flashColor)); fl.Size = UDim2.fromScale(1, 1); fl.Position = UDim2.fromScale(0, 0); fl.ZIndex = 26; fl.Visible = true; fl.BackgroundTransparency = 0.7
			tw(fl, 0.3, { BackgroundTransparency = 1 }); task.delay(0.35, function() fl:Destroy() end)
		end
		if Cfg.hitTracers then
			local ln = ov(C3(Cfg.hitTracerColor)); ln.AnchorPoint = Vector2.new(0.5, 0.5); ln.ZIndex = 25; ln.Visible = true
			setLine(ln, W * 0.08, H * 0.92, cx, cy, math.max(Cfg.hitTracerThick, 1.5))
			tw(ln, math.min(Cfg.hitTracerDur, 1.5), { BackgroundTransparency = 1 }); task.delay(math.min(Cfg.hitTracerDur, 1.5) + 0.1, function() ln:Destroy() end)
		end
	end

	local lastSync = 0
	local function draw(t)
		if t - lastSync > 0.35 then lastSync = t; syncClone() end
		pose()
		if PreviewFx.trail then PreviewFx.trail(t) end

		-- chams on the clone (same look as in the world)
		for part, o in pairs(origColor) do
			if Cfg.chams then
				local fc = (Cfg.chamsShader == "Rainbow") and Color3.fromHSV((t * 0.3) % 1, 0.8, 1) or C3(Cfg.chamsFill)
				part.Color = fc; part.Material = Enum.Material.Neon
				part.Transparency = Cfg.meshFill and Cfg.chamsFillT * 0.5 or 0.85
			else
				part.Color = o[1]; part.Material = o[2]; part.Transparency = o[3]
			end
		end

		local topP = proj(Vector3.new(0, 8, 0))
		local botP = proj(Vector3.new(0, 1.5, 0))
		local h = math.abs(botP.Y - topP.Y)
		local w = h * 0.55
		local cx = (topP.X + botP.X) / 2
		local bx0, by0 = cx - w / 2, topP.Y
		local col = C3(Cfg.espColor)

		for _, l in ipairs(cubeL) do l.Visible = false end
		if Cfg.esp then
			local bt = Cfg.espBoxType
			if bt == "Corner" then
				box.Visible = false
				setCorners(corners, bx0, by0, w, h, Cfg.espThick, col)
			elseif bt == "Cube" then
				box.Visible = false
				for _, c in ipairs(corners) do c.Visible = false end
				local pts, idx = {}, 0
				for xi = -1, 1, 2 do
					for yi = -1, 1, 2 do
						for zi = -1, 1, 2 do
							idx = idx + 1
							pts[idx] = proj(Vector3.new(xi * 1.6, 5 + yi * 3, zi * 1.1))
						end
					end
				end
				for i, e in ipairs(PCUBE) do
					local a, b = pts[e[1]], pts[e[2]]
					cubeL[i].Visible = true; cubeL[i].BackgroundColor3 = col
					setLine(cubeL[i], a.X, a.Y, b.X, b.Y, Cfg.espThick)
				end
			else
				for _, c in ipairs(corners) do c.Visible = false end
				box.Visible = true; box.Position = UDim2.fromOffset(bx0, by0); box.Size = UDim2.fromOffset(w, h)
				boxStroke.Color = col; boxStroke.Thickness = Cfg.espThick
			end
		else
			box.Visible = false
			for _, c in ipairs(corners) do c.Visible = false end
		end
		if Cfg.esp and (Cfg.espFill or Cfg.espBoxType == "Filled") then
			fillF.Visible = true; fillF.Position = UDim2.fromOffset(bx0, by0); fillF.Size = UDim2.fromOffset(w, h)
			fillF.BackgroundColor3 = C3(Cfg.espFillColor); fillF.BackgroundTransparency = Cfg.espFillT
		else
			fillF.Visible = false
		end
		local hp3 = proj(Vector3.new(0, 7.6, 0))
		if Cfg.headDot then
			local r = math.max(3, h * 0.07)
			headDotF.Visible = true; headDotF.Position = UDim2.fromOffset(hp3.X, hp3.Y); headDotF.Size = UDim2.fromOffset(r * 2, r * 2)
			headDotF.BackgroundColor3 = C3(Cfg.headDotColor)
		else
			headDotF.Visible = false
		end
		if Cfg.lookLine then
			local lp3 = proj(Vector3.new(0, 7.6, 4))
			lookF.Visible = true; lookF.BackgroundColor3 = C3(Cfg.lookLineColor)
			setLine(lookF, hp3.X, hp3.Y, lp3.X, lp3.Y, 1.5)
		else
			lookF.Visible = false
		end

		local text = espNameText(LP)
		nameL.Visible = text ~= ""; nameL.Text = text; nameL.TextColor3 = col; nameL.TextSize = Cfg.espTextSize
		nameL.Position = UDim2.fromOffset(cx, by0 - 2 - ((Cfg.health and Cfg.espHealthPos == "Top") and (Cfg.espHealthThick + 3) or 0))
		local parts = {}
		if Cfg.espDist then parts[#parts + 1] = "24 studs" end
		if Cfg.espTool then parts[#parts + 1] = "Tool" end
		infoL.Visible = #parts > 0; infoL.Text = table.concat(parts, "  |  ")
		infoL.Position = UDim2.fromOffset(cx, by0 + h + 1 + ((Cfg.health and Cfg.espHealthPos == "Bottom") and (Cfg.espHealthThick + 3) or 0))

		if Cfg.health then   -- moves red <-> green so you can see the colors
			local ratio = 0.5 + 0.5 * math.sin(t * 1.3)
			layoutHealth(hbBg, hb, bx0, by0, w, h, ratio, Cfg.espHealthPos, Cfg.espHealthThick)
		else
			hbBg.Visible = false; hb.Visible = false
		end

		if Cfg.tracers then
			local sy = (Cfg.tracerOrigin == "Center") and H / 2 or ((Cfg.tracerOrigin == "Top") and 0 or H)
			tracer.Visible = true; tracer.BackgroundColor3 = C3(Cfg.tracerColor)
			setLine(tracer, W / 2, sy, cx, by0 + h, Cfg.tracerThick)
		else
			tracer.Visible = false
		end

		if Cfg.skeleton then
			local bones = cl:FindFirstChild("UpperTorso") and BONES.R15 or BONES.R6
			for i, b in ipairs(bones) do
				local a, c = cl:FindFirstChild(b[1]), cl:FindFirstChild(b[2])
				local line = skel[i]
				if a and c and line then
					local pa, pb = proj(a.Position), proj(c.Position)
					line.Visible = true; line.BackgroundColor3 = C3(Cfg.skelColor)
					setLine(line, pa.X, pa.Y, pb.X, pb.Y, 1)
				elseif line then
					line.Visible = false
				end
			end
		else
			for _, l in ipairs(skel) do l.Visible = false end
		end

		-- trail: where the model has just been
		table.insert(hist, 1, Vector2.new(cx, by0 + h - 6))
		if #hist > 16 then table.remove(hist) end
		for i = 1, 16 do
			local line = trailLines[i]
			local a, b = hist[i], hist[i + 1]
			if Cfg.trail and a and b then
				line.Visible = true; line.BackgroundColor3 = C3(Cfg.trailColor)
				line.BackgroundTransparency = math.clamp(i / 16 * (1 / math.max(Cfg.trailFade, 0.1)) * 0.5, 0, 1)
				setLine(line, a.X, a.Y, b.X, b.Y, math.max(Cfg.trailThick * 3, 1))
			else
				line.Visible = false
			end
		end

		if Cfg.oov then   -- sample arrow at the right edge
			local tip = Vector2.new(W - 12, H / 2)
			local s = Cfg.oovSize * 0.6
			oovA.Visible = true; oovB.Visible = true
			oovA.BackgroundColor3 = C3(Cfg.oovColor); oovB.BackgroundColor3 = C3(Cfg.oovColor)
			setLine(oovA, tip.X, tip.Y, tip.X - s, tip.Y - s * 0.6, 2)
			setLine(oovB, tip.X, tip.Y, tip.X - s, tip.Y + s * 0.6, 2)
		else
			oovA.Visible = false; oovB.Visible = false
		end
	end

	local spinning, lastX, spinInput = false, 0, nil
	local pc = {}
	pc[#pc + 1] = vf.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			spinning = true; lastX = i.Position.X; spinInput = i
		end
	end)
	pc[#pc + 1] = UIS.InputChanged:Connect(function(i)
		if spinning and (i == spinInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
			angle = angle + (i.Position.X - lastX) * 0.02
			lastX = i.Position.X
		end
	end)
	pc[#pc + 1] = UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then spinning = false end
	end)
	label(win, { Text = "drag the model to rotate", Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim,
		Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 14) })

	core.launch(function()
		local t0 = tick()
		while hub.alive and win.Parent do
			draw(tick() - t0)
			task.wait(0.03)
		end
		for _, c in ipairs(pc) do pcall(function() c:Disconnect() end) end
	end)
end

------------------------------------------------------------------ aim lock
local function styleBtn(root, btns)   -- applies the button look from settings (colors, size, roundness)
	local us = root:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	us.Scale = Cfg.btnScale; us.Parent = root
	for _, b in ipairs(btns) do
		if b then
			b.BackgroundColor3 = C3(Cfg.btnBg); b.BackgroundTransparency = Cfg.btnAlpha
			local cr = b:FindFirstChildOfClass("UICorner")
			if Cfg.btnRound > 0 then
				cr = cr or Instance.new("UICorner")
				cr.CornerRadius = UDim.new(0, Cfg.btnRound); cr.Parent = b
			elseif cr then
				cr:Destroy()
			end
			if b:IsA("TextButton") and b.Text ~= "" then b.TextColor3 = C3(Cfg.btnText) end
			for _, d in ipairs(b:GetDescendants()) do
				if d:IsA("TextLabel") and d.ZIndex == 2 and d.Font == Enum.Font.GothamBlack then d.TextColor3 = C3(Cfg.btnText) end
			end
		end
	end
end

local Lock = {}
function Lock.isDown(p)   -- knocked, ragdolled, dead or falling over
	local c = p and p.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return true end
	if knockedP(p) or isRagdolled(p) then return true end
	local st = hum:GetState()
	return hum.PlatformStand or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.Physics
end

local function buildLock()
	local m = newModule("lock")
	local g = m.gui("DarkeyeLock", 800)
	local L = { target = nil, active = false, lastPos = nil, paused = false, lastPick = 0, rand = {}, deathPending = false, autoBlock = 0 }
	Lock.state = L
	local holder, lockBtn, unlockBtn, statusL, cleanup
	local lastStatus = ""

	local function setStatus(t)
		if statusL and t ~= lastStatus then lastStatus = t; statusL.Text = t end
	end

	-- fov circle
	local fovF = Instance.new("Frame")
	fovF.AnchorPoint = Vector2.new(0.5, 0.5); fovF.BackgroundTransparency = 1; fovF.BorderSizePixel = 0
	fovF.Visible = false; fovF.Parent = g
	local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0.5, 0); fc.Parent = fovF
	local fovStroke = stroke(fovF, Color3.new(1, 1, 1), 1.5, 0)

	local function fovCenter()
		local cam = CAM()
		local vp = cam.ViewportSize
		if isPC() and (Cfg.targetMode == "Mouse" or (Cfg.aimMethod == "Mouse" and Cfg.fovFollowMouse)) then return UIS:GetMouseLocation() end
		return Vector2.new(vp.X / 2, vp.Y / 2)
	end

	local MAP = {
		Head = { "Head" },
		Torso = { "UpperTorso", "Torso", "HumanoidRootPart" },
		["Left Leg"] = { "LeftUpperLeg", "Left Leg", "LeftFoot" },
		["Right Leg"] = { "RightUpperLeg", "Right Leg", "RightFoot" },
	}
	local RANDOM_SET = { "Head", "Torso", "Left Leg", "Right Leg" }
	local function byName(c, key)
		for _, n in ipairs(MAP[key] or MAP.Head) do
			local p = c:FindFirstChild(n)
			if p and p:IsA("BasePart") then return p end
		end
		return nil
	end

	local function getPart(p, c)
		local mode = Lock.partOverride or Cfg.targetPart
		if mode == "Random" then
			local r = L.rand
			local now = tick()
			if r.p ~= p or now - (r.t or 0) > 0.5 then
				r.p = p; r.t = now; r.key = RANDOM_SET[math.random(1, #RANDOM_SET)]
			end
			return byName(c, r.key) or byName(c, "Torso")
		elseif mode == "Closest" then
			local cam = CAM()
			local center = fovCenter()
			local best, bd
			for _, key in ipairs(RANDOM_SET) do
				local part = byName(c, key)
				if part then
					local sp = cam:WorldToViewportPoint(part.Position)
					local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
					if not bd or d < bd then bd = d; best = part end
				end
			end
			return best
		end
		return byName(c, mode) or byName(c, "Torso")
	end

	local function isClear(part, c)
		local cam = CAM()
		local origin = cam.CFrame.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LP.Character, c }
		params.IgnoreWater = true
		return workspace:Raycast(origin, part.Position - origin, params) == nil
	end

	-- returns the part to aim at, or nil if this player is not a valid target
	local function valid(p)
		if p == LP then return nil end
		if isWhitelisted(p) then return nil end
		local c = p.Character
		if not c then return nil end
		local hum = c:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return nil end
		if Cfg.chkKnocked and knockedP(p) then return nil end
		if Cfg.chkRagdoll and isRagdolled(p) then return nil end
		if Cfg.chkFF and c:FindFirstChildOfClass("ForceField") then return nil end
		local part = getPart(p, c)
		if not part then return nil end
		if Cfg.chkDist then
			local r = myRoot()
			if r and (part.Position - r.Position).Magnitude > Cfg.maxDist then return nil end
		end
		if Cfg.chkWall and not isClear(part, c) then return nil end
		return part
	end

	-- best player: crosshair / camera / mouse (inside the fov circle when fov is on), or nearest to a world position
	local function pick(exclude, nearPos)
		local cam = CAM()
		if not cam then return nil end
		local center = fovCenter()
		local onlyTargets = targetsActive()
		local best, bs
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= exclude and ((not onlyTargets) or isTargeted(p)) then
				local part = valid(p)
				if part then
					local score
					if nearPos then
						score = (part.Position - nearPos).Magnitude
					else
						local sp = cam:WorldToViewportPoint(part.Position)
						local dir = part.Position - cam.CFrame.Position
						local ang = (dir.Magnitude > 0.01) and math.acos(math.clamp(cam.CFrame.LookVector:Dot(dir.Unit), -1, 1)) * 1000 or nil
						if Cfg.targetMode == "Camera" then
							score = ang                                   -- whoever you are looking at
						elseif Cfg.fovOn then
							if sp.Z > 0 then
								local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
								if d <= Cfg.fovRadius then score = d end    -- nearest to the crosshair / mouse inside the circle
							end
						else
							score = ang
						end
					end
					if score and (not bs or score < bs) then bs = score; best = p end
				end
			end
		end
		return best
	end

	local function engage(p)
		L.target = p; L.lastPos = nil
		setStatus("Locked: " .. nameText(p))
	end
	local function release(msg)
		L.target = nil; L.active = false; L.deathPending = false
		setStatus(msg or "No target")
	end

	-- resolver: measures how the target really moves (reported velocity can be faked by desync / anti-aim)
	L.hist = {}
	local function measuredVel(part)
		local h = L.hist
		if h.part ~= part then h.part = part; h.list = {} end
		local now = tick()
		h.list[#h.list + 1] = { now, part.Position }
		while #h.list > 2 and now - h.list[1][1] > 0.25 do table.remove(h.list, 1) end
		local first = h.list[1]
		local dtm = now - first[1]
		if dtm < 0.04 then return nil end
		return (part.Position - first[2]) / dtm
	end

	local function aimAt(part, dt)
		local pos = part.Position
		local cam = CAM()
		if Cfg.predict then
			local rp = part.Parent and part.Parent:FindFirstChild("HumanoidRootPart")
			if rp then
				local v = rp.AssemblyLinearVelocity
				if Cfg.resolver then
					local mv = measuredVel(part)
					if mv and ((mv - v).Magnitude > 25 or v.Magnitude < 1) then v = mv end   -- reported velocity looks fake: trust what we measured
				end
				local lead = Cfg.predictAmt
				if Cfg.pingComp then
					local ping = 0
					pcall(function() ping = LP:GetNetworkPing() end)
					lead = lead + math.clamp(ping, 0, 0.3) * 0.6
				end
				pos = pos + Vector3.new(v.X, v.Y * 0.5, v.Z) * lead
			end
		end
		local alpha = (Cfg.smooth <= 0.01) and 1 or (1 - Cfg.smooth ^ (dt * 60))
		if Cfg.dynSmooth and alpha < 1 and Cfg.aimMethod ~= "Mouse" then
			local dir = pos - cam.CFrame.Position
			if dir.Magnitude > 0.1 then
				local ang = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(dir.Unit), -1, 1)))
				alpha = math.clamp(alpha * (1 + math.clamp(ang / 25, 0, 1) * 1.5), 0, 1)   -- far from the target = catches up faster, close = stays smooth
			end
		end
		if Cfg.aimMethod == "Mouse" and mousemoverel and isPC() then
			local sp = cam:WorldToViewportPoint(pos)
			if sp.Z > 0 then
				local ml = UIS:GetMouseLocation()
				mousemoverel((sp.X - ml.X) * alpha, (sp.Y - ml.Y) * alpha)
			end
		else
			local goal = CFrame.lookAt(cam.CFrame.Position, pos)
			cam.CFrame = (alpha >= 0.999) and goal or cam.CFrame:Lerp(goal, alpha)
		end
		if Cfg.lockNoBodyTurn then   -- runs after the camera turn, so it overrides shiftlock's "face the camera" for this frame
			local hrp = myRoot()
			if hrp then
				local vel = hrp.AssemblyLinearVelocity
				local flat = Vector3.new(vel.X, 0, vel.Z)
				if flat.Magnitude > 0.5 then
					hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + flat.Unit)
				else
					local look = hrp.CFrame.LookVector
					hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(look.X, 0, look.Z))
				end
			end
		end
	end

	-- actions (buttons and keybinds both call these)
	function Lock.tap()
		if not Cfg.lockEnable then return end
		local mode = Cfg.lockMode
		if mode == "Always" then
			L.paused = not L.paused
			setStatus(L.paused and "Paused" or "Auto")
		elseif mode == "Toggle" then
			if L.target then
				if Cfg.tapUnlocks then
					Lock.unlock()   -- tap again = unlock, no switching
					return
				end
				local np = pick(L.target, nil)
				if np then engage(np) else setStatus("No other target") end
			else
				local np = pick(nil, nil)
				if np then
					engage(np)
				else
					setStatus("No valid target")
					task.delay(1, function() if statusL and not L.target then setStatus("No target") end end)
				end
			end
		end
	end
	function Lock.down()
		if not Cfg.lockEnable or Cfg.lockMode ~= "Hold" then return end
		L.active = true
		if not L.target or not Cfg.sticky then
			local np = pick(nil, nil)
			if np then engage(np) end
		end
	end
	function Lock.up()
		if Cfg.lockMode ~= "Hold" then return end
		L.active = false
		if not Cfg.sticky then release() end
	end
	function Lock.unlock()
		L.autoBlock = tick() + 4
		release("Unlocked")
	end
	function Lock.holdUnlock()
		if Cfg.lockMode == "Hold" then return end
		if Cfg.holdUnlock or not Cfg.unlockButton then Lock.unlock() end
	end
	local PRESETS = {
		Legit    = { smooth = 0.6,  predict = true, predictAmt = 0.08, fovOn = true,  fovRadius = 70,  targetPart = "Closest", sticky = false, chkWall = true,  dynSmooth = true,  autoSwitch = false },
		Smooth   = { smooth = 0.4,  predict = true, predictAmt = 0.11, fovOn = true,  fovRadius = 110, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = true,  autoSwitch = false },
		Balanced = { smooth = 0.25, predict = true, predictAmt = 0.13, fovOn = true,  fovRadius = 140, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = true,  autoSwitch = false },
		Blatant  = { smooth = 0.06, predict = true, predictAmt = 0.15, fovOn = true,  fovRadius = 200, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = false, autoSwitch = false },
		Rage     = { smooth = 0,    predict = false, predictAmt = 0.16, fovOn = false, fovRadius = 200, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = false, autoSwitch = false },
	}
	Lock.presetNames = { "Legit", "Smooth", "Balanced", "Blatant", "Rage" }
	function Lock.preset(name)
		local pr = PRESETS[name]
		if not pr then return end
		for k, v in pairs(pr) do Cfg[k] = v end
		Cfg.preset = name; Cfg.chkKnocked = true; Cfg.chkRagdoll = true; Cfg.pingComp = true; Cfg.resolver = true
		saveCfg()
		for _, fn in ipairs(renderers) do pcall(fn) end
		toast("aim preset: " .. name, 2.5, Color3.fromRGB(110, 255, 150))
	end
	function Lock.suggest() Lock.preset("Balanced") end

	local function destroyButtons()
		if cleanup then cleanup(); cleanup = nil end
		if holder then holder:Destroy(); holder = nil end
		lockBtn, unlockBtn, statusL = nil, nil, nil
	end
	function Lock.refresh()
		destroyButtons()
		if not Cfg.lockEnable then release(); return end
		if not Cfg.lockButton or DeviceMode == "PC" then return end
		holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(132, 76); holder.BackgroundTransparency = 1; holder.Parent = g
		applyPos(holder, "lock", UDim2.new(0, 12, 0.6, 0))

		lockBtn = Instance.new("TextButton")
		lockBtn.Size = UDim2.fromOffset(132, 46); lockBtn.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
		lockBtn.BackgroundTransparency = 0.05; lockBtn.BorderSizePixel = 0; lockBtn.AutoButtonColor = false
		lockBtn.Text = ""; lockBtn.Parent = holder
		slosh(m, stroke(lockBtn, Color3.new(1, 1, 1), 1.8, 0.1), 1.6)
		glitchLabel(m, lockBtn, { Text = "DARKEYE", Font = Enum.Font.GothamBlack, TextSize = 15,
			TextColor3 = Color3.new(1, 1, 1), Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, 0, 0, 22) })
		statusL = label(lockBtn, { Text = "No target", Font = Enum.Font.Code, TextSize = 9, TextColor3 = Color3.fromRGB(150, 156, 180),
			Position = UDim2.new(0, 4, 0, 28), Size = UDim2.new(1, -8, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd })
		lastStatus = "No target"
		if L.target then setStatus("Locked: " .. nameText(L.target)) end

		if Cfg.unlockButton then
			unlockBtn = Instance.new("TextButton")
			unlockBtn.Position = UDim2.new(0, 0, 0, 50); unlockBtn.Size = UDim2.fromOffset(132, 24)
			unlockBtn.BackgroundColor3 = Color3.fromRGB(10, 10, 12); unlockBtn.BackgroundTransparency = 0.05
			unlockBtn.BorderSizePixel = 0; unlockBtn.AutoButtonColor = false
			unlockBtn.Text = "unlock target"; unlockBtn.TextSize = 10; unlockBtn.Font = Enum.Font.GothamBold
			unlockBtn.TextColor3 = Color3.fromRGB(215, 220, 235); unlockBtn.Parent = holder
			stroke(unlockBtn, Color3.new(1, 1, 1), 1, 0.55)
			m.track(unlockBtn.Activated:Connect(Lock.unlock))
		end

		styleBtn(holder, { lockBtn, unlockBtn })
		cleanup = makeDraggable(m, holder, lockBtn, "lock", {
			tap = Lock.tap, down = Lock.down, up = Lock.up,
			holdFn = function() return Cfg.unlockHold end, onHold = Lock.holdUnlock,
		})
	end

	-- after YOU die the lock stays on them, but the camera stays free until you walk close
	m.track(LP.CharacterAdded:Connect(function()
		if L.target then
			if Cfg.deathLock then L.deathPending = true else release() end
		end
	end))

	local orbitAngle = 0
	m.track(RunService.Heartbeat:Connect(function(dt)
		if not Cfg.orbit then return end
		local p = (Cfg.orbitUseLock and L.target) or (Cfg.orbitUserId and Players:GetPlayerByUserId(tonumber(Cfg.orbitUserId) or -1))
		local root = myRoot()
		local theirRoot = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not p or not root or not theirRoot then return end
		if Cfg.orbitPause and Lock.isDown(p) then return end   -- pauses while they are down, carries on when they get up
		orbitAngle = (orbitAngle + math.rad(Cfg.orbitSpeed) * math.min(dt, 0.05)) % (math.pi * 2)   -- a lag spike can't throw you around the circle
		local vel = theirRoot.AssemblyLinearVelocity
		local center = theirRoot.Position + vel * math.min(dt * 2, 0.08)   -- orbits where they are about to be, so a fast runner can't shake you off
		local r = Cfg.orbitRadius
		local pos = center + Vector3.new(math.cos(orbitAngle) * r, Cfg.orbitHeight, math.sin(orbitAngle) * r)
		root.CFrame = CFrame.new(pos, Vector3.new(theirRoot.Position.X, pos.Y, theirRoot.Position.Z))
		root.AssemblyLinearVelocity = vel
		root.AssemblyAngularVelocity = Vector3.zero
	end))

	local function hookFlashback(char)
		local hum = char:WaitForChild("Humanoid", 5)
		local root = char:WaitForChild("HumanoidRootPart", 5)
		if not hum or not root then return end
		local conn
		conn = hum.Died:Connect(function()
			Cfg.flashbackCF = root.CFrame
			conn:Disconnect()
		end)
	end
	m.track(LP.CharacterRemoving:Connect(function(char)   -- the last place you stood, in case the death event is missed
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then Cfg.flashbackCF = r.CFrame end
	end))
	m.track(LP.CharacterAdded:Connect(function(char)
		if Cfg.flashback and Cfg.flashbackCF then
			local root = char:WaitForChild("HumanoidRootPart", 5)
			if root then
				local target = Cfg.flashbackCF
				task.wait(0.2)   -- let the game finish placing you at its own spawn first
				toast("flashback: back to where you died", 2, Color3.fromRGB(110, 255, 150))
				local t0 = tick()
				while tick() - t0 < 1.6 and root.Parent do   -- games snap you back to spawn for a moment, so it is held for a short while
					if (root.Position - target.Position).Magnitude > 4 then root.CFrame = target; root.AssemblyLinearVelocity = Vector3.zero end
					RunService.Heartbeat:Wait()
				end
			end
		end
		task.spawn(hookFlashback, char)
	end))
	if LP.Character then task.spawn(hookFlashback, LP.Character) end

	m.track(RunService.RenderStepped:Connect(function(dt)
		local cam = CAM()
		if not cam then return end
		if Cfg.lockEnable and Cfg.fovOn and Cfg.fovShow then
			local c = fovCenter()
			fovF.Visible = true
			fovF.Position = UDim2.fromOffset(c.X, c.Y)
			fovF.Size = UDim2.fromOffset(Cfg.fovRadius * 2, Cfg.fovRadius * 2)
			fovStroke.Color = C3(Cfg.fovColor); fovStroke.Thickness = Cfg.fovThick
			fovF.BackgroundColor3 = C3(Cfg.fovColor); fovF.BackgroundTransparency = Cfg.fovFill and 0.88 or 1
		else
			fovF.Visible = false
		end
		if not Cfg.lockEnable then
			if L.target then release() end
			return
		end

		local now = tick()
		local hasTargets = targetsActive()
		if not L.target and now > L.autoBlock then
			-- Always mode, or any player you picked in the player list: lock them as soon as they are in range
			if (Cfg.lockMode == "Always" and not L.paused) or (hasTargets and Cfg.autoLockTargets) then
				if now - L.lastPick > 0.1 then
					L.lastPick = now
					local np = pick(nil, nil)
					if np then engage(np) end
				end
			end
		elseif L.target and Cfg.lockMode == "Always" and not L.paused and not Cfg.sticky and now - L.lastPick > 0.12 then
			L.lastPick = now
			local np = pick(nil, nil)
			if np and np ~= L.target then engage(np) end
		end

		local p = L.target
		if not p then return end
		if not p.Parent then release(); return end
		local part = valid(p)
		if not part then
			if Cfg.autoSwitch then
				local np = pick(p, L.lastPos)   -- the player nearest to where the old target was
				if np then engage(np) else release("No target") end
			else
				setStatus("Target invalid")
			end
			return
		end
		L.lastPos = part.Position

		local hum, root = myHum(), myRoot()
		if not hum or hum.Health <= 0 or not root then
			setStatus("Locked: " .. nameText(p) .. " (waiting for respawn)")
			return
		end
		if L.deathPending then
			if (part.Position - root.Position).Magnitude <= Cfg.deathStuds then
				L.deathPending = false
			else
				setStatus("Locked: " .. nameText(p) .. " (walk closer)")
				return
			end
		end
		setStatus("Locked: " .. nameText(p))
		if Cfg.lockMode == "Hold" and not L.active then return end
		if Cfg.lockMode == "Always" and L.paused then return end
		aimAt(part, dt)
	end))

	Lock.refresh()
	return m
end

------------------------------------------------------------------ floating gun buttons: equip + auto macro
local GUN_KEYS = { Revolver = "revolver", ["Double Barrel"] = "double", ["Tactical Shotgun"] = "tactical", Knife = "knife" }
local GUN_NAMES = { "Revolver", "Double Barrel", "Tactical Shotgun", "Knife" }
local Gear = {}

local function buildGear()
	local m = newModule("gear")
	local g = m.gui("DarkeyeGear", 790)

	local function findTool(choice)
		local kw = GUN_KEYS[choice]
		if not kw then return nil end
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), kw, 1, true) then return t end
				end
			end
		end
		return nil
	end
	function Gear.equip(choice)
		local hum = myHum()
		local tool = findTool(choice)
		if hum and tool then
			pcall(function() hum:EquipTool(tool) end)
			return true
		end
		return false
	end
	-- macro: equips the tool you chose, waits 0.2s, then plays the greet (the game's own, or the Yungblud Happier Jump emote)
	local function resolvePath(path)
		local cur = game
		for part in tostring(path):gmatch("[^%.]+") do
			if part ~= "game" then cur = cur and cur:FindFirstChild(part) end
		end
		return cur
	end
	function Gear.findRemote()
		if Cfg.macroRemote ~= "" then
			local r = resolvePath(Cfg.macroRemote)
			if r and r:IsA("RemoteEvent") then return r end
		end
		local mr = RS:FindFirstChild("MainRemotes")
		local ev = mr and mr:FindFirstChild("MainRemoteEvent")
		if ev and ev:IsA("RemoteEvent") then return ev end
		for _, d in ipairs(RS:GetDescendants()) do
			if d:IsA("RemoteEvent") then
				local n = string.lower(d.Name)
				if n == "mainremoteevent" or n:find("mainremote", 1, true) then return d end
			end
		end
		return nil
	end
	function Gear.playEmote()   -- Roblox catalog emote 15610015346, you don't need to own it
		local hum = myHum()
		if not hum then return end
		local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 2)
		if not animator then return end
		local anim = Instance.new("Animation")
		local animId = "rbxassetid://15610015346"
		pcall(function()   -- catalog emotes hold the real animation id inside
			local objs = game:GetObjects("rbxassetid://15610015346")
			local o1 = objs and objs[1]
			if o1 then
				local a2 = o1:IsA("Animation") and o1 or o1:FindFirstChildWhichIsA("Animation", true)
				if a2 and a2.AnimationId ~= "" then animId = a2.AnimationId end
			end
		end)
		anim.AnimationId = animId
		local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
		if not ok or not track then toast("couldn't load the emote", 2.5, Color3.fromRGB(255, 120, 120)); return end
		track.Priority = Enum.AnimationPriority.Action4
		track.Looped = false
		track:Play(0.1)
		task.spawn(function()
			local t0 = tick()
			task.wait(0.35)
			if track.Length == 0 then toast("that emote didn't load (the animation might not be public)", 3, Color3.fromRGB(255, 160, 120)) end
			while track.IsPlaying and tick() - t0 < 12 do
				task.wait(0.1)
				local h = myHum()
				if not h or h.MoveDirection.Magnitude > 0.3 or h.Jump then track:Stop(0.2); break end   -- stops when you move, like a normal emote
			end
		end)
	end
	-- emote scanner: looks through the game for anything that plays an emote / greet and remembers it
	Gear.emoteCands = nil
	function Gear.scanEmote(report)
		local found, seen = {}, {}
		local words = { "emote", "greet", "wave", "dance", "taunt", "animationpack", "animpack" }
		for _, root in ipairs({ RS, workspace }) do
			for _, d in ipairs(root:GetDescendants()) do
				if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) and not seen[d] then
					local n = d.Name:lower()
					local hit = (n == "maingameevent" or n == "mainevent" or n == "mainremoteevent")
					for _, w in ipairs(words) do if n:find(w, 1, true) then hit = true; break end end
					if hit then seen[d] = true; found[#found + 1] = d end
				end
			end
		end
		Gear.emoteCands = found
		print("[DARKEYE] emote scan found " .. #found .. " remote(s):")
		for _, d in ipairs(found) do print("   " .. d:GetFullName()) end
		if report then
			local names = {}
			for i, d in ipairs(found) do if i <= 5 then names[#names + 1] = d.Name end end
			toast("emote scan: " .. #found .. " remote(s)" .. (#names > 0 and (": " .. table.concat(names, ", ")) or ""), 5)
		end
		return found
	end
	function Gear.defaultEmote()
		local cands = Gear.emoteCands or Gear.scanEmote(false)
		for _, d in ipairs(cands) do
			if d:IsA("RemoteEvent") then
				local n = d.Name:lower()
				if n == "maingameevent" or n == "mainevent" or n == "mainremoteevent" then   -- the usual shapes for the game's own greet
					pcall(function() d:FireServer("AnimationPack", "Greet") end)
					pcall(function() d:FireServer(Cfg.macroArg1, Cfg.macroArg2) end)
				else
					pcall(function() d:FireServer("wave") end)
					pcall(function() d:FireServer("Greet") end)
				end
			end
		end
		local hum = myHum()
		if not hum then return end
		local played = false
		pcall(function() played = hum:PlayEmote("wave") end)   -- roblox's own emotes
		if not played then pcall(function() played = hum:PlayEmote("cheer") end) end
		if played then return end
		local animator = hum:FindFirstChildOfClass("Animator")   -- last resort: the plain wave animation
		if animator then
			local a = Instance.new("Animation")
			a.AnimationId = (hum.RigType == Enum.HumanoidRigType.R15) and "rbxassetid://507770239" or "rbxassetid://128777973"
			local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
			if ok and tr then tr.Priority = Enum.AnimationPriority.Action4; tr.Looped = false; tr:Play(0.1) end
		end
	end
	function Gear.macro()   -- the emote first, half a second later the tool (and, if you want, quickly unequipped again)
		task.spawn(function()
			if Cfg.macroEmote == "Yungblud Happier Jump" then Gear.playEmote() else Gear.defaultEmote() end
			task.wait(0.5)
			Gear.equip(Cfg.macroTool)
			if Cfg.macroUnequip then
				task.wait(0.15)
				local hum = myHum()
				if hum then pcall(function() hum:UnequipTools() end) end
			end
		end)
	end

	local made = {}
	local function floating(key, title, posKey, defaultPos, tapFn, statusFn)
		local f = Instance.new("TextButton")
		f.Size = UDim2.fromOffset(118, 40); f.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
		f.BackgroundTransparency = 0.05; f.BorderSizePixel = 0; f.AutoButtonColor = false; f.Text = ""; f.Parent = g
		applyPos(f, posKey, defaultPos)
		slosh(m, stroke(f, Color3.new(1, 1, 1), 1.6, 0.1), 1.6)
		glitchLabel(m, f, { Text = title, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = Color3.new(1, 1, 1),
			Position = UDim2.new(0, 0, 0, 3), Size = UDim2.new(1, 0, 0, 18) })
		local st = label(f, { Text = statusFn(), Font = Enum.Font.Code, TextSize = 8, TextColor3 = Color3.fromRGB(150, 156, 180),
			Position = UDim2.new(0, 3, 0, 24), Size = UDim2.new(1, -6, 0, 12), TextTruncate = Enum.TextTruncate.AtEnd })
		styleBtn(f, { f })
		local clean = makeDraggable(m, f, f, posKey, { tap = function() tapFn(); st.Text = statusFn() end })
		made[key] = { frame = f, clean = clean, st = st, status = statusFn }
	end
	local function kill(key)
		local e = made[key]
		if e then e.clean(); e.frame:Destroy(); made[key] = nil end
	end
	local function flip(key)
		Cfg[key] = not Cfg[key]; saveCfg()
		for _, fn in ipairs(renderers) do pcall(fn) end
	end
	function Gear.refresh()
		for _, k in ipairs({ "equip", "macro", "speed", "jump", "trigger", "stomp", "carry", "silent" }) do kill(k) end
		if DeviceMode == "PC" then return end   -- pc: no floating buttons, the keybinds do the job
		if Cfg.equipBtn then
			floating("equip", "EQUIP", "equipBtn", UDim2.new(0, 12, 0.72, 0),
				function() Gear.equip(Cfg.equipGun) end, function() return Cfg.equipGun end)
		end
		if Cfg.macroBtn then
			floating("macro", "MACRO", "macroBtn", UDim2.new(0, 140, 0.72, 0),
				Gear.macro, function() return Cfg.macroTool .. " + " .. (Cfg.macroEmote == "Yungblud Happier Jump" and "yungblud" or "emote") end)
		end
		if Cfg.speedBtn then
			floating("speed", "SPEED", "speedBtn", UDim2.new(0, 268, 0.72, 0),
				function() flip("speedOn") end, function() return (Cfg.speedOn and "ON  " or "OFF  ") .. Cfg.walkSpeed end)
		end
		if Cfg.jumpBtn then
			floating("jump", "JUMP", "jumpBtn", UDim2.new(0, 396, 0.72, 0),
				function() flip("jumpOn") end, function() return (Cfg.jumpOn and "ON  " or "OFF  ") .. Cfg.jumpPower end)
		end
		if Cfg.triggerBtn then
			floating("trigger", "TRIGGER", "triggerBtn", UDim2.new(0, 524, 0.72, 0),
				function() flip("triggerbot") end, function() return Cfg.triggerbot and "ON" or "OFF" end)
		end
	end
	m.launch(function()   -- keep the little status text in sync with the menu dropdowns
		while m.alive do
			task.wait(0.5)
			for _, e in pairs(made) do e.st.Text = e.status() end
		end
	end)
	Gear.refresh()
	return m
end

------------------------------------------------------------------ shop: finds Fullarmor / stim in the whole game, teleports to one nobody is near
local Shop = { busy = false, cancel = false }

local function buildShop()
	local m = newModule("shop")
	local GREEN, RED, AMBER = Color3.fromRGB(110, 255, 150), Color3.fromRGB(255, 110, 110), Color3.fromRGB(255, 200, 70)

	local function candidates(kind)
		local function scan(words)
			local out, seen = {}, {}
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ClickDetector") then
					local node, found = d.Parent, false
					for _ = 1, 4 do
						if not node or node == workspace then break end
						local n = string.lower(node.Name)
						for _, w in ipairs(words) do
							if string.find(n, w, 1, true) then found = true end
						end
						if found then break end
						node = node.Parent
					end
					if found and node and not seen[node] then
						seen[node] = true
						out[#out + 1] = { cd = d, node = node }
					end
				end
			end
			return out
		end
		local out
		if kind == "armor" then
			out = scan({ "fullarmor", "full armor" })
			if #out == 0 then out = scan({ "armor" }) end
		else
			out = scan({ "stim" })
		end
		return out
	end
	function Shop.describe(kind)
		local c = candidates(kind)
		return #c .. " found"
	end

	local function standPart(node)
		if node:IsA("BasePart") then return node end
		return node:FindFirstChild("Head") or node:FindFirstChildWhichIsA("BasePart", true)
	end
	local function fireClick(cd)
		if fireclickdetector then pcall(fireclickdetector, cd); return true end
		return false
	end
	local function armorVal()
		local c = LP.Character
		local be = c and c:FindFirstChild("BodyEffects")
		local a = be and be:FindFirstChild("Armor")
		return a and a.Value
	end
	local function stimCount()
		local n = 0
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and t.Name:lower():find("stim", 1, true) then n = n + 1 end
				end
			end
		end
		return n
	end
	local function snap(kind) return (kind == "armor") and armorVal() or stimCount() end
	local function countNear(pos, studs)
		local n = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and aliveP(p) then
				local r = p.Character:FindFirstChild("HumanoidRootPart")
				if r and (r.Position - pos).Magnitude <= studs then n = n + 1 end
			end
		end
		return n
	end

	function Shop.buy(kinds)
		if Shop.busy then toast("already buying...", 1.5); return end
		Shop.busy = true; Shop.cancel = false
		m.launch(function()
			local items = {}
			for _, kind in ipairs(kinds) do
				local cands = candidates(kind)
				if #cands == 0 then
					toast("no " .. kind .. " found in this game (check the name in dex)", 3, RED)
				else
					items[#items + 1] = { kind = kind, cands = cands }
				end
			end
			if #items == 0 then Shop.busy = false; return end

			-- go through every copy until one has nobody near it (waits if all of them do)
			local chosen = {}
			for _, it in ipairs(items) do
				local pickC, pickSp
				while m.alive do
					if Shop.cancel then
						Shop.cancel = false; toast("buy cancelled", 1.5)
						Shop.busy = false
						return
					end
					for _, c in ipairs(it.cands) do
						local sp = c.node.Parent and standPart(c.node)
						if sp and countNear(sp.Position, Cfg.buyStuds) == 0 then pickC, pickSp = c, sp; break end
					end
					if pickC then break end
					toast("every " .. it.kind .. " has a player within " .. Cfg.buyStuds .. " studs - waiting", 1.2, AMBER)
					task.wait(1)
				end
				if not pickC then Shop.busy = false; return end
				chosen[#chosen + 1] = { kind = it.kind, cd = pickC.cd, sp = pickSp }
			end

			if Cfg.buyAsk and not popup("Shop is clear. Do you still want to proceed?", "Yes", "No") then
				Shop.busy = false
				return
			end
			local root = myRoot()
			if not root then Shop.busy = false; return end
			local saved = root.CFrame
			for _, c in ipairs(chosen) do
				root = myRoot()
				if root and c.sp then
					root.CFrame = CFrame.new(c.sp.Position + Vector3.new(0, 3, 0))
					task.wait(0.25)
					fireClick(c.cd)
					task.wait(0.5)
					toast("bought " .. c.kind, 1.6, GREEN)
				end
			end
			root = myRoot()
			if root then
				if Cfg.buyAsk then
					if popup("Go back to your last position?", "Yes", "No") then root.CFrame = saved end
				else
					root.CFrame = saved
				end
			end
			Shop.busy = false
		end)
	end

	function Shop.useStim()   -- equips a stim you already own, uses it, then puts your gun back
		local char, bp, hum = LP.Character, LP:FindFirstChild("Backpack"), myHum()
		if not hum then return false end
		local tool
		for _, holder in ipairs({ char, bp }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), "stim", 1, true) then tool = t; break end
				end
			end
			if tool then break end
		end
		if not tool then return false end
		local prev = char and char:FindFirstChildOfClass("Tool")
		if prev == tool then prev = nil end
		pcall(function() hum:EquipTool(tool) end)
		task.wait(0.15)
		pcall(function() tool:Activate() end)
		task.wait(0.35)
		if prev and bp and prev.Parent == bp then pcall(function() hum:EquipTool(prev) end) end
		return true
	end
	-- instant auto armor / stim / use stim: reacts the frame the value drops, skips if you already have enough, checks it really arrived
	local lastAuto = { armor = 0, stim = 0, use = 0 }
	local tries = { armor = 0, stim = 0 }
	local function haveStim()
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), "stim", 1, true) then return true end
				end
			end
		end
		return false
	end
	m.track(RunService.Heartbeat:Connect(function()
		local now = tick()
		local h = myHum()
		if Cfg.autoUseStim and h and h.Health > 0 and (h.Health / math.max(h.MaxHealth, 1) * 100) < Cfg.useStimBelow and now - lastAuto.use > 2.5 and not isRagdolled(LP) then
			lastAuto.use = now
			task.spawn(Shop.useStim)
		end
		if Shop.busy then return end
		if Cfg.autoArmor then
			local a2 = armorVal()
			if a2 ~= nil and a2 < Cfg.armorBelow and now - lastAuto.armor > 1.5 then
				lastAuto.armor = now
				task.spawn(function()
					local before = a2
					toast("auto armor: buying (armor " .. math.floor(a2) .. ")", 2, AMBER)
					Shop.buy({ "armor" })
					while Shop.busy do task.wait(0.1) end
					task.wait(0.4)
					local after = armorVal()
					if after ~= nil and after <= before then
						tries.armor = tries.armor + 1
						if tries.armor < 3 then lastAuto.armor = 0 else tries.armor = 0; toast("armor didn't arrive", 3, RED) end
					else
						tries.armor = 0
						toast("armor bought", 2, GREEN)
					end
				end)
			end
		end
		if Cfg.autoStim and h and h.Health > 0 and (h.Health / math.max(h.MaxHealth, 1) * 100) < Cfg.stimBelow and not haveStim() and now - lastAuto.stim > 1.5 then
			lastAuto.stim = now
			task.spawn(function()
				toast("auto stim: buying", 2, AMBER)
				Shop.buy({ "stim" })
				while Shop.busy do task.wait(0.1) end
				task.wait(0.4)
				if haveStim() then
					tries.stim = 0
					toast("stim bought", 2, GREEN)
				else
					tries.stim = tries.stim + 1
					if tries.stim < 3 then lastAuto.stim = 0 else tries.stim = 0; toast("stim didn't arrive", 3, RED) end
				end
			end)
		end
	end))
	return m
end

------------------------------------------------------------------ shots fallback (only when the namecall hook is unavailable)
local function buildShots()
	local m = newModule("shots")
	local function hookTool(tool)
		if not tool:IsA("Tool") then return end
		m.track(tool.Activated:Connect(function()
			local handle = tool:FindFirstChild("Handle")
			local info = { t = tick(), muzzle = handle and handle.Position or nil, points = {}, melee = string.find(string.lower(tool.Name), "knife", 1, true) ~= nil }
			local cam = CAM()
			if cam then
				local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
				local bestD
				for _, pl in ipairs(Players:GetPlayers()) do
					local r = pl ~= LP and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					if r then
						local sp, on = cam:WorldToViewportPoint(r.Position)
						if on then
							local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
							if d < 160 and (not bestD or d < bestD) then bestD = d; info.aim = pl end
						end
					end
				end
				local ray = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { LP.Character }
				local res = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
				info.points[1] = res and res.Position or (ray.Origin + ray.Direction * 600)
			end
			Shots.fire(info)
		end))
	end
	local function hookChar(c)
		for _, t in ipairs(c:GetChildren()) do hookTool(t) end
		m.track(c.ChildAdded:Connect(hookTool))
	end
	if LP.Character then hookChar(LP.Character) end
	m.track(LP.CharacterAdded:Connect(hookChar))
	return m
end

local function sid(s)
	s = tostring(s or "")
	if s == "" then return nil end
	if s:find("rbxassetid", 1, true) or s:find("rbxasset://", 1, true) or s:find("http", 1, true) then return s end
	local digits = s:match("%d+")
	return digits and ("rbxassetid://" .. digits) or nil
end


------------------------------------------------------------------ hit effects (every effect has real logic)
local HIT_SOUND_NAMES = { "Off", "Kaiden", "Bubble", "Lazer", "Pick", "Pop", "Rust", "Sans", "Fart", "Big", "Vine", "UwU", "Bruh", "Skeet", "Neverlose", "Fatality", "Bonk", "Minecraft", "Gamesense", "RIFK7", "Bamboo", "Crowbar", "Weeb", "Beep", "Bambi", "Stone", "Old Fatality", "Click", "Ding", "Snow", "Laser", "Mario", "Steve", "Call of Duty", "Bat", "TF2 Critical", "Saber", "Baimware", "Osu", "TF2", "Slime", "Among Us", "One", "Custom" }
Hits.SOUNDS = {
	["Bubble"] = "rbxassetid://6534947588",
	["Lazer"] = "rbxassetid://130791043",
	["Pick"] = "rbxassetid://1347140027",
	["Pop"] = "rbxassetid://198598793",
	["Rust"] = "rbxassetid://1255040462",
	["Sans"] = "rbxassetid://3188795283",
	["Fart"] = "rbxassetid://130833677",
	["Big"] = "rbxassetid://5332005053",
	["Vine"] = "rbxassetid://5332680810",
	["UwU"] = "rbxassetid://8679659744",
	["Bruh"] = "rbxassetid://4578740568",
	["Skeet"] = "rbxassetid://5633695679",
	["Neverlose"] = "rbxassetid://6534948092",
	["Fatality"] = "rbxassetid://6534947869",
	["Bonk"] = "rbxassetid://5766898159",
	["Minecraft"] = "rbxassetid://5869422451",
	["Gamesense"] = "rbxassetid://4817809188",
	["RIFK7"] = "rbxassetid://9102080552",
	["Bamboo"] = "rbxassetid://3769434519",
	["Crowbar"] = "rbxassetid://546410481",
	["Weeb"] = "rbxassetid://6442965016",
	["Beep"] = "rbxassetid://8177256015",
	["Bambi"] = "rbxassetid://8437203821",
	["Stone"] = "rbxassetid://3581383408",
	["Old Fatality"] = "rbxassetid://6607142036",
	["Click"] = "rbxassetid://8053704437",
	["Ding"] = "rbxassetid://7149516994",
	["Snow"] = "rbxassetid://6455527632",
	["Laser"] = "rbxassetid://7837461331",
	["Mario"] = "rbxassetid://2815207981",
	["Steve"] = "rbxassetid://4965083997",
	["Call of Duty"] = "rbxassetid://5952120301",
	["Bat"] = "rbxassetid://3333907347",
	["TF2 Critical"] = "rbxassetid://296102734",
	["Saber"] = "rbxassetid://8415678813",
	["Baimware"] = "rbxassetid://3124331820",
	["Osu"] = "rbxassetid://7149255551",
	["TF2"] = "rbxassetid://2868331684",
	["Slime"] = "rbxassetid://6916371803",
	["Among Us"] = "rbxassetid://5700183626",
	["One"] = "rbxassetid://7380502345",
}
-- (the Hits table is declared near the top)

local function buildHits()
	local m = newModule("hits")
	local fx = Instance.new("Folder")
	fx.Name = "DarkeyeFX"; fx.Parent = workspace
	local g = m.gui("DarkeyeHits", 600)

	local function mkPart(cf, size, col, transp, shape)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Locked = true
		p.CastShadow = false; p.Material = Enum.Material.Neon; p.Color = col; p.Transparency = transp or 0
		if shape then p.Shape = shape end
		p.Size = size; p.CFrame = cf; p.Parent = fx
		return p
	end
	local function life(inst, t) task.delay(t, function() pcall(function() inst:Destroy() end) end) end

	-- on-screen pieces
	-- hit feed: one card per player, rapid hits stack into "-54 x3", with their health bar underneath
	local feedList = Instance.new("Frame")
	feedList.BackgroundTransparency = 1; feedList.Size = UDim2.fromOffset(220, 0); feedList.AutomaticSize = Enum.AutomaticSize.Y; feedList.Parent = g
	local feedLayout = Instance.new("UIListLayout")
	feedLayout.SortOrder = Enum.SortOrder.LayoutOrder; feedLayout.Padding = UDim.new(0, 3); feedLayout.Parent = feedList
	local function placeFeed()
		local pp = tostring(Cfg.hitLogPos)
		local right, center, top = pp:find("Right", 1, true) ~= nil, pp:find("Center", 1, true) ~= nil, pp:find("Top", 1, true) ~= nil
		local ax = center and 0.5 or (right and 1 or 0)
		feedList.AnchorPoint = Vector2.new(ax, top and 0 or 1)
		feedList.Position = UDim2.new(ax, center and 0 or (right and -10 or 10), top and 0 or 1, top and 58 or -90)
		feedLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
		feedLayout.HorizontalAlignment = center and Enum.HorizontalAlignment.Center or (right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left)
	end
	placeFeed()
	local feedLast, feedN = nil, 0
	local function feedFade(e)
		e.token = e.token + 1
		local my = e.token
		task.delay(3.2, function()
			if e.token ~= my or not e.card.Parent then return end
			pcall(function()
				tw(e.card, 0.4, { BackgroundTransparency = 1 }); tw(e.cs, 0.4, { Transparency = 1 })
				for _, d in ipairs({ e.dmgL, e.nameL, e.cntL, e.hpL }) do tw(d, 0.4, { TextTransparency = 1 }) end
				tw(e.fill, 0.4, { BackgroundTransparency = 1 }); tw(e.bar, 0.4, { BackgroundTransparency = 1 })
			end)
			task.delay(0.45, function() pcall(function() e.card:Destroy() end) end)
		end)
	end
	local function addLog(name, dmg, hp, maxhp)
		if not feedList.Parent then return end
		placeFeed()
		local now = tick()
		local frac = math.clamp(hp / math.max(maxhp, 1), 0, 1)
		local hpCol = Color3.fromHSV(frac * 0.33, 0.85, 0.95)
		if feedLast and feedLast.name == name and now - feedLast.t < 1.4 and feedLast.card.Parent then
			feedLast.total = feedLast.total + dmg; feedLast.count = feedLast.count + 1; feedLast.t = now
			feedLast.dmgL.Text = "-" .. feedLast.total; feedLast.cntL.Text = "x" .. feedLast.count
			feedLast.hpL.Text = hp .. " hp"; feedLast.fill.Size = UDim2.new(frac, 0, 1, 0); feedLast.fill.BackgroundColor3 = hpCol
			feedFade(feedLast)
			return
		end
		local cards = {}
		for _, c in ipairs(feedList:GetChildren()) do if c:IsA("Frame") then cards[#cards + 1] = c end end
		if #cards >= 5 then table.sort(cards, function(x, y) return x.LayoutOrder < y.LayoutOrder end); cards[1]:Destroy() end
		feedN = feedN + 1
		local col = dmg >= 40 and Color3.fromRGB(255, 90, 90) or (dmg >= 20 and Color3.fromRGB(255, 170, 80) or Color3.fromRGB(255, 220, 120))
		local card = Instance.new("Frame")
		card.Size = UDim2.fromOffset(212, 30); card.BackgroundColor3 = Color3.fromRGB(14, 14, 21); card.BackgroundTransparency = 0.1
		card.BorderSizePixel = 0; card.LayoutOrder = feedN; card.Parent = feedList
		local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = card
		local cs = stroke(card, col, 1, 0.65)
		local dmgL = label(card, { Text = "-" .. dmg, Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(9, 2), Size = UDim2.fromOffset(52, 22) })
		local nameL = label(card, { Text = name, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.fromRGB(225, 225, 240), TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(60, 2), Size = UDim2.fromOffset(92, 22) })
		local cntL = label(card, { Text = "", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.fromRGB(150, 150, 175), TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromOffset(120, 2), Size = UDim2.fromOffset(34, 22) })
		local hpL = label(card, { Text = hp .. " hp", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = hpCol, TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromOffset(150, 2), Size = UDim2.fromOffset(54, 22) })
		local bar = Instance.new("Frame")
		bar.Position = UDim2.fromOffset(9, 25); bar.Size = UDim2.fromOffset(194, 2); bar.BackgroundColor3 = Color3.fromRGB(34, 34, 48); bar.BorderSizePixel = 0; bar.Parent = card
		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(frac, 0, 1, 0); fill.BackgroundColor3 = hpCol; fill.BorderSizePixel = 0; fill.Parent = bar
		local e = { name = name, total = dmg, count = 1, t = now, card = card, cs = cs, dmgL = dmgL, nameL = nameL, cntL = cntL, hpL = hpL, fill = fill, bar = bar, token = 0 }
		feedLast = e
		feedFade(e)
	end

	local notifL = label(g, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(300, 18),
		TextSize = 14, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.3, Visible = false })
	local notifStamp = 0
	local function notify(text, col)
		notifL.Text = text; notifL.TextColor3 = col; notifL.Visible = true
		notifStamp = notifStamp + 1
		local my = notifStamp
		task.delay(Cfg.hitNotifTime, function() if my == notifStamp then notifL.Visible = false end end)
	end

	local flashF = Instance.new("Frame")
	flashF.Size = UDim2.fromScale(1, 1); flashF.BackgroundTransparency = 1; flashF.BorderSizePixel = 0; flashF.Parent = g
	local function doFlash()
		flashF.BackgroundColor3 = C3(Cfg.flashColor); flashF.BackgroundTransparency = 0.8
		tw(flashF, 0.28, { BackgroundTransparency = 1 })
	end

	local function showMarker()   -- four little ticks around the crosshair that pop outward and fade
		local sz = Cfg.hmSize
		local col = C3(Cfg.hmColor)
		for i = 1, 4 do
			local sx, sy = (i % 2 == 1) and -1 or 1, (i <= 2) and -1 or 1
			local b = Instance.new("Frame")
			b.AnchorPoint = Vector2.new(0.5, 0.5); b.BorderSizePixel = 0; b.BackgroundColor3 = col; b.ZIndex = 20
			b.Size = UDim2.fromOffset(sz * 0.9, 3)
			b.Position = UDim2.new(0.5, sx * sz * 0.55, 0.5, sy * sz * 0.55)
			b.Rotation = (sx * sy == 1) and 45 or -45
			b.Parent = g
			tw(b, 0.3, { BackgroundTransparency = 1, Position = UDim2.new(0.5, sx * sz * 0.95, 0.5, sy * sz * 0.95) })
			life(b, 0.35)
		end
	end

	-- sounds
	local function playHitSound()
		local id
		if Cfg.hitSound == "Custom" then
			id = sid(Cfg.hitCustomId)
		elseif Cfg.hitSound == "Kaiden" then
			id = urlAsset("https://files.catbox.moe/6jl79n.mp3", "DarkeyeKaiden.mp3")
			if not id then return end
		else
			id = Hits.SOUNDS[Cfg.hitSound]
		end
		if not id then return end
		local s = Instance.new("Sound")
		s.SoundId = id; s.Volume = (Cfg.hitSound == "Kaiden") and math.min(Cfg.hitVol * 2.2, 10) or Cfg.hitVol; s.Parent = SoundService
		pcall(function() s:Play() end)
		life(s, 3)
	end

	-- tracer: a line on your screen from your gun to where you hit (stays visible at any distance)
	local function drawBeam(a, b, col, thick, dur, cross)
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5); line.BorderSizePixel = 0; line.BackgroundColor3 = col; line.ZIndex = 15; line.Parent = g
		local x1, x2
		if cross then
			x1, x2 = Instance.new("Frame"), Instance.new("Frame")
			for _, x in ipairs({ x1, x2 }) do
				x.AnchorPoint = Vector2.new(0.5, 0.5); x.BorderSizePixel = 0; x.BackgroundColor3 = col; x.ZIndex = 15; x.Size = UDim2.fromOffset(14, 2); x.Parent = g
			end
			x1.Rotation = 45; x2.Rotation = -45
		end
		local t0 = tick()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local age = tick() - t0
			if age >= dur or not line.Parent then
				conn:Disconnect()
				pcall(function() line:Destroy() end)
				if x1 then pcall(function() x1:Destroy(); x2:Destroy() end) end
				return
			end
			local cam = CAM()
			local pa, pb = cam:WorldToViewportPoint(a), cam:WorldToViewportPoint(b)
			local fade = math.clamp((age / dur) ^ 2, 0, 1)
			if pa.Z > 0 and pb.Z > 0 then
				line.Visible = true
				setLine(line, pa.X, pa.Y, pb.X, pb.Y, math.max(thick, 1.5))
				line.BackgroundTransparency = fade
			else
				line.Visible = false
			end
			if x1 then
				x1.Visible = pb.Z > 0; x2.Visible = pb.Z > 0
				x1.Position = UDim2.fromOffset(pb.X, pb.Y); x2.Position = UDim2.fromOffset(pb.X, pb.Y)
				x1.BackgroundTransparency = fade; x2.BackgroundTransparency = fade
			end
		end)
		m.track(conn)
	end

	local function dmgNumber(pos, dmg)
		local sc = Cfg.dmgScatter
		local anchor = mkPart(CFrame.new(pos + Vector3.new((math.random() - 0.5) * sc * 2, 1.5, (math.random() - 0.5) * sc * 2)),
			Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1), 1)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(110 * Cfg.dmgScale, 34 * Cfg.dmgScale); bb.AlwaysOnTop = true
		bb.Adornee = anchor; bb.Parent = anchor
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.GothamBlack
		t.TextScaled = true; t.Text = "-" .. math.floor(dmg + 0.5); t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeColor3 = Color3.new(0, 0, 0); t.TextStrokeTransparency = Cfg.dmgOutline and 0.1 or 1; t.Parent = bb
		local gr = Instance.new("UIGradient")
		gr.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C3(Cfg.dmgColHigh)),
			ColorSequenceKeypoint.new(0.5, C3(Cfg.dmgColMid)),
			ColorSequenceKeypoint.new(1, C3(Cfg.dmgColLow)),
		})
		gr.Rotation = (Cfg.dmgFlow == "Vertical") and 90 or 0
		gr.Parent = t
		tw(bb, Cfg.dmgDur, { StudsOffsetWorldSpace = Vector3.new(0, Cfg.dmgFloat, 0) }, Enum.EasingStyle.Quad)
		tw(t, Cfg.dmgDur, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		life(anchor, Cfg.dmgDur + 0.15)
	end

	local function burst(pos, col, count, size, dur)
		local a = mkPart(CFrame.new(pos), Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1), 1)
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(col); e.Size = NumberSequence.new(0.35 * size, 0)
		e.Lifetime = NumberRange.new(dur * 0.6, dur); e.Speed = NumberRange.new(8, 20)
		e.SpreadAngle = Vector2.new(360, 360); e.Rate = 0; e.LightEmission = 1; e.Drag = 3
		e.Transparency = NumberSequence.new(0, 1); e.Parent = a
		e:Emit(count)
		life(a, dur + 0.5)
	end

	local function worldFx(pos)
		local col, sc, sp = C3(Cfg.wfxColor), Cfg.wfxScale, math.max(Cfg.wfxSpeed, 0.1)
		local style = Cfg.wfxStyle
		if style == "Ring" then
			local r = mkPart(CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.15, 0.5, 0.5), col, 0.1, Enum.PartType.Cylinder)
			tw(r, 0.5 / sp, { Size = Vector3.new(0.15, 9 * sc, 9 * sc), Transparency = 1 })
			life(r, 0.7 / sp)
		elseif style == "Burst" then
			burst(pos, col, math.floor(30 * sc), 1.2 * sc, 0.8 / sp)
		else
			local s = mkPart(CFrame.new(pos), Vector3.new(0.4, 0.4, 0.4), Color3.new(0, 0, 0), 0, Enum.PartType.Ball)
			s.Material = Enum.Material.SmoothPlastic
			tw(s, 0.25 / sp, { Size = Vector3.new(3.2 * sc, 3.2 * sc, 3.2 * sc) })
			local ring = mkPart(CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.12, 1, 1), col, 0.1, Enum.PartType.Cylinder)
			tw(ring, 0.6 / sp, { Size = Vector3.new(0.12, 8 * sc, 8 * sc), Transparency = 1 })
			task.delay(0.35 / sp, function()
				pcall(function() tw(s, 0.3 / sp, { Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }) end)
			end)
			life(s, 1.2 / sp); life(ring, 0.8 / sp)
		end
	end

	local function originPoint(info)
		if info and info.muzzle then return info.muzzle end
		local r = myRoot()
		if r then return r.Position + Vector3.new(0, 1.5, 0) end
		local cam = CAM()
		return cam and cam.CFrame.Position or Vector3.new()
	end

	local function onHit(p, hum, dmg, pos)
		local info = Shots.last
		local name = p.DisplayName
		local hp = math.max(math.floor(hum.Health + 0.5), 0)
		if Cfg.hitSound ~= "Off" then playHitSound() end
		if Cfg.hitLogs then
			addLog(name, math.floor(dmg + 0.5), hp, hum.MaxHealth)
		end
		if Cfg.hitNotif then notify("Hit " .. name .. "  -" .. math.floor(dmg + 0.5), Color3.fromRGB(255, 255, 255)) end
		if Cfg.hitParticles then burst(pos, C3(Cfg.hitPartColor), Cfg.hitPartCount, Cfg.hitPartSize, Cfg.hitPartDur) end
		if Cfg.screenFlash then doFlash() end
		if Cfg.dmgNums then dmgNumber(pos, dmg) end
		if Cfg.hitTracers then
			local col = Cfg.hitTracerRainbow and Color3.fromHSV((tick() * 0.5) % 1, 1, 1) or C3(Cfg.hitTracerColor)
			drawBeam(originPoint(info), pos, col, Cfg.hitTracerThick, Cfg.hitTracerDur, Cfg.hitTracerStyle == "Line+Cross")
		end
		if Cfg.hitmarker then showMarker() end
		if Cfg.worldFx then worldFx(pos) end
	end

	-- did my last shot cause this damage? returns ok, hitPosition
	local function attributed(root, p)
		local info = Shots.last
		if not info then return false, nil end
		local ping = 0
		pcall(function() ping = LP:GetNetworkPing() end)
		if tick() - info.t > math.clamp(0.45 + ping * 1.5, 0.45, 1.2) then return false, nil end
		info.claims = info.claims or {}
		if info.melee then
			local mr = myRoot()
			if mr and (mr.Position - root.Position).Magnitude < 9 and not info.claims[p] then info.claims[p] = true; return true, root.Position end
			return false, nil
		end
		local best, bd
		for _, pt in ipairs(info.points or {}) do
			local d = (pt - root.Position).Magnitude
			if d <= 8 and (not bd or d < bd) then bd = d; best = pt end
		end
		if best then return true, best end                   -- the bullet landed on them
		if info.aim == p then                                  -- closest player to your crosshair, and your crosshair was really on them
			local cam = CAM()
			if cam then
				local dir = root.Position - cam.CFrame.Position
				if dir.Magnitude > 0.1 and cam.CFrame.LookVector:Dot(dir.Unit) > 0.97 then return true, root.Position end
			end
		end
		return false, nil
	end

	local function trackPlayer(p)
		if p == LP then return end
		local function onChar(c)
			local hum = c:WaitForChild("Humanoid", 8)
			if not hum then return end
			local last = hum.Health
			m.track(hum.HealthChanged:Connect(function(h)
				local dmg = last - h
				last = h
				if dmg > 0.5 then
					local root = c:FindFirstChild("HumanoidRootPart")
					if root then
						local ok, pos = attributed(root, p)
						if ok then onHit(p, hum, dmg, pos) end
					end
				end
			end))
		end
		if p.Character then task.spawn(onChar, p.Character) end
		m.track(p.CharacterAdded:Connect(onChar))
	end
	for _, p in ipairs(Players:GetPlayers()) do trackPlayer(p) end
	m.track(Players.PlayerAdded:Connect(trackPlayer))

	m.onStop = function() pcall(function() fx:Destroy() end) end

	function Hits.test()   -- fake hit on yourself so you can see every enabled effect
		local r = myRoot()
		local hum = myHum()
		if not r or not hum then return end
		local pos = r.Position + Vector3.new(0, 1, -6)
		onHit(LP, hum, 27, pos)
	end
	return m
end

------------------------------------------------------------------ shoot sfx + muting the game's own gun sounds
local SFX = {
	{ name = "Sound 1", id = "rbxassetid://213603013" },
	{ name = "Sound 2", id = "rbxassetid://77281211872190" },
	{ name = "Custom ID", custom = true },
}
local SFX_NAMES = {}
for i, s in ipairs(SFX) do SFX_NAMES[i] = s.name end
local Sfx = {}

function Sfx.play(i, vol)
	local s = SFX[i] or SFX[1]
	local id = s.custom and sid(Cfg.sfxCustomId) or s.id
	if not id then return false end
	local snd = Instance.new("Sound")
	snd.SoundId = id; snd.Volume = vol; snd.Name = "DarkeyeShot"; snd.Parent = SoundService
	pcall(function() snd:Play() end)
	snd.Ended:Connect(function() pcall(function() snd:Destroy() end) end)
	task.delay(8, function() pcall(function() snd:Destroy() end) end)
	return true
end
function Sfx.preview()
	if not Sfx.play(Cfg.sfxChoice, Cfg.sfxVol) then toast("no sound id set for this option", 2, Color3.fromRGB(255, 120, 120)) end
end

function Sfx.remotes()   -- remotes this game uses to play sounds / gun effects
	local out = {}
	for _, d in ipairs(RS:GetDescendants()) do
		if d:IsA("RemoteEvent") then
			local n = string.lower(d.Name)
			if n:find("sound", 1, true) or n:find("audio", 1, true) or n:find("gunshot", 1, true) or n:find("shoot", 1, true) then
				out[#out + 1] = d
			end
		end
	end
	return out
end
function Sfx.scan()
	local list = Sfx.remotes()
	local names = {}
	for _, r in ipairs(list) do names[#names + 1] = r.Name end
	toast("sound remotes found: " .. (#names > 0 and table.concat(names, ", ") or "none"), 5, Color3.fromRGB(110, 255, 150))
	return list
end

local function buildSfx()
	local m = newModule("sfx")
	local origVol = setmetatable({}, { __mode = "k" })
	local learned, shotAt = {}, 0   -- sound ids the game plays right after one of your shots
	local GUN_WORDS = { "shoot", "fire", "shot", "gunshot", "bang", "blast", "boom", "gun" }
	local SKIP_WORDS = { "reload", "equip", "unequip", "click", "empty", "pump", "cock" }
	local function nameMatch(s)
		local n = string.lower(s.Name)
		for _, w in ipairs(SKIP_WORDS) do if n:find(w, 1, true) then return false end end
		for _, w in ipairs(GUN_WORDS) do if n:find(w, 1, true) then return true end end
		return false
	end
	local function mine(s)
		return (LP.Character and s:IsDescendantOf(LP.Character)) or (LP:FindFirstChild("Backpack") and s:IsDescendantOf(LP.Backpack))
	end
	local function shouldMute(s)
		if not Cfg.sfxMute or not s:IsA("Sound") then return false end
		if s.Name == "DarkeyeShot" then return false end
		if learned[s.SoundId] and tick() - shotAt < 0.4 then return true end
		if not (nameMatch(s) or learned[s.SoundId]) then return false end
		if mine(s) then return true end
		if Cfg.sfxMuteAll then
			return s:FindFirstAncestorOfClass("Tool") ~= nil or s:FindFirstAncestorOfClass("Model") ~= nil or s:IsDescendantOf(workspace)
		end
		return false
	end
	local function mute(s)
		if origVol[s] == nil then origVol[s] = s.Volume end
		s.Volume = 0
		if s.IsPlaying then pcall(function() s:Stop() end) end
	end
	local function restore()
		for s, v in pairs(origVol) do pcall(function() s.Volume = v end) end
		origVol = setmetatable({}, { __mode = "k" })
	end
	local function setRemotes(disable)
		if not getconnections then return end
		for _, r in ipairs(Sfx.remotes()) do
			local ok, list = pcall(getconnections, r.OnClientEvent)
			if ok and list then
				for _, c in ipairs(list) do pcall(function() if disable then c:Disable() else c:Enable() end end) end
			end
		end
	end

	-- every sound the game creates while a shot is fired is checked the moment it appears
	m.track(workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") then
			if tick() - shotAt < 0.4 and d.SoundId ~= "" and d.Name ~= "DarkeyeShot" then learned[d.SoundId] = true end
			if shouldMute(d) then mute(d) end
		end
	end))
	m.track(LP.CharacterAdded:Connect(function(c)
		c.DescendantAdded:Connect(function(d) if d:IsA("Sound") and shouldMute(d) then mute(d) end end)
	end))

	local removeShot = Shots.add(function(info)
		shotAt = tick()
		if Cfg.sfxOn and not (info and info.melee) then Sfx.play(Cfg.sfxChoice, Cfg.sfxVol) end   -- no shoot sound for the knife
	end)

	m.launch(function()
		local n, wasMuted = 0, false
		while m.alive do
			task.wait(0.4)
			n = n + 1
			if Cfg.sfxMute then
				wasMuted = true
				local roots = { LP:FindFirstChild("Backpack"), LP.Character }
				if Cfg.sfxMuteAll then
					for _, p in ipairs(Players:GetPlayers()) do if p ~= LP and p.Character then roots[#roots + 1] = p.Character end end
				end
				for _, root in ipairs(roots) do
					for _, d in ipairs(root:GetDescendants()) do
						if d:IsA("Sound") and shouldMute(d) then mute(d) end
					end
				end
				if n % 10 == 1 then
					setRemotes(Cfg.sfxMuteAll)
					local rs = { "SkinAssets", "Assets", "Weapons", "Guns", "Tools" }
					for _, nme in ipairs(rs) do
						local f = RS:FindFirstChild(nme)
						if f then for _, d in ipairs(f:GetDescendants()) do if d:IsA("Sound") and shouldMute(d) then mute(d) end end end
					end
				end
			elseif wasMuted then
				wasMuted = false
				restore(); setRemotes(false)
			end
		end
	end)
	m.onStop = function() removeShot(); restore(); setRemotes(false) end
	return m
end

------------------------------------------------------------------ optimizer (normal + extreme, restorable)
local Opt = {}
local function buildOpt()
	local m = newModule("opt")
	local token = 0
	local light = {}      -- lighting values to put back
	local emitters = {}   -- emitters / effects we switched off
	local mats = {}       -- { part, material, reflectance } only for parts that really changed
	local decals = {}
	local queue, qh, qt = {}, 1, 0
	local addedConn = nil
	local EFFECT = { ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true }
	local function isChar(d)
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character and d:IsDescendantOf(p.Character) then return true end
		end
		return false
	end
	local function handle(d, extreme)
		if d.Parent and d.Parent.Name == "DarkeyeFX" then return end
		local cn = d.ClassName
		if EFFECT[cn] then
			if d.Enabled then emitters[#emitters + 1] = d; d.Enabled = false end
		elseif extreme then
			if d:IsA("BasePart") then
				if d.Material ~= Enum.Material.SmoothPlastic and not isChar(d) then
					mats[#mats + 1] = { d, d.Material, d.Reflectance }
					d.Material = Enum.Material.SmoothPlastic; d.Reflectance = 0
				end
				if d.CastShadow then d.CastShadow = false end
			elseif cn == "Decal" or cn == "Texture" then
				if d.Transparency < 1 then decals[#decals + 1] = { d, d.Transparency }; d.Transparency = 1 end
			end
		end
	end
	local function restoreAll()
		token = token + 1
		for k, v in pairs(light) do pcall(function() k[v[1]] = v[2] end) end
		light = {}
		for _, e in ipairs(emitters) do pcall(function() e.Enabled = true end) end
		for _, t in ipairs(mats) do pcall(function() t[1].Material = t[2]; t[1].Reflectance = t[3] end) end
		for _, t in ipairs(decals) do pcall(function() t[1].Transparency = t[2] end) end
		emitters, mats, decals = {}, {}, {}
		queue, qh, qt = {}, 1, 0
	end
	local function setL(obj, prop, val)
		pcall(function()
			light[obj] = light[obj] or { prop, obj[prop] }
			obj[prop] = val
		end)
	end
	local function applyAll(extreme)
		local my = token
		pcall(function() Lighting.GlobalShadows = false; light[Lighting] = light[Lighting] or { "GlobalShadows", true } end)
		pcall(function() setL(settings().Rendering, "QualityLevel", Enum.QualityLevel.Level01) end)
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("PostEffect") then emitters[#emitters + 1] = c; c.Enabled = false end
			if c:IsA("Atmosphere") then emitters[#emitters + 1] = c; pcall(function() c.Density = 0 end) end
		end
		local terr = workspace:FindFirstChildOfClass("Terrain")
		if terr then
			pcall(function() terr.WaterWaveSize = 0; terr.WaterWaveSpeed = 0 end)
			pcall(function() if sethiddenproperty then sethiddenproperty(terr, "Decoration", false) end end)
		end
		local list = workspace:GetDescendants()
		for i = 1, #list do
			if my ~= token then return end
			handle(list[i], extreme)
			if i % 250 == 0 then task.wait() end   -- spread over frames so the game never freezes
		end
	end
	function Opt.sync()
		restoreAll()
		if addedConn then addedConn:Disconnect(); addedConn = nil end
		if Cfg.opt or Cfg.optExtreme then
			addedConn = workspace.DescendantAdded:Connect(function(d)
				if EFFECT[d.ClassName] or (Cfg.optExtreme and (d:IsA("BasePart") or d.ClassName == "Decal" or d.ClassName == "Texture")) then
					qt = qt + 1; queue[qt] = d
				end
			end)
			m.track(addedConn)
			local my = token
			m.launch(function() applyAll(Cfg.optExtreme) end)
		end
	end
	m.track(RunService.Heartbeat:Connect(function()   -- new things are handled a few per frame, never all at once
		if qh > qt then return end
		local n = 0
		while qh <= qt and n < 12 do
			local d = queue[qh]; queue[qh] = nil; qh = qh + 1; n = n + 1
			if d and d.Parent then pcall(handle, d, Cfg.optExtreme) end
		end
		if qh > qt then queue, qh, qt = {}, 1, 0 end
	end))
	function Opt.setCap(n)
		if setfpscap then
			pcall(setfpscap, n)
			return true
		end
		return false
	end
	m.onStop = restoreAll
	return m
end

------------------------------------------------------------------ animation packs
local PACKS
do
local function P(W, R, J, F, SI, S, C, I1, I2) return { Walk = W, Run = R, Jump = J, Fall = F, SwimIdle = SI, Swim = S, Climb = C, Idle = { I1, I2 } } end
PACKS = {
	["Adidas Sports"] = P(18537392113, 18537384940, 18537380791, 18537367238, 18537387180, 18537389531, 18537363391, 18537376492, 18537371272),
	["Adidas Community"] = P(122150855457006, 82598234841035, 75290611992385, 98600215928904, 109346520324160, 133308483266208, 88763136693023, 122257458498464, 102357151005774),
	["Adidas Aura"] = P(83842218823011, 118320322718866, 109996626521204, 95603166884636, 94922130551805, 134530128383903, 97824616490448, 110211186840347, 114191137265065),
	["Wicked Popular"] = P(92072849924640, 72301599441680, 104325245285198, 121152442762481, 113199415118199, 99384245425157, 131326830509784, 118832222982049, 76049494037641),
	["Elder"] = P(10921111375, 10921104374, 10921107367, 10921105765, 10921110146, 10921108971, 10921100400, 10921101664, 10921102574),
	["Zombie"] = P(10921355261, 616163682, 10921351278, 10921350320, 10921353442, 10921352344, 10921343576, 10921344533, 10921345304),
	["Mage"] = P(10921152678, 10921148209, 10921149743, 10921148939, 10921151661, 10921150788, 10921143404, 10921144709, 10921145797),
	["Catwalk Glam"] = P(109168724482748, 81024476153754, 116936326516985, 92294537340807, 98854111361360, 134591743181628, 119377220967554, 133806214992291, 94970088341563),
	["Astronaut"] = P(10921046031, 10921039308, 10921042494, 10921040576, 10921045006, 10921044000, 10921032124, 10921034824, 10921036806),
	["Wicked Dancing"] = P(73718308412641, 135515454877967, 78508480717326, 78147885297412, 129183123083281, 110657013921774, 129447497744818, 92849173543269, 132238900951109),
	["Werewolf"] = P(10921342074, 10921336997, nil, 10921337907, 10921341319, 10921340419, 10921329322, 10921330408, 10921333667),
	["Superhero"] = P(10921298616, 10921291831, 10921294559, 10921293373, 10921297391, 10921295495, 10921286911, 10921288909, 10921290167),
	["Toy"] = P(10921312010, 10921306285, 10921308158, 10921307241, 10921310341, 10921309319, 10921300839, 10921301576, nil),
	["No Boundaries"] = P(18747074203, 18747070484, 18747069148, 18747062535, 18747071682, 18747073181, 18747060903, 18747067405, 18747063918),
	["NFL"] = P(110358958299415, 117333533048078, 119846112151352, 129773241321032, 79090109939093, 132697394189921, 134630013742019, 92080889861410, 74451233229259),
	["Amazon Unboxed"] = P(90478085024465, 134824450619865, 121454505477205, 94788218468396, 129126268464847, 105962919001086, 121145883950231, 98281136301627, nil),
	["Vampire"] = P(10921326949, 10921320299, 10921322186, 10921321317, 10921325443, 10921324408, 10921314188, 10921315373, nil),
	["Ninja"] = P(656121766, 656118852, 656117878, 656115606, 656121397, 656119721, 656114359, 656117400, 656118341),
	["Robot"] = P(616095330, 616091570, 616090535, 616087089, 616094091, 616092998, 616086039, 616088211, 616089559),
	["Levitation"] = P(616013216, 616010382, 616008936, 616005863, 616012453, 616011509, 616003713, 616006778, 616008087),
	["Stylish"] = P(616146177, 616140816, 616139451, 616134815, 616144772, 616143378, 616133594, 616136790, 616138447),
	["Bubbly"] = P(910034870, 910025107, 910016857, 910001910, 910030921, 910028158, 909997997, 910004836, 910009958),
	["Cartoon"] = P(742640026, 742638842, 742637942, 742637151, 742639812, 742639220, 742636889, 742637544, 742638445),
}
end
local PACK_NAMES = {}
for n in pairs(PACKS) do PACK_NAMES[#PACK_NAMES + 1] = n end
table.sort(PACK_NAMES, function(a, b)
	local aa, bb = a:sub(1, 6) == "Adidas", b:sub(1, 6) == "Adidas"
	if aa ~= bb then return aa end
	return a:lower() < b:lower()
end)

local ANIM_SLOTS = { "Idle", "Walk", "Run", "Jump", "Fall", "Climb", "Swim" }
local Anim = {}
local function buildAnim()
	local m = newModule("anim")
	local orig = setmetatable({}, { __mode = "k" })
	local function ensure(folder, name)
		if not folder then return nil end
		local a = folder:FindFirstChild(name)
		if not a then a = Instance.new("Animation"); a.Name = name; a.Parent = folder end
		return a
	end
	local function setId(obj, id)
		if obj and id then
			if orig[obj] == nil then orig[obj] = obj.AnimationId end
			obj.AnimationId = "rbxassetid://" .. tostring(id)
		end
	end
	local function reset(obj)
		if obj and orig[obj] ~= nil then obj.AnimationId = orig[obj] end
	end
	local function animateOf(char)
		for _ = 1, 40 do
			local a = char:FindFirstChild("Animate")
			if a and a:FindFirstChild("idle") and a:FindFirstChild("walk") and a:FindFirstChild("run") then return a end
			task.wait(0.1)
		end
		return nil
	end
	local function applySlot(animate, slot, pack)   -- pack nil = back to the game's default
		if slot == "Idle" then
			local idle = animate:FindFirstChild("idle")
			local a1, a2 = ensure(idle, "Animation1"), ensure(idle, "Animation2")
			if pack then
				local i1 = pack.Idle[1] or pack.Idle[2]
				setId(a1, i1); setId(a2, pack.Idle[2] or i1)
			else
				reset(a1); reset(a2)
			end
		else
			local map = {
				Walk = { "walk", "WalkAnim", "Walk" }, Run = { "run", "RunAnim", "Run" }, Jump = { "jump", "JumpAnim", "Jump" },
				Fall = { "fall", "FallAnim", "Fall" }, Climb = { "climb", "ClimbAnim", "Climb" },
			}
			if map[slot] then
				local o = ensure(animate:FindFirstChild(map[slot][1]), map[slot][2])
				if pack then setId(o, pack[map[slot][3]]) else reset(o) end
			elseif slot == "Swim" then
				local s1 = ensure(animate:FindFirstChild("swim"), "Swim")
				local s2 = ensure(animate:FindFirstChild("swimidle"), "SwimIdle")
				if pack then setId(s1, pack.Swim); setId(s2, pack.SwimIdle or pack.Swim) else reset(s1); reset(s2) end
			end
		end
	end
	local function refreshAnimate(char, animate)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			for _, t in ipairs(hum:GetPlayingAnimationTracks()) do pcall(function() t:Stop(0) end) end
		end
		animate.Disabled = true
		task.wait(0.06)
		animate.Disabled = false
	end
	function Anim.setSlot(slot, packName)   -- packName "Default" resets that slot
		Cfg.animSlots[slot] = packName; saveCfg()
		local char = LP.Character
		if not char then return false end
		local animate = animateOf(char)
		if not animate then return false end
		applySlot(animate, slot, PACKS[packName])
		refreshAnimate(char, animate)
		return true
	end
	local function applyAll()
		local char = LP.Character
		if not char then return end
		local animate = animateOf(char)
		if not animate then return end
		local any = false
		for slot, name in pairs(Cfg.animSlots) do
			if PACKS[name] then applySlot(animate, slot, PACKS[name]); any = true end
		end
		if any then refreshAnimate(char, animate) end
	end
	local MAPS = { Walk = { "walk", "WalkAnim", "Walk" }, Run = { "run", "RunAnim", "Run" }, Jump = { "jump", "JumpAnim", "Jump" }, Fall = { "fall", "FallAnim", "Fall" }, Climb = { "climb", "ClimbAnim", "Climb" } }
	local function wanted(animate, slot, pack)
		local list = {}
		if slot == "Idle" then
			local idle = animate:FindFirstChild("idle")
			if idle then
				list[#list + 1] = { idle:FindFirstChild("Animation1"), pack.Idle[1] or pack.Idle[2] }
				list[#list + 1] = { idle:FindFirstChild("Animation2"), pack.Idle[2] or pack.Idle[1] }
			end
		elseif MAPS[slot] then
			local f = animate:FindFirstChild(MAPS[slot][1])
			local o = f and f:FindFirstChild(MAPS[slot][2])
			list[1] = { o, pack[MAPS[slot][3]] }
		elseif slot == "Swim" then
			local s1, s2 = animate:FindFirstChild("swim"), animate:FindFirstChild("swimidle")
			list[1] = { s1 and s1:FindFirstChild("Swim"), pack.Swim }
			list[2] = { s2 and s2:FindFirstChild("SwimIdle"), pack.SwimIdle or pack.Swim }
		end
		return list
	end
	local function enforce()   -- whatever resets the animations (respawn, new avatar, the game), they get put straight back
		local char = LP.Character
		local animate = char and char:FindFirstChild("Animate")
		if not animate then return end
		local changed = false
		for slot, name in pairs(Cfg.animSlots) do
			local pack = PACKS[name]
			if pack then
				for _, tgt in ipairs(wanted(animate, slot, pack)) do
					local obj, id = tgt[1], tgt[2]
					if obj and id and obj.AnimationId ~= "rbxassetid://" .. tostring(id) then
						obj.AnimationId = "rbxassetid://" .. tostring(id); changed = true
					end
				end
			end
		end
		if changed then pcall(refreshAnimate, char, animate) end
	end
	m.launch(function() while m.alive do task.wait(0.7); pcall(enforce) end end)
	m.track(LP.CharacterAdded:Connect(function() task.wait(0.8); applyAll() end))
	m.launch(function() task.wait(0.5); applyAll() end)
	return m
end

------------------------------------------------------------------ world / themes (lighting only, restored on unload)
local World = {}
World.SKIES = {
	["Black Storm"] = { Bk = "15502511288", Dn = "15502508460", Ft = "15502510289", Lf = "15502507918", Rt = "15502509398", Up = "15502511911" },
	["Blue Space"] = { Bk = "15536110634", Dn = "15536112543", Ft = "15536116141", Lf = "15536114370", Rt = "15536118762", Up = "15536117282" },
	["Realistic"] = { Bk = "653719502", Dn = "653718790", Ft = "653719067", Lf = "653719190", Rt = "653718931", Up = "653719321" },
	["Pink"] = { Bk = "12216109205", Dn = "12216109875", Ft = "12216109489", Lf = "12216110170", Rt = "12216110471", Up = "12216108877" },
	["Sunset"] = { Bk = "600830446", Dn = "600831635", Ft = "600832720", Lf = "600886090", Rt = "600833862", Up = "600835177" },
	["Purple Sunset"] = { Bk = "264908339", Dn = "264907909", Ft = "264909420", Lf = "264909758", Rt = "264908886", Up = "264907379" },
	["Blue Planet"] = { Bk = "218955819", Dn = "218953419", Ft = "218954524", Lf = "218958493", Rt = "218957134", Up = "218950090" },
	["Summer"] = { Bk = "16648590964", Dn = "16648617436", Ft = "16648595424", Lf = "16648566370", Rt = "16648577071", Up = "16648598180" },
	["Galaxy"] = { Bk = "15983968922", Dn = "15983966825", Ft = "15983965025", Lf = "15983967420", Rt = "15983966246", Up = "15983964246" },
	["Stylized"] = { Bk = "18351376859", Dn = "18351374919", Ft = "18351376800", Lf = "18351376469", Rt = "18351376457", Up = "18351377189" },
	["Classic Clouds"] = { Bk = "144933338", Dn = "144931530", Ft = "144933262", Lf = "144933244", Rt = "144933299", Up = "144931564" },
}
-- sky looks: built from lighting + stars + moon (no asset ids, so they can never go dead)
World.LOOKS = {
	["Galaxy"]   = { night = true, stars = 5000, moon = 24, sun = 4, clock = 0, tint = Color3.fromRGB(165, 120, 255), ambient = Color3.fromRGB(45, 28, 90), fog = Color3.fromRGB(40, 20, 80), sat = 0.25 },
	["Moon"]     = { night = true, stars = 3200, moon = 48, sun = 4, clock = 0, tint = Color3.fromRGB(190, 205, 255), ambient = Color3.fromRGB(60, 72, 105), fog = Color3.fromRGB(35, 45, 75), sat = 0.05 },
	["Sakura"]   = { clock = 17.4, tint = Color3.fromRGB(255, 175, 205), ambient = Color3.fromRGB(160, 100, 130), fog = Color3.fromRGB(255, 185, 210), sat = 0.2 },
	["Aurora"]   = { night = true, stars = 4000, moon = 14, sun = 4, clock = 0, tint = Color3.fromRGB(120, 255, 200), ambient = Color3.fromRGB(20, 70, 70), fog = Color3.fromRGB(15, 60, 70), sat = 0.3 },
	["Crimson"]  = { night = true, stars = 2500, moon = 32, sun = 4, clock = 0, tint = Color3.fromRGB(255, 90, 90), ambient = Color3.fromRGB(90, 20, 25), fog = Color3.fromRGB(70, 10, 15), sat = 0.2 },
	["Midnight"] = { night = true, stars = 6000, moon = 10, sun = 4, clock = 0, tint = Color3.fromRGB(110, 140, 255), ambient = Color3.fromRGB(15, 18, 45), fog = Color3.fromRGB(10, 12, 30), sat = 0.1 },
	["Ocean"]    = { clock = 13, tint = Color3.fromRGB(150, 220, 255), ambient = Color3.fromRGB(70, 120, 150), fog = Color3.fromRGB(140, 210, 240), sat = 0.2 },
	["Dusk"]     = { clock = 18.6, tint = Color3.fromRGB(255, 160, 110), ambient = Color3.fromRGB(130, 75, 70), fog = Color3.fromRGB(255, 150, 100), sat = 0.25 },
}
local SKY_NAMES = { "None", "Black Storm", "Blue Space", "Realistic", "Pink", "Sunset", "Purple Sunset", "Blue Planet", "Summer", "Galaxy", "Stylized", "Classic Clouds", "Custom ID" }
local function buildWorld()
	local m = newModule("world")
	local orig = {}
	local stashed = {}
	local function set(prop, val)
		if orig[prop] == nil then
			local ok, cur = pcall(function() return Lighting[prop] end)
			if ok then orig[prop] = cur end
		end
		pcall(function() Lighting[prop] = val end)
	end
	local PRESETS = {
		Day = { ClockTime = 14, Brightness = 2, Ambient = Color3.fromRGB(70, 70, 70), OutdoorAmbient = Color3.fromRGB(120, 120, 120), FogEnd = 100000 },
		Night = { ClockTime = 0, Brightness = 1, Ambient = Color3.fromRGB(18, 18, 34), OutdoorAmbient = Color3.fromRGB(30, 30, 50) },
		Sunset = { ClockTime = 18, Brightness = 2, Ambient = Color3.fromRGB(120, 70, 50), OutdoorAmbient = Color3.fromRGB(170, 100, 70) },
		Fog = { FogStart = 0, FogEnd = 250, FogColor = Color3.fromRGB(150, 150, 160) },
		Fullbright = { Brightness = 3, ClockTime = 14, GlobalShadows = false, Ambient = Color3.fromRGB(255, 255, 255), OutdoorAmbient = Color3.fromRGB(255, 255, 255) },
	}
	World.presetNames = { "Day", "Night", "Sunset", "Fog", "Fullbright" }
	function World.preset(name)
		local p = PRESETS[name]
		if not p then return end
		for k, v in pairs(p) do set(k, v) end
	end
	function World.clock(t) set("ClockTime", t) end
	function World.bright(b) set("Brightness", b) end
	local function clearSky()
		local old = Lighting:FindFirstChild("DarkeyeSky")
		if old then old:Destroy() end
	end
	local lookKeys = {}
	local function clearLook()
		for k in pairs(lookKeys) do
			if orig[k] ~= nil then pcall(function() Lighting[k] = orig[k] end) end
		end
		lookKeys = {}
		local cc = Lighting:FindFirstChild("DarkeyeCC")
		if cc then cc:Destroy() end
	end
	function World.look(L)
		local function lset(k, v) lookKeys[k] = true; set(k, v) end
		lset("ClockTime", L.clock); lset("Ambient", L.ambient); lset("OutdoorAmbient", L.ambient)
		lset("FogColor", L.fog); lset("FogStart", 0); lset("FogEnd", 2200)
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "DarkeyeCC"; cc.TintColor = L.tint; cc.Saturation = L.sat or 0.1; cc.Contrast = 0.05; cc.Parent = Lighting
		if L.night then   -- blank sky faces = black sky with only the stars and a big moon
			for _, c in ipairs(Lighting:GetChildren()) do
				if c:IsA("Sky") and c.Name ~= "DarkeyeSky" then stashed[c] = c.Parent; c.Parent = nil end
			end
			local sky = Instance.new("Sky")
			sky.Name = "DarkeyeSky"
			sky.SkyboxBk = ""; sky.SkyboxDn = ""; sky.SkyboxFt = ""; sky.SkyboxLf = ""; sky.SkyboxRt = ""; sky.SkyboxUp = ""
			sky.StarCount = L.stars or 3000; sky.MoonAngularSize = L.moon or 20; sky.SunAngularSize = L.sun or 8
			sky.Parent = Lighting
		end
	end
	function World.sky(choice)   -- "None", a look, a name from SKIES, or "Custom ID" (uses Cfg.skyCustom)
		clearSky()
		clearLook()
		if World.LOOKS[choice] then World.look(World.LOOKS[choice]); return end
		local faces
		if choice == "Custom ID" then
			local d = tostring(Cfg.skyCustom or ""):match("%d+")
			if d then faces = { Bk = d, Dn = d, Ft = d, Lf = d, Rt = d, Up = d } end
		else
			faces = World.SKIES[choice]
		end
		if not faces then
			for s, parent in pairs(stashed) do pcall(function() s.Parent = parent end) end
			stashed = {}
			return
		end
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("Sky") and c.Name ~= "DarkeyeSky" then stashed[c] = c.Parent; c.Parent = nil end
		end
		local sky = Instance.new("Sky")
		sky.Name = "DarkeyeSky"
		sky.SkyboxBk = "rbxassetid://" .. faces.Bk; sky.SkyboxDn = "rbxassetid://" .. faces.Dn
		sky.SkyboxFt = "rbxassetid://" .. faces.Ft; sky.SkyboxLf = "rbxassetid://" .. faces.Lf
		sky.SkyboxRt = "rbxassetid://" .. faces.Rt; sky.SkyboxUp = "rbxassetid://" .. faces.Up
		sky.Parent = Lighting
	end
	function World.reset()
		clearLook()
		for k, v in pairs(orig) do pcall(function() Lighting[k] = v end) end
		orig = {}
		World.sky("None")
	end
	m.onStop = World.reset
	if Cfg.clockTime >= 0 then World.clock(Cfg.clockTime) end
	if Cfg.worldBright >= 0 then World.bright(Cfg.worldBright) end
	if Cfg.skyPreset ~= "None" then World.sky(Cfg.skyPreset) end
	return m
end

------------------------------------------------------------------ movement (fly, speed, jump, gravity, wall jump, noclip, no jump cooldown, hitbox)
local Move = {}

local function buildMove()
	local m = newModule("move")
	local g = m.gui("DarkeyeFly", 780)
	local flying, landed, upHeld, downHeld = false, 0, false, false
	local orig = { gravity = workspace.Gravity }
	local origWs, origJp = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
	local expected = nil
	local voidState = nil
	Cfg.voidHide = false; Cfg.desync = false   -- these are actions, they never start switched on
	Cfg.infJump = false; Cfg.noJumpCd = false
	local gravApplied = false
	local ncOrig, hbOrig = {}, setmetatable({}, { __mode = "k" })

	-- mobile fly panel: walk with the stick, hold UP / DOWN
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(78, 108); panel.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
	panel.BackgroundTransparency = 0.1; panel.BorderSizePixel = 0; panel.Visible = false; panel.Parent = g
	stroke(panel, Color3.fromRGB(80, 80, 90), 1, 0)
	applyPos(panel, "flyPanel", UDim2.new(1, -92, 0.5, -54))
	local function pbtn(text, y)
		local b = Instance.new("TextButton")
		b.Position = UDim2.new(0, 5, 0, y); b.Size = UDim2.new(1, -10, 0, 30)
		b.BackgroundColor3 = Color3.fromRGB(26, 26, 30); b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = text; b.TextSize = 10; b.Font = Enum.Font.GothamBold; b.TextColor3 = Color3.fromRGB(225, 225, 232); b.Parent = panel
		return b
	end
	local fbtn, ubtn, dbtn = pbtn("FLY", 5), pbtn("UP", 40), pbtn("DOWN", 73)
	m.track(fbtn.Activated:Connect(function() flying = not flying; landed = 0 end))
	m.track(ubtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then upHeld = true end
	end))
	m.track(ubtn.InputEnded:Connect(function() upHeld = false end))
	m.track(dbtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then downHeld = true end
	end))
	m.track(dbtn.InputEnded:Connect(function() downHeld = false end))
	makeDraggable(m, panel, panel, "flyPanel", nil)

	function Move.toggleFly()
		if Cfg.flyMode == "Toggle" then flying = not flying; landed = 0 else Cfg.fly = not Cfg.fly; saveCfg() end
	end

	local lastGroundT = 0
	m.track(UIS.JumpRequest:Connect(function()
		local hum, root = myHum(), myRoot()
		if not hum or not root or flying then return end
		local grounded = hum.FloorMaterial ~= Enum.Material.Air or tick() - lastGroundT < 0.2
		local power = Cfg.jumpOn and Cfg.jumpPower or math.max(hum.JumpPower, 50)
		if Cfg.infJump or Cfg.noJumpCd or (Cfg.jumpOn and grounded) then
			if Cfg.infJump or grounded then
				pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end)
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, power, v.Z)
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
				if Cfg.jumpOn then   -- make sure the full jump power really applies (carrying someone / standing still can cut it short)
					task.delay(0.05, function()
						local r2 = myRoot()
						if r2 then
							local v2 = r2.AssemblyLinearVelocity
							if v2.Y > 0 and v2.Y < power * 0.9 then r2.AssemblyLinearVelocity = Vector3.new(v2.X, power, v2.Z) end
						end
					end)
				end
			end
		end
	end))

	local function step(dt)
		panel.Visible = Cfg.fly and Cfg.flyPanel and not isPC()
		local hum, root = myHum(), myRoot()
		if not hum or not root or hum.Health <= 0 then expected = nil; return end
		local char = LP.Character
		if hum.FloorMaterial ~= Enum.Material.Air then lastGroundT = tick() end

		-- speed / jump are re-applied every frame at the last render priority, so the game can't overwrite them
		if Cfg.speedOn and Cfg.speedMethod == "WalkSpeed" then
			if origWs[hum] == nil then origWs[hum] = hum.WalkSpeed end
			if hum.WalkSpeed ~= Cfg.walkSpeed then hum.WalkSpeed = Cfg.walkSpeed end
		else
			if origWs[hum] ~= nil then hum.WalkSpeed = origWs[hum]; origWs[hum] = nil end
			local md = hum.MoveDirection
			if Cfg.speedOn and md.Magnitude > 0.1 then
				if Cfg.speedMethod == "Velocity" then   -- sets your sideways speed directly
					local v = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(md.X * Cfg.walkSpeed, v.Y, md.Z * Cfg.walkSpeed)
				elseif Cfg.speedMethod == "CFrame" then   -- slides you forward every frame (adds on top of normal walking)
					root.CFrame = root.CFrame + md * math.max(Cfg.walkSpeed - hum.WalkSpeed, 0) * dt
				end
			end
		end
		if Cfg.jumpOn and Cfg.jumpMethod == "JumpPower" then
			if origJp[hum] == nil then origJp[hum] = { hum.UseJumpPower, hum.JumpPower, hum.JumpHeight } end
			hum.UseJumpPower = true
			if hum.JumpPower ~= Cfg.jumpPower then hum.JumpPower = Cfg.jumpPower end
		elseif origJp[hum] ~= nil then
			local o = origJp[hum]
			hum.UseJumpPower = o[1]; hum.JumpPower = o[2]; hum.JumpHeight = o[3]; origJp[hum] = nil
		end
		if Cfg.gravityOn then
			workspace.Gravity = Cfg.gravity; gravApplied = true
		elseif gravApplied then
			workspace.Gravity = orig.gravity; gravApplied = false
		end
		if Cfg.noJumpCd then pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end) end

		if voidState and voidState.plat then   -- the hidden floor follows you
			voidState.plat.Position = Vector3.new(root.Position.X, voidState.y - 3, root.Position.Z)
		end

		if Cfg.fly then
			if Cfg.flyMode == "Always" then flying = true end
			if flying then
				local up = upHeld or (isPC() and UIS:IsKeyDown(Enum.KeyCode.Space))
				local down = downHeld or (isPC() and (UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.LeftControl)))
				local vert = up and 1 or (down and -1 or 0)
				local move = hum.MoveDirection * Cfg.flySpeed + Vector3.new(0, vert * Cfg.flySpeed, 0)
				if Cfg.flyMethod == "Velocity" then
					root.AssemblyLinearVelocity = move
					expected = nil
				else
					-- CFrame fly: no velocity for the server to flag, and if the game snaps you back we put you where you were
					if expected and (root.Position - expected).Magnitude > 14 then
						root.CFrame = CFrame.new(expected) * root.CFrame.Rotation
					end
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = root.CFrame + move * dt
					expected = root.Position
				end
				if Cfg.flyMode == "Jump" then
					if hum.FloorMaterial ~= Enum.Material.Air and not up then
						landed = landed + dt
						if landed > 0.25 then flying = false; expected = nil end
					else
						landed = 0
					end
				end
			else
				expected = nil
			end
		else
			flying = false; expected = nil
		end

		if Cfg.wallJump and (hum.Jump or (isPC() and UIS:IsKeyDown(Enum.KeyCode.Space))) then
			local dir = (hum.MoveDirection.Magnitude > 0.1) and hum.MoveDirection or root.CFrame.LookVector
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local flat = Vector3.new(dir.X, 0, dir.Z)
			if flat.Magnitude < 0.01 then flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) end
			flat = flat.Unit
			local low = workspace:Raycast(root.Position, flat * 3, params)
			local high = workspace:Raycast(root.Position + Vector3.new(0, 3.2, 0), flat * 3, params)
			local v = root.AssemblyLinearVelocity
			if low and high then
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, Cfg.wallPower, v.Z * 0.2)   -- climbing the wall
			elseif low and not high then
				root.AssemblyLinearVelocity = flat * 14 + Vector3.new(0, 24, 0)                  -- top reached: hop over the edge, no more sticking to roofs
			end
		end
	end
	pcall(function() RunService:UnbindFromRenderStep("DarkeyeMove") end)
	RunService:BindToRenderStep("DarkeyeMove", Enum.RenderPriority.Last.Value, step)

	m.track(RunService.Stepped:Connect(function()
		local char = LP.Character
		if not char then return end
		if Cfg.noclip then
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide then ncOrig[p] = true; p.CanCollide = false end
			end
		elseif next(ncOrig) ~= nil then
			for p in pairs(ncOrig) do pcall(function() p.CanCollide = true end) end
			ncOrig = {}
		end
	end))

	-- hitbox expander: originals are kept on the part itself, so turning it off always puts everything back
	-- void hide: puts you under the map on a hidden floor, turning it off puts you back where you were	-- void hide: puts you under the map on a hidden floor, turning it off puts you back where you were
	function Move.voidHide(on)
		local root = myRoot()
		if on then
			if voidState or not root then Cfg.voidHide = voidState ~= nil; return end
			local y = (workspace.FallenPartsDestroyHeight or -500) + 80
			local plat = Instance.new("Part")
			plat.Anchored = true; plat.Size = Vector3.new(60, 2, 60); plat.Transparency = 1; plat.CanCollide = true
			plat.Position = Vector3.new(root.Position.X, y - 3, root.Position.Z); plat.Parent = workspace
			voidState = { cf = root.CFrame, plat = plat, y = y }
			root.CFrame = CFrame.new(root.Position.X, y + 3, root.Position.Z)
			root.AssemblyLinearVelocity = Vector3.zero
			Cfg.voidHide = true
		else
			if not voidState then Cfg.voidHide = false; return end
			local r2 = myRoot()
			if r2 then r2.CFrame = voidState.cf; r2.AssemblyLinearVelocity = Vector3.zero end
			pcall(function() voidState.plat:Destroy() end)
			voidState = nil
			Cfg.voidHide = false
		end
	end

	-- desync: slows how often your position is sent to the server (needs an executor with setfflag)
	function Move.desync(on)
		if not setfflag then
			toast("your executor can't set fflags so desync won't work", 3.5, Color3.fromRGB(255, 120, 120))
			Cfg.desync = false
			for _, fn in ipairs(renderers) do pcall(fn) end
			return
		end
		pcall(function() setfflag("DFIntS2PhysicsSenderRate", on and "1" or "15") end)
		Cfg.desync = on
		toast(on and "desync on (others see you lag behind)" or "desync off", 2.5)
	end

	m.onStop = function()
		pcall(function() RunService:UnbindFromRenderStep("DarkeyeMove") end)
		pcall(Move.voidHide, false)
		pcall(function() if setfflag and Cfg.desync then setfflag("DFIntS2PhysicsSenderRate", "15") end end)
		local hum = myHum()
		if hum then
			if origWs[hum] ~= nil then hum.WalkSpeed = origWs[hum] end
			if origJp[hum] ~= nil then local o = origJp[hum]; hum.UseJumpPower = o[1]; hum.JumpPower = o[2]; hum.JumpHeight = o[3] end
		end
		if gravApplied then workspace.Gravity = orig.gravity end
		for p in pairs(ncOrig) do pcall(function() p.CanCollide = true end) end
	end
	return m
end

------------------------------------------------------------------ anonymous mode (event driven: no lag, rewrites text the moment it appears)
local Anon = {}
local ANON_NAME = "Anonymous"
do
local LEET = { ["0"] = "o", ["1"] = "i", ["3"] = "e", ["4"] = "a", ["5"] = "s", ["7"] = "t", ["8"] = "b", ["@"] = "a", ["$"] = "s", ["!"] = "i" }
local function normName(s)
	s = tostring(s or ""):lower()
	s = s:gsub("[0134578@%$!]", function(c) return LEET[c] end)
	s = s:gsub("[^%a]", "")
	s = s:gsub("(.)%1+", "%1")
	return s
end
local function lev(a, b)
	local la, lb = #a, #b
	if la == 0 then return lb end
	if lb == 0 then return la end
	local prev, cur = {}, {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		cur[0] = i
		for j = 1, lb do
			local cost = (a:byte(i) == b:byte(j)) and 0 or 1
			cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
		end
		prev, cur = cur, prev
	end
	return prev[lb]
end
local formsCache = { key = "", list = {} }
local function myForms()
	local key = LP.DisplayName .. "|" .. LP.Name
	if formsCache.key ~= key then
		formsCache.key = key
		formsCache.list = {}
		for _, n in ipairs({ LP.DisplayName, LP.Name }) do
			local f = normName(n)
			if #f >= 3 then formsCache.list[#formsCache.list + 1] = f end
		end
	end
	return formsCache.list
end
local wordCache = {}
local wordCount = 0
local function matchesMe(word)
	local hit = wordCache[word]
	if hit ~= nil then return hit end
	local w = normName(word)
	local M = #w
	local res = false
	if M >= 3 then
		for _, nn in ipairs(myForms()) do
			local L = #nn
			if w == nn then res = true; break end
			if L >= 4 and M >= 4 then
				if w:find(nn, 1, true) or nn:find(w, 1, true) then res = true; break end
				if math.abs(M - L) <= 2 and lev(w, nn) <= math.max(1, math.floor(L / 4)) then res = true; break end
			end
		end
	end
	wordCount = wordCount + 1
	if wordCount > 4000 then wordCache = {}; wordCount = 0 end
	wordCache[word] = res
	return res
end
function Anon.scrub(text)
	text = tostring(text or "")
	for _, name in ipairs({ LP.DisplayName, LP.Name }) do
		if #name >= 2 then
			local lower, nl, out, i = text:lower(), name:lower(), "", 1
			while true do
				local a, b = lower:find(nl, i, true)
				if not a then out = out .. text:sub(i); break end
				out = out .. text:sub(i, a - 1) .. ANON_NAME
				i = b + 1
			end
			text = out
		end
	end
	return (text:gsub("%S+", function(word)
		if word == ANON_NAME then return word end
		local pre, core2, post = word:match("^([^%w]*)(.-)([^%w]*)$")
		if core2 ~= "" and matchesMe(core2) then return pre .. ANON_NAME .. post end
		return word
	end))
end
function Anon.scrubRich(text)
	if not text:find("<", 1, true) then return Anon.scrub(text) end
	local out, i = {}, 1
	while i <= #text do
		local a, b = text:find("<[^>]*>", i)
		if not a then out[#out + 1] = Anon.scrub(text:sub(i)); break end
		if a > i then out[#out + 1] = Anon.scrub(text:sub(i, a - 1)) end
		out[#out + 1] = text:sub(a, b)
		i = b + 1
	end
	return table.concat(out)
end
end

local function isDarkeyeGui(inst)   -- our own guis are never touched
	local cur = inst
	while cur and cur.Parent do
		if cur:IsA("ScreenGui") and cur.Name:sub(1, 7) == "Darkeye" then return true end
		cur = cur.Parent
	end
	return false
end

local function buildAnon()
	local m = newModule("anon")
	local saved = setmetatable({}, { __mode = "k" })
	local stash = setmetatable({}, { __mode = "k" })
	local textOrig = setmetatable({}, { __mode = "k" })
	local hooked = setmetatable({}, { __mode = "k" })
	local busy = false
	local uid = tostring(LP.UserId)
	local function keep(inst, prop, val)
		saved[inst] = saved[inst] or {}
		if saved[inst][prop] == nil then saved[inst][prop] = inst[prop] end
		inst[prop] = val
	end
	local function fixText(d)
		if busy or not Cfg.anon then return end
		local t = d.Text
		if t == "" or #t > 400 then return end
		local ns = Anon.scrubRich(t)
		if ns ~= t then
			textOrig[d] = textOrig[d] or {}
			if textOrig[d].text == nil then textOrig[d].text = t end
			busy = true; d.Text = ns; busy = false
		end
	end
	local function fixImage(d)
		if busy or not Cfg.anon then return end
		local img = d.Image
		if img ~= "" and img:find(uid, 1, true) then
			textOrig[d] = textOrig[d] or {}
			if textOrig[d].image == nil then textOrig[d].image = img end
			busy = true; d.Image = ""; busy = false
		end
	end
	local function hookText(d)
		if hooked[d] then return end
		hooked[d] = d:GetPropertyChangedSignal("Text"):Connect(function() fixText(d) end)
	end
	local function hookImage(d)
		if hooked[d] then return end
		hooked[d] = d:GetPropertyChangedSignal("Image"):Connect(function() fixImage(d) end)
	end
	local function watch(d)   -- only labels that contained your name are watched afterwards
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			if isDarkeyeGui(d) then return end
			fixText(d)
			if textOrig[d] then hookText(d) end
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			if isDarkeyeGui(d) then return end
			fixImage(d)
			if textOrig[d] and textOrig[d].image then hookImage(d) end
		end
	end
	local function restoreAll()
		for inst, props in pairs(saved) do
			for k, v in pairs(props) do pcall(function() inst[k] = v end) end
		end
		saved = setmetatable({}, { __mode = "k" })
		for inst, parent in pairs(stash) do pcall(function() inst.Parent = parent end) end
		stash = setmetatable({}, { __mode = "k" })
		busy = true
		for inst, o in pairs(textOrig) do
			pcall(function()
				if o.text ~= nil then inst.Text = o.text end
				if o.image ~= nil then inst.Image = o.image end
			end)
		end
		busy = false
		textOrig = setmetatable({}, { __mode = "k" })
	end
	local function apply(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.DisplayName ~= ANON_NAME then keep(hum, "DisplayName", ANON_NAME) end
		for _, d in ipairs(char:GetChildren()) do
			if d:IsA("Accessory") then
				local h = d:FindFirstChild("Handle")
				if h and h:IsA("BasePart") and h.Transparency ~= 1 then keep(h, "Transparency", 1) end
			elseif d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
				if stash[d] == nil then stash[d] = d.Parent end
				d.Parent = nil
			elseif d:IsA("BodyColors") then
				local fake = Color3.fromRGB(163, 162, 165)
				for _, prop in ipairs({ "HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3" }) do
					if d[prop] ~= fake then keep(d, prop, fake) end
				end
			end
		end
		local head = char:FindFirstChild("Head")
		local face = head and head:FindFirstChildOfClass("Decal")
		if face and face.Transparency ~= 1 then keep(face, "Transparency", 1) end
	end

	-- new things are put in a queue and looked at a few per frame, so it never causes a lag spike
	local roots = { CoreGui, PG }
	if gethui then pcall(function() local h = gethui(); if h and h ~= CoreGui then roots[#roots + 1] = h end end) end
	local queue, qh, qt = {}, 1, 0
	local function isUiText(d) return d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("ImageLabel") or d:IsA("ImageButton") end
	for _, root in ipairs(roots) do
		m.track(root.DescendantAdded:Connect(function(d)
			if Cfg.anon and isUiText(d) then qt = qt + 1; queue[qt] = d end
		end))
	end
	m.track(RunService.Heartbeat:Connect(function()
		local n = 0
		while qh <= qt and n < 20 do
			local d = queue[qh]; queue[qh] = nil; qh = qh + 1; n = n + 1
			if d and d.Parent then pcall(watch, d) end
		end
		if qh > qt then queue, qh, qt = {}, 1, 0 end
	end))
	local function sweep()
		local n = 0
		for _, root in ipairs(roots) do
			for _, d in ipairs(root:GetDescendants()) do
				if isUiText(d) then qt = qt + 1; queue[qt] = d end
				n = n + 1
				if n % 300 == 0 then task.wait() end
			end
		end
	end

	local TCS = game:GetService("TextChatService")
	local origCb = nil
	pcall(function()
		origCb = TCS.OnIncomingMessage
		TCS.OnIncomingMessage = function(msg)
			local props = Instance.new("TextChatMessageProperties")
			if origCb then
				local ok, r = pcall(origCb, msg)
				if ok and typeof(r) == "Instance" then props = r end
			end
			if Cfg.anon then
				props.Text = Anon.scrub(props.Text ~= "" and props.Text or msg.Text)
				if msg.TextSource and msg.TextSource.UserId == LP.UserId then
					props.PrefixText = ANON_NAME .. ":"
				else
					props.PrefixText = Anon.scrub(props.PrefixText ~= "" and props.PrefixText or msg.PrefixText)
				end
			end
			return props
		end
	end)

	local was = false
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			if Cfg.anon then
				if not was then was = true; task.spawn(sweep) end
				local c = LP.Character
				if c then pcall(apply, c) end
			elseif was then
				was = false
				restoreAll()
				for d, conn in pairs(hooked) do pcall(function() conn:Disconnect() end) end
				hooked = setmetatable({}, { __mode = "k" })
			end
		end
	end)
	function Anon.name() return Cfg.anon and ANON_NAME or LP.DisplayName end
	m.onStop = function()
		restoreAll()
		for d, conn in pairs(hooked) do pcall(function() conn:Disconnect() end) end
		pcall(function() TCS.OnIncomingMessage = origCb end)
	end
	return m
end

------------------------------------------------------------------ safety: anti-afk, auto uncap, lag notifier, watermark (movable)
local Safety = {}
local function buildSafety()
	local m = newModule("safety")
	local VU = game:GetService("VirtualUser")
	m.track(LP.Idled:Connect(function()
		if Cfg.antiAfk then pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end) end
	end))
	local function uncap() if Cfg.autoUncap and setfpscap then pcall(setfpscap, 9999) end end
	uncap()
	m.track(LP.CharacterAdded:Connect(function() task.wait(1); uncap() end))
	m.launch(function() while m.alive do task.wait(30); uncap() end end)

	local g = m.gui("DarkeyeWatermark", 650)
	local wm = label(g, { Text = Cfg.watermarkText, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 0.25, TextStrokeTransparency = 0.6, Size = UDim2.fromOffset(260, 14) })
	local function placeWm()
		local p = tostring(Cfg.watermarkPos)
		local right, center, top = p:find("Right", 1, true) ~= nil, p:find("Center", 1, true) ~= nil, p:find("Top", 1, true) ~= nil
		local ax = center and 0.5 or (right and 1 or 0)
		wm.AnchorPoint = Vector2.new(ax, top and 0 or 1)
		wm.Position = UDim2.new(ax, center and 0 or (right and -10 or 10), top and 0 or 1, top and 4 or -6)
		wm.TextXAlignment = center and Enum.TextXAlignment.Center or (right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left)
		wm.Text = Cfg.watermarkText
		wm.Visible = Cfg.watermark
	end
	placeWm()
	Safety.placeWm = placeWm

	local lastLag, acc, frames = 0, 0, 0
	local AMBER2 = Color3.fromRGB(255, 200, 70)
	m.track(RunService.Heartbeat:Connect(function(dt)
		acc = acc + dt; frames = frames + 1
		if dt > 0.6 and Cfg.lagNotify and tick() - lastLag > 8 then
			lastLag = tick()
			toast("lag spike: the game froze for " .. string.format("%.1f", dt) .. "s", 4, AMBER2)
		end
	end))
	m.launch(function()
		local lastFps = 0
		while m.alive do
			task.wait(2)
			placeWm()
			if Cfg.lagNotify then
				local ping = 0
				pcall(function() ping = LP:GetNetworkPing() * 1000 end)
				local fps = frames / math.max(acc, 0.001)
				acc, frames = 0, 0
				if ping > Cfg.lagPing and tick() - lastLag > 10 then lastLag = tick(); toast("high ping: " .. math.floor(ping) .. " ms", 4, AMBER2) end
				if fps < Cfg.lagFps and tick() - lastFps > 10 then lastFps = tick(); toast("low fps: " .. math.floor(fps), 4, AMBER2) end
			else
				acc, frames = 0, 0
			end
		end
	end)
	return m
end

------------------------------------------------------------------ radar: 2D circle + 3D radar, air indicator, everything adjustable
local function buildRadar()
	local m = newModule("radar")
	local g = m.gui("DarkeyeRadar", 640)
	local f2, dots2, f3, vf3, dots3, cam3
	local envPool, envFolder, envT, envCenter = {}, nil, 0, nil
	ResetPos.radar = function()
		if f2 then f2.Position = UDim2.new(0, 14, 0.28, 0) end
		if f3 then f3.Position = UDim2.new(0, 14, 0.62, 0) end
	end
	local airCache = setmetatable({}, { __mode = "k" })
	local function airborne(p, root, char, now)
		local c = airCache[p]
		if c and now - c.t < 0.15 then return c.v end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char }
		local res = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params)
		local v = res == nil
		airCache[p] = { t = now, v = v }
		return v
	end
	local function dotColor(p)
		if isTargeted(p) then return RED_TARGET end
		if isWhitelisted(p) then return WL_COLOR end
		return C3(Cfg.radarColor)
	end
	local function rel(root, cam, p, range, now)
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not r or not hum or hum.Health <= 0 then return nil end
		local d = r.Position - root.Position
		local x, y
		if Cfg.radarRotate then
			local look = cam.CFrame.LookVector
			local fwd = Vector3.new(look.X, 0, look.Z)
			if fwd.Magnitude < 0.01 then fwd = Vector3.new(0, 0, -1) else fwd = fwd.Unit end
			local right = Vector3.new(-fwd.Z, 0, fwd.X)
			x, y = d:Dot(right) / range, -d:Dot(fwd) / range
		else
			x, y = d.X / range, d.Z / range
		end
		return x, y, d.Y, airborne(p, r, c, now)
	end
	local function build2()
		local R = Cfg.radarSize
		f2 = Instance.new("Frame")
		f2.Size = UDim2.fromOffset(R, R); f2.BackgroundColor3 = C3(Cfg.radarBg); f2.BackgroundTransparency = Cfg.radarAlpha; f2.BorderSizePixel = 0; f2.Parent = g
		round(f2, R / 2)
		stroke(f2, C3(Cfg.radarRing), 1.4, 0.15)
		applyPos(f2, "radar", UDim2.new(0, 14, 0.28, 0))
		for _, fr in ipairs({ 0.66, 0.33 }) do
			local ring = Instance.new("Frame")
			ring.AnchorPoint = Vector2.new(0.5, 0.5); ring.Position = UDim2.fromScale(0.5, 0.5); ring.Size = UDim2.fromScale(fr, fr)
			ring.BackgroundTransparency = 1; ring.Parent = f2
			round(ring, 999); stroke(ring, Color3.fromRGB(120, 120, 135), 1, 0.6)
		end
		for _, a in ipairs({ 0, 90 }) do
			local ln = Instance.new("Frame")
			ln.AnchorPoint = Vector2.new(0.5, 0.5); ln.Position = UDim2.fromScale(0.5, 0.5); ln.Size = UDim2.new(1, -8, 0, 1)
			ln.Rotation = a; ln.BorderSizePixel = 0; ln.BackgroundColor3 = Color3.fromRGB(120, 120, 135); ln.BackgroundTransparency = 0.7; ln.Parent = f2
		end
		local me = Instance.new("Frame")
		me.Name = "me"; me.AnchorPoint = Vector2.new(0.5, 0.5); me.Position = UDim2.fromScale(0.5, 0.5)
		me.BorderSizePixel = 0; me.ZIndex = 5; me.Parent = f2
		round(me, 6)
		dots2 = {}
		makeDraggable(m, f2, f2, "radar", nil)
	end
	local function build3()
		local S = Cfg.radar3dSize
		f3 = Instance.new("Frame")
		f3.Size = UDim2.fromOffset(S, S); f3.BackgroundColor3 = C3(Cfg.radarBg); f3.BackgroundTransparency = Cfg.radarAlpha; f3.BorderSizePixel = 0; f3.Parent = g
		stroke(f3, C3(Cfg.radarRing), 1.4, 0.15)
		applyPos(f3, "radar3d", UDim2.new(0, 14, 0.62, 0))
		vf3 = Instance.new("ViewportFrame")
		vf3.Size = UDim2.fromScale(1, 1); vf3.BackgroundTransparency = 1; vf3.Parent = f3
		cam3 = Instance.new("Camera")
		cam3.FieldOfView = 40; cam3.Parent = vf3
		vf3.CurrentCamera = cam3
		local disc = Instance.new("Part")
		disc.Anchored = true; disc.CanCollide = false; disc.Shape = Enum.PartType.Cylinder
		disc.Size = Vector3.new(0.2, 20, 20); disc.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
		disc.Color = Color3.fromRGB(35, 38, 52); disc.Material = Enum.Material.SmoothPlastic; disc.Transparency = 0.3; disc.Parent = vf3
		for _, rr in ipairs({ 20, 13, 6.5 }) do
			local ring = Instance.new("Part")
			ring.Anchored = true; ring.CanCollide = false; ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.12, rr, rr); ring.CFrame = CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Color = Color3.fromRGB(150, 155, 180); ring.Material = Enum.Material.Neon; ring.Transparency = 0.8; ring.Parent = vf3
		end
		local me = Instance.new("Part")
		me.Name = "me"; me.Anchored = true; me.CanCollide = false; me.Shape = Enum.PartType.Ball
		me.Material = Enum.Material.Neon; me.Parent = vf3
		local cone = Instance.new("Part")   -- where you are looking
		cone.Name = "cone"; cone.Anchored = true; cone.CanCollide = false; cone.Material = Enum.Material.Neon; cone.Transparency = 0.5
		cone.Size = Vector3.new(0.15, 0.15, 7); cone.Color = Color3.fromRGB(70, 255, 120); cone.Parent = vf3
		dots3 = {}
		envPool, envT, envCenter = {}, 0, nil
		envFolder = Instance.new("Model"); envFolder.Name = "env"; envFolder.Parent = vf3
		makeDraggable(m, f3, f3, "radar3d", nil)
	end
	local function kill2() if f2 then f2:Destroy(); f2 = nil; dots2 = nil end end
	local function kill3() if f3 then f3:Destroy(); f3 = nil; vf3 = nil; dots3 = nil; envPool = {}; envFolder = nil end end

	m.track(RunService.RenderStepped:Connect(function()
		local root, cam = myRoot(), CAM()
		local want2, want3 = Cfg.radar, Cfg.radar3d
		if want2 and not f2 then build2() elseif not want2 and f2 then kill2() end
		if want3 and not f3 then build3() elseif not want3 and f3 then kill3() end
		if not root or not cam then return end
		local range, now = Cfg.radarRange, tick()
		local ds = Cfg.radarDot
		if f2 then
			local R = Cfg.radarSize
			if f2.Size.X.Offset ~= R then f2.Size = UDim2.fromOffset(R, R); round(f2, R / 2) end
			f2.BackgroundColor3 = C3(Cfg.radarBg); f2.BackgroundTransparency = Cfg.radarAlpha
			local me = f2:FindFirstChild("me")
			if me then me.Size = UDim2.fromOffset(ds + 2, ds + 2); me.BackgroundColor3 = C3(Cfg.radarSelf) end
			local seen = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and espAllowed(p) then
					local x, y, dy, air = rel(root, cam, p, range, now)
					if x then
						seen[p] = true
						local dot = dots2[p]
						if not dot then
							dot = Instance.new("Frame")
							dot.AnchorPoint = Vector2.new(0.5, 0.5); dot.BorderSizePixel = 0; dot.ZIndex = 4; dot.Parent = f2
							round(dot, 99)
							dot.Name = "dot"
							local st = stroke(dot, Color3.new(1, 1, 1), 1.5, 1)
							dots2[p] = dot
						end
						local mag = math.sqrt(x * x + y * y)
						local far = mag > 1
						if far then x, y = x / mag, y / mag end
						dot.Position = UDim2.new(0.5, x * (R / 2 - 5), 0.5, y * (R / 2 - 5))
						local col = dotColor(p)
						local sz = air and ds + 3 or ds
						dot.Size = UDim2.fromOffset(sz, sz)
						dot.BackgroundTransparency = (far and 0.6) or (air and 1 or 0)   -- in the air = hollow ring
						dot.BackgroundColor3 = col
						local st = dot:FindFirstChildOfClass("UIStroke")
						if st then st.Transparency = air and 0 or 1; st.Color = C3(Cfg.radarAir); st.Thickness = 2 end
					end
				end
			end
			for p, dot in pairs(dots2) do
				if not seen[p] then dot:Destroy(); dots2[p] = nil end
			end
		end
		if f3 then
			local S = Cfg.radar3dSize
			if f3.Size.X.Offset ~= S then f3.Size = UDim2.fromOffset(S, S) end
			f3.BackgroundColor3 = C3(Cfg.radarBg); f3.BackgroundTransparency = Cfg.radarAlpha
			local k = 9.5 / math.max(range, 1)   -- studs -> radar units
			local tilt = math.rad(Cfg.radar3dTilt)
			local look = Vector3.new(0, 0, -1)
			if Cfg.radarRotate then
				local lv = cam.CFrame.LookVector
				local flat = Vector3.new(lv.X, 0, lv.Z)
				if flat.Magnitude > 0.01 then look = flat.Unit end
			end
			-- the camera circles the map instead of the map being turned, so the map and the dots always agree
			cam3.CFrame = CFrame.lookAt(Vector3.new(-look.X * math.cos(tilt) * 22, math.sin(tilt) * 22, -look.Z * math.cos(tilt) * 22), Vector3.new(0, 0, 0))
			local me = vf3:FindFirstChild("me")
			if me then me.Size = Vector3.new(ds / 5 + 0.4, ds / 5 + 0.4, ds / 5 + 0.4); me.Color = C3(Cfg.radarSelf); me.Position = Vector3.new(0, 0.6, 0) end
			local cone = vf3:FindFirstChild("cone")
			if cone then cone.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, 0) + look * 3.7, Vector3.new(0, 0.6, 0) + look * 8) end

			-- the real map around you: the biggest solid parts near you are copied in as simple blocks (refreshed ~1.5x a second)
			if Cfg.radar3dMap then
				if now - envT > 1.2 then
					envT = now
					local op = OverlapParams.new()
					op.FilterType = Enum.RaycastFilterType.Exclude
					local skip = { cam }
					for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then skip[#skip + 1] = pl.Character end end
					op.FilterDescendantsInstances = skip
					local ok, found = pcall(function() return workspace:GetPartBoundsInRadius(root.Position, range, op) end)
					local list = {}
					if ok and found then
						for _, pt in ipairs(found) do
							local sz = pt.Size
							local big = math.max(sz.X, sz.Y, sz.Z)
							if pt.CanCollide and pt.Transparency < 0.9 and sz.Magnitude > 5 and big < range * 1.6 then
								list[#list + 1] = { pt = pt, vol = sz.X * sz.Y * sz.Z }
							end
						end
						table.sort(list, function(a, b2) return a.vol > b2.vol end)
					end
					for i = 1, 110 do
						local e = list[i]
						local clone = envPool[i]
						if e then
							if not clone then
								clone = Instance.new("Part")
								clone.Anchored = true; clone.CanCollide = false; clone.CanQuery = false; clone.CastShadow = false
								clone.Material = Enum.Material.SmoothPlastic; clone.Parent = envFolder
								envPool[i] = clone
							end
							local pt = e.pt
							clone.Shape = (pt:IsA("Part") and pt.Shape) or Enum.PartType.Block
							clone.Size = Vector3.new(math.max(pt.Size.X * k, 0.04), math.max(pt.Size.Y * k, 0.04), math.max(pt.Size.Z * k, 0.04))
							clone.CFrame = CFrame.new((pt.Position - root.Position) * k) * (pt.CFrame - pt.CFrame.Position)
							clone.Color = pt.Color:Lerp(Color3.fromRGB(110, 120, 150), 0.45)
							clone.Transparency = math.max(pt.Transparency, 0.25)
						elseif clone then
							clone.Transparency = 1
						end
					end
					envCenter = root.Position
				end
				-- between refreshes the copied map slides with you so it never lags behind
				if envCenter then envFolder:PivotTo(CFrame.new((envCenter - root.Position) * k)) end
			else
				for _, clone in ipairs(envPool) do clone.Transparency = 1 end
			end

			local seen = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and espAllowed(p) then
					local c = p.Character
					local r2 = c and c:FindFirstChild("HumanoidRootPart")
					local hum2 = c and c:FindFirstChildOfClass("Humanoid")
					if r2 and hum2 and hum2.Health > 0 then
						seen[p] = true
						local d = (r2.Position - root.Position)
						local o = dots3[p]
						if not o then
							local part = Instance.new("Part")
							part.Anchored = true; part.CanCollide = false; part.Shape = Enum.PartType.Ball; part.Material = Enum.Material.Neon; part.Parent = vf3
							local stem = Instance.new("Part")   -- line down to the floor shows how high they are
							stem.Anchored = true; stem.CanCollide = false; stem.Material = Enum.Material.Neon; stem.Transparency = 0.5; stem.Parent = vf3
							o = { part = part, stem = stem }
							dots3[p] = o
						end
						local air = airborne(p, r2, c, now)
						local px, py, pz = d.X * k, d.Y * k, d.Z * k
						local mag = math.sqrt(px * px + pz * pz)
						if mag > 9.5 then px, pz = px / mag * 9.5, pz / mag * 9.5 end
						py = math.clamp(py, -8, 8)
						local col = dotColor(p)
						local d3 = ds / 5 + 0.3
						o.part.Size = Vector3.new(d3, d3, d3)
						o.part.Position = Vector3.new(px, 0.6 + py, pz)
						o.part.Color = air and C3(Cfg.radarAir) or col
						local top, bottom = 0.6 + py, -0.4
						local len = math.max(math.abs(top - bottom), 0.05)
						o.stem.Size = Vector3.new(0.08, len, 0.08)
						o.stem.CFrame = CFrame.new(px, (top + bottom) / 2, pz)
						o.stem.Color = col
					end
				end
			end
			for p, o in pairs(dots3) do
				if not seen[p] then o.part:Destroy(); o.stem:Destroy(); dots3[p] = nil end
			end
		end
	end))
	m.onStop = function() kill2(); kill3() end
	return m
end

------------------------------------------------------------------ triggerbot (stops when you are dead or ragdolled)
local function buildTrigger()
	local m = newModule("trigger")
	local lastShot, onFor = 0, 0
	local function inRange(c)
		if not Cfg.triggerRangeOn then return true end
		local r, mr = c:FindFirstChild("HumanoidRootPart"), myRoot()
		return r and mr and (r.Position - mr.Position).Magnitude <= Cfg.triggerRange
	end
	local function visible(part, c)
		local cam = CAM()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LP.Character, c }
		params.IgnoreWater = true
		return workspace:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, params) == nil
	end
	m.track(RunService.Heartbeat:Connect(function(dt)
		if not Cfg.triggerbot then onFor = 0; return end
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or isRagdolled(LP) or knockedP(LP) then onFor = 0; return end   -- dead / ragdolled / knocked: stays on but doesn't shoot
		local tool = char:FindFirstChildOfClass("Tool")
		if not tool or tool.Enabled == false then onFor = 0; return end
		if tool.Name:lower():find("knife", 1, true) then onFor = 0; return end   -- never triggerbots a knife
		local cam = CAM()
		if not cam then return end
		local center = cam.ViewportSize / 2
		if isPC() and Cfg.targetMode == "Mouse" then center = UIS:GetMouseLocation() end
		local names = (Cfg.triggerPart == "Head") and { "Head" } or ((Cfg.triggerPart == "Torso") and { "UpperTorso", "Torso", "HumanoidRootPart" } or { "Head", "UpperTorso", "Torso", "HumanoidRootPart" })
		local onlyT = Cfg.triggerOnlyTargets and targetsActive()
		local found = false
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and not isWhitelisted(p) and ((not onlyT) or isTargeted(p)) then
				local c = p.Character
				local h2 = c and c:FindFirstChildOfClass("Humanoid")
				if h2 and h2.Health > 0 and inRange(c) and not (Cfg.chkKnocked and knockedP(p)) and not c:FindFirstChildOfClass("ForceField") then
					for _, nm in ipairs(names) do
						local part = c:FindFirstChild(nm)
						if part then
							local sp = cam:WorldToViewportPoint(part.Position)
							if sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - center).Magnitude <= Cfg.triggerFov then
								if (not Cfg.triggerWall) or visible(part, c) then found = true; break end
							end
						end
					end
				end
			end
			if found then break end
		end
		if found then
			onFor = onFor + dt
			local now = tick()
			if onFor * 1000 >= Cfg.triggerDelay and (now - lastShot) * 1000 >= Cfg.triggerInterval then
				lastShot = now
				pcall(function() tool:Activate() end)
			end
		else
			onFor = 0
		end
	end))
	return m
end

------------------------------------------------------------------ auto air (only shoots targets you can see)
local function buildAutoAir()
	local m = newModule("autoair")
	local lastShot, airSince, lastTarget = 0, nil, nil
	local function groundDist(root, char)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char, LP.Character }
		local res = workspace:Raycast(root.Position, Vector3.new(0, -90, 0), params)
		return res and (root.Position.Y - res.Position.Y - 3) or 999
	end
	m.track(RunService.Heartbeat:Connect(function()
		if not Cfg.autoAir then airSince = nil; Lock.partOverride = nil; return end
		Lock.partOverride = nil
		local mh = myHum()
		if not mh or mh.Health <= 0 or isRagdolled(LP) or knockedP(LP) then return end
		local L = Lock.state
		local p = L and L.target
		if not p then airSince, lastTarget = nil, nil; return end
		if p ~= lastTarget then lastTarget = p; airSince = nil end
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 or knockedP(p) then airSince = nil; return end
		local cam = CAM()
		local sp, onScreen = cam:WorldToViewportPoint(root.Position)   -- they have to be in your view
		if not onScreen or sp.Z <= 0 then return end
		local now = tick()
		local gd = groundDist(root, c)
		if gd > 2.2 then airSince = airSince or now else airSince = nil end
		if not airSince then return end
		local st = hum:GetState()
		if st == Enum.HumanoidStateType.Climbing or st == Enum.HumanoidStateType.Swimming or st == Enum.HumanoidStateType.Seated then return end
		local air = now - airSince
		local vy = root.AssemblyLinearVelocity.Y
		if air > Cfg.autoAirMax or gd > 26 or (air > 0.45 and math.abs(vy) < 4) then return end
		local char = LP.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not tool or tool.Enabled == false then return end
		Lock.partOverride = (Cfg.autoAirPart ~= "Same as aimbot") and Cfg.autoAirPart or nil   -- aim at the part you picked while they are in the air
		if (now - lastShot) * 1000 < Cfg.autoAirInterval then return end
		lastShot = now
		pcall(function() tool:Activate() end)
	end))
	return m
end

------------------------------------------------------------------ RAPID FIRE  (toggle = Cfg.rapidFire in the TRIGGER tab; might not work in some games)
local function buildRapid()
	local rapidM = newModule("rapidfire")
	local tapBurstTime = 0

	local function getGun()
		local char = LP.Character
		if not char then return nil end
		for _, t in ipairs(char:GetChildren()) do
			if t:IsA("Tool") and t:FindFirstChild("Ammo") then
				return t
			end
		end
		return nil
	end

	local function patchGun(tool)
		pcall(function()
			for _, conn in pairs(getconnections(tool.Activated)) do
				local info = debug.getinfo(conn.Function)
				for i = 1, info.nups do
					local val = debug.getupvalue(conn.Function, i)
					-- zero out the hidden fire delays (0.1, 0.5, etc)
					if type(val) == "number" and val > 0 and val < 10 and math.floor(val) ~= val then
						debug.setupvalue(conn.Function, i, 0)
					end
				end
			end
		end)
	end

	-- a tap starts a burst
	rapidM.track(UIS.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if Cfg.rapidFire then
				tapBurstTime = tick() + 1.5   -- unloads for 1.5 seconds on a single tap
				local gun = getGun()
				if gun then patchGun(gun) end
			end
		end
	end))

	-- the firing loop
	rapidM.track(RunService.Heartbeat:Connect(function()
		if Cfg.rapidFire and tick() < tapBurstTime then
			local gun = getGun()
			if gun then
				patchGun(gun)
				gun:Activate()
			end
		end
	end))
	return rapidM
end

------------------------------------------------------------------ chat: make it visible, log it, copy the log
local Chat = { lines = {} }
local function buildChat()
	local m = newModule("chat")
	local TCS = game:GetService("TextChatService")
	local SG = game:GetService("StarterGui")
	function Chat.copy()
		if setclipboard then
			pcall(setclipboard, table.concat(Chat.lines, "\n"))
			toast("copied " .. #Chat.lines .. " chat messages", 2.5, Color3.fromRGB(110, 255, 150))
		else
			toast("your executor can't copy to the clipboard", 3, Color3.fromRGB(255, 120, 120))
		end
	end
	local function addLine(display, user, text)
		if not Cfg.chatLog then return end
		Chat.lines[#Chat.lines + 1] = os.date("[%H:%M:%S] ") .. display .. (user ~= "" and (" (@" .. user .. ")") or "") .. ": " .. tostring(text)
		if #Chat.lines > 400 then table.remove(Chat.lines, 1) end
	end
	local modern = false
	pcall(function() modern = (TCS.ChatVersion == Enum.ChatVersion.TextChatService) end)
	if modern then
		pcall(function()
			m.track(TCS.MessageReceived:Connect(function(msg)
				local src = msg.TextSource
				local pl = src and Players:GetPlayerByUserId(src.UserId)
				addLine(pl and pl.DisplayName or "system", pl and pl.Name or "", msg.Text)
			end))
		end)
	else
		local function hook(p) m.track(p.Chatted:Connect(function(text) addLine(p.DisplayName, p.Name, text) end)) end
		for _, p in ipairs(Players:GetPlayers()) do hook(p) end
		m.track(Players.PlayerAdded:Connect(hook))
	end
	m.launch(function()
		while m.alive do
			task.wait(1)
			if Cfg.chatShow then   -- many games hide the chat, this puts it back
				pcall(function() SG:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true) end)
				pcall(function() TCS.ChatWindowConfiguration.Enabled = true end)
				pcall(function() TCS.ChatInputBarConfiguration.Enabled = true end)
			end
		end
	end)
	return m
end

------------------------------------------------------------------ spinbot
local function buildStick()   -- stays glued to one chosen player (player list -> Stick), through deaths and respawns
	local m = newModule("stick")
	m.track(RunService.Heartbeat:Connect(function(dt)
		local uid = Cfg.stickUserId
		if not uid then return end
		local p = Players:GetPlayerByUserId(tonumber(uid) or -1)
		if not p then return end
		local theirRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local myR = myRoot()
		if not theirRoot or not myR then return end
		if Cfg.stickStop and Lock.isDown(p) then return end   -- they are down: wait, and carry on once they are back up
		local vel = theirRoot.AssemblyLinearVelocity
		local ahead = theirRoot.Position + vel * math.min(dt * 2, 0.08)   -- a touch ahead of a fast runner so it never lags behind
		local look = theirRoot.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = (flat.Magnitude < 0.01) and Vector3.new(0, 0, -1) or flat.Unit
		local target = ahead - flat * Cfg.stickDist + Vector3.new(0, 0.2, 0)
		myR.CFrame = CFrame.new(target, Vector3.new(theirRoot.Position.X, target.Y, theirRoot.Position.Z))
		myR.AssemblyLinearVelocity = vel   -- moves with them instead of fighting the physics
		myR.AssemblyAngularVelocity = Vector3.zero
	end))
	return m
end

local function buildSpin()
	local m = newModule("spin")
	local angle = 0
	local wasOn = false
	m.track(RunService.Heartbeat:Connect(function(dt)
		local root, hum = myRoot(), myHum()
		if not Cfg.spin or not root or not hum or hum.Health <= 0 then
			if wasOn and hum then hum.AutoRotate = true; wasOn = false end
			return
		end
		wasOn = true
		hum.AutoRotate = false
		local mode = Cfg.spinMode
		local step
		if mode == "Backwards" then step = -Cfg.spinSpeed
		elseif mode == "Jitter" then step = (math.random() < 0.5 and 1 or -1) * math.random(60, 180) / dt
		elseif mode == "Random" then step = math.random(-Cfg.spinSpeed, Cfg.spinSpeed)
		else step = Cfg.spinSpeed end
		root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(step * dt), 0)
	end))
	m.onStop = function() local hum = myHum(); if hum then hum.AutoRotate = true end end
	return m
end

------------------------------------------------------------------ trails (two looks, on yourself and / or others)
local function buildTrails()
	local m = newModule("trails")
	local objs = setmetatable({}, { __mode = "k" })
	local function destroyFx(o)
		for _, k in ipairs({ "trail", "trail2", "a0", "a1", "a2", "a3", "pe" }) do
			if o[k] then pcall(function() o[k]:Destroy() end); o[k] = nil end
		end
		if o.extra then
			for _, e in ipairs(o.extra) do pcall(function() e:Destroy() end) end
			o.extra = nil; o.limbTrails = nil
		end
	end
	local function want(p)
		if p == LP then return Cfg.trailSelf end
		return Cfg.trailOthers and espAllowed(p)
	end
	local function mkTrail(parent, a0, a1)
		local t = Instance.new("Trail")
		t.Attachment0 = a0; t.Attachment1 = a1; t.MinLength = 0.05; t.FaceCamera = true; t.Parent = parent
		return t
	end
	local function att(parent, pos)
		local a = Instance.new("Attachment"); a.Position = pos; a.Parent = parent
		return a
	end
	local function build(o, hrp, style)
		if style == "Ribbon" then   -- wide flat ribbon on the ground behind them
			o.a0 = att(hrp, Vector3.new(-1.2, -2.7, 0)); o.a1 = att(hrp, Vector3.new(1.2, -2.7, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1); o.trail.FaceCamera = false
		elseif style == "Neon" then   -- two glowing lines
			o.a0 = att(hrp, Vector3.new(-0.9, 0.5, 0)); o.a1 = att(hrp, Vector3.new(-0.9, -0.5, 0))
			o.a2 = att(hrp, Vector3.new(0.9, 0.5, 0)); o.a3 = att(hrp, Vector3.new(0.9, -0.5, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1); o.trail2 = mkTrail(hrp, o.a2, o.a3)
		elseif style == "Limbs" then   -- old trail 1: every body part trails back to the root
			o.extra, o.limbTrails = {}, {}
			local a1 = att(hrp, Vector3.zero)
			o.extra[#o.extra + 1] = a1
			for _, part in ipairs(hrp.Parent:GetChildren()) do
				if part:IsA("BasePart") and part ~= hrp then
					local a0 = att(part, Vector3.zero)
					local tr = Instance.new("Trail")
					tr.Texture = "rbxassetid://1390780157"
					tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Parent = part
					o.extra[#o.extra + 1] = a0; o.extra[#o.extra + 1] = tr
					o.limbTrails[#o.limbTrails + 1] = tr
				end
			end
		elseif style == "Comet" then   -- short tail with a cloud of sparks
			o.a0 = att(hrp, Vector3.new(0, 1, 0)); o.a1 = att(hrp, Vector3.new(0, -1, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1)
			o.pe = Instance.new("ParticleEmitter")
			o.pe.Rate = 60; o.pe.Lifetime = NumberRange.new(0.4, 0.9); o.pe.Speed = NumberRange.new(1, 4)
			o.pe.SpreadAngle = Vector2.new(180, 180); o.pe.LightEmission = 1; o.pe.Drag = 2
			o.pe.Size = NumberSequence.new(0.35, 0); o.pe.Transparency = NumberSequence.new(0.1, 1); o.pe.Parent = hrp
		else   -- Smooth
			o.a0 = att(hrp, Vector3.new(0, 1, 0)); o.a1 = att(hrp, Vector3.new(0, -1, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1)
		end
	end
	local function upd(p, t)
		local o = objs[p]
		local c = p.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not Cfg.trail or not hrp or not hum or hum.Health <= 0 or not want(p) then
			if o then destroyFx(o); objs[p] = nil end
			return
		end
		if not o or o.root ~= hrp or o.style ~= Cfg.trailStyle then
			if o then destroyFx(o) end
			o = { root = hrp, style = Cfg.trailStyle }
			objs[p] = o
			build(o, hrp, Cfg.trailStyle)
		end
		local seq
		if Cfg.trailRainbow or Cfg.trailStyle == "Neon" and Cfg.trailRainbow then
			seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHSV((t * 0.25) % 1, 0.85, 1)), ColorSequenceKeypoint.new(1, Color3.fromHSV((t * 0.25 + 0.4) % 1, 0.85, 1)) })
		else
			local c1 = C3(Cfg.trailColor)
			seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(1, C3(Cfg.trailColor2)) })
		end
		if Cfg.trailStyle == "Limbs" then
			local lseq = Cfg.trailRainbow and seq or ColorSequence.new(C3(Cfg.trailColor))
			for _, tr in ipairs(o.limbTrails or {}) do tr.Color = lseq; tr.Lifetime = Cfg.trailFade end
			return
		end
		local th = Cfg.trailThick
		if Cfg.trailStyle == "Gradient" then   -- old trail 2: gradient line on the root that thins out
			th = 1
			if o.trail then
				o.trail.Transparency = NumberSequence.new(0, 0); o.trail.LightEmission = 0.2; o.trail.Brightness = 10
				o.trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(Cfg.trailThick, 0.05, 5)), NumberSequenceKeypoint.new(1, 0) })
			end
		end
		for _, tr in ipairs({ o.trail, o.trail2 }) do
			if tr then
				tr.Color = seq; tr.Lifetime = Cfg.trailFade
				tr.LightEmission = (Cfg.trailStyle == "Smooth") and 0.4 or 1
				tr.Transparency = NumberSequence.new(Cfg.trailAlpha, 1)
				tr.WidthScale = NumberSequence.new(1, 0.15)
			end
		end
		if Cfg.trailStyle == "Ribbon" then
			if o.a0 then o.a0.Position = Vector3.new(-th, -2.7, 0); o.a1.Position = Vector3.new(th, -2.7, 0) end
		elseif Cfg.trailStyle == "Neon" then
			if o.a0 then o.a0.Position = Vector3.new(-th, 0.5, 0); o.a1.Position = Vector3.new(-th, -0.5, 0); o.a2.Position = Vector3.new(th, 0.5, 0); o.a3.Position = Vector3.new(th, -0.5, 0) end
		else
			if o.a0 then o.a0.Position = Vector3.new(0, th, 0); o.a1.Position = Vector3.new(0, -th, 0) end
		end
		if o.pe then o.pe.Color = seq; o.pe.Enabled = hrp.AssemblyLinearVelocity.Magnitude > 2 end
		if Cfg.trailSparks and not o.pe and Cfg.trailStyle ~= "Comet" then
			-- extra sparks on any style
			o.pe = Instance.new("ParticleEmitter")
			o.pe.Rate = 24; o.pe.Lifetime = NumberRange.new(0.4, 0.9); o.pe.Speed = NumberRange.new(0.5, 2.5)
			o.pe.SpreadAngle = Vector2.new(180, 180); o.pe.LightEmission = 1; o.pe.Drag = 2
			o.pe.Size = NumberSequence.new(0.28, 0); o.pe.Transparency = NumberSequence.new(0.15, 1); o.pe.Parent = hrp
		elseif not Cfg.trailSparks and o.pe and Cfg.trailStyle ~= "Comet" then
			o.pe:Destroy(); o.pe = nil
		end
	end
	m.launch(function()
		while m.alive do
			task.wait(0.1)
			local t = tick()
			for _, p in ipairs(Players:GetPlayers()) do pcall(upd, p, t) end
			for p, o in pairs(objs) do
				if not p.Parent then destroyFx(o); objs[p] = nil end
			end
		end
	end)
	m.onStop = function() for _, o in pairs(objs) do destroyFx(o) end end
	return m
end

------------------------------------------------------------------ chams: body + gun, on others / yourself / both
local function buildChams2()
	local m = newModule("chams2")
	local g = m.gui("DarkeyeChams", 4)
	local objs = setmetatable({}, { __mode = "k" })
	local function style(h, fillHex, outHex, fillT, shader, t)
		h.DepthMode = (Cfg.chamsDepth == "Occluded") and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
		local fc, ft = C3(fillHex), fillT
		if shader == "Pulse" then ft = math.clamp(ft + math.sin(t * 3) * 0.25, 0, 1)
		elseif shader == "Rainbow" then fc = Color3.fromHSV((t * 0.3) % 1, 0.8, 1)
		elseif shader == "Glow" then ft = math.clamp(ft * 0.5, 0, 1) end
		h.FillColor = fc; h.OutlineColor = (shader == "Rainbow") and fc or C3(outHex)
		h.FillTransparency = Cfg.meshFill and ft or 1; h.OutlineTransparency = 0
		h.Enabled = true
	end
	local function includes(p, sel)
		if p == LP then return sel == "Self" or sel == "Both" end
		return (sel == "Others" or sel == "Both") and espAllowed(p)
	end
	m.launch(function()
		while m.alive do
			task.wait(Cfg.perfMode and 0.25 or 0.12)
			local t = tick()
			for _, p in ipairs(Players:GetPlayers()) do
				local o = objs[p]
				local c = p.Character
				local hum = c and c:FindFirstChildOfClass("Humanoid")
				local alive = c and hum and hum.Health > 0
				if Cfg.chams and alive and includes(p, Cfg.chamsTarget) then
					if not o then o = {}; objs[p] = o end
					if not o.body then o.body = Instance.new("Highlight"); o.body.Parent = g end
					o.body.Adornee = c
					style(o.body, Cfg.chamsFill, Cfg.chamsOutline, Cfg.chamsFillT, Cfg.chamsShader, t)
				elseif o and o.body then
					o.body.Enabled = false
				end
				local tool = alive and c:FindFirstChildOfClass("Tool")
				local handle = tool and tool:FindFirstChild("Handle")
				if Cfg.gunChams and handle and includes(p, Cfg.gunTarget) then
					if not o then o = {}; objs[p] = o end
					if not o.gun then o.gun = Instance.new("Highlight"); o.gun.Parent = g end
					o.gun.Adornee = handle
					style(o.gun, Cfg.gunFill, Cfg.gunOutline, Cfg.gunFillT, Cfg.gunShader, t)
				elseif o and o.gun then
					o.gun.Enabled = false
				end
			end
			for p, o in pairs(objs) do
				if not p.Parent then
					pcall(function() if o.body then o.body:Destroy() end; if o.gun then o.gun:Destroy() end end)
					objs[p] = nil
				end
			end
		end
	end)
	return m
end

------------------------------------------------------------------ weather: rain / snow that falls where you are (client only)
local function buildWeather()
	local m = newModule("weather")
	local emitterPart, emitter
	local lastKind = nil
	local function clear()
		if emitterPart then emitterPart:Destroy(); emitterPart = nil; emitter = nil end
	end
	local function make(kind)
		clear()
		emitterPart = Instance.new("Part")
		emitterPart.Anchored = true; emitterPart.CanCollide = false; emitterPart.CanQuery = false; emitterPart.CanTouch = false
		emitterPart.Transparency = 1; emitterPart.Size = Vector3.new(100, 1, 100); emitterPart.Parent = workspace
		emitter = Instance.new("ParticleEmitter")
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Parent = emitterPart
		lastKind = kind
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	m.launch(function()
		while m.alive do
			task.wait(0.25)
			local kind = Cfg.weather
			local cam = CAM()
			if kind == "Off" or not cam then
				if emitterPart then clear(); lastKind = nil end
			else
				if kind ~= lastKind or not emitterPart or not emitterPart.Parent then make(kind) end
				local char = LP.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local pos = root and root.Position or cam.CFrame.Position
				params.FilterDescendantsInstances = { char, emitterPart }
				local top = pos.Y + 55
				local ground = workspace:Raycast(pos, Vector3.new(0, -500, 0), params)
				local groundY = ground and ground.Position.Y or (pos.Y - 20)
				local roofHit = workspace:Raycast(pos, Vector3.new(0, 45, 0), params)
				local roof = roofHit and roofHit.Instance.CanCollide and roofHit.Instance.Transparency < 0.9 and roofHit.Instance.Size.Magnitude > 12 and roofHit or nil   -- indoors: nothing falls on you
				emitterPart.CFrame = CFrame.new(pos.X, top, pos.Z)
				local speed = Cfg.weatherSpeed
				local fall = math.max(top - groundY, 5)
				emitter.Speed = NumberRange.new(speed, speed * 1.15)
				emitter.Lifetime = NumberRange.new(fall / speed, fall / speed)   -- they live exactly as long as it takes to reach the ground
				emitter.Rate = roof and 0 or Cfg.weatherAmount
				emitter.Color = ColorSequence.new(C3(Cfg.weatherColor))
				emitter.Acceleration = Vector3.new(Cfg.weatherWind, 0, 0)
				emitter.LockedToPart = false
				if kind == "Rain" then
					emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
					emitter.Size = NumberSequence.new(Cfg.weatherSize * 0.12)
					emitter.Squash = NumberSequence.new(-6)
					emitter.Transparency = NumberSequence.new(0.35)
					emitter.LightEmission = 0.3
					emitter.Drag = 0
				else
					emitter.Orientation = Enum.ParticleOrientation.FacingCamera
					emitter.Size = NumberSequence.new(Cfg.weatherSize * 0.3)
					emitter.Squash = NumberSequence.new(0)
					emitter.Transparency = NumberSequence.new(0.1)
					emitter.LightEmission = 0.5
					emitter.RotSpeed = NumberRange.new(-60, 60)
					emitter.Drag = 0.4
				end
			end
		end
	end)
	m.onStop = clear
	return m
end

local function mainEvent()
	local gr = RS:FindFirstChild("GameRemotes")
	local ev = gr and gr:FindFirstChild("MainGameEvent")
	if ev and ev:IsA("RemoteEvent") then return ev end
	local mr = RS:FindFirstChild("MainRemotes")
	ev = mr and mr:FindFirstChild("MainRemoteEvent")
	if ev and ev:IsA("RemoteEvent") then return ev end
	for _, d in ipairs(RS:GetDescendants()) do
		if d:IsA("RemoteEvent") then
			local n = d.Name:lower()
			if n == "maingameevent" or n == "mainevent" or n == "mainremoteevent" then return d end
		end
	end
	return nil
end

------------------------------------------------------------------ auto stomp / auto carry: each only acts on one player you pick, from their own small list (not the main player list)
local AutoCombat = { stompTarget = nil, carryTarget = nil, carrying = nil }
local function buildAutoStomp()
	local m = newModule("autostomp")
	local lastStomp, lastCarry = 0, 0
	local function flag(model, name)
		local be = model:FindFirstChild("BodyEffects")
		local v = be and be:FindFirstChild(name)
		return v and v:IsA("ValueBase") and v.Value or nil
	end
	local function able()
		local c = LP.Character
		if not c then return false end
		if c:FindFirstChild("GRABBING_CONSTRAINT") then return false end
		if flag(c, "Dead") == true then return false end
		if knockedP(LP) then return false end
		return true
	end
	local function near(model, radius)
		local myR = myRoot()
		local r = model and model:FindFirstChild("HumanoidRootPart")
		return myR and r and (myR.Position - r.Position).Magnitude <= radius
	end
	m.track(RunService.Heartbeat:Connect(function()
		if not able() then return end
		local ev = mainEvent()
		if not ev then return end
		local now = tick()
		if Cfg.autoStompOn then
			local p = AutoCombat.stompTarget and Players:GetPlayerByUserId(tonumber(AutoCombat.stompTarget) or -1)
			if not p then   -- nobody picked: the closest knocked player near you counts
				local best, bd = nil, Cfg.autoStompRadius
				for _, pl in ipairs(Players:GetPlayers()) do
					if pl ~= LP and not isWhitelisted(pl) and knockedP(pl) then
						local c2 = pl.Character
						local d = c2 and near(c2, bd) and ((myRoot().Position - c2.HumanoidRootPart.Position).Magnitude)
						if d and d < bd then bd, best = d, pl end
					end
				end
				p = best
			end
			local c = p and p.Character
			if c and near(c, Cfg.autoStompRadius) and now - lastStomp > Cfg.autoStompCd and (flag(c, "Dead") ~= true) and knockedP(p) then
				lastStomp = now
				pcall(function() ev:FireServer("Stomp") end)
			end
		end
		if Cfg.autoCarryOn then
			-- once you have a hold of someone, leave it alone until you actually let go (fixes it re-firing and dropping them)
			local holding, hc = nil, LP.Character
			if hc then
				for _, pl in ipairs(Players:GetPlayers()) do
					local c2 = pl ~= LP and pl.Character
					if c2 and c2:FindFirstChild("GRABBING_CONSTRAINT") then holding = pl; break end
				end
			end
			if holding then
				AutoCombat.carrying = holding
			elseif AutoCombat.carrying then
				AutoCombat.carrying = nil   -- they were dropped, so a new carry attempt is allowed again
			end
			if not AutoCombat.carrying then
				local p = AutoCombat.carryTarget and Players:GetPlayerByUserId(tonumber(AutoCombat.carryTarget) or -1)
				if not p then
					local best, bd = nil, Cfg.autoCarryRadius
					for _, pl in ipairs(Players:GetPlayers()) do
						if pl ~= LP and not isWhitelisted(pl) and knockedP(pl) then
							local c2 = pl.Character
							local d = c2 and near(c2, bd) and ((myRoot().Position - c2.HumanoidRootPart.Position).Magnitude)
							if d and d < bd then bd, best = d, pl end
						end
					end
					p = best
				end
				local c = p and p.Character
				if c and near(c, Cfg.autoCarryRadius) and now - lastCarry > Cfg.autoCarryCd and (flag(c, "Dead") ~= true) and knockedP(p) then
					lastCarry = now
					pcall(function() ev:FireServer("Grabbing", false) end)
				end
			end
		end
	end))
	return m
end

------------------------------------------------------------------ SILENT AIM (its own button: marks a target without touching your camera; might not work in every game)
function Move.buildRage()
	local m = newModule("rage")
	local target, reloading = nil, false
	local function valid(p)
		if not p or p == LP or isWhitelisted(p) then return false end
		local c = p.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		if knockedP(p) then return false end
		if c:FindFirstChildOfClass("ForceField") then return false end
		return true
	end
	local function findTarget()
		local myR = myRoot()
		if not myR then return nil end
		local best, bd = nil, math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			if valid(p) then
				local r = p.Character:FindFirstChild("HumanoidRootPart")
				if r then
					local d = (r.Position - myR.Position).Magnitude
					if d < bd then best, bd = p, d end
				end
			end
		end
		return best
	end
	local function needsReload(tool)
		for _, d in ipairs(tool:GetDescendants()) do
			local n = d.Name:lower()
			if (n:find("ammo", 1, true) or n:find("clip", 1, true) or n:find("mag", 1, true)) and (d:IsA("IntValue") or d:IsA("NumberValue")) then
				return d.Value <= 0
			end
		end
		return false
	end
	local function doReload(tool)   -- hides you in the void while the reload plays out, so you can't be shot mid-reload
		reloading = true
		Move.voidHide(true)
		for _, r in ipairs(tool:GetDescendants()) do
			if r:IsA("RemoteEvent") then
				local n = r.Name:lower()
				if n:find("reload", 1, true) or n:find("ammo", 1, true) then pcall(function() r:FireServer() end) end
			end
		end
		task.delay(Cfg.rageReloadTime, function()
			if not m.alive then return end
			Move.voidHide(false)
			reloading = false
		end)
	end
	local function switchWeapon()   -- cycles to the next tool in your backpack so you're never standing there empty-handed
		local bp = LP:FindFirstChild("Backpack")
		if not bp then return end
		local tools = bp:GetChildren()
		if #tools == 0 then return end
		local hum = myHum()
		if hum then pcall(function() hum:EquipTool(tools[1]) end) end
	end
	m.track(RunService.Heartbeat:Connect(function()
		if not Cfg.rageOn then target = nil; return end
		if not target or not valid(target) then target = findTarget() end
		if not target then
			if Cfg.rageStompLink then AutoCombat.stompTarget = nil end
			return
		end
		if Cfg.rageStompLink then AutoCombat.stompTarget = tostring(target.UserId) end   -- once they go down, auto stomp (set up above) finishes them
		local myR = myRoot()
		local tC = target.Character
		local tR = tC and tC:FindFirstChild("HumanoidRootPart")
		if not myR or not tR then return end
		myR.CFrame = tR.CFrame * CFrame.new(0, 0, Cfg.rageDist)
		if Cfg.rageAntiHit then
			local t = tick() * 60
			myR.AssemblyLinearVelocity = Vector3.new(math.sin(t) * 18, math.cos(t * 1.5) * 12 + 10, math.cos(t) * 18) * Cfg.rageJitter
		else
			myR.AssemblyLinearVelocity = Vector3.zero
		end
		local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
		if not tool then
			if Cfg.rageSwitch then switchWeapon() end
			return
		end
		if reloading then return end
		if Cfg.rageReload and needsReload(tool) then doReload(tool); return end
		if Cfg.rageShoot then
			pcall(function() tool:Activate() end)
			local head = tC:FindFirstChild("Head")
			for _, d in ipairs(tool:GetDescendants()) do
				if d:IsA("RemoteEvent") then
					local n = d.Name:lower()
					if n:find("shoot", 1, true) or n:find("fire", 1, true) or n:find("hit", 1, true) or n:find("gun", 1, true) then
						pcall(function() d:FireServer(head and head.Position or tR.Position, head or tR, tC) end)
					end
				end
			end
		end
	end))
	m.onStop = function() if reloading then Move.voidHide(false) end end
	return m
end

function Move.buildWrench()
	local m = newModule("wrench")
	local AIM_NAMES = { "GetAim", "GetAimDirection", "GetDirection" }
	local SHOT_NAMES = { "Trace", "Shoot", "Raycast", "Fire" }
	local HINTS = { "gun", "weapon", "shoot" }
	local wrapped = {}
	local function fnField(t, n)
		local ok, v = pcall(function() return t[n] end)
		if ok and type(v) == "function" then return v end
	end
	local function score(mod, name)
		if type(mod) ~= "table" then return 0 end
		local aim, shots = nil, {}
		for _, n in ipairs(AIM_NAMES) do if not aim and fnField(mod, n) then aim = n end end
		for _, n in ipairs(SHOT_NAMES) do if fnField(mod, n) then shots[#shots + 1] = n end end
		if not aim or #shots == 0 then return 0 end
		local sc = 1 + #shots
		if name:lower():find("gun", 1, true) then sc = sc + 5 end
		return sc, aim, shots
	end
	local function modules()
		local list = {}
		if getloadedmodules then
			for _, mm in ipairs(getloadedmodules()) do list[#list + 1] = mm end
		else
			for _, d in ipairs(RS:GetDescendants()) do
				if d:IsA("ModuleScript") then
					local n = d.Name:lower()
					for _, h in ipairs(HINTS) do if n:find(h, 1, true) then list[#list + 1] = d; break end end
				end
			end
		end
		return list
	end
	local function find()
		local best, bs
		for _, ms in ipairs(modules()) do
			if typeof(ms) == "Instance" and ms:IsA("ModuleScript") then
				local ok, mod = pcall(require, ms)
				if ok then
					local sc, aim, shots = score(mod, ms.Name)
					if sc > 0 and (not bs or sc > bs) then best, bs = { mod = mod, aim = aim, shots = shots }, sc end
				end
			end
		end
		return best
	end
	local function install()
		if #wrapped > 0 then return true end
		local f = find()
		if not f then return false end
		if setreadonly then pcall(setreadonly, f.mod, false) end
		local aimFn = fnField(f.mod, f.aim)
		if not aimFn then return false end
		for _, n in ipairs(f.shots) do
			local orig = fnField(f.mod, n)
			local w = function(params, ...)
				if type(params) == "table" and not params.Precomputed then
					if Cfg.infRange then params.Range = Cfg.infRangeDist end
					if Cfg.noSpread and params.Hit == nil and params.AimLockPart == nil then
						local o = params.ForcedOrigin
						if typeof(o) == "Vector3" then
							local okA, aim = pcall(aimFn, o)
							if okA and typeof(aim) == "Vector3" and aim.Magnitude > 0 then
								params.AimPosition = o + aim.Unit * (params.Range or 200)
							end
						end
					end
				end
				return orig(params, ...)
			end
			if pcall(function() f.mod[n] = w end) then wrapped[#wrapped + 1] = { mod = f.mod, name = n, orig = orig, w = w } end
		end
		return #wrapped > 0
	end
	m.launch(function()
		for _ = 1, 15 do
			if not m.alive or install() then break end
			task.wait(2)
		end
	end)
	m.onStop = function()
		for _, x in ipairs(wrapped) do pcall(function() if x.mod[x.name] == x.w then x.mod[x.name] = x.orig end end) end
	end
	return m
end

function Move.buildHitbox()
	local m = newModule("hitbox")
	local saved = setmetatable({}, { __mode = "k" })    -- part -> its original look, so turning it off puts everything back
	local boxes = setmetatable({}, { __mode = "k" })    -- part -> the red box drawn on it
	local function wanted(ch)
		local out = {}
		local mode = Cfg.hitboxPart
		local function add(n) local x = ch:FindFirstChild(n); if x and x:IsA("BasePart") then out[#out + 1] = x end end
		if mode == "Head" then add("Head")
		elseif mode == "Both" then add("HumanoidRootPart"); add("Head")
		elseif mode == "Torso" then add("UpperTorso"); add("Torso")
		else add("HumanoidRootPart") end
		return out
	end
	local function restore(part)
		local o = saved[part]
		if o then
			saved[part] = nil
			pcall(function()
				part.Size = o.size; part.Transparency = o.tr; part.CanCollide = o.cc; part.Massless = o.ms; part.Material = o.mat
			end)
		end
		local b = boxes[part]
		if b then boxes[part] = nil; pcall(function() b:Destroy() end) end
	end
	local function apply(part, size)
		if not saved[part] then
			saved[part] = { size = part.Size, tr = part.Transparency, cc = part.CanCollide, ms = part.Massless, mat = part.Material }
		end
		if part.Size ~= size then part.Size = size end
		if part.CanCollide then part.CanCollide = false end
		if not part.Massless then part.Massless = true end
		if Cfg.hitboxShow then
			if part.Transparency > 0.75 or part.Transparency < 0.45 then part.Transparency = 0.6 end
			if part.Material ~= Enum.Material.ForceField then part.Material = Enum.Material.ForceField end
			local b = boxes[part]
			if not b or not b.Parent then
				b = Instance.new("BoxHandleAdornment")
				b.Adornee = part; b.AlwaysOnTop = true; b.ZIndex = 2; b.Color3 = Color3.fromRGB(255, 60, 60); b.Transparency = 0.7
				b.Parent = part
				boxes[part] = b
			end
			b.Size = size
		else
			if saved[part] then part.Transparency = saved[part].tr; part.Material = saved[part].mat end
			local b = boxes[part]
			if b then boxes[part] = nil; pcall(function() b:Destroy() end) end
		end
	end
	local count = 0
	local function step()
		local on = Cfg.hitbox
		local hasT = targetsActive()
		local s = Cfg.hitboxSize
		local size = Vector3.new(s, s, s)
		local keep, n = {}, 0
		if on then
			for _, pl in ipairs(Players:GetPlayers()) do
				local ch = pl ~= LP and pl.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and not isWhitelisted(pl) and ((not hasT) or isTargeted(pl)) then
					for _, part in ipairs(wanted(ch)) do
						keep[part] = true
						apply(part, size)
						n = n + 1
					end
				end
			end
		end
		for part in pairs(saved) do   -- anything that isn't wanted any more (off, switched part, left, died) goes back to normal
			if not keep[part] then restore(part) end
		end
		count = n
	end
	function Move.hitboxNow()
		local before = count
		pcall(step)
		if Cfg.hitbox then toast("hitbox: " .. count .. " player part(s) expanded", 2) end
	end
	local errShown, acc = false, 0
	m.track(RunService.Heartbeat:Connect(function(dt)
		if not (Cfg.hitbox or next(saved)) then return end   -- nothing to do and nothing to put back: skip entirely
		acc = acc + dt
		if acc < 0.1 then return end   -- ~10 times a second is plenty, no need to re-scan every single frame
		acc = 0
		local ok, err = pcall(step)
		if not ok and not errShown then errShown = true; warn("[DARKEYE] hitbox: " .. tostring(err)) end
	end))
	m.onStop = function() for part in pairs(saved) do restore(part) end end
	return m
end

local function buildSilentAim()
	local m = newModule("silentaim")
	local env = (getgenv and getgenv()) or _G
	local ourHooks = env.__SilentAimHooks or setmetatable({}, { __mode = "k" })   -- shared across re-executions so a new copy recognises the old one's hook
	env.__SilentAimHooks = ourHooks
	local SPEC = {
		ModuleNameCandidates = { "GunHandler", "GH", "GunModule", "WeaponHandler", "GunHandlerModule" },
		FunctionNameCandidates = { "GetAim", "GetAimDirection", "GetDirection", "Aim" },   -- aim functions only, Trace / Shoot are shot functions
		SearchRoots = { "Modules", "Shared", "Common", "" },
		MaxDepth = 4,
	}
	local WS = workspace
	local function has(h, n) return string.find(string.lower(h), string.lower(n), 1, true) ~= nil end
	local function center()
		local cam = WS.CurrentCamera
		if isPC() then return UIS:GetMouseLocation() end
		return Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	end
	local function valid(pl)
		if pl == LP or isWhitelisted(pl) then return false end
		local c = pl.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end
	local function partOf(pl)
		local c = pl.Character
		local part = c and c:FindFirstChild(Cfg.silentPart)
		if part and part:IsA("BasePart") then return part end
		return nil
	end
	local function visible(origin, part, ch)
		if not Cfg.silentWall then return true end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { LP.Character }
		local hit = WS:Raycast(origin, part.Position - origin, rp)
		return hit == nil or hit.Instance:IsDescendantOf(ch)
	end
	local function resolveTarget(origin)
		local cam = WS.CurrentCamera
		if not cam then return nil end
		if SilentAim.target then   -- locked to one player: nobody else is ever aimed at
			local pl = SilentAim.target
			if valid(pl) then
				local part = partOf(pl)
				if part then return part end
			end
			return nil
		end
		local c0 = center()
		local best, bd = nil, Cfg.silentFov
		for _, pl in ipairs(Players:GetPlayers()) do
			if valid(pl) then
				local part = partOf(pl)
				if part then
					local sp, on = cam:WorldToViewportPoint(part.Position)
					if on and sp.Z > 0 and (part.Position - origin).Magnitude <= Cfg.silentDist then
						local d = (Vector2.new(sp.X, sp.Y) - c0).Magnitude
						if d <= bd and visible(origin, part, pl.Character) then best, bd = part, d end
					end
				end
			end
		end
		return best
	end
	function SilentAim.pick()   -- the SILENT button: whoever is nearest the middle of the screen (inside the fov first, anyone on screen if nobody is)
		local cam = WS.CurrentCamera
		if not cam then return nil end
		local c0 = center()
		local best, bd, any, ad = nil, Cfg.silentFov, nil, 1e9
		for _, pl in ipairs(Players:GetPlayers()) do
			if valid(pl) then
				local part = partOf(pl) or (pl.Character and pl.Character:FindFirstChild("HumanoidRootPart"))
				if part then
					local sp = cam:WorldToViewportPoint(part.Position)
					if sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - c0).Magnitude
						if d <= bd then best, bd = pl, d end
						if d < ad then any, ad = pl, d end
					end
				end
			end
		end
		return best or any
	end
	function SilentAim.setTarget(pl) SilentAim.target = pl end

	-- scanner: a module that has one of the aim functions and really returns a Vector3 when called
	local function probe(fn)
		local ok, res = pcall(fn, Vector3.new(0, 0, 0))
		return ok and typeof(res) == "Vector3"
	end
	local function candidates()
		local found = {}
		local function scan(root, depth)
			if depth > SPEC.MaxDepth then return end
			for _, ch in ipairs(root:GetChildren()) do
				if ch:IsA("ModuleScript") then
					for _, nm in ipairs(SPEC.ModuleNameCandidates) do
						if has(ch.Name, nm) then found[#found + 1] = ch; break end
					end
				elseif ch:IsA("Folder") or ch:IsA("Configuration") then
					scan(ch, depth + 1)
				end
			end
		end
		for _, rn in ipairs(SPEC.SearchRoots) do
			local root = (rn == "") and RS or RS:FindFirstChild(rn)
			if root then scan(root, 1) end
		end
		return found
	end
	local function findAim()
		for _, ms in ipairs(candidates()) do
			local ok, t = pcall(require, ms)
			if ok and type(t) == "table" then
				for _, fnName in ipairs(SPEC.FunctionNameCandidates) do
					local field = rawget(t, fnName)
					if type(field) == "function" and probe(field) then return t, fnName, field, ms end
				end
			end
		end
		return nil
	end
	local wrapped
	local function install()
		local t, name, field, ms = findAim()
		if not t then return false end
		SilentAim.GunHandler, SilentAim.aimFnName, SilentAim.origAim, SilentAim.foundModule = t, name, field, ms
		wrapped = function(origin, ...)
			if m.alive and Cfg.silentAim and typeof(origin) == "Vector3" then
				local ok, part = pcall(resolveTarget, origin)
				if ok and part then
					local off = part.Position - origin
					if off.Magnitude > 1e-4 then return off.Unit end
				end
			end
			return SilentAim.origAim(origin, ...)
		end
		ourHooks[wrapped] = true
		local ok = pcall(function() t[name] = wrapped end)
		if not ok then SilentAim.GunHandler = nil; return false end
		toast("silent aim hooked " .. ms.Name .. "." .. name, 2.5, Color3.fromRGB(110, 255, 150))
		return true
	end

	-- the fov circle (own gui, built the same way as your standalone one)
	if not (Cfg.silentPart == "Head" or Cfg.silentPart == "HumanoidRootPart" or Cfg.silentPart == "UpperTorso") then Cfg.silentPart = "Head" end
	local fg = m.gui("DarkeyeSilentFov", 900)   -- built the exact same way the camlock's own fov circle is
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5); circle.BackgroundTransparency = 1; circle.BorderSizePixel = 0
	circle.Visible = false; circle.Parent = fg
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0.5, 0); cc.Parent = circle
	local cStroke = stroke(circle, Color3.new(1, 1, 1), 1.5, 0)
	m.track(RunService.RenderStepped:Connect(function()
		local cam = WS.CurrentCamera
		if Cfg.silentFovShow and cam then
			local c0 = center()
			circle.Visible = true
			circle.Position = UDim2.fromOffset(c0.X, c0.Y)
			circle.Size = UDim2.fromOffset(Cfg.silentFov * 2, Cfg.silentFov * 2)
		else
			circle.Visible = false
		end
	end))

	-- start: switched on while the hook goes in, then back to what it was
	local wasOn = Cfg.silentAim
	Cfg.silentAim = true
	install()
	Cfg.silentAim = wasOn

	-- keeper: puts the hook back if another script / a module reset removes it, and keeps trying until the gun module shows up
	local foreignWarned, lastRefind = false, 0
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			if not m.alive then break end
			if not SilentAim.GunHandler then
				if os.clock() - lastRefind > 2 then lastRefind = os.clock(); pcall(install) end
			else
				local ms = SilentAim.foundModule
				if ms and ms.Parent == nil then   -- module destroyed: find it again
					SilentAim.GunHandler = nil
				else
					local cur = rawget(SilentAim.GunHandler, SilentAim.aimFnName)
					if cur ~= wrapped then
						if ourHooks[cur] then
							m.alive = false   -- a newer copy took over
							break
						elseif cur == SilentAim.origAim then
							pcall(function() SilentAim.GunHandler[SilentAim.aimFnName] = wrapped end)   -- our wrapper was removed, put it back
						elseif not foreignWarned then
							foreignWarned = true
							warn("[DARKEYE] silent aim: " .. SilentAim.aimFnName .. " is wrapped by another script, leaving its chain alone")
						end
					end
				end
			end
		end
	end)
	m.onStop = function()
		if SilentAim.GunHandler and rawget(SilentAim.GunHandler, SilentAim.aimFnName) == wrapped then
			pcall(function() SilentAim.GunHandler[SilentAim.aimFnName] = SilentAim.origAim end)
		end
	end
	return m
end

------------------------------------------------------------------ stomp effects (your old script's effects, only when YOU stomp someone)
local Stomp = {}
local function buildStomp()
	local m = newModule("stomp")
	local TS = game:GetService("TweenService")
	local AS = game:GetService("AssetService")
	local fx = Instance.new("Folder"); fx.Name = "DarkeyeStomp"; fx.Parent = workspace
	local A = {}   -- the effect assets from your old script
	local ASSET_IDS = { RoadRoller = 85904556439762, SonicRings = 107016840921635, BlackHole = 107558636253769, Spirit = 89731535148122, Charm = 139067309930404, Thanos = 129891025243944 }
	local function loadAssets()
		for name, id in pairs(ASSET_IDS) do
			if not A[name] then
				local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
				if ok and objs and objs[1] then A[name] = objs[1] end
			end
		end
		if not A.Aura then
			local ok, mesh = pcall(function() return AS:CreateMeshPartAsync("http://www.roblox.com/asset/?id=1323306") end)
			if ok and mesh then
				mesh.Color = Color3.fromRGB(4, 175, 236); mesh.Anchored = true; mesh.CanCollide = false; mesh.CastShadow = false
				A.Aura = mesh
			end
		end
	end
	task.spawn(loadAssets)

	local function sfx(id)   -- plays a sound once, wherever you are
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. id; s.Volume = 1; s.PlayOnRemove = true; s.Parent = workspace
		s:Destroy()
	end
	local function shake(mag, dur)
		local hum = myHum()
		if not hum then return end
		task.spawn(function()
			local t0 = tick()
			while tick() - t0 < dur do
				hum.CameraOffset = Vector3.new((math.random() - 0.5) * mag / 6, (math.random() - 0.5) * mag / 6, 0)
				RunService.RenderStepped:Wait()
			end
			hum.CameraOffset = Vector3.zero
		end)
	end
	local function torsoPos(char, pos)
		local u = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart"))
		return u and u.Position or pos
	end
	local function fade(char, t, style)
		if not char then return end
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") then
				pcall(function() TS:Create(d, TweenInfo.new(t, style or Enum.EasingStyle.Quad), { Transparency = 1 }):Play() end)
			end
		end
	end
	local function setEmitters(root, on)
		for _, e in ipairs(root:GetDescendants()) do
			if e:IsA("ParticleEmitter") or e:IsA("Beam") then e.Enabled = on end
		end
	end

	local EX = {}
	EX.RoadRoller = function(pos, char)
		local rr = A.RoadRoller
		if not rr then return false end
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local base = hrp and hrp.CFrame or CFrame.new(pos)
		rr.Parent = workspace
		local target = base * CFrame.new(0, 3, 0) * CFrame.Angles(math.rad(200), -math.rad(200), math.rad(90))
		if rr:IsA("BasePart") then
			rr.Anchored = true; rr.CFrame = base * CFrame.new(0, 40, 0)
			TS:Create(rr, TweenInfo.new(0.2), { CFrame = target }):Play()
		else
			pcall(function() rr:PivotTo(target) end)
		end
		sfx(4877348549)
		shake(7, 0.5)
		task.wait(2)
		rr.Parent = nil
		return true
	end
	EX.Rings = function(pos, char)
		local rings = A.SonicRings
		if not rings then return false end
		sfx(7456436580)
		local head = char and char:FindFirstChild("Head")
		local fake = Instance.new("Part")
		fake.Transparency = 1; fake.Position = head and head.Position or pos; fake.Anchored = true; fake.CanCollide = false; fake.Parent = workspace
		rings.Parent = fake
		task.wait(0.5)
		rings.Parent = workspace
		fake:Destroy()
		task.wait(2)
		rings.Parent = nil
		return true
	end
	EX.BlackHole = function(pos, char)
		local bh = A.BlackHole
		if not bh then return false end
		local tp = torsoPos(char, pos) + Vector3.new(0, 1, 0)
		bh.Parent = workspace
		if bh:IsA("BasePart") then bh.Position = tp else pcall(function() bh:PivotTo(CFrame.new(tp)) end) end
		pcall(function() bh.open:Play() end)
		shake(7, 0.5)
		setEmitters(bh, true)
		task.wait(1.5)
		task.spawn(function()
			pcall(function() bh.wind:Play(); bh.bring:Play() end)
			local ev = bh:FindFirstChild("Event", true)
			if char and ev and ev:IsA("Attachment") then
				for _, part in ipairs(char:GetChildren()) do
					if part:IsA("BasePart") then pcall(function() TS:Create(part, TweenInfo.new(1.4), { Position = ev.WorldPosition }):Play() end) end
				end
			end
			task.wait(1.5)
			fade(char, 0.2)
		end)
		task.wait(3)
		pcall(function() TS:Create(bh.wind, TweenInfo.new(0.5), { Volume = 0 }):Play() end)
		setEmitters(bh, false)
		task.wait(2)
		bh.Parent = nil
		return true
	end
	EX.Spirit = function(pos, char)
		local aura = A.Aura
		if not aura then return false end
		pcall(function() A.Spirit.Stomp:Play() end)
		local tp = torsoPos(char, pos)
		aura.Parent = workspace; aura.Transparency = 0; aura.Position = tp
		shake(7, 0.5)
		TS:Create(aura, TweenInfo.new(2), { Position = tp + Vector3.new(0, 50, 0), Size = Vector3.new(120, 90, 120), Transparency = 1 }):Play()
		sfx(6290067239)
		task.wait(2.1)
		aura.Parent = nil
		return true
	end
	EX.Charm = function(pos, char)
		local ch = A.Charm
		if not ch then return false end
		local fxf = ch:FindFirstChild("FX")
		local st = fxf and fxf:FindFirstChild("Stomp")
		if not st or not st:FindFirstChild("PartOne") or not st:FindFirstChild("Part") then return false end
		local tp = torsoPos(char, pos)
		local one, two = st.PartOne:Clone(), st.Part:Clone()
		ch.Parent = workspace
		for _, pt in ipairs({ one, two }) do pt.Position = tp; pt.Anchored = true; pt.Parent = workspace end
		for _, root in ipairs({ one, two }) do
			for _, e in ipairs(root:GetDescendants()) do if e:IsA("ParticleEmitter") then e.Enabled = true end end
		end
		local Lt = game:GetService("Lighting")
		local oldFog = Lt.FogColor
		pcall(function() ch.SFX["Explosive Hit 5"]:Play() end)
		fade(char, 0.5)
		TS:Create(Lt, TweenInfo.new(0.5), { FogColor = Color3.fromRGB(255, 42, 191) }):Play()
		task.wait(0.8)
		one:Destroy(); two:Destroy()
		TS:Create(Lt, TweenInfo.new(0.5), { FogColor = oldFog }):Play()
		ch.Parent = nil
		return true
	end
	EX.Thanos = function(pos, char)
		local th = A.Thanos
		if not th or not th:IsA("ParticleEmitter") then return false end
		local s = Instance.new("Sound"); s.SoundId = "rbxassetid://3050376525"; s.Parent = workspace; s:Play()
		if char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					local e = th:Clone()
					e.Parent = part
					e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, part.Color), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(65, 33, 18)), ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)) })
					TS:Create(part, TweenInfo.new(0.5), { Transparency = 1 }):Play()
					task.delay(0.5, function() e.Enabled = false end)
					task.wait(0.1)
				end
			end
		end
		task.delay(4, function() s:Destroy() end)
		return true
	end
	-- simple built-in versions (used when an asset can't be loaded, and as extra styles)
	local function part(cf, size, col, shape)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.Material = Enum.Material.Neon; p.Color = col; p.Size = size; p.CFrame = cf; if shape then p.Shape = shape end
		p.Parent = fx
		return p
	end
	local function life(i, t) task.delay(t, function() pcall(function() i:Destroy() end) end) end
	local function burst(pos, col, n, speed, size)
		local a = part(CFrame.new(pos), Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1))
		a.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(col); e.Size = NumberSequence.new(size, 0); e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Speed = NumberRange.new(speed * 0.6, speed); e.SpreadAngle = Vector2.new(360, 360); e.Rate = 0; e.LightEmission = 1; e.Drag = 2
		e.Transparency = NumberSequence.new(0, 1); e.Parent = a
		e:Emit(n)
		life(a, 1.5)
	end
	function Stomp.simple(style, pos) end   -- the old built-in shockwave / lightning / explosion / confetti are gone

	function Stomp.play(pos, char)
		local style = Cfg.stompStyle
		if not EX[style] then style = "Spirit" end   -- an old saved style that no longer exists
		local fn = EX[style]
		if fn then
			task.spawn(function()
				if not A.RoadRoller then loadAssets() end
				local ok, handled = pcall(fn, pos, char)
				if not (ok and handled) then Stomp.simple(style, pos) end
			end)
		else
			Stomp.simple(style, pos)
		end
		if false then
			local id = sid(Cfg.stompSound)
			if id then
				local s = Instance.new("Sound"); s.SoundId = id; s.Volume = Cfg.stompVol; s.Parent = SoundService
				pcall(function() s:Play() end); life(s, 6)
			end
		end
	end

	-- your stomp animation: the known id, the id you taught it, or any animation named "stomp"
	local function isStompTrack(tr)
		local an = tr.Animation
		local id = an and tostring(an.AnimationId) or ""
		local nm = an and an.Name:lower() or ""
		if id:find("2816431506", 1, true) or nm:find("stomp", 1, true) then return true end
		return Cfg.stompAnimId ~= "" and id:find(Cfg.stompAnimId, 1, true) ~= nil
	end
	local function downedNearby(myR)   -- the knocked / stomped player right next to you
		local best, bd = nil, 7
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p ~= LP and p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			if r then
				local be = c:FindFirstChild("BodyEffects")
				local sd = be and be:FindFirstChild("SDeath")
				local d = (r.Position - myR.Position).Magnitude
				if d < bd and ((sd and sd.Value) or knockedP(p)) then bd, best = d, c end
			end
		end
		return best
	end
	function Stomp.learn()   -- press, then stomp once: the animation it plays is remembered
		local hum = myHum()
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator then toast("can't learn right now", 2); return end
		toast("now stomp someone (10s)...", 4)
		local conn
		conn = animator.AnimationPlayed:Connect(function(tr)
			local an = tr.Animation
			local num = (an and tostring(an.AnimationId) or ""):match("%d+")
			local pr = tr.Priority
			if num and (pr == Enum.AnimationPriority.Action or pr == Enum.AnimationPriority.Action2 or pr == Enum.AnimationPriority.Action3 or pr == Enum.AnimationPriority.Action4) then
				Cfg.stompAnimId = num; saveCfg()
				toast("learned stomp animation " .. num, 4, Color3.fromRGB(110, 255, 150))
				conn:Disconnect()
			end
		end)
		task.delay(10, function() if conn.Connected then conn:Disconnect(); toast("didn't catch a stomp animation", 3) end end)
	end
	local lastFxT, hooked = 0, nil
	local function onTrack(tr)   -- fires the moment one of your animations starts
		if not Cfg.stompFx then return end
		local myR = myRoot()
		if not myR then return end
		local now = tick()
		if now - lastFxT < 2 then return end
		local victim = downedNearby(myR)
		if not victim then return end
		if not isStompTrack(tr) then
			-- no stomp animation known yet: the first action animation you play next to a downed player (hands empty) is taken as your stomp
			local pr = tr.Priority
			local action = pr == Enum.AnimationPriority.Action or pr == Enum.AnimationPriority.Action2 or pr == Enum.AnimationPriority.Action3 or pr == Enum.AnimationPriority.Action4
			local holding = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
			local num = tostring(tr.Animation and tr.Animation.AnimationId or ""):match("%d+")
			if Cfg.stompAnimId == "" and action and not tr.Looped and not holding and num then
				Cfg.stompAnimId = num; saveCfg()
				toast("learned your stomp animation (" .. num .. ")", 3, Color3.fromRGB(110, 255, 150))
			else
				return
			end
		end
		lastFxT = now
		Stomp.play(victim.HumanoidRootPart.Position, victim)
	end
	local function hookAnimator()
		local hum = myHum()
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator or hooked == animator then return end
		hooked = animator
		m.track(animator.AnimationPlayed:Connect(onTrack))
	end
	m.launch(function() while m.alive do pcall(hookAnimator); task.wait(1.5) end end)
	m.onStop = function() pcall(function() fx:Destroy() end) end
	return m
end

------------------------------------------------------------------ player list + dossier (target / whitelist / view)
local playersGui = nil
local viewing = nil
local function stopViewing()
	viewing = nil
	local hum, cam = myHum(), CAM()
	if cam and hum then cam.CameraSubject = hum end
end
local thumb
do
	local thumbCache = {}
	thumb = function(userId, kind, size)
		local key = tostring(userId) .. tostring(kind)
		if thumbCache[key] then return thumbCache[key] end
		local ok, img = pcall(function() return Players:GetUserThumbnailAsync(userId, kind, size) end)
		if ok and img then thumbCache[key] = img; return img end
		return ""
	end
end
local function hpColor(r) return Color3.fromHSV(math.clamp(r, 0, 1) * 0.33, 0.85, 0.95) end
local function hpOf(p)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h then return 0, 100 end
	local mh = h.MaxHealth
	if mh ~= mh or mh <= 0 then mh = 100 end
	local hp = h.Health
	if hp ~= hp then hp = 0 end
	return hp, mh
end

local playersState = { selected = nil, search = "" }
local function closePlayers()
	if playersGui then playersGui.Enabled = false end
end

local function openPlayers()
	if playersGui and playersGui.Parent then
		playersGui.Enabled = not playersGui.Enabled   -- it keeps your selection and search while hidden
		return
	end
	local g = core.gui("DarkeyePlayers", 860)
	playersGui = g
	local LW, DW, WH = 158, 166, 328
	local WW = LW + DW + 24

	local win = Instance.new("Frame")
	win.Size = UDim2.fromOffset(WW, WH); win.Position = UDim2.new(0.5, -WW / 2, 0.5, -WH / 2)
	win.BorderSizePixel = 0; win.Active = true; win.Parent = g
	paint(win, "BackgroundColor3", "bg"); stroke(win, T.ring, 1.2, 0)
	local _pc = Instance.new("UICorner"); _pc.CornerRadius = UDim.new(0, math.max(Cfg.uiRound - 2, 0)); _pc.Parent = win
	local sc = Instance.new("UIScale"); sc.Parent = win
	local vp = CAM() and CAM().ViewportSize or Vector2.new(800, 400)
	sc.Scale = math.clamp(math.min((vp.Y - 12) / WH, (vp.X - 12) / WW), 0.55, 1)

	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(1, 0, 0, 24); hdr.BackgroundTransparency = 1; hdr.Active = true; hdr.Parent = win
	local countL = label(hdr, { Text = "PLAYERS", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -36, 1, 0) })
	local x = Instance.new("TextButton")
	x.Size = UDim2.fromOffset(22, 20); x.Position = UDim2.new(1, -24, 0, 2); x.BackgroundTransparency = 1
	x.Text = "x"; x.TextSize = 12; x.Font = Enum.Font.GothamBold; x.TextColor3 = T.dim; x.Parent = win
	x.Activated:Connect(closePlayers)
	makeDraggable(core, win, hdr, "players", nil)
	local hl = Instance.new("Frame")
	hl.Position = UDim2.new(0, 0, 0, 24); hl.Size = UDim2.new(1, 0, 0, 1); hl.BorderSizePixel = 0; hl.BackgroundColor3 = Color3.fromRGB(46, 46, 58); hl.Parent = win

	local search = Instance.new("TextBox")
	search.Position = UDim2.new(0, 6, 0, 30); search.Size = UDim2.fromOffset(LW, 20)
	search.BackgroundColor3 = T.off; search.BorderSizePixel = 0; search.ClearTextOnFocus = false
	search.PlaceholderText = "search name or user..."; search.PlaceholderColor3 = T.dim; search.Text = playersState.search
	search.TextSize = 9; search.Font = Enum.Font.Gotham; search.TextColor3 = T.text; search.Parent = win

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.new(0, 6, 0, 54); list.Size = UDim2.fromOffset(LW, WH - 60)
	list.BackgroundTransparency = 1; list.BorderSizePixel = 0; list.ScrollBarThickness = 2
	list.CanvasSize = UDim2.new(0, 0, 0, 0); list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = win
	local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 2); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = list

	local dos = Instance.new("Frame")
	dos.Position = UDim2.new(0, LW + 12, 0, 30); dos.Size = UDim2.fromOffset(DW, WH - 36)
	dos.BackgroundColor3 = Color3.fromRGB(16, 16, 20); dos.BorderSizePixel = 0; dos.Parent = win
	stroke(dos, Color3.fromRGB(46, 46, 58), 1, 0)
	local avatar = Instance.new("ImageLabel")
	avatar.Position = UDim2.new(0.5, -30, 0, 6); avatar.Size = UDim2.fromOffset(60, 60)
	avatar.BackgroundColor3 = Color3.fromRGB(22, 22, 26); avatar.BorderSizePixel = 0; avatar.Parent = dos
	local dName = label(dos, { Text = "pick a player", TextSize = 11, Position = UDim2.new(0, 4, 0, 70), Size = UDim2.new(1, -8, 0, 14) })
	local dUser = label(dos, { Text = "", TextSize = 9, TextColor3 = T.dim, Font = Enum.Font.Gotham, Position = UDim2.new(0, 4, 0, 84), Size = UDim2.new(1, -8, 0, 12) })
	local hpBg = Instance.new("Frame")
	hpBg.Position = UDim2.new(0, 10, 0, 102); hpBg.Size = UDim2.new(1, -20, 0, 5); hpBg.BackgroundColor3 = T.off; hpBg.BorderSizePixel = 0; hpBg.Parent = dos
	local hpFill = Instance.new("Frame"); hpFill.Size = UDim2.fromScale(1, 1); hpFill.BorderSizePixel = 0; hpFill.Parent = hpBg
	local dHp = label(dos, { Text = "", TextSize = 9, Position = UDim2.new(0, 10, 0, 109), Size = UDim2.new(1, -20, 0, 12), TextXAlignment = Enum.TextXAlignment.Left })
	local dProx = label(dos, { Text = "", TextSize = 9, TextColor3 = T.dim, Position = UDim2.new(0, 10, 0, 121), Size = UDim2.new(1, -20, 0, 12), TextXAlignment = Enum.TextXAlignment.Left })

	local btns = {}
	local function mkBtn(i, text, fn)
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local w = (DW - 18) / 2
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(6 + col * (w + 6), 140 + row * 24); b.Size = UDim2.fromOffset(w, 20)
		b.BackgroundColor3 = T.off; b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = text; b.TextSize = 8; b.Font = Enum.Font.GothamBold; b.TextColor3 = T.text; b.Parent = dos
		core.track(b.Activated:Connect(fn))
		btns[i] = b
		return b
	end

	local selected = nil
	local rows = {}
	local function refreshDos()
		if not selected or not selected.Parent then
			dName.Text = "pick a player"; dUser.Text = ""; dHp.Text = ""; dProx.Text = ""; hpFill.Size = UDim2.fromScale(0, 1)
			avatar.Image = ""
			return
		end
		local uid = tostring(selected.UserId)
		dName.Text = selected.DisplayName; dUser.Text = "@" .. selected.Name
		local hp, mh = hpOf(selected)
		local r = hp / mh
		hpFill.Size = UDim2.new(math.clamp(r, 0, 1), 0, 1, 0); hpFill.BackgroundColor3 = hpColor(r)
		dHp.Text = math.floor(hp + 0.5) .. " hp"; dHp.TextColor3 = hpColor(r)
		local root, theirs = myRoot(), selected.Character and selected.Character:FindFirstChild("HumanoidRootPart")
		dProx.Text = (root and theirs) and ("proximity  " .. math.floor((root.Position - theirs.Position).Magnitude) .. " studs") or "proximity  --"
		btns[1].Text = Cfg.targets[uid] and "TARGETED (remove)" or "Target"
		btns[1].TextColor3 = Cfg.targets[uid] and RED_TARGET or T.text
		btns[2].Text = Cfg.whitelist[uid] and "WHITELISTED (remove)" or "Whitelist"
		btns[2].TextColor3 = Cfg.whitelist[uid] and Color3.fromRGB(110, 255, 150) or T.text
		btns[3].Text = (viewing == selected) and "Stop viewing" or "View"
		btns[5].Text = (Cfg.stickUserId == uid) and "STICKING (tap to stop)" or "Stick to them"
		btns[5].TextColor3 = (Cfg.stickUserId == uid) and RED_TARGET or T.text
		btns[6].Text = (Cfg.orbitUserId == uid) and "ORBITING (tap to stop)" or "Orbit them"
		btns[6].TextColor3 = (Cfg.orbitUserId == uid) and RED_TARGET or T.text
		btns[11].Text = (SilentAim.target == selected) and "SILENT TARGET (tap to stop)" or "Silent aim them"
		btns[11].TextColor3 = (SilentAim.target == selected) and RED_TARGET or T.text
	end
	local function select(p)
		selected = p; playersState.selected = p
		avatar.Image = ""
		if p then
			task.spawn(function()
				local img = thumb(p.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size150x150)
				if selected == p and avatar.Parent then avatar.Image = img end
			end)
		end
		refreshDos()
	end

	mkBtn(1, "Target", function()
		if not selected then return end
		local uid = tostring(selected.UserId)
		if Cfg.targets[uid] then Cfg.targets[uid] = nil else Cfg.targets[uid] = true; Cfg.whitelist[uid] = nil end
		refreshDos()
	end)
	mkBtn(2, "Whitelist", function()
		if not selected then return end
		local uid = tostring(selected.UserId)
		if Cfg.whitelist[uid] then Cfg.whitelist[uid] = nil else Cfg.whitelist[uid] = true; Cfg.targets[uid] = nil end
		refreshDos()
	end)
	mkBtn(3, "View", function()
		if not selected then return end
		if viewing == selected then
			stopViewing()
		else
			local hum = selected.Character and selected.Character:FindFirstChildOfClass("Humanoid")
			local cam = CAM()
			if hum and cam then viewing = selected; cam.CameraSubject = hum else toast("can't view that player right now", 2) end
		end
		refreshDos()
	end)
	mkBtn(4, "Teleport", function()
		if not selected then return end
		local r, theirs = myRoot(), selected.Character and selected.Character:FindFirstChild("HumanoidRootPart")
		if r and theirs then r.CFrame = theirs.CFrame * CFrame.new(0, 0, 4) else toast("can't teleport to that player right now", 2) end
	end)
	mkBtn(5, "Stick", function()
		if selected then
			local uid = tostring(selected.UserId)
			if Cfg.stickUserId == uid then Cfg.stickUserId = nil else Cfg.stickUserId = uid end
			refreshDos()
		end
	end)
	mkBtn(6, "Orbit", function()
		if selected then
			local uid = tostring(selected.UserId)
			if Cfg.orbitUserId == uid then Cfg.orbitUserId = nil else Cfg.orbitUserId = uid end
			if Cfg.orbitUserId and not Cfg.orbit then Cfg.orbit = true end
			refreshDos()
		end
	end)
	mkBtn(7, "Copy @user", function()
		if selected then
			if setclipboard then pcall(setclipboard, selected.Name); toast("copied @" .. selected.Name, 1.5) else toast("your executor can't copy", 2) end
		end
	end)
	mkBtn(8, "Copy user id", function()
		if selected then
			if setclipboard then pcall(setclipboard, tostring(selected.UserId)); toast("copied id " .. selected.UserId, 1.5) else toast("your executor can't copy", 2) end
		end
	end)
	mkBtn(9, "Clear targets", function() Cfg.targets = {}; toast("targets cleared", 1.5); refreshDos() end)
	mkBtn(10, "Clear whitelist", function() Cfg.whitelist = {}; toast("whitelist cleared", 1.5); refreshDos() end)
	mkBtn(11, "Silent aim them", function()
		if not selected then return end
		if SilentAim.target == selected then
			SilentAim.setTarget(nil)
			toast("silent aim unlocked", 1.6)
		else
			SilentAim.setTarget(selected); Cfg.silentAim = true
			toast("silent aim locked onto " .. selected.DisplayName, 1.6)
		end
		refreshDos()
	end)

	local function rebuild()
		local q = search.Text:lower()
		playersState.search = search.Text
		local seen, n = {}, 0
		for _, p in ipairs(Players:GetPlayers()) do
			n = n + 1
			local match = (q == "") or p.DisplayName:lower():find(q, 1, true) or p.Name:lower():find(q, 1, true)
			local row = rows[p]
			if not row then
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -4, 0, 28); b.BorderSizePixel = 0; b.AutoButtonColor = false; b.Text = ""; b.Parent = list
				do local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 7); rc.Parent = b end
				paint(b, "BackgroundColor3", "card")
				local av = Instance.new("ImageLabel")
				av.Position = UDim2.fromOffset(3, 3); av.Size = UDim2.fromOffset(22, 22); av.BackgroundColor3 = T.off; av.BorderSizePixel = 0; av.Parent = b
				local nm = label(b, { Text = p.DisplayName, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.fromOffset(30, 2), Size = UDim2.new(1, -82, 0, 13) })
				label(b, { Text = "@" .. p.Name, TextSize = 8, Font = Enum.Font.Gotham, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(30, 14), Size = UDim2.new(1, -82, 0, 11) })
				local hpL = label(b, { Text = "", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -50, 0, 0), Size = UDim2.fromOffset(46, 28) })
				task.spawn(function()
					local img = thumb(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
					if av.Parent then av.Image = img end
				end)
				core.track(b.Activated:Connect(function() select(p) end))
				row = { b = b, nm = nm, hp = hpL }
				rows[p] = row
			end
			seen[p] = true
			row.b.Visible = match and true or false
			local hp, mh = hpOf(p)
			row.hp.Text = math.floor(hp + 0.5) .. " hp"; row.hp.TextColor3 = hpColor(hp / mh)
			row.nm.TextColor3 = isTargeted(p) and RED_TARGET or (isWhitelisted(p) and Color3.fromRGB(110, 255, 150) or T.text)
			row.b.BackgroundColor3 = (selected == p) and T.off or T.card
		end
		for p, row in pairs(rows) do
			if not seen[p] then row.b:Destroy(); rows[p] = nil end
		end
		countL.Text = "PLAYERS  " .. n
	end
	core.track(search:GetPropertyChangedSignal("Text"):Connect(rebuild))
	rebuild()
	if playersState.selected and playersState.selected.Parent then select(playersState.selected) end
	soften(win, 7)
	core.launch(function()
		while hub.alive and g.Parent do
			if g.Enabled then rebuild(); refreshDos() end
			task.wait(0.6)
		end
	end)
end


local function rescanGame()
	task.spawn(function()
		toast("scanning the game...", 2)
		local lines = { "game " .. tostring(game.GameId) .. "  place " .. tostring(game.PlaceId), "" }
		local remotes, shops, n = 0, 0, 0
		local roots = { RS, workspace, PG }
		for _, root in ipairs(roots) do
			for _, d in ipairs(root:GetDescendants()) do
				n = n + 1
				if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
					remotes = remotes + 1
					lines[#lines + 1] = d.ClassName .. "  " .. d:GetFullName()
				elseif d:IsA("ClickDetector") then
					local nm = string.lower(d.Parent and d.Parent.Name or "")
					if nm:find("armor", 1, true) or nm:find("stim", 1, true) then
						shops = shops + 1
						lines[#lines + 1] = "SHOP  " .. d:GetFullName()
					end
				end
				if n % 800 == 0 then task.wait() end
			end
		end
		pcall(function() if writefile then writefile("DarkeyeScan.txt", table.concat(lines, "\n")) end end)
		toast("scan done: " .. remotes .. " remotes, " .. shops .. " armor/stim shops (saved DarkeyeScan.txt)", 5, Color3.fromRGB(110, 255, 150))
	end)
end

------------------------------------------------------------------ unload
unloadAll = function(showMsg)
	if not hub.alive then return end
	hub.alive = false
	closePreview(); PreviewHost = nil; closePlayers(); stopViewing()
	core.stop()
	for name, m in pairs(modules) do
		if name ~= "core" then m.stop() end
	end
	env.__DarkeyeKept = nil
	env.__DarkeyeHub = nil
	if showMsg then flash("DARKEYE UNLOADED SUCCESSFULLY", "re-execute to load again", 1.5, Color3.fromRGB(230, 230, 238)) end
end

------------------------------------------------------------------ saved configs (name them, save, load, delete) + keybind list
local Configs = {}
do
local CONFIG_FILE = "DarkeyeConfigs.json"
local CFG_NOAUTO = { lockEnable = true, triggerbot = true, autoAir = true, autoLockTargets = true, fly = true, antiFling = true, spin = true }
local CFG_SKIP = { pos = true, targets = true, whitelist = true, keys = true, tosAccepted = true, voidHide = true, desync = true }
local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = deepCopy(v) end
	return c
end
local function readConfigs()
	local ok, data = pcall(function()
		if isfile and readfile and isfile(CONFIG_FILE) then return HttpService:JSONDecode(readfile(CONFIG_FILE)) end
	end)
	return (ok and type(data) == "table") and data or {}
end
local function writeConfigs(all)
	if not writefile then return false end
	local ok = pcall(function() writefile(CONFIG_FILE, HttpService:JSONEncode(all)) end)
	return ok
end
function Configs.names()
	local out = {}
	for n in pairs(readConfigs()) do out[#out + 1] = n end
	table.sort(out)
	return out
end
function Configs.save(name)
	name = (tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", ""))
	if name == "" then toast("type a name for the config first", 2, Color3.fromRGB(255, 160, 120)); return false end
	local snap = {}
	for k, v in pairs(Cfg) do if not CFG_SKIP[k] then snap[k] = deepCopy(v) end end
	local all = readConfigs()
	all[name] = snap
	if writeConfigs(all) then toast("saved config '" .. name .. "'", 2.5, Color3.fromRGB(110, 255, 150)); return true end
	toast("couldn't save, your executor has no writefile", 3, Color3.fromRGB(255, 120, 120))
	return false
end
function Configs.load(name)
	local snap = readConfigs()[name]
	if not snap then toast("that config is gone", 2); return false end
	for k, v in pairs(snap) do
		if not CFG_SKIP[k] and not CFG_NOAUTO[k] and Cfg[k] ~= nil and type(Cfg[k]) == type(v) then Cfg[k] = deepCopy(v) end
	end
	Cfg.voidHide = false; Cfg.desync = false
	saveCfg(); applyTheme(); placeNotifs()
	pcall(function() Lock.refresh() end); pcall(function() Gear.refresh() end); pcall(function() Opt.sync() end)
	pcall(function() World.sky(Cfg.skyPreset) end)
	for _, fn in ipairs(renderers) do pcall(fn) end
	toast("loaded config '" .. name .. "'", 2.5, Color3.fromRGB(110, 255, 150))
	return true
end
local function httpReq(opts)
	local req = (syn and syn.request) or http_request or request or (http and http.request)
	if not req then return nil end
	local ok, res = pcall(req, opts)
	return ok and res or nil
end
function Configs.share(name)   -- uploads the config and copies a code others can load
	local snap = readConfigs()[name]
	if not snap then toast("save the config first", 2); return end
	local body = HttpService:JSONEncode({ type = "PASTE", title = "darkeye-config-" .. name, content = HttpService:JSONEncode(snap), visibility = "UNLISTED" })
	local res = httpReq({ Url = "https://pastefy.app/api/v2/paste", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body })
	local code
	if res and res.Body then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, res.Body)
		if ok and type(data) == "table" and data.paste and data.paste.id then code = data.paste.id end
	end
	if not code then toast("couldn't upload that config (no web requests, or the site's down)", 4, Color3.fromRGB(255, 120, 120)); return end
	pcall(function() if setclipboard then setclipboard(code) end end)
	toast("config code copied: " .. code .. "  (send it to anyone)", 9, Color3.fromRGB(110, 255, 150))
end
function Configs.loadCode(code)
	code = (tostring(code or ""):gsub("%s+", ""))
	if code == "" then toast("paste a config code first", 2); return false end
	local body = httpGet("https://pastefy.app/" .. code .. "/raw")
	if not body then toast("couldn't download that config", 3, Color3.fromRGB(255, 120, 120)); return false end
	local ok, snap = pcall(HttpService.JSONDecode, HttpService, body)
	if not ok or type(snap) ~= "table" then toast("that code isn't a darkeye config", 3, Color3.fromRGB(255, 120, 120)); return false end
	local all = readConfigs()
	local nm = "shared-" .. code:sub(1, 6)
	all[nm] = snap
	writeConfigs(all)
	return Configs.load(nm)
end
function Configs.delete(name)
	local all = readConfigs()
	all[name] = nil
	writeConfigs(all)
end

end

local KEYBIND_LIST = {
	{ "Open / close menu", "menu" }, { "Close menu", "closeMenu" }, { "Lock / switch", "lock" }, { "Unlock", "unlock" }, { "Toggle ESP", "esp" }, { "Toggle optimizer", "opt" },
	{ "Buy armor", "armor" }, { "Buy stim", "stim" }, { "Buy both", "both" }, { "Equip gun", "equip" }, { "Auto macro", "macro" },
	{ "Fly", "fly" }, { "Triggerbot", "trigger" }, { "Unload", "unload" },
}

------------------------------------------------------------------ the hub window
local RegT = { reg = {}, order = {}, tab = nil, pageTab = setmetatable({}, { __mode = "k" }) }   -- every option, remembered so it can be pinned to the PINNED tab and the quick panel
function RegT.tabOf(page)
	while page do
		if RegT.pageTab[page] then return RegT.pageTab[page] end
		page = page.Parent
	end
	return nil
end
function RegT.add(key, rec, page)
	if key and not RegT.reg[key] then rec.tab = RegT.tabOf(page) or RegT.tab; RegT.reg[key] = rec; RegT.order[#RegT.order + 1] = key end
end
RegT.toggle, RegT.slider, RegT.drop, RegT.color = addToggle, addSlider, addDrop, addColor
addToggle = function(page, text, key, help, onChange, subFn)
	RegT.add(key, { kind = "toggle", text = text, help = help, onChange = onChange }, page)
	return RegT.toggle(page, text, key, help, onChange, subFn)
end
addSlider = function(page, text, key, mn, mx, step, help, onChange, defer)
	RegT.add(key, { kind = "slider", text = text, mn = mn, mx = mx, step = step, help = help, onChange = onChange, defer = defer }, page)
	return RegT.slider(page, text, key, mn, mx, step, help, onChange, defer)
end
addDrop = function(page, text, key, options, help, onChange, asIndex)
	RegT.add(key, { kind = "drop", text = text, options = options, help = help, onChange = onChange, asIndex = asIndex }, page)
	return RegT.drop(page, text, key, options, help, onChange, asIndex)
end
addColor = function(page, text, key, help, onChange)
	RegT.add(key, { kind = "color", text = text, help = help, onChange = onChange }, page)
	return RegT.color(page, text, key, help, onChange)
end

local function buildHub()
	if not hub.alive then return end
	Cfg.fovRadius = math.min(Cfg.fovRadius, 200)
	Cfg.targets = {}; Cfg.whitelist = {}; Cfg.stickUserId = nil; Cfg.orbitUserId = nil   -- a fresh start every time
	Move.buildWrench(); Move.buildHitbox(); Move.buildRage()
	buildBar(); buildEsp(); buildLock(); buildGear(); buildHits(); buildSfx(); buildOpt()
	buildShop(); buildAnim(); buildWorld(); buildShots(); buildMove(); buildAnon()
	buildSafety(); buildRadar(); buildTrigger(); buildAutoAir(); buildSpin(); buildTrails(); buildChams2(); buildWeather(); buildStomp(); buildAutoStomp(); buildRapid(); buildStick(); buildChat()
	Opt.sync()
	if Cfg.fpsCap > 0 then Opt.setCap(Cfg.fpsCap) end

	local hubGui = core.gui("DarkeyeHub", 900)
	local WIN_W, WIN_H, SIDE, TOP = 560, 330, 104, 28

	local win = Instance.new("Frame")
	win.Size = UDim2.fromOffset(WIN_W, WIN_H); win.BorderSizePixel = 0; win.Active = true; win.Parent = hubGui
	win.BackgroundTransparency = Cfg.winAlpha
	paint(win, "BackgroundColor3", "bg")
	applyPos(win, "win", UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2))
	stroke(win, T.ring, 1.5, 0)

	local ui = Instance.new("UIScale"); ui.Parent = win
	local function fit()
		local cam = CAM()
		if not cam then return 1 end
		local vp = cam.ViewportSize
		return math.clamp(math.min((vp.Y - 16) / WIN_H, (vp.X - 12) / WIN_W), 0.45, 1) * Cfg.menuScale
	end
	ui.Scale = fit()
	local isOpen = true
	if CAM() then
		core.track(CAM():GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if isOpen then ui.Scale = fit() end
		end))
	end
	local tip   -- hold-help tooltip, defined below
	local savedScroll = {}
	local function setOpen(v)
		isOpen = v
		if tip then tip.Visible = false end
		if v then
			if Cfg.centerMenu then win.Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2) end
			win.Visible = true
			ui.Scale = fit() * 0.84
			win.BackgroundTransparency = 1
			tw(ui, 0.34, { Scale = fit() }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			tw(win, 0.25, { BackgroundTransparency = Cfg.winAlpha }, Enum.EasingStyle.Quint)
			task.defer(function()
				for ch, pos in pairs(savedScroll) do pcall(function() ch.CanvasPosition = pos end) end   -- scroll positions stay where you left them
			end)
		else
			for _, ch in ipairs(win:GetChildren()) do
				if ch:IsA("ScrollingFrame") then savedScroll[ch] = ch.CanvasPosition end
			end
			tw(win, 0.16, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			local t = tw(ui, 0.2, { Scale = fit() * 0.86 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			t.Completed:Connect(function() if not isOpen then win.Visible = false; ui.Scale = fit(); win.BackgroundTransparency = Cfg.winAlpha end end)
		end
	end
	local winCorner = Instance.new("UICorner"); winCorner.Parent = win
	local roundTargets = { winCorner }
	local function Hub_applyRound() for _, c in ipairs(roundTargets) do c.CornerRadius = UDim.new(0, Cfg.uiRound) end end
	local function Hub_applyScale() if isOpen then ui.Scale = fit() end end
	Hub_applyRound()
	-- background image: one picture behind the menu, dimmed so the options stay readable
	local bgImg = Instance.new("ImageLabel")
	bgImg.Size = UDim2.fromScale(1, 1); bgImg.BackgroundTransparency = 1; bgImg.ScaleType = Enum.ScaleType.Crop; bgImg.ImageTransparency = 1; bgImg.ZIndex = 0; bgImg.Parent = win
	do local bic = Instance.new("UICorner"); bic.Parent = bgImg; roundTargets[#roundTargets + 1] = bic end
	Hub_applyRound()
	task.spawn(function()
		local asset = urlAsset("https://files.catbox.moe/5p2wry.jpg", "DarkeyeBg.jpg")
		if asset and bgImg.Parent then bgImg.Image = asset end
	end)
	local function applyBgImg()
		bgImg.ImageTransparency = Cfg.bgImgOn and (1 - Cfg.bgImgDim) or 1
	end
	applyBgImg()
	-- background effect: a slowly moving gradient and faint dots drifting upwards
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 205, 225)) })
	bgGrad.Rotation = 35; bgGrad.Parent = win
	local fxHolder = Instance.new("Frame")
	fxHolder.Size = UDim2.fromScale(1, 1); fxHolder.BackgroundTransparency = 1; fxHolder.ClipsDescendants = true; fxHolder.ZIndex = 0; fxHolder.Active = false; fxHolder.Parent = win
	-- a soft glow in the corner so the window isn't a flat slab
	local glow = Instance.new("Frame")
	glow.Size = UDim2.fromScale(1, 1); glow.BorderSizePixel = 0; glow.ZIndex = 0; glow.Active = false; glow.Parent = fxHolder
	paint(glow, "BackgroundColor3", "acc")
	local glowG = Instance.new("UIGradient")
	glowG.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1) })
	glowG.Rotation = 35; glowG.Parent = glow
	do local gc = Instance.new("UICorner"); gc.Parent = glow; roundTargets[#roundTargets + 1] = gc end
	Hub_applyRound()
	local dots = {}
	for i = 1, 14 do
		local d = Instance.new("Frame")
		d.BorderSizePixel = 0; d.BackgroundColor3 = Color3.new(1, 1, 1); d.ZIndex = 0
		local sz = math.random(2, 4)
		d.Size = UDim2.fromOffset(sz, sz); d.BackgroundTransparency = 0.82 + math.random() * 0.12
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = d
		d.Parent = fxHolder
		dots[i] = { f = d, x = math.random(), y = math.random(), v = 0.01 + math.random() * 0.03, w = math.random() * 6 }
	end
	local fxT, fxAcc = 0, 0
	core.track(RunService.RenderStepped:Connect(function(dt)
		if not (isOpen and win.Visible and Cfg.bgFx and not Cfg.perfMode) then fxHolder.Visible = false; return end
		fxHolder.Visible = true
		fxT = fxT + dt
		fxAcc = fxAcc + dt
		if fxAcc < 0.06 then return end   -- slow drifting needs ~16 updates a second, not 60
		local sdt = fxAcc; fxAcc = 0
		bgGrad.Rotation = 35 + 25 * math.sin(fxT * 0.3)
		for _, d in ipairs(dots) do
			d.y = d.y - d.v * sdt
			if d.y < -0.02 then d.y = 1.02; d.x = math.random() end
			d.f.Position = UDim2.new(d.x + math.sin(fxT * 0.6 + d.w) * 0.01, 0, d.y, 0)
		end
	end))

	-- header: breadcrumb + search
	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(1, 0, 0, TOP); hdr.BorderSizePixel = 0; hdr.Active = true; hdr.Parent = win
	paint(hdr, "BackgroundColor3", "card")
	local titleL = label(hdr, { Text = "DARKEYE", RichText = true, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 54, 0, 0), Size = UDim2.new(0, 220, 1, 0) })
	local ver = label(hdr, { Text = "v" .. VERSION, Font = Enum.Font.GothamBold, TextSize = 8, TextColor3 = T.ring,
		TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -44, 0, 0), Size = UDim2.new(0, 36, 1, 0) })
	local search = Instance.new("TextBox")
	search.Position = UDim2.new(1, -196, 0.5, -9); search.Size = UDim2.fromOffset(146, 18)
	search.BackgroundColor3 = T.off; search.BorderSizePixel = 0; search.ClearTextOnFocus = false
	search.PlaceholderText = "search: type to jump to an option..."; search.PlaceholderColor3 = T.dim; search.Text = ""
	search.TextSize = 9; search.Font = Enum.Font.Gotham; search.TextColor3 = T.text; search.Parent = hdr
	local hl = Instance.new("Frame")
	hl.Position = UDim2.new(0, 0, 1, -1); hl.Size = UDim2.new(1, 0, 0, 1); hl.BorderSizePixel = 0
	hl.BackgroundColor3 = T.ring; hl.BackgroundTransparency = 0.55; hl.Parent = hdr
	makeDraggable(core, win, hdr, "win", nil)
	local hubLogo = Logo.new(hdr, 38, 20, "crown")
	hubLogo.frame.Position = UDim2.new(0, 30, 0.5, 0)
	local lgAngle = 0
	core.track(RunService.RenderStepped:Connect(function(dt)
		if isOpen and win.Visible then lgAngle = lgAngle + dt * 2.4; hubLogo.step(lgAngle) end
	end))

	-- sidebar
	local side = Instance.new("ScrollingFrame")
	side.Position = UDim2.new(0, 0, 0, TOP + 1); side.Size = UDim2.new(0, SIDE, 1, -(TOP + 1 + 42))
	side.BackgroundTransparency = 1; side.BorderSizePixel = 0; side.ScrollBarThickness = 0
	side.CanvasSize = UDim2.new(0, 0, 0, 0); side.AutomaticCanvasSize = Enum.AutomaticSize.Y; side.Parent = win
	local sl = Instance.new("UIListLayout"); sl.Padding = UDim.new(0, 1); sl.SortOrder = Enum.SortOrder.LayoutOrder; sl.Parent = side
	local sp = Instance.new("UIPadding"); sp.PaddingLeft = UDim.new(0, 6); sp.PaddingRight = UDim.new(0, 5); sp.PaddingTop = UDim.new(0, 4); sp.Parent = side
	local sdiv = Instance.new("Frame")
	sdiv.Position = UDim2.new(0, SIDE, 0, TOP + 1); sdiv.Size = UDim2.new(0, 1, 1, -(TOP + 1)); sdiv.BorderSizePixel = 0
	sdiv.BackgroundColor3 = Color3.fromRGB(42, 42, 52); sdiv.Parent = win

	local pages, tabBtns, currentTab = {}, {}, nil
	local function applySearch(q)
		q = (q or ""):lower()
		local page = pages[currentTab]
		if not page then return end
		for _, d in ipairs(page:GetDescendants()) do
			local n = d:GetAttribute("n")
			if n then d.Visible = (q == "") or (n:find(q, 1, true) ~= nil) end
		end
		for _, d in ipairs(page:GetDescendants()) do
			if d:GetAttribute("box") then
				local any = false
				for _, c in ipairs(d:GetChildren()) do
					if c:GetAttribute("n") and c.Visible then any = true; break end
				end
				d.Visible = (q == "") or any
			end
		end
	end
	local TABH = 30
	local function pagePos() return UDim2.new(0, SIDE + 7, 0, TOP + 7) end
	local function pageSize() return UDim2.new(1, -(SIDE + 13), 1, -(TOP + 12)) end
	local function showTab(name)
		currentTab = name
		if tip then tip.Visible = false end
		for n, p in pairs(pages) do p.Visible = (n == name) end
		for n, b in pairs(tabBtns) do
			local on = (n == name)
			b.TextColor3 = on and T.text or T.dim
			b.BackgroundTransparency = on and 0 or 1
			b.Bar.Visible = on
		end
		titleL.Text = "<b>DARKEYE</b>  <font color=\"#787882\">/  " .. name .. "</font>" .. ((name == "HVH") and '  <font color="#ff5a5a">(might not work everywhere)</font>' or "")
		if search.Text ~= "" then search.Text = "" end
		applySearch("")
		local pgAnim = pages[name]
		if pgAnim then
			local pp = pagePos()
			pgAnim.Position = pp + UDim2.fromOffset(28, 0)
			tw(pgAnim, 0.32, { Position = pp }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			local i = 0
			for _, d in ipairs(pgAnim:GetDescendants()) do   -- the cards pop in one after another
				if d:IsA("Frame") and d:GetAttribute("box") then
					i = i + 1
					local sc = d:FindFirstChild("PopScale") or Instance.new("UIScale")
					sc.Name = "PopScale"; sc.Parent = d; sc.Scale = 0.93
					task.delay(math.min(i, 8) * 0.035, function() tw(sc, 0.38, { Scale = 1 }, Enum.EasingStyle.Back) end)
				end
			end
		end
		if name == "ESP" or name == "CHAMS" then openPreview(true) end
	end
	-- search: suggestions while you type; picking one jumps to its tab, opens its group if needed and flashes the option
	local sugg = Instance.new("Frame")
	sugg.Visible = false; sugg.BackgroundColor3 = Color3.fromRGB(16, 16, 22); sugg.BorderSizePixel = 0; sugg.ZIndex = 40
	sugg.AutomaticSize = Enum.AutomaticSize.Y; sugg.Size = UDim2.fromOffset(250, 0); sugg.Parent = win
	do
		local sc2 = Instance.new("UICorner"); sc2.CornerRadius = UDim.new(0, 8); sc2.Parent = sugg
		local sl = Instance.new("UIListLayout"); sl.Padding = UDim.new(0, 1); sl.SortOrder = Enum.SortOrder.LayoutOrder; sl.Parent = sugg
		local sp2 = Instance.new("UIPadding"); sp2.PaddingTop = UDim.new(0, 3); sp2.PaddingBottom = UDim.new(0, 3); sp2.PaddingLeft = UDim.new(0, 3); sp2.PaddingRight = UDim.new(0, 3); sp2.Parent = sugg
	end
	stroke(sugg, T.ring, 1, 0.65)
	local function flashRow(row)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = T.acc; f.BackgroundTransparency = 0.5; f.BorderSizePixel = 0; f.ZIndex = row.ZIndex + 6; f.Parent = row
		do local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 6); fc.Parent = f end
		tw(f, 1.1, { BackgroundTransparency = 1 })
		task.delay(1.2, function() pcall(function() f:Destroy() end) end)
	end
	local function jumpTo(entry)
		sugg.Visible = false
		if entry.tabOnly then showTab(entry.tab); return end
		local r = RegT.reg[entry.key]
		if not r then return end
		local tab = r.tab
		if tab and pages[tab] then showTab(tab) end
		task.delay(0.4, function()
			local page = pages[tab]
			if not page then return end
			local want = r.text:lower()
			for _, d in ipairs(page:GetDescendants()) do
				if d:IsA("Frame") and d:GetAttribute("n") == want then
					local anc = d.Parent
					while anc and anc ~= page do   -- the option can sit inside a closed group: open it
						if anc:GetAttribute("sub") and (anc:GetAttribute("open") == false or not anc.Visible) then
							local par = anc.Parent
							for _, sib in ipairs(par:GetChildren()) do
								if sib:IsA("Frame") and sib.LayoutOrder == anc.LayoutOrder - 1 then
									for _, bt in ipairs(sib:GetChildren()) do
										if bt:IsA("TextButton") and (bt.Text == "v" or bt.Text == "^") then
											if getconnections then
												for _, c in ipairs(getconnections(bt.Activated)) do pcall(c.Function) end
											end
										end
									end
								end
							end
							if not anc.Visible then anc.Visible = true end
						end
						anc = anc.Parent
					end
					task.wait(0.15)
					page.CanvasPosition = Vector2.new(0, math.max(0, d.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y - 50))
					flashRow(d)
					return
				end
			end
		end)
	end
	local firstEntry = nil
	local function refreshSugg(q)
		for _, c in ipairs(sugg:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		firstEntry = nil
		q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
		if #q < 1 then sugg.Visible = false; return end
		local tokens = {}
		for tkn in q:gmatch("%S+") do tokens[#tokens + 1] = tkn end
		local hits = {}
		for _, key in ipairs(RegT.order) do
			local r = RegT.reg[key]
			if r then
				local hay = (r.text .. " " .. tostring(r.tab or "")):lower()
				local ok = true
				for _, tkn in ipairs(tokens) do if not hay:find(tkn, 1, true) then ok = false; break end end
				if ok then
					local rank = (r.text:lower():sub(1, #q) == q) and 0 or ((r.text:lower():find(q, 1, true)) and 1 or 2)
					hits[#hits + 1] = { key = key, text = r.text, tab = r.tab, rank = rank }
				end
			end
		end
		for tabName in pairs(pages) do
			if tabName:lower():find(q, 1, true) then hits[#hits + 1] = { tabOnly = true, tab = tabName, text = "Go to " .. tabName, rank = 1 } end
		end
		table.sort(hits, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.text < b.text end)
		if #hits == 0 then sugg.Visible = false; return end
		for i = 1, math.min(#hits, 7) do
			local h = hits[i]
			if i == 1 then firstEntry = h end
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, 0, 0, 20); b.BackgroundColor3 = T.off; b.BackgroundTransparency = 0.4; b.BorderSizePixel = 0; b.AutoButtonColor = false
			b.RichText = true; b.Text = h.text .. (h.tab and not h.tabOnly and ('   <font color="#787882">' .. h.tab .. '</font>') or ""); b.TextColor3 = T.text
			b.Font = Enum.Font.GothamMedium; b.TextSize = 9; b.TextXAlignment = Enum.TextXAlignment.Left; b.TextTruncate = Enum.TextTruncate.AtEnd; b.LayoutOrder = i; b.ZIndex = 41; b.Parent = sugg
			do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = b end
			do local bp = Instance.new("UIPadding"); bp.PaddingLeft = UDim.new(0, 7); bp.Parent = b end
			core.track(b.Activated:Connect(function() jumpTo(h) end))
		end
		local rel = search.AbsolutePosition - win.AbsolutePosition
		local sc3 = math.max(ui.Scale, 0.01)
		sugg.Position = UDim2.fromOffset(rel.X / sc3 + search.AbsoluteSize.X / sc3 - 250, rel.Y / sc3 + search.AbsoluteSize.Y / sc3 + 4)
		sugg.Visible = true
	end
	core.track(search:GetPropertyChangedSignal("Text"):Connect(function() refreshSugg(search.Text) end))
	core.track(search.FocusLost:Connect(function(enter)
		if enter and firstEntry then jumpTo(firstEntry) end
		task.delay(0.25, function() sugg.Visible = false end)
	end))
	local lastSection, order = nil, 0
	local function addTab(name, section)
		if section ~= lastSection then
			lastSection = section
			order = order + 1
			label(side, { Text = section, TextSize = 7, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, 0, 0, 16), LayoutOrder = order })
		end
		order = order + 1
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 22); b.BorderSizePixel = 0; b.AutoButtonColor = false; b.LayoutOrder = order
		b.Text = name; b.TextSize = 9; b.Font = Enum.Font.GothamBold; b.TextColor3 = T.dim
		b.TextXAlignment = Enum.TextXAlignment.Left; b.BackgroundColor3 = Color3.fromRGB(44, 44, 52); b.BackgroundTransparency = 1
		b.Parent = side
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 10); pad.Parent = b
		local bar = Instance.new("Frame")
		bar.Name = "Bar"; bar.Size = UDim2.new(0, 2, 0, 12); bar.Position = UDim2.new(0, -7, 0.5, -6)
		bar.BorderSizePixel = 0; bar.BackgroundColor3 = T.ring; bar.Visible = false; bar.Parent = b
		tabBtns[name] = b

		local page = Instance.new("ScrollingFrame")
		page.Position = UDim2.new(0, SIDE + 7, 0, TOP + 7); page.Size = UDim2.new(1, -(SIDE + 13), 1, -(TOP + 12))
		page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.ScrollBarThickness = 2
		page.ScrollBarImageColor3 = T.ring; page.CanvasSize = UDim2.new(0, 0, 0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y; page.Visible = false; page.Parent = win
		initPage(page)
		pages[name] = page
		core.track(b.Activated:Connect(function() showTab(name) end))
		return page
	end

	-- profile block (opens the player list)
	local prof = Instance.new("TextButton")
	prof.Position = UDim2.new(0, 0, 1, -40); prof.Size = UDim2.fromOffset(SIDE, 40)
	prof.BorderSizePixel = 0; prof.AutoButtonColor = false; prof.Text = ""; prof.Parent = win
	paint(prof, "BackgroundColor3", "card")
	local pav = Instance.new("ImageLabel")
	pav.Position = UDim2.fromOffset(6, 7); pav.Size = UDim2.fromOffset(26, 26); pav.BackgroundColor3 = T.off; pav.BorderSizePixel = 0; pav.Parent = prof
	task.spawn(function()
		local img = thumb(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		if pav.Parent then pav.Image = img end
	end)
	local profName = label(prof, { Text = LP.DisplayName, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(38, 7), Size = UDim2.new(1, -42, 0, 13) })
	label(prof, { Text = "player list", Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(38, 20), Size = UDim2.new(1, -42, 0, 12) })
	core.track(prof.Activated:Connect(function() openPlayers() end))
	core.launch(function()
		while hub.alive and prof.Parent do
			profName.Text = Anon.name()
			pav.Visible = not Cfg.anon
			task.wait(1)
		end
	end)

	------------------------------------------------------------ hold-help tooltip (tap it to dismiss)
	tip = Instance.new("TextButton")
	tip.Size = UDim2.fromOffset(220, 0); tip.AutomaticSize = Enum.AutomaticSize.Y
	tip.BorderSizePixel = 0; tip.AutoButtonColor = false; tip.Text = ""; tip.Visible = false; tip.ZIndex = 80; tip.Parent = win
	paint(tip, "BackgroundColor3", "bg")
	stroke(tip, T.ring, 1, 0)
	local tpad = Instance.new("UIPadding")
	tpad.PaddingTop = UDim.new(0, 5); tpad.PaddingBottom = UDim.new(0, 5); tpad.PaddingLeft = UDim.new(0, 7); tpad.PaddingRight = UDim.new(0, 7); tpad.Parent = tip
	local tipText = Instance.new("TextLabel")
	tipText.Size = UDim2.new(1, 0, 0, 0); tipText.AutomaticSize = Enum.AutomaticSize.Y; tipText.BackgroundTransparency = 1
	tipText.TextWrapped = true; tipText.TextXAlignment = Enum.TextXAlignment.Left; tipText.TextYAlignment = Enum.TextYAlignment.Top
	tipText.Font = Enum.Font.Gotham; tipText.TextSize = 9; tipText.TextColor3 = T.text; tipText.ZIndex = 81; tipText.Parent = tip
	local tipStamp = 0
	showInfo = function(text, row)
		tipText.Text = text
		local x, y = 8, WIN_H - 80
		if row and row.Parent then
			local sc = math.max(ui.Scale, 0.1)
			local rp, wp = row.AbsolutePosition, win.AbsolutePosition
			x = (rp.X - wp.X) / sc
			y = (rp.Y - wp.Y) / sc + row.AbsoluteSize.Y / sc + 3
			x = math.clamp(x, 6, WIN_W - 228)
			if y > WIN_H - 70 then y = (rp.Y - wp.Y) / sc - 58 end
			y = math.clamp(y, TOP + 2, WIN_H - 40)
		end
		tip.Position = UDim2.fromOffset(x, y)
		tip.Visible = true
		tipStamp = tipStamp + 1
		local my = tipStamp
		task.delay(14, function() if my == tipStamp then tip.Visible = false end end)
	end
	core.track(tip.Activated:Connect(function() tip.Visible = false end))

	------------------------------------------------------------ popups: color picker + searchable list
	local PALETTE = { "#FFFFFF", "#FF3C3C", "#FF8C3C", "#FFE650", "#78FF78", "#3CDC8C", "#3CE6FF", "#78B4FF",
		"#6E96FF", "#A078FF", "#FF78C8", "#FF4B8C", "#B040FF", "#9EDBFF", "#000000", "#808080" }
	local pop = Instance.new("Frame")
	pop.AnchorPoint = Vector2.new(0.5, 0.5); pop.Position = UDim2.fromScale(0.5, 0.5); pop.Size = UDim2.fromOffset(204, 124)
	pop.BorderSizePixel = 0; pop.Visible = false; pop.ZIndex = 50; pop.Active = true; pop.Parent = win
	paint(pop, "BackgroundColor3", "bg"); stroke(pop, T.ring, 1, 0)
	label(pop, { Text = "pick a color", TextSize = 8, TextColor3 = T.dim, Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -30, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 51 })
	local applyFn = nil
	local function choose(hex)
		if applyFn then applyFn(hex) end
		pop.Visible = false
	end
	for i, hex in ipairs(PALETTE) do
		local sw = Instance.new("TextButton")
		local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
		sw.Size = UDim2.fromOffset(20, 20); sw.Position = UDim2.new(0, 8 + col * 24, 0, 22 + row * 24)
		sw.BackgroundColor3 = C3(hex); sw.BorderSizePixel = 0; sw.AutoButtonColor = false; sw.Text = ""; sw.ZIndex = 51; sw.Parent = pop
		stroke(sw, Color3.new(1, 1, 1), 1, 0.6)
		core.track(sw.Activated:Connect(function() choose(hex) end))
	end
	local hexBox = Instance.new("TextBox")
	hexBox.Position = UDim2.new(0, 8, 0, 74); hexBox.Size = UDim2.new(1, -16, 0, 18)
	hexBox.BackgroundColor3 = T.off; hexBox.BorderSizePixel = 0; hexBox.ClearTextOnFocus = false
	hexBox.PlaceholderText = "#RRGGBB"; hexBox.Text = ""; hexBox.TextSize = 9; hexBox.Font = Enum.Font.Code
	hexBox.TextColor3 = T.text; hexBox.ZIndex = 51; hexBox.Parent = pop
	core.track(hexBox.FocusLost:Connect(function()
		local h = hexBox.Text
		if h:match("^#?%x%x%x%x%x%x$") then
			if h:sub(1, 1) ~= "#" then h = "#" .. h end
			choose(h:upper())
		end
	end))
	local cancel = Instance.new("TextButton")
	cancel.Position = UDim2.new(0, 8, 0, 98); cancel.Size = UDim2.new(1, -16, 0, 18)
	cancel.BackgroundColor3 = T.off; cancel.BorderSizePixel = 0; cancel.AutoButtonColor = false
	cancel.Text = "cancel"; cancel.TextSize = 9; cancel.Font = Enum.Font.GothamBold; cancel.TextColor3 = T.dim
	cancel.ZIndex = 51; cancel.Parent = pop
	core.track(cancel.Activated:Connect(function() pop.Visible = false end))
	openColor = function(current, fn)
		applyFn = fn; hexBox.Text = tostring(current or ""); pop.Visible = true
	end

	local lp = Instance.new("Frame")
	lp.AnchorPoint = Vector2.new(0.5, 0.5); lp.Position = UDim2.fromScale(0.5, 0.5); lp.Size = UDim2.fromOffset(204, 220)
	lp.BorderSizePixel = 0; lp.Visible = false; lp.ZIndex = 50; lp.Active = true; lp.Parent = win
	paint(lp, "BackgroundColor3", "bg"); stroke(lp, T.ring, 1, 0)
	local lpTitle = label(lp, { Text = "", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 0, 4),
		Size = UDim2.new(1, -30, 0, 14), ZIndex = 51 })
	local lpClose = Instance.new("TextButton")
	lpClose.Position = UDim2.new(1, -24, 0, 2); lpClose.Size = UDim2.fromOffset(20, 18); lpClose.BackgroundTransparency = 1
	lpClose.Text = "x"; lpClose.TextSize = 12; lpClose.Font = Enum.Font.GothamBold; lpClose.TextColor3 = T.dim; lpClose.ZIndex = 51; lpClose.Parent = lp
	core.track(lpClose.Activated:Connect(function() lp.Visible = false end))
	local lpSearch = Instance.new("TextBox")
	lpSearch.Position = UDim2.new(0, 8, 0, 22); lpSearch.Size = UDim2.new(1, -16, 0, 18)
	lpSearch.BackgroundColor3 = T.off; lpSearch.BorderSizePixel = 0; lpSearch.ClearTextOnFocus = false
	lpSearch.PlaceholderText = "search..."; lpSearch.PlaceholderColor3 = T.dim; lpSearch.Text = ""; lpSearch.TextSize = 9
	lpSearch.Font = Enum.Font.Gotham; lpSearch.TextColor3 = T.text; lpSearch.ZIndex = 51; lpSearch.Parent = lp
	local lpList = Instance.new("ScrollingFrame")
	lpList.Position = UDim2.new(0, 8, 0, 44); lpList.Size = UDim2.new(1, -16, 1, -52)
	lpList.BackgroundTransparency = 1; lpList.BorderSizePixel = 0; lpList.ScrollBarThickness = 2
	lpList.CanvasSize = UDim2.new(0, 0, 0, 0); lpList.AutomaticCanvasSize = Enum.AutomaticSize.Y; lpList.ZIndex = 51; lpList.Parent = lp
	local lpl = Instance.new("UIListLayout"); lpl.Padding = UDim.new(0, 1); lpl.SortOrder = Enum.SortOrder.LayoutOrder; lpl.Parent = lpList
	local lpButtons = {}
	core.track(lpSearch:GetPropertyChangedSignal("Text"):Connect(function()
		local q = lpSearch.Text:lower()
		for name, b in pairs(lpButtons) do b.Visible = (q == "") or (name:lower():find(q, 1, true) ~= nil) end
	end))
	openList = function(title, options, onPick)
		for _, b in pairs(lpButtons) do b:Destroy() end
		lpButtons = {}
		lpTitle.Text = title; lpSearch.Text = ""
		lp.Size = UDim2.fromOffset(204, math.clamp(#options * 21 + 52, 96, 240))
		lpSearch.Visible = #options > 7
		lpList.Position = UDim2.new(0, 8, 0, #options > 7 and 44 or 24)
		lpList.Size = UDim2.new(1, -16, 1, #options > 7 and -52 or -32)
		for i, name in ipairs(options) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -4, 0, 20); b.BorderSizePixel = 0; b.AutoButtonColor = false; b.LayoutOrder = i
			b.BackgroundColor3 = T.card; b.Text = name; b.TextSize = 9; b.Font = Enum.Font.GothamBold
			b.TextColor3 = T.text; b.TextXAlignment = Enum.TextXAlignment.Left; b.ZIndex = 52; b.Parent = lpList
			local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 6); pad.Parent = b
			core.track(b.Activated:Connect(function() lp.Visible = false; onPick(name) end))
			lpButtons[name] = b
		end
		lp.Visible = true
	end

	------------------------------------------------------------ small helper rows
	local function addPick(page, text, getFn, setFn, options, help)
		local row = newRow(page)
		local lab = rowLabel(row, text, 86)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(78, 15); btn.Position = UDim2.new(1, -84, 0.5, -7)
		btn.BackgroundColor3 = T.off; btn.BorderSizePixel = 0; btn.AutoButtonColor = false
		btn.TextSize = 8; btn.Font = Enum.Font.GothamBold; btn.ZIndex = 2; btn.TextTruncate = Enum.TextTruncate.AtEnd; btn.Parent = row
		paint(btn, "TextColor3", "acc")
		btn.Text = tostring(getFn()) .. "  v"
		renderers[#renderers + 1] = function() btn.Text = tostring(getFn()) .. "  v" end
		attachHold(lab, help, row)
		core.track(btn.Activated:Connect(function()
			openList(text, options, function(choice) setFn(choice); btn.Text = tostring(choice) .. "  v" end)
		end))
		return row
	end
	local function addNum(page, text, get, set, help)
		local row = newRow(page)
		local lab = rowLabel(row, text, 66)
		local box = Instance.new("TextBox")
		box.Size = UDim2.fromOffset(54, 15); box.Position = UDim2.new(1, -60, 0.5, -7)
		box.BackgroundColor3 = T.off; box.BorderSizePixel = 0; box.ClearTextOnFocus = false
		box.Text = tostring(get()); box.TextSize = 9; box.Font = Enum.Font.GothamBold; box.ZIndex = 2; box.Parent = row
		paint(box, "TextColor3", "acc")
		attachHold(lab, help, row)
		core.track(box.FocusLost:Connect(function()
			local n = tonumber(box.Text)
			if n then set(math.max(n, 0)) end
			box.Text = tostring(get())
		end))
		return box
	end

	-- 3D display of where the lock aims, on your own character
	local figRefresh = function() end
	local GROUPS = {
		Head = { "Head" },
		Torso = { "UpperTorso", "LowerTorso", "Torso" },
		["Left Leg"] = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg" },
		["Right Leg"] = { "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" },
	}
	local function bodyDisplay(page)
		local row = newRow(page, 96)
		row:SetAttribute("n", "target preview")
		label(row, { Text = "target preview", TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.new(0, 8, 0, 6), Size = UDim2.new(0.5, 0, 0, 12) })
		local sel = label(row, { Text = Cfg.targetPart, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.new(0, 8, 0, 22), Size = UDim2.new(0.5, 0, 0, 16) })
		paint(sel, "TextColor3", "acc")
		local vf = Instance.new("ViewportFrame")
		vf.Size = UDim2.fromOffset(78, 88); vf.Position = UDim2.new(1, -84, 0, 4)
		vf.BackgroundColor3 = Color3.fromRGB(14, 14, 17); vf.BorderSizePixel = 0; vf.Parent = row
		local cl, origs = nil, {}
		local randIdx = 1
		local overlays = {}
		figRefresh = function()
			sel.Text = Cfg.targetPart
			if not cl then return end
			for _, o in ipairs(overlays) do pcall(function() o:Destroy() end) end
			overlays = {}
			local function hi(group)   -- a glowing copy of the part sits on top (works for every body part, clothes included)
				for _, n in ipairs(GROUPS[group] or {}) do
					local p = cl:FindFirstChild(n)
					if p and p:IsA("BasePart") then
						local o = p:Clone()
						for _, ch in ipairs(o:GetDescendants()) do pcall(function() ch:Destroy() end) end
						if o:IsA("MeshPart") then pcall(function() o.TextureID = "" end) end
						o.Anchored = true; o.CanCollide = false; o.Material = Enum.Material.Neon; o.Color = T.ring
						o.Transparency = 0.15; o.Size = p.Size * 1.06; o.CFrame = p.CFrame; o.Parent = vf
						overlays[#overlays + 1] = o
					end
				end
			end
			if Cfg.targetPart == "Closest" then
				for g2 in pairs(GROUPS) do hi(g2) end
			elseif Cfg.targetPart == "Random" then
				hi(({ "Head", "Torso", "Left Leg", "Right Leg" })[randIdx])
			else
				hi(Cfg.targetPart)
			end
		end
		core.launch(function()
			while hub.alive and vf.Parent and not cl do
				local char = LP.Character
				if char then
					local ok, c = pcall(function()
						local old = char.Archivable
						char.Archivable = true
						local x = char:Clone()
						char.Archivable = old
						return x
					end)
					if ok and c then
						for _, d in ipairs(c:GetDescendants()) do
							if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then pcall(function() d:Destroy() end) end
						end
						c.Parent = vf
						local r = c:FindFirstChild("HumanoidRootPart")
						if r then r.Anchored = true; r.Transparency = 1 end
						for _, d in ipairs(c:GetDescendants()) do
							if d:IsA("BasePart") and d ~= r then origs[d] = { d.Color, d.Material } end
						end
						local cam = Instance.new("Camera")
						cam.FieldOfView = 40; cam.CFrame = CFrame.lookAt(Vector3.new(0, 5.5, 11), Vector3.new(0, 5, 0)); cam.Parent = vf
						vf.CurrentCamera = cam
						cl = c
						pcall(function() cl:PivotTo(CFrame.new(0, 5, 0) * CFrame.Angles(0, math.pi, 0)) end)
						figRefresh()
					end
				end
				if not cl then task.wait(0.6) end
			end
			local n = 0
			while hub.alive and vf.Parent and cl do
				task.wait(0.5)
				n = n + 1
				if Cfg.targetPart == "Random" then randIdx = randIdx % 4 + 1; figRefresh() end
			end
		end)
	end

	------------------------------------------------------------ PINNED tab, quick panel
	local addTabOrig = addTab
	addTab = function(name, section)
		RegT.tab = name
		local pg = addTabOrig(name, section)
		RegT.pageTab[pg] = name
		return pg
	end

	-- the quick panel: anything you pin (toggles, sliders, dropdowns) plus your saved profiles, always on screen
	local Quick = {}
	local qGui = core.gui("DarkeyeQuick", 860)
	local qf = Instance.new("Frame")
	qf.AnchorPoint = Vector2.new(1, 0); qf.Position = UDim2.new(1, -10, 0.3, 0); qf.Size = UDim2.fromOffset(104, 0); qf.AutomaticSize = Enum.AutomaticSize.Y
	qf.BackgroundColor3 = Color3.fromRGB(14, 14, 21); qf.BackgroundTransparency = 0.1; qf.BorderSizePixel = 0; qf.Active = true; qf.Parent = qGui
	applyPos(qf, "quick", UDim2.new(1, -142, 0.3, 0))
	local qScale = Instance.new("UIScale"); qScale.Parent = qf
	local ql = Instance.new("UIListLayout")
	ql.Padding = UDim.new(0, 2); ql.SortOrder = Enum.SortOrder.LayoutOrder; ql.Parent = qf
	do
		local qc = Instance.new("UICorner"); qc.CornerRadius = UDim.new(0, 12); qc.Parent = qf
		local qp = Instance.new("UIPadding"); qp.PaddingTop = UDim.new(0, 4); qp.PaddingBottom = UDim.new(0, 4); qp.PaddingLeft = UDim.new(0, 4); qp.PaddingRight = UDim.new(0, 4); qp.Parent = qf
	end
	stroke(qf, T.ring, 1, 0.7)
	label(qf, { Text = "QUICK  (drag)", Font = Enum.Font.GothamBold, TextSize = 7, TextColor3 = T.dim, Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 0 })
	makeDraggable(core, qf, qf, "quick", nil)
	function Quick.style()
		qScale.Scale = Cfg.quickScale
		qf.BackgroundTransparency = Cfg.quickAlpha
		ql.FillDirection = Cfg.quickRow and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
		ql.Wraps = Cfg.quickRow and true or false
		qf.Size = Cfg.quickRow and UDim2.fromOffset(280, 0) or UDim2.fromOffset(104, 0)
	end
	local qItems = {}
	function Quick.rebuild()
		for _, it in ipairs(qItems) do pcall(function() it.b:Destroy() end) end
		qItems = {}
		Quick.style()
		local order = 0
		local function pill(update, onTap)
			order = order + 1
			local b = Instance.new("TextButton")
			b.Size = Cfg.quickRow and UDim2.fromOffset(84, 18) or UDim2.new(1, 0, 0, 18)
			b.BackgroundColor3 = T.off; b.BorderSizePixel = 0; b.AutoButtonColor = false
			b.Text = ""; b.Font = Enum.Font.GothamMedium; b.TextSize = 7.5; b.TextColor3 = T.dim; b.TextTruncate = Enum.TextTruncate.AtEnd; b.LayoutOrder = order; b.Parent = qf
			do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = b end
			local it = { b = b, update = update }
			qItems[#qItems + 1] = it
			core.track(b.InputBegan:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
					local right = (i.Position.X - b.AbsolutePosition.X) > b.AbsoluteSize.X / 2
					onTap(right)
					for _, f in ipairs(renderers) do pcall(f) end
				end
			end))
			update(b)
			return it
		end
		local shown = 0
		for _, key in ipairs(Cfg.pins) do
			local r = RegT.reg[key]
			if r and shown < 14 then
				if r.kind == "toggle" then
					shown = shown + 1
					pill(function(b)
						local on = Cfg[key]
						b.Text = r.text; b.BackgroundColor3 = on and T.acc or T.off; b.TextColor3 = on and T.bg or T.dim
					end, function()
						Cfg[key] = not Cfg[key]
						if r.onChange then pcall(r.onChange, Cfg[key]) end
						saveCfg()
					end)
				elseif r.kind == "slider" then   -- left half of the pill = lower, right half = higher
					shown = shown + 1
					local stepBy = math.max(r.step or 1, (r.mx - r.mn) / 12)
					pill(function(b)
						b.Text = "< " .. r.text .. ": " .. tostring(Cfg[key]) .. " >"; b.BackgroundColor3 = T.off; b.TextColor3 = T.text
					end, function(right)
						local v = Cfg[key] + (right and stepBy or -stepBy)
						v = math.clamp(math.floor(v / (r.step or 1) + 0.5) * (r.step or 1), r.mn, r.mx)
						Cfg[key] = v
						if r.onChange then pcall(r.onChange, v) end
						saveCfg()
					end)
				elseif r.kind == "drop" and type(r.options) == "table" and #r.options > 0 then   -- tap = next choice
					shown = shown + 1
					pill(function(b)
						local cur = r.asIndex and r.options[Cfg[key]] or Cfg[key]
						b.Text = r.text .. ": " .. tostring(cur); b.BackgroundColor3 = T.off; b.TextColor3 = T.text
					end, function()
						local idx = 1
						for i, o in ipairs(r.options) do if (r.asIndex and i == Cfg[key]) or (not r.asIndex and o == Cfg[key]) then idx = i end end
						idx = idx % #r.options + 1
						Cfg[key] = r.asIndex and idx or r.options[idx]
						if r.onChange then pcall(r.onChange, Cfg[key]) end
						saveCfg()
					end)
				end
			end
		end
		if Cfg.quickShowProfiles then
			for i, nm in ipairs(Configs.names()) do
				if i > 3 then break end
				pill(function(b) b.Text = "profile: " .. nm; b.BackgroundColor3 = T.off; b.TextColor3 = T.dim end, function() Configs.load(nm) end)
			end
		end
	end
	local function quickRefresh() for _, it in ipairs(qItems) do pcall(it.update, it.b) end end
	renderers[#renderers + 1] = quickRefresh
	ResetPos.quick = function() Cfg.pos.quick = nil; qf.Position = UDim2.new(1, -142, 0.3, 0) end
	core.launch(function() while hub.alive do qf.Visible = Cfg.quickPanel; task.wait(0.3) end end)

	local function centerPos(key, w, h) Cfg.pos[key] = { 0.5, -w / 2, 0.5, -h / 2 }; saveCfg() end
	local pickPins
	local pPin = addTab("PINNED", "FAVORITES")
	local function rebuildPinned()
		for _, c in ipairs(pPin:GetChildren()) do c:Destroy() end
		initPage(pPin)
		addSection(pPin, "Pinned (these are also in the quick panel)")
		local n = 0
		for _, key in ipairs(Cfg.pins) do
			local r = RegT.reg[key]
			if r then
				n = n + 1
				if r.kind == "toggle" then RegT.toggle(pPin, r.text, key, r.help, r.onChange)
				elseif r.kind == "slider" then RegT.slider(pPin, r.text, key, r.mn, r.mx, r.step, r.help, r.onChange, r.defer)
				elseif r.kind == "drop" then RegT.drop(pPin, r.text, key, r.options, r.help, r.onChange, r.asIndex)
				else RegT.color(pPin, r.text, key, r.help, r.onChange) end
			end
		end
		if n == 0 then addNote(pPin, "Nothing is pinned yet. Tap the button below to choose.", 24) end
		addButton(pPin, "Choose what's pinned", function() pickPins() end)
		addSection(pPin, "Profiles (one tap loads a saved config)")
		local names = Configs.names()
		if #names == 0 then addNote(pPin, "No saved configs yet. Save one from the CONFIGS panel.", 24) end
		for _, nm in ipairs(names) do addButton(pPin, "Load: " .. nm, function() Configs.load(nm) end) end
		soften(pPin, 7)
	end
	pickPins = function()
		local opts, map, pinned = {}, {}, {}
		for _, k in ipairs(Cfg.pins) do pinned[k] = true end
		for _, key in ipairs(RegT.order) do
			local r = RegT.reg[key]
			if r then
				local lb = (pinned[key] and "[x]  " or "[   ]  ") .. r.text .. "   (" .. tostring(r.tab or "?") .. ")"
				opts[#opts + 1] = lb; map[lb] = key
			end
		end
		openList("Tap to pin / unpin", opts, function(choice)
			local key = map[choice]
			if not key then return end
			local out, found = {}, false
			for _, k in ipairs(Cfg.pins) do if k == key then found = true else out[#out + 1] = k end end
			if not found then out[#out + 1] = key end
			Cfg.pins = out; saveCfg()
			rebuildPinned(); Quick.rebuild(); quickRefresh()
			pickPins()   -- stays open so several can be pinned in a row
		end)
	end

	------------------------------------------------------------ AIMBOT
	local pAim = addTab("AIMBOT", "COMBAT")
	local pHvh = addTab("HVH", "COMBAT")
	addNote(pHvh, "i tried my best, but these might not work on some games.", 20)
	addSection(pHvh, "Silent aim")
	addToggle(pHvh, "Silent aim  (might not work in every game)", "silentAim", "your gun aims at whoever's inside the fov circle (or the one the SILENT button locked) instead of where you point. it hooks the game's gun module so it might not work everywhere.", nil, function(sp)
		addSlider(sp, "FOV (pixels)", "silentFov", 20, 600, 5, "how close to your crosshair (cursor on pc) someone has to be to get aimed at.")
		addToggle(sp, "Show FOV circle", "silentFovShow", "draws the fov circle.")
		addSlider(sp, "Max distance", "silentDist", 50, 2000, 25, "ignores anyone farther than this many studs.")
		addDrop(sp, "Hit part", "silentPart", { "Head", "HumanoidRootPart", "UpperTorso" }, "which part it aims for.")
		addToggle(sp, "Wall check", "silentWall", "skips people behind walls.")
	end)
	addSection(pHvh, "Rapid fire")
	addToggle(pHvh, "Rapid fire  (might not work in some games)", "rapidFire", "every tap dumps a burst of shots. might not work in some games.")
	addToggle(pHvh, "Orbit", "orbit", "spins around whoever you picked in the player list (hit Orbit there). doesn't need a lock.", nil, function(sp)
		addSlider(sp, "Radius", "orbitRadius", 2, 40, 1, "Distance you orbit at, in studs.")
		addSlider(sp, "Speed", "orbitSpeed", 10, 720, 5, "Degrees per second.")
		addSlider(sp, "Height", "orbitHeight", -6, 12, 0.5, "How far above (or below) them you orbit.")
		addButton(sp, "Orbit target: pick a player", function(b)
			local names, map = {}, {}
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LP then local nm = pl.DisplayName .. " (@" .. pl.Name .. ")"; names[#names + 1] = nm; map[nm] = pl end
			end
			if #names == 0 then toast("nobody else is here", 2); return end
			openList("Orbit who?", names, function(choice)
				local pl = map[choice]
				if pl then Cfg.orbitUserId = tostring(pl.UserId); b.Text = "Orbit target: " .. pl.DisplayName; toast("orbiting " .. pl.DisplayName, 2) end
			end)
	addSection(pHvh, "Stick")
	addToggle(pHvh, "Pause sticking while they're down", "stickStop", "stick (player list -> stick) follows one player everywhere. with this on it waits while they're down and carries on when they get up.")
	addSection(pHvh, "Infinite range  (might not work in every game)")
	addToggle(pHvh, "Infinite range", "infRange", "stretches your shot range through the game's gun module (same trick as silent aim). only the local check changes.", nil, function(sp)
		addSlider(sp, "Range (studs)", "infRangeDist", 200, 20000, 100, "How far your shots can reach.")
	end)
	addSection(pHvh, "No spread  (might not work in every game)")
	addToggle(pHvh, "No spread", "noSpread", "sends your shot dead straight down your aim, no random spread.")
	addSection(pHvh, "Ragebot  (very obvious, might get you banned)")
	addToggle(pHvh, "Ragebot", "rageOn", "teleports onto the closest valid player and spams your gun at them. shoots, reloads (hiding you in the void while it does), and switches weapons on its own. very aggressive, very visible.", nil, function(sp)
		addSlider(sp, "Distance", "rageDist", 1, 10, 0.5, "how close it teleports you to them.")
		addToggle(sp, "Anti-hit jitter", "rageAntiHit", "shakes your hitbox around randomly so you're harder to hit back.")
		addSlider(sp, "Jitter strength", "rageJitter", 5, 150, 5, "how strong the shake is.")
		addToggle(sp, "Auto shoot", "rageShoot", "fires at them nonstop.")
		addToggle(sp, "Auto reload", "rageReload", "reloads for you, hidden in the void, when you're empty.")
		addSlider(sp, "Reload time", "rageReloadTime", 0.2, 3, 0.1, "how long it stays hidden while reloading.")
		addToggle(sp, "Auto switch weapons", "rageSwitch", "if you have no gun out, equips the next one in your backpack.")
		addToggle(sp, "Auto stomp the target", "rageStompLink", "once your ragebot target goes down, auto stomp (set it on in WORLD) finishes them off without you picking anyone.")
	end)
	addSection(pAim, "Lock")
	addToggle(pAim, "Darkeye lock", "lockEnable", "aim lock. tap the button (or the key) and it locks whoever's closest to your crosshair, tap again to jump to the next guy.", function() Lock.refresh() end, function(sp)
		addToggle(sp, "Floating button", "lockButton", "the floating darkeye button. off = just use the key.", function() Lock.refresh() end)
		addButton(sp, "Reset lock + unlock button position", function() centerPos("lock", 132, 76); Lock.refresh() end)
	end)
	addToggle(pAim, "Unlock target button", "unlockButton", "a separate unlock button under the eye.", function() Lock.refresh() end)
	addToggle(pAim, "Tap darkeye button to unlock", "tapUnlocks", "tap the eye while locked to unlock instead of switching targets.")
	addToggle(pAim, "Don't turn my body", "lockNoBodyTurn", "keeps your character facing the way you're moving (or standing) instead of following the camera, so shiftlock doesn't make your body stare at your target while you're locked.")
	addDrop(pAim, "Preset", "preset", Lock.presetNames, "legit = slow and subtle, rage = instant. pick one then tweak below.", function(v) Lock.preset(v); figRefresh() end)
	addDrop(pAim, "Mode", "lockMode", { "Toggle", "Hold", "Always" }, "toggle = tap to lock/switch. hold = only aims while you hold it. always = picks the best target on its own.")
	addDrop(pAim, "Target mode", "targetMode", { "Crosshair", "Camera", "Mouse" }, "crosshair = closest to your crosshair, camera = whoever you're looking at, mouse = closest to your cursor (pc).")
	addDrop(pAim, "Aim method", "aimMethod", { "Camera", "Mouse" }, "camera = your view turns onto them. mouse = your cursor moves instead (pc only).")
	addDrop(pAim, "Target part", "targetPart", { "Head", "Torso", "Left Leg", "Right Leg", "Closest", "Random" }, "which part you aim at. closest = nearest your crosshair, random = swaps every half second.", function() figRefresh() end)
	bodyDisplay(pAim)
	addSection(pAim, "Aim feel")
	addSlider(pAim, "Smoothness", "smooth", 0, 0.95, 0.05, "0 = instant snap. higher = slower and looks more legit.")
	addToggle(pAim, "Dynamic smoothing", "dynSmooth", "speeds up when they're far from your crosshair, stays smooth when you're close.")
	addToggle(pAim, "Prediction", "predict", "leads your aim to where they're going, not where they are.", nil, function(sp)
		addSlider(sp, "Amount", "predictAmt", 0, 0.5, 0.01, "How far ahead to aim, in seconds of movement.")
	end)
	addToggle(pAim, "Ping compensation", "pingComp", "adds your ping to the prediction so shots land where they actually are.")
	addToggle(pAim, "Resolver", "resolver", "works out how they really move instead of trusting what the game says, so desync / anti-aim guys are easier.")
	addToggle(pAim, "Sticky aim", "sticky", "stick with your target even if someone else gets closer.")
	addToggle(pAim, "Auto switch", "autoSwitch", "if your target goes down or dies, hop to whoever's next to them.")
	addToggle(pAim, "Auto-lock targeted", "autoLockTargets", "auto-locks the people you targeted in the player list as soon as they're in your fov. off = lock by hand.")
	addSection(pAim, "FOV")
	addToggle(pAim, "Use FOV", "fovOn", "on = only people inside the circle can be locked. off = anyone.", nil, function(sp)
		addSlider(sp, "Radius", "fovRadius", 20, 200, 1, "Size of the circle in pixels.")
		addSlider(sp, "Thickness", "fovThick", 0.5, 4, 0.5, "Line thickness of the circle.")
		addColor(sp, "Color", "fovColor", "Color of the circle.")
		addToggle(sp, "Fill", "fovFill", "Fills the circle with a faint tint.")
		if isPC() then addToggle(sp, "FOV follows mouse", "fovFollowMouse", "On (PC only): with Aim method set to Mouse, the circle and targeting follow your cursor. Off: it always stays on the crosshair, even with Mouse aim.") end
	end)
	addToggle(pAim, "Show FOV", "fovShow", "show or hide the circle (it still limits who you can lock when hidden).")
	addSection(pAim, "Unlock and death")
	addToggle(pAim, "Hold to unlock", "holdUnlock", "hold the lock button to unlock. works with the unlock button too.", nil, function(sp)
		addSlider(sp, "Hold time (s)", "unlockHold", 0.2, 5, 0.1, "How long you hold the lock button to unlock.")
	end)
		end)
		addToggle(sp, "Orbit my camera lock target", "orbitUseLock", "off = orbits the guy you picked. on = orbits whoever you're locked onto with the eye.")
		addToggle(sp, "Pause if they're down", "orbitPause", "pauses while they're down, carries on when they get up.")
	end)
	addToggle(pAim, "Flashback", "flashback", "respawn where you died instead of the game's spawn.")
	addToggle(pAim, "Stay locked after I die", "deathLock", "after you die the camera stays free so you can run back to them, then locks on again once you're close.", nil, function(sp)
		addSlider(sp, "Re-lock distance", "deathStuds", 5, 500, 5, "how close (studs) you need to get to your old target before the camera locks on again.")
	end)
	addSection(pAim, "Checks")
	addToggle(pAim, "Knocked check", "chkKnocked", "Skips players that are knocked out or dead.")
	addToggle(pAim, "Ragdoll check", "chkRagdoll", "Skips ragdolled players.")
	addToggle(pAim, "Wall check", "chkWall", "Skips players behind something solid.")
	addToggle(pAim, "Lock distance", "chkDist", "only locks the closest player inside this many studs, not anyone on the map.", nil, function(sp)
		addSlider(sp, "Max distance", "maxDist", 15, 2000, 5, "Players farther than this many studs are never picked.")
	end)
	addToggle(pAim, "ForceField check", "chkFF", "Skips players protected by a spawn forcefield.")

	------------------------------------------------------------ TRIGGER
	local pTrig = addTab("TRIGGER", "COMBAT")
	addSection(pTrig, "Triggerbot")
	addToggle(pTrig, "Triggerbot", "triggerbot", "shoots on its own when your crosshair's on someone and you've got a gun out. uses the normal click so the game's cooldown still counts.", nil, function(sp)
		addSlider(sp, "Delay (ms)", "triggerDelay", 0, 500, 5, "how long your crosshair has to sit on them before it fires.")
		addSlider(sp, "Fire rate (ms)", "triggerInterval", 30, 1000, 5, "least time between shots (the game's cooldown can still make it slower).")
		addSlider(sp, "Aim size (px)", "triggerFov", 2, 80, 1, "How close to the crosshair a player must be, in pixels.")
		addDrop(sp, "Hit part", "triggerPart", { "Any", "Head", "Torso" }, "Which body part has to be under the crosshair.")
		addToggle(sp, "Wall check", "triggerWall", "Doesn't shoot at players behind walls.")
		addToggle(sp, "Only targets", "triggerOnlyTargets", "only shoots the people you targeted.")
		addToggle(sp, "Limit range", "triggerRangeOn", "Only shoots players closer than the range below.")
		addSlider(sp, "Range (studs)", "triggerRange", 5, 1000, 5, "max distance it'll fire at.")
	end)
	addToggle(pTrig, "Floating button", "triggerBtn", "floating button to turn the triggerbot on/off.", function() Gear.refresh() end)
	addButton(pTrig, "Reset triggerbot button position", function() centerPos("triggerBtn", 118, 40); Gear.refresh() end)
	addSection(pTrig, "Auto air")
	addToggle(pTrig, "Auto air", "autoAir", "shoots your locked target mid-jump. skips people hovering or flying.", nil, function(sp)
		addSlider(sp, "Fire rate (ms)", "autoAirInterval", 40, 1000, 5, "Minimum time between shots.")
		addSlider(sp, "Max air time (s)", "autoAirMax", 0.5, 3, 0.1, "anyone in the air longer than this counts as flying and gets skipped.")
		addDrop(sp, "Shoot at", "autoAirPart", { "Same as aimbot", "Head", "Torso", "Left Leg", "Right Leg", "Random" }, "which part it aims at on airborne targets.")
	end)
	addNote(pTrig, "needs the aim lock. lock someone and it fires when they jump.", 30)

	------------------------------------------------------------ HITS
	local pHit = addTab("HITS", "COMBAT")
	addSection(pHit, "Sounds")
	addDrop(pHit, "Hit sound", "hitSound", HIT_SOUND_NAMES, "off, or paste your own sound id below.")
	addInput(pHit, "Custom id", "hitCustomId", "asset id", "Roblox sound id played when you hit someone.", nil, false)
	addSlider(pHit, "Volume", "hitVol", 0, 2, 0.05, "Volume of the hit sound.")
	addToggle(pHit, "Shoot sound", "sfxOn", "plays your sound every shot, hit or miss.", nil, function(sp)
		addDrop(sp, "Sound", "sfxChoice", SFX_NAMES, "Which sound plays when you shoot.", nil, true)
		addInput(sp, "Custom id", "sfxCustomId", "asset id", "Sound id used when Sound is Custom ID.", nil, false)
		addSlider(sp, "Volume", "sfxVol", 0, 2, 0.05, "Volume of the shoot sound.")
		addButton(sp, "Preview sound", function() Sfx.preview() end)
	end)
	addToggle(pHit, "Mute my gun sounds", "sfxMute", "mutes the game's gun sound on your guns.")
	addToggle(pHit, "Mute everyone's", "sfxMuteAll", "mutes other people's guns too.")
	addSection(pHit, "Logs")
	addToggle(pHit, "Hit logs", "hitLogs", "little feed of your hits: damage, who, their hp. fast hits on the same guy stack (-54 x3).", nil, function(sp)
		addDrop(sp, "Position", "hitLogPos", NOTIF_POS, "Where the hit feed shows on your screen.")
	end)
	addToggle(pHit, "Hit popup", "hitNotif", "Short popup at the top of the screen on every hit.", nil, function(sp)
		addSlider(sp, "Popup time", "hitNotifTime", 0.5, 6, 0.5, "How long the popup stays.")
	end)
	addSection(pHit, "Effects")
	addToggle(pHit, "Hit particles", "hitParticles", "Bursts of particles where the bullet hits.", nil, function(sp)
		addColor(sp, "Color", "hitPartColor", "Color of the particles.")
		addSlider(sp, "Count", "hitPartCount", 1, 60, 1, "How many particles per hit.")
		addSlider(sp, "Size", "hitPartSize", 0.3, 4, 0.1, "Size multiplier.")
		addSlider(sp, "Duration", "hitPartDur", 0.3, 4, 0.1, "How long they last.")
	end)
	addToggle(pHit, "Screen flash", "screenFlash", "Briefly tints your whole screen when you hit someone.", nil, function(sp)
		addColor(sp, "Color", "flashColor", "Color of the flash.")
	end)
	addToggle(pHit, "Damage numbers", "dmgNums", "Floating damage numbers at the hit position.", nil, function(sp)
		addColor(sp, "Top color", "dmgColHigh", "Top (or left) stop of the gradient.")
		addColor(sp, "Middle color", "dmgColMid", "Middle stop of the gradient.")
		addColor(sp, "Bottom color", "dmgColLow", "Bottom (or right) stop of the gradient.")
		addDrop(sp, "Gradient", "dmgFlow", { "Vertical", "Horizontal" }, "Direction of the gradient.")
		addSlider(sp, "Scale", "dmgScale", 0.5, 3, 0.05, "Size of the numbers.")
		addSlider(sp, "Duration", "dmgDur", 0.3, 3, 0.05, "How long a number stays.")
		addSlider(sp, "Float height", "dmgFloat", 0, 10, 0.1, "How far the number rises, in studs.")
		addSlider(sp, "Scatter", "dmgScatter", 0, 4, 0.05, "Random sideways offset so numbers don't stack.")
		addToggle(sp, "Outline", "dmgOutline", "Black outline around the numbers.")
	end)
	addToggle(pHit, "Hit tracers", "hitTracers", "Draws a line from your gun to the spot you hit.", nil, function(sp)
		addDrop(sp, "Style", "hitTracerStyle", { "Line", "Line+Cross" }, "Line+Cross also draws a small cross at the hit point.")
		addSlider(sp, "Duration", "hitTracerDur", 0.2, 5, 0.1, "How long the line stays.")
		addSlider(sp, "Thickness", "hitTracerThick", 0.5, 6, 0.5, "Line thickness.")
		addToggle(sp, "Rainbow", "hitTracerRainbow", "Cycles the tracer through rainbow colors.")
		addColor(sp, "Color", "hitTracerColor", "Color used when rainbow is off.")
	end)
	addToggle(pHit, "Hitmarker", "hitmarker", "Four small ticks pop around your crosshair on a hit.", nil, function(sp)
		addColor(sp, "Color", "hmColor", "Color of the ticks.")
		addSlider(sp, "Size", "hmSize", 6, 60, 1, "Size of the marker in pixels.")
	end)
	addToggle(pHit, "World effect", "worldFx", "Plays an effect in the world where you hit.", nil, function(sp)
		addDrop(sp, "Style", "wfxStyle", { "Black Hole", "Ring", "Burst" }, "which stomp effect plays.")
		addColor(sp, "Color", "wfxColor", "Color of the effect.")
		addSlider(sp, "Scale", "wfxScale", 0.3, 4, 0.1, "Size multiplier.")
		addSlider(sp, "Speed", "wfxSpeed", 0.3, 4, 0.1, "Speed multiplier.")
	end)

	------------------------------------------------------------ GEAR (shop + floating buttons)
	local pGear = addTab("GEAR", "COMBAT")
	addSection(pGear, "Buy now")
	addButton(pGear, "Buy armor", function() Shop.buy({ "armor" }) end)
	addButton(pGear, "Buy stim", function() Shop.buy({ "stim" }) end)
	addButton(pGear, "Buy both", function() Shop.buy({ "armor", "stim" }) end)
	addSection(pGear, "Auto")
	addToggle(pGear, "Auto buy armor", "autoArmor", "auto buys armor when yours drops below this.", nil, function(sp)
		addSlider(sp, "Armor below", "armorBelow", 1, 200, 1, "Triggers when armor is under this number.")
	end)
	addToggle(pGear, "Auto buy stim", "autoStim", "auto buys a stim when your hp drops below this %.", nil, function(sp)
		addSlider(sp, "Health below %", "stimBelow", 5, 95, 1, "Triggers when health is under this percent.")
	end)
	addToggle(pGear, "Auto use stim", "autoUseStim", "when hp drops below this it grabs a stim you own, uses it, then puts your gun back.", nil, function(sp)
		addSlider(sp, "Use below %", "useStimBelow", 5, 95, 1, "Health percent that triggers using a stim.")
	end)
	addButton(pGear, "Use a stim now", function()
		if not Shop.useStim() then toast("no stim in your inventory", 2, Color3.fromRGB(255, 120, 120)) end
	end)
	addSlider(pGear, "Shop stud check", "buyStuds", 10, 1000, 5, "only goes to a shop with nobody close to it. if every shop has someone near, it waits.")
	addToggle(pGear, "Ask before teleport", "buyAsk", "asks 'still want to go?' when a shop is clear, and 'go back?' after you buy.")
	addSection(pGear, "Floating buttons")
	addToggle(pGear, "Equip button", "equipBtn", "A floating button that equips the gun you pick.", function() Gear.refresh() end, function(sp)
		addDrop(sp, "Gun", "equipGun", GUN_NAMES, "Which item the equip button equips.")
		addButton(sp, "Reset button position", function() centerPos("equipBtn", 118, 40); Gear.refresh() end)
	end)
	addToggle(pGear, "Macro button", "macroBtn", "floating button. does the emote, waits half a sec, then equips your tool.", function() Gear.refresh() end, function(sp)
		addDrop(sp, "Tool", "macroTool", GUN_NAMES, "The one tool the macro equips first. Default is Knife.")
		addDrop(sp, "Emote", "macroEmote", { "Default emote", "Yungblud Happier Jump" }, "default emote = the game's own greet if it has one, else roblox's wave, else a plain wave anim. yungblud happier jump is the custom one.")
		addToggle(sp, "Unequip after equipping", "macroUnequip", "on = emote, wait half a sec, equip, then unequip. off = just equips.")
		addButton(sp, "Scan the game for the emote", function() Gear.scanEmote(true) end)
		addButton(sp, "Reset button position", function() centerPos("macroBtn", 118, 40); Gear.refresh() end)
	end)

	------------------------------------------------------------ ESP
	local pEsp = addTab("ESP", "VISUALS")
	addSection(pEsp, "Boxes")
	addToggle(pEsp, "ESP boxes", "esp", "Draws a box around every player.", nil, function(sp)
		addDrop(sp, "Box type", "espBoxType", { "Full", "Corner", "Cube", "Filled" }, "full = outline, corner = just the corners, cube = real 3d box, filled = tinted with no outline.")
		addSlider(sp, "Thickness", "espThick", 1, 5, 0.5, "Line thickness.")
		addColor(sp, "Color", "espColor", "Color of the box.")
		addSlider(sp, "Brightness", "boxBright", 0.2, 2, 0.05, "Makes the box color darker or brighter.")
		addSlider(sp, "Opacity", "boxAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
		addSlider(sp, "Corner length %", "espCornerLen", 10, 60, 1, "Only for Corner boxes.")
		addSlider(sp, "Render distance", "espRenderDist", 100, 20000, 50, "Players farther than this many studs are hidden.")
	end)
	addToggle(pEsp, "Box fill", "espFill", "Tints the inside of the box.", nil, function(sp)
		addColor(sp, "Color", "espFillColor", "Color of the fill.")
		addSlider(sp, "Transparency", "espFillT", 0.3, 1, 0.05, "Higher = more see-through.")
	end)
	addToggle(pEsp, "Glow", "espGlow", "A soft pulsing glow behind the box, like the sloshing outline on buttons.", nil, function(sp)
		addColor(sp, "Glow color", "espGlowColor", "Color of the glow.")
		addSlider(sp, "Pulse speed", "espGlowSpeed", 0.5, 10, 0.5, "How fast it pulses.")
	end)
	addSection(pEsp, "Text")
	addToggle(pEsp, "Names", "names", "Shows display names. Also used on the darkeye lock.", nil, function(sp)
		addColor(sp, "Name color", "nameColor", "Color of the display names.")
		addColor(sp, "User color", "userColor", "Color of the @usernames.")
		addSlider(sp, "Brightness", "nameBright", 0.2, 2, 0.05, "Makes the name color darker or brighter.")
		addSlider(sp, "Size", "espTextSize", 6, 28, 1, "Base size of the names (they shrink with distance).")
		addDrop(sp, "Font", "nameFont", FONT_NAMES, "Pick any font for the names.")
		addDrop(sp, "Text case", "nameCase", { "Normal", "UPPER", "lower" }, "Change how names are written.")
		addToggle(sp, "Outline", "nameOutline", "Dark outline around the text.")
		addSlider(sp, "Opacity", "nameAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
	end)
	addToggle(pEsp, "Usernames", "usernames", "shows @usernames. with names on too it's Name (@user).")
	addToggle(pEsp, "Distance", "espDist", "Shows how many studs away each player is.", nil, function(sp)
		addColor(sp, "Color", "infoColor", "Color of the distance and tool text.")
		addSlider(sp, "Size", "infoSize", 6, 20, 1, "Size of the distance and tool text.")
	end)
	addToggle(pEsp, "Tool", "espTool", "Shows the item each player is holding.")
	addSection(pEsp, "Bars and lines")
	addToggle(pEsp, "Health / armor bar", "health", "health and/or armor bar next to the box.", nil, function(sp)
		addDrop(sp, "Show", "barMode", { "Health", "Armor", "Both" }, "Health bar, armor bar, or both side by side.")
		addDrop(sp, "Style", "barStyle", { "Bars", "Text", "Both" }, "Bars = the coloured strips. Text = plain numbers like \"87hp 40ar\". Both shows them together.", function() end)
		addDrop(sp, "Position", "espHealthPos", { "Left", "Right", "Top", "Bottom" }, "Which side of the box the bar sits on.")
		addSlider(sp, "Thickness", "espHealthThick", 1, 8, 1, "Thickness of the bar.")
		addColor(sp, "Low color", "hpColLow", "Color when health is low.")
		addColor(sp, "High color", "hpColHigh", "Color when health is full.")
	end)
	addToggle(pEsp, "Tracers", "tracers", "Draws a line from the screen to each player.", nil, function(sp)
		addSlider(sp, "Thickness", "tracerThick", 1, 5, 0.5, "Line thickness.")
		addColor(sp, "Color", "tracerColor", "Color of the line.")
		addDrop(sp, "Origin", "tracerOrigin", { "Bottom", "Center", "Top" }, "Where the lines start on your screen.")
		addSlider(sp, "Opacity", "tracerAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
	end)
	addToggle(pEsp, "Skeleton", "skeleton", "Draws a bone outline on each player.", nil, function(sp)
		addColor(sp, "Color", "skelColor", "Color of the bones.")
	end)
	addToggle(pEsp, "Head dot", "headDot", "A marker on every player's head.", nil, function(sp)
		addDrop(sp, "Shape", "headDotShape", { "Dot", "Ring", "Square" }, "Shape of the marker.")
		addColor(sp, "Color", "headDotColor", "Color of the marker.")
		addSlider(sp, "Size", "headDotSize", 0.3, 4, 0.1, "Size multiplier.")
		addSlider(sp, "Ring thickness", "headDotThick", 1, 6, 0.5, "Thickness when the shape is Ring.")
	end)
	addToggle(pEsp, "Aim viewer", "lookLine", "line showing where each player is aiming, ends where it hits something.", nil, function(sp)
		addDrop(sp, "Source", "lookSource", { "Camera", "Gun" }, "camera = where their camera/mouse points. gun = same but only while they hold a gun.")
		addToggle(sp, "Flip direction", "lookFlip", "Turns the line around if it points backwards.")
		addColor(sp, "Color", "lookLineColor", "Color of the line.")
		addSlider(sp, "Thickness", "lookThick", 0.5, 6, 0.5, "Line thickness.")
		addSlider(sp, "Length (studs)", "lookLen", 2, 60, 1, "How far the line reaches.")
	end)
	addSection(pEsp, "Targets")
	addToggle(pEsp, "Hide others on target", "hideOthersOnTarget", "hides everyone but your targets from esp. off = everyone shows, targets in red.")
	addToggle(pEsp, "Hide whitelisted", "hideWhitelisted", "on = whitelisted players are hidden. off = they show with a green tag.")
	addSection(pEsp, "Radar")
	addToggle(pEsp, "2D radar", "radar", "little radar you can drag. green = you, white = players, red = targets.", nil, function(sp)
		addSlider(sp, "Size", "radarSize", 80, 400, 5, "Size of the radar.")
		addSlider(sp, "Range", "radarRange", 50, 5000, 10, "How far it sees, in studs.")
		addSlider(sp, "Dot size", "radarDot", 3, 16, 1, "Size of the dots.")
		addToggle(sp, "Rotate with camera", "radarRotate", "on = top of the radar is where you're facing. off = north's always up.")
		addColor(sp, "You", "radarSelf", "Color of your own dot.")
		addColor(sp, "Players", "radarColor", "Color of other players.")
		addColor(sp, "In the air", "radarAir", "Players in the air show as a ring in this color.")
		addColor(sp, "Background", "radarBg", "Background color of the radar.")
		addSlider(sp, "Background opacity", "radarAlpha", 0, 0.9, 0.05, "0 = solid.")
		addButton(sp, "Reset radar position", function() Cfg.pos.radar = nil; saveCfg(); ResetPos.radar() end)
	end)

	addToggle(pEsp, "3D radar", "radar3d", "3d radar: a mini version of the real map around you (floors, walls, houses) with players in it. works without the 2d one.", nil, function(sp)
		addToggle(sp, "Show the map in it", "radar3dMap", "copies the biggest nearby parts into the 3d radar. turn it off if it hurts fps.")
		addSlider(sp, "3D size", "radar3dSize", 100, 420, 5, "Size of the 3D radar.")
		addSlider(sp, "3D tilt", "radar3dTilt", 15, 85, 1, "Camera angle of the 3D radar.")
		addButton(sp, "Reset 3D radar position", function() Cfg.pos.radar3d = nil; saveCfg(); ResetPos.radar() end)
	end)

	------------------------------------------------------------ CHAMS
	local pCham = addTab("CHAMS", "VISUALS")
	addSection(pCham, "Body chams")
	addToggle(pCham, "Chams", "chams", "Highlights bodies through walls. Pick whose below.", nil, function(sp)
		addDrop(sp, "Show on", "chamsTarget", { "Others", "Self", "Both" }, "who gets chams: others, just you, or everyone.")
		addDrop(sp, "Depth", "chamsDepth", { "AlwaysOnTop", "Occluded" }, "always on top = see through walls. occluded = hides behind them.")
		addToggle(sp, "Fill", "meshFill", "Fills the body with color. Off = outline only.")
		addColor(sp, "Fill color", "chamsFill", "Inside color of the highlight.")
		addColor(sp, "Outline color", "chamsOutline", "Outline color of the highlight.")
		addSlider(sp, "Fill transparency", "chamsFillT", 0, 1, 0.05, "0 = solid, 1 = invisible fill.")
		addDrop(sp, "Shader", "chamsShader", { "Flat", "Pulse", "Rainbow", "Glow" }, "flat = solid, pulse = fades in/out, rainbow = cycles colors, glow = stronger fill.")
	end)
	addSection(pCham, "Trails")
	addToggle(pCham, "Trails", "trail", "A smooth trail behind players where they walk.", nil, function(sp)
		addDrop(sp, "Style", "trailStyle", { "Gradient", "Limbs", "Smooth", "Ribbon", "Neon", "Comet" }, "trail look. gradient = thin glowing line, limbs = every limb leaves its own trail, the rest are variations.")
		addToggle(sp, "On yourself", "trailSelf", "Show the trail behind your own character.")
		addToggle(sp, "On others", "trailOthers", "Show the trail behind other players.")
		addToggle(sp, "Rainbow", "trailRainbow", "Cycles the colors.")
		addColor(sp, "Color", "trailColor", "Start color of the trail.")
		addColor(sp, "End color", "trailColor2", "End color of the trail.")
		addToggle(sp, "Sparks", "trailSparks", "little sparks drifting off the trail while they move.")
		addSlider(sp, "Thickness", "trailThick", 0.1, 5, 0.1, "Width of the trail.")
		addSlider(sp, "Fade time", "trailFade", 0.2, 4, 0.1, "How long the trail lasts, in seconds.")
		addSlider(sp, "Opacity", "trailAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
	end)
	addSection(pCham, "Out of view")
	addToggle(pCham, "OOV arrows", "oov", "arrows at the edge of your screen pointing to people you can't see.", nil, function(sp)
		addColor(sp, "Color", "oovColor", "Color of the arrows.")
		addSlider(sp, "Size", "oovSize", 8, 60, 1, "Size of the arrows.")
		addSlider(sp, "Offset", "oovOffset", 20, 300, 5, "How far from the screen edge the arrows sit.")
	end)
	addSection(pCham, "Client (only you see)")
	addToggle(pCham, "Client Korblox", "korblox", "Hides your right leg for a Korblox look.")
	addToggle(pCham, "Client Headless", "headless", "Hides your head.")
	addNote(pCham, "esp preview shows on the esp/chams tabs. drag it anywhere, x closes it.", 30)

	------------------------------------------------------------ WORLD (stomp, weather, hud, sky)
	local pWorld = addTab("WORLD", "VISUALS")
	addSection(pWorld, "Auto stomp")
	addToggle(pWorld, "Auto stomp", "autoStompOn", "stomps whoever's knocked down near you. pick one player below to only stomp them, pick nobody and it stomps anyone knocked nearby.", nil, function(sp)
		addButton(sp, "Pick who to stomp", function()
			local names, map = {}, {}
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LP then local nm = pl.DisplayName .. " (@" .. pl.Name .. ")"; names[#names + 1] = nm; map[nm] = pl end
			end
			names[#names + 1] = "Stop (pick nobody)"
			if #names == 1 then toast("nobody else is here", 2); return end
			openList("Auto stomp who?", names, function(choice)
				if choice == "Stop (pick nobody)" then Cfg.autoStompUserId = nil; toast("auto stomp target cleared", 2); return end
				local pl = map[choice]
				if pl then Cfg.autoStompUserId = tostring(pl.UserId); AutoCombat.stompTarget = Cfg.autoStompUserId; toast("auto stomping " .. pl.DisplayName, 2) end
			end)
		end)
		addSlider(sp, "Range (studs)", "autoStompRadius", 3, 20, 1, "How close they must be for it to fire.")
		addSlider(sp, "Cooldown (s)", "autoStompCd", 0.1, 2, 0.05, "Minimum time between attempts.")
	end)
	addSection(pWorld, "Auto carry")
	addToggle(pWorld, "Auto carry", "autoCarryOn", "carries whoever's knocked down near you. pick one player to only carry them, pick nobody for anyone nearby. waits till you actually drop them before trying again.", nil, function(sp)
		addButton(sp, "Pick who to carry", function()
			local names, map = {}, {}
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LP then local nm = pl.DisplayName .. " (@" .. pl.Name .. ")"; names[#names + 1] = nm; map[nm] = pl end
			end
			names[#names + 1] = "Stop (pick nobody)"
			if #names == 1 then toast("nobody else is here", 2); return end
			openList("Auto carry who?", names, function(choice)
				if choice == "Stop (pick nobody)" then Cfg.autoCarryUserId = nil; toast("auto carry target cleared", 2); return end
				local pl = map[choice]
				if pl then Cfg.autoCarryUserId = tostring(pl.UserId); AutoCombat.carryTarget = Cfg.autoCarryUserId; toast("auto carrying " .. pl.DisplayName, 2) end
			end)
		end)
		addSlider(sp, "Range (studs)", "autoCarryRadius", 3, 20, 1, "How close they must be for it to fire.")
		addSlider(sp, "Cooldown (s)", "autoCarryCd", 0.1, 2, 0.05, "Minimum time between attempts.")
	end)
	addSection(pWorld, "Stomp effects")
	addToggle(pWorld, "Stomp effects", "stompFx", "plays an effect when YOU finish someone off (watches who's closest + your stomp animation).", nil, function(sp)
		addDrop(sp, "Style", "stompStyle", { "Spirit", "RoadRoller", "Rings", "BlackHole", "Charm", "Thanos" }, "Which effect plays.")
		addButton(sp, "Learn my stomp animation (then stomp once)", function() Stomp.learn() end)
		addButton(sp, "Test effect", function()
			local r = myRoot()
			if r then Stomp.play(r.Position + r.CFrame.LookVector * 8 - Vector3.new(0, 2.5, 0)) end
		end)
	end)
	addSection(pWorld, "Weather")
	addDrop(pWorld, "Weather", "weather", { "Off", "Rain", "Snow" }, "rain or snow around you that lands on the ground (only you see it, nothing falls indoors).")
	addSlider(pWorld, "Amount", "weatherAmount", 50, 2500, 10, "How much falls.")
	addSlider(pWorld, "Fall speed", "weatherSpeed", 8, 150, 1, "How fast it falls.")
	addSlider(pWorld, "Wind", "weatherWind", -40, 40, 1, "Pushes it sideways.")
	addSlider(pWorld, "Size", "weatherSize", 0.3, 4, 0.1, "Size of each drop or flake.")
	addColor(pWorld, "Color", "weatherColor", "Color of the weather.")
	addSection(pWorld, "Sky")
	addDrop(pWorld, "Sky", "skyPreset", SKY_NAMES, "none = the game's sky. custom id = an image id on all six sides.", function(v) World.sky(v) end)
	addInput(pWorld, "Sky id", "skyCustom", "image id", "A skybox image id. Pick Custom ID above.", function()
		if Cfg.skyPreset == "Custom ID" then World.sky("Custom ID") end
	end, false)
	addInput(pWorld, "Save as", "skySaveName", "name", "Name to save the current sky id under.", nil, false)
	addButton(pWorld, "Save this sky", function()
		if Cfg.skySaveName == "" or Cfg.skyCustom == "" then toast("type a sky id and a name first", 2); return end
		Cfg.skyLib[Cfg.skySaveName] = Cfg.skyCustom; saveCfg(); toast("saved sky '" .. Cfg.skySaveName .. "'", 2)
	end)
	addPick(pWorld, "My skies", function() return "choose" end, function(name)
		if Cfg.skyLib[name] then Cfg.skyCustom = Cfg.skyLib[name]; Cfg.skyPreset = "Custom ID"; saveCfg(); World.sky("Custom ID"); for _, fn in ipairs(renderers) do pcall(fn) end end
	end, (function() local l = {}; for n in pairs(Cfg.skyLib) do l[#l + 1] = n end; table.sort(l); if #l == 0 then l[1] = "(none saved yet)" end; return l end)(), "Your saved skyboxes.")
	addButton(pWorld, "Reset sky and lighting", function()
		World.reset(); Cfg.clockTime = -1; Cfg.worldBright = -1; Cfg.skyPreset = "None"; saveCfg()
		for _, fn in ipairs(renderers) do pcall(fn) end
		toast("sky reset", 1.5)
	end)

	------------------------------------------------------------ MOVEMENT
	local pMov = addTab("MOVEMENT", "PLAYER")
	addSection(pMov, "Fly")
	addToggle(pMov, "Fly", "fly", "mobile gets a little fly/up/down panel and you can still walk. pc: space = up, shift = down.", nil, function(sp)
		addDrop(sp, "Mode", "flyMode", { "Toggle", "Always" }, "toggle = starts/stops with the fly button or key. always = flies the whole time fly is on.")
		addToggle(sp, "Mobile panel", "flyPanel", "Shows the FLY / UP / DOWN buttons on mobile.")
		addDrop(sp, "Method", "flyMethod", { "CFrame", "Velocity" }, "cframe moves you directly and snaps you back if the game moves you (best vs teleport-back). velocity uses physics.")
		addSlider(sp, "Speed", "flySpeed", 10, 2000, 5, "How fast you fly. Lower speeds get snapped back less.")
	end)
	addSection(pMov, "Speed and jump")
	addToggle(pMov, "Walk speed", "speedOn", "Changes how fast you move. Applied every frame.", nil, function(sp)
		addDrop(sp, "Method", "speedMethod", { "WalkSpeed", "Velocity", "CFrame" }, "walkspeed = the normal way, velocity = sets speed directly (for games that fight walkspeed), cframe = slides you forward every frame.")
		addSlider(sp, "Speed", "walkSpeed", 16, 1000, 1, "How fast you move.")
		addToggle(sp, "Floating button", "speedBtn", "A floating button that turns walk speed on and off.", function() Gear.refresh() end)
		addButton(sp, "Reset speed button position", function() centerPos("speedBtn", 118, 40); Gear.refresh() end)
	end)
	addToggle(pMov, "Jump", "jumpOn", "Changes how high you jump.", nil, function(sp)
		addDrop(sp, "Method", "jumpMethod", { "JumpPower", "Velocity" }, "jumppower = the normal way, velocity = launches you up directly (for games that fight jumppower).")
		addSlider(sp, "Power", "jumpPower", 50, 1000, 1, "How high you jump.")
		addToggle(sp, "Floating button", "jumpBtn", "A floating button that turns the jump boost on and off.", function() Gear.refresh() end)
		addButton(sp, "Reset jump button position", function() centerPos("jumpBtn", 118, 40); Gear.refresh() end)
	end)
	addSection(pMov, "World")
	addToggle(pMov, "Gravity", "gravityOn", "Changes gravity.", nil, function(sp)
		addSlider(sp, "Value", "gravity", 0, 1000, 1, "Lower = floatier. Default is 196.")
	end)
	addToggle(pMov, "Wall jump", "wallJump", "hold jump next to a wall to climb it. you hop over the top instead of sticking to roofs.", nil, function(sp)
		addSlider(sp, "Climb power", "wallPower", 10, 300, 1, "How fast you climb.")
	end)
	addToggle(pMov, "Noclip", "noclip", "Walk through walls.")
	addSection(pMov, "Hide")
	addToggle(pMov, "Void hide", "voidHide", "hides you under the map on a hidden floor. turn it off and you're back where you were.", function(v) Move.voidHide(v) end)
	addSlider(pHvh, "Stick distance", "stickDist", 1, 15, 0.5, "How many studs behind them you stay.")
	addSection(pMov, "Spinbot")
	addToggle(pMov, "Spinbot", "spin", "spins your character so people can't aim at you (your camera doesn't spin).", nil, function(sp)
		addDrop(sp, "Mode", "spinMode", { "Spin", "Backwards", "Jitter", "Random" }, "spin = constant, backwards = other way, jitter = twitchy, random = random direction and speed.")
		addSlider(sp, "Speed", "spinSpeed", 50, 6000, 10, "Degrees per second.")
	end)
	addSection(pMov, "Hitbox")
	addToggle(pMov, "Hitbox expander", "hitbox", "makes other players' hitboxes bigger on your screen. if you target people only they get it.", function() Move.hitboxNow() end, function(sp)
		addDrop(sp, "Part", "hitboxPart", { "HumanoidRootPart", "Head", "Both", "Torso" }, "Which body part gets bigger. Both = root and head.", function() Move.hitboxNow() end)
		addToggle(sp, "Show box", "hitboxShow", "Show or hide the see-through box.", function() Move.hitboxNow() end)
		addSlider(sp, "Size", "hitboxSize", 2, 500, 1, "size in studs. bigger = easier to hit but easier to notice.")
	end)

	------------------------------------------------------------ MISC
	local pMisc = addTab("MISC", "OTHER")
	local songBoxes = {}
	local previewHandle = nil
	local function refreshSongBoxes()
		local pos, len = songCut(Cfg.introSong)
		if songBoxes.pos then songBoxes.pos.Text = tostring(pos) end
		if songBoxes.len then songBoxes.len.Text = tostring(len) end
	end
	addSection(pMisc, "Performance")
	addToggle(pMisc, "Optimizer", "opt", "turns off shadows, effects and particles and drops graphics quality. light on the cpu and you can undo it.", function() Opt.sync() end)
	addToggle(pMisc, "Extreme optimizer", "optExtreme", "also flattens materials and hides decals/textures. good for weak pcs and phones.", function() Opt.sync() end)
	addToggle(pMisc, "Auto uncap FPS", "autoUncap", "uncaps your fps on load and after you respawn.")
	addInput(pMisc, "FPS cap", "fpsCap", "0 = leave", "set your own fps cap (needs executor support). 0 = leave it.", function(v)
		if v > 0 and not Opt.setCap(v) then toast("your executor can't set the fps cap", 2) end
	end, true, 60)
	addToggle(pMisc, "Status bar", "barOn", "The draggable fps / ping / opt / time bar.")
	addToggle(pMisc, "Watermark", "watermark", "Shows DARKEYE | rzbxq | r9qbx on your screen.", function() Safety.placeWm() end, function(sp)
		addDrop(sp, "Position", "watermarkPos", NOTIF_POS, "Where the watermark sits.", function() Safety.placeWm() end)
	end)
	addSection(pMisc, "Safety and privacy")
	addToggle(pMisc, "Anonymous mode", "anon", "hides your name, avatar and outfit on YOUR screen (menu, chat, leaderboard) and swaps anything that looks like your name for Anonymous. other people still see the real you.")
	addToggle(pMisc, "Anti AFK", "antiAfk", "stops the 20 minute idle kick.")
	addToggle(pMisc, "Lag notifier", "lagNotify", "warns you when ping's high, fps is low or the game freezes.", nil, function(sp)
		addSlider(sp, "Ping above (ms)", "lagPing", 80, 1000, 10, "Warns when ping goes over this.")
		addSlider(sp, "Fps below", "lagFps", 5, 60, 1, "Warns when fps drops under this.")
	end)
	addSection(pMisc, "Chat")
	addToggle(pMisc, "Chat visibility", "chatShow", "keeps chat visible even in games that hide it.")
	addToggle(pMisc, "Log chat", "chatLog", "logs every chat message you see (name + time) so you can copy them.")
	addButton(pMisc, "Copy chat log", function() Chat.copy() end)
	addSection(pMisc, "Notifications")
	addDrop(pMisc, "Log position", "notifPos", NOTIF_POS, "where the notification log (hits, buys, alerts) shows up.", function() placeNotifs() end)
	addButton(pMisc, "Send a test notification", function() toast("test notification, this is where your logs show up", 3) end)
	addSection(pMisc, "Intro")
	addSlider(pMisc, "Loading time (s)", "loadTime", 3, 12, 1, "how long the loading screen lasts.")
	addInput(pMisc, "Logo image id", "logoId", "decal id", "optional roblox image id for your logo, leave empty for the crown.", nil, false)
	addSection(pMisc, "Tools")
	addButton(pMisc, "Rescan game (remotes, shops)", function() rescanGame() end)
	addButton(pMisc, "Unload", function() unloadAll(true) end)

	------------------------------------------------------------ ANIMS
	local pAnim = addTab("ANIMS", "OTHER")
	addSection(pAnim, "Per part")
	local animOptions = { "Default" }
	for _, n in ipairs(PACK_NAMES) do animOptions[#animOptions + 1] = n end
	for _, slot in ipairs(ANIM_SLOTS) do
		addPick(pAnim, slot, function() return Cfg.animSlots[slot] or "Default" end, function(choice)
			task.spawn(function()
				if not Anim.setSlot(slot, choice) then toast("couldn't change " .. slot .. " right now", 2) end
			end)
		end, animOptions, "Pick the animation pack used for " .. slot .. ". Default puts the game's own animation back.")
	end
	addNote(pAnim, "example: idle = adidas sports, run = zombie. anything left on default stays as the game has it.", 34)

	------------------------------------------------------------ SETTINGS (theme, world, keybinds)
	local pSet = addTab("SETTINGS", "OTHER")
	addSection(pSet, "Menu")
	local accIdx = 1
	for i, n in ipairs(ACCENT_ORDER) do if ACCENTS[n]:upper() == tostring(Cfg.accent):upper() then accIdx = i end end
	addButton(pSet, "Accent preset: " .. ACCENT_ORDER[accIdx], function(b)
		accIdx = accIdx % #ACCENT_ORDER + 1
		Cfg.accent = ACCENTS[ACCENT_ORDER[accIdx]]; saveCfg(); applyTheme(); figRefresh()
		b.Text = "Accent preset: " .. ACCENT_ORDER[accIdx]
	end)
	addColor(pSet, "Custom accent", "accent", "Any color for the toggles, sliders and numbers.", function() applyTheme(); figRefresh() end)
	addSection(pSet, "Community")
	addButton(pSet, "Join the Discord (tap to copy)", function()
		pcall(function() if setclipboard then setclipboard(LINKS.discord) end end)
		local opened = false
		pcall(function() game:GetService("GuiService"):OpenBrowserWindow(LINKS.discord); opened = true end)
		toast(opened and "opened the discord link (also copied)" or "copied the discord link to your clipboard", 2.5)
	end)
	addDrop(pSet, "Background", "bgTone", BG_ORDER, "Color tone of the window.", function() applyTheme() end)
	addToggle(pSet, "Background image", "bgImgOn", "Shows a picture behind the menu instead of (or under) the plain color.", function() applyBgImg() end, function(sp)
		addSlider(sp, "Dimming", "bgImgDim", 0.3, 0.95, 0.05, "Higher = darker, so the picture doesn't fight with the options.", function() applyBgImg() end)
	end)
	addSlider(pSet, "Window opacity", "winAlpha", 0, 0.6, 0.02, "0 = solid. Higher = more see-through.", function(v) win.BackgroundTransparency = v end)
	addToggle(pSet, "Quick panel", "quickPanel", "little draggable panel with your pinned stuff (toggles, sliders, dropdowns) and saved profiles.", nil, function(sp)
		addSlider(sp, "Size", "quickScale", 0.5, 1.3, 0.05, "Size of the quick panel.", function() Quick.style() end)
		addSlider(sp, "Opacity", "quickAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.", function() Quick.style() end)
		addToggle(sp, "Row layout", "quickRow", "Lays the buttons out in rows instead of one column.", function() Quick.rebuild() end)
		addToggle(sp, "Show profiles", "quickShowProfiles", "Shows your first saved configs as one-tap buttons.", function() Quick.rebuild() end)
		addButton(sp, "Choose what's inside", function() pickPins() end)
		addButton(sp, "Reset position", function() ResetPos.quick() end)
	end)
	addSlider(pSet, "Menu size", "menuScale", 0.5, 1.6, 0.05, "Makes the whole menu bigger or smaller.", function() Hub_applyScale() end, true)
	addSlider(pSet, "Corner roundness", "uiRound", 0, 10, 1, "0 = square corners.", function() Hub_applyRound() end)
	addToggle(pSet, "Keep menu centered", "centerMenu", "the menu opens in the middle every time, even if you dragged it. off = it stays where you left it.")
	addToggle(pSet, "Top dock", "dockOn", "the little bar up top: menu, players, configs.", nil, function(sp)
		addToggle(sp, "Keep when menu is closed", "dockAlways", "Off = the dock only shows while the menu is open.")
		addButton(sp, "Reset dock position", function() Cfg.pos.dock = nil; saveCfg(); ResetPos.dock() end)
	end)
	addSection(pSet, "Buttons (floating buttons, lock, unlock)")
	addColor(pSet, "Background", "btnBg", "Background color of every floating button.", function() Gear.refresh(); Lock.refresh() end)
	addColor(pSet, "Outline", "btnOutline", "Outline color of every floating button.", function() Gear.refresh(); Lock.refresh() end)
	addColor(pSet, "Text", "btnText", "Text color of every floating button.", function() Gear.refresh(); Lock.refresh() end)
	addSlider(pSet, "Size", "btnScale", 0.5, 2.2, 0.05, "Size of every floating button.", function() Gear.refresh(); Lock.refresh() end)
	addSlider(pSet, "Roundness", "btnRound", 0, 20, 1, "0 = square.", function() Gear.refresh(); Lock.refresh() end)
	addSlider(pSet, "Opacity", "btnAlpha", 0, 0.9, 0.05, "0 = solid.", function() Gear.refresh(); Lock.refresh() end)
	addToggle(pSet, "Background effect", "bgFx", "slow moving gradient and drifting dots behind the menu.")
	addToggle(pSet, "Smooth mode (more fps)", "perfMode", "cuts the extras: no background effect, esp/chams update slower. turn it on if the game lags with the hub open.")
	addToggle(pSet, "Lock GUI", "guiLocked", "locks the position of the menu, eye button, status bar and floating buttons.")
	if DeviceMode == "PC" then
		addSection(pSet, "Keybinds")
		for _, kb in ipairs(KEYBIND_LIST) do addKeybind(pSet, kb[1], kb[2]) end
		addNote(pSet, "click a bind, press the new key. backspace clears, esc cancels.", 20)
	end
	addSection(pSet, "Other")
	addButton(pSet, "Reset all settings", function()
		pcall(function() if delfile then delfile(CFG_FILE) end end)
		toast("settings wiped, re-execute to start fresh", 3)
	end)
	addNote(pSet, "Game " .. tostring(game.GameId) .. "   place " .. tostring(game.PlaceId), 12)

	rebuildPinned(); Quick.rebuild(); quickRefresh()
	showTab("AIMBOT")
	soften(win, 7)

	-- targeted / whitelisted players who leave stay marked (they only leave your list when YOU leave); you get told when they go and when they return
	-- someone you targeted / whitelisted left: a small card asks what to do. It never blocks the game and it untargets by itself after 30 seconds.
	local askGui = core.gui("DarkeyeAsk", 880)
	local askList = Instance.new("Frame")
	askList.AnchorPoint = Vector2.new(1, 0); askList.Position = UDim2.new(1, -10, 0, 150); askList.Size = UDim2.fromOffset(236, 0)
	askList.AutomaticSize = Enum.AutomaticSize.Y; askList.BackgroundTransparency = 1; askList.Parent = askGui
	local askLayout = Instance.new("UIListLayout")
	askLayout.Padding = UDim.new(0, 4); askLayout.SortOrder = Enum.SortOrder.LayoutOrder; askLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right; askLayout.Parent = askList
	local asking = {}
	local function closeAsk(uid)
		local c = asking[uid]
		if c then asking[uid] = nil; pcall(function() c:Destroy() end) end
	end
	local function askUntarget(p)
		local uid = tostring(p.UserId)
		local kind = Cfg.targets[uid] and "target" or "whitelisted player"
		closeAsk(uid)
		local card = Instance.new("Frame")
		card.Size = UDim2.fromOffset(236, 62); card.BackgroundColor3 = Color3.fromRGB(14, 14, 21); card.BackgroundTransparency = 0.06; card.BorderSizePixel = 0; card.Parent = askList
		do local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 10); cc.Parent = card end
		stroke(card, Color3.fromRGB(255, 200, 70), 1, 0.5)
		label(card, { Text = p.DisplayName .. " left (" .. kind .. ")", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Color3.fromRGB(235, 235, 245),
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(170, 18) })
		local cd = label(card, { Text = "30s", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Color3.fromRGB(255, 200, 70),
			TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(176, 4), Size = UDim2.fromOffset(50, 18) })
		local function mk(txt, x, col)
			local b2 = Instance.new("TextButton")
			b2.Position = UDim2.fromOffset(x, 28); b2.Size = UDim2.fromOffset(105, 24); b2.BackgroundColor3 = T.off; b2.BorderSizePixel = 0; b2.AutoButtonColor = false
			b2.Text = txt; b2.TextSize = 10; b2.Font = Enum.Font.GothamBold; b2.TextColor3 = col; b2.Parent = card
			do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = b2 end
			return b2
		end
		local yes, no = mk("Untarget", 10, Color3.fromRGB(255, 120, 120)), mk("Keep", 121, Color3.fromRGB(110, 255, 150))
		asking[uid] = card
		local function remove()
			Cfg.targets[uid] = nil; Cfg.whitelist[uid] = nil
			if Cfg.stickUserId == uid then Cfg.stickUserId = nil end
			if Cfg.orbitUserId == uid then Cfg.orbitUserId = nil end
			toast(p.DisplayName .. " untargeted", 2.5, Color3.fromRGB(255, 200, 70))
			closeAsk(uid)
		end
		core.track(yes.Activated:Connect(remove))
		core.track(no.Activated:Connect(function() closeAsk(uid) end))
		task.spawn(function()
			for i = 30, 1, -1 do
				if asking[uid] ~= card then return end
				cd.Text = i .. "s"
				task.wait(1)
			end
			if asking[uid] == card then remove() end
		end)
	end
	core.track(Players.PlayerRemoving:Connect(function(p)
		if p == LP then Cfg.targets = {}; Cfg.whitelist = {}; Cfg.stickUserId = nil; Cfg.orbitUserId = nil; return end   -- you leave: everything is dropped
		local uid = tostring(p.UserId)
		if Cfg.targets[uid] or Cfg.whitelist[uid] then askUntarget(p) end
	end))
	core.track(Players.PlayerAdded:Connect(function(p)
		local uid = tostring(p.UserId)
		if asking[uid] then closeAsk(uid); toast(p.DisplayName .. " joined back", 3, Color3.fromRGB(110, 255, 150)) end
	end))

	-- targets / whitelist are remembered for this server only: re-execute while they are still here and you are asked whether to keep them
	local TFILE = "DarkeyeTargets.json"
	local function snapshot()
		local t, w = {}, {}
		for uid in pairs(Cfg.targets) do local pl = Players:GetPlayerByUserId(tonumber(uid) or 0); t[uid] = pl and pl.DisplayName or uid end
		for uid in pairs(Cfg.whitelist) do local pl = Players:GetPlayerByUserId(tonumber(uid) or 0); w[uid] = pl and pl.DisplayName or uid end
		return { job = game.JobId, targets = t, whitelist = w }
	end
	local restoreData = nil
	if isfile and readfile and writefile and isfile(TFILE) then
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(TFILE)) end)
		if ok and type(data) == "table" and data.job == game.JobId then restoreData = data end
	end
	core.launch(function()
		local last = ""
		while hub.alive do
			task.wait(3)
			local ok, js = pcall(function() return HttpService:JSONEncode(snapshot()) end)
			if ok and js ~= last and writefile then last = js; pcall(writefile, TFILE, js) end
		end
	end)
	if restoreData then
		task.spawn(function()
			task.wait(2)
			local tn, wn, tl, wl2 = {}, {}, {}, {}
			for uid, name in pairs(restoreData.targets or {}) do if Players:GetPlayerByUserId(tonumber(uid) or 0) then tn[uid] = true; tl[#tl + 1] = name end end
			for uid, name in pairs(restoreData.whitelist or {}) do if Players:GetPlayerByUserId(tonumber(uid) or 0) then wn[uid] = true; wl2[#wl2 + 1] = name end end
			if #tl == 0 and #wl2 == 0 then return end
			local card = Instance.new("Frame")
			card.Size = UDim2.fromOffset(236, 96); card.BackgroundColor3 = Color3.fromRGB(14, 14, 21); card.BackgroundTransparency = 0.06; card.BorderSizePixel = 0; card.LayoutOrder = -1; card.Parent = askList
			do local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 10); cc.Parent = card end
			stroke(card, Color3.fromRGB(235, 235, 245), 1, 0.6)
			label(card, { Text = "keep who you picked?", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.fromRGB(235, 235, 245), TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(150, 16) })
			local cd = label(card, { Text = "30s", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Color3.fromRGB(255, 200, 70), TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.fromOffset(176, 4), Size = UDim2.fromOffset(50, 16) })
			label(card, { Text = "Target: " .. (#tl > 0 and table.concat(tl, ", ") or "-"), Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = Color3.fromRGB(255, 120, 120),
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 22), Size = UDim2.fromOffset(216, 14) })
			label(card, { Text = "Whitelisted: " .. (#wl2 > 0 and table.concat(wl2, ", ") or "-"), Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = Color3.fromRGB(110, 255, 150),
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 37), Size = UDim2.fromOffset(216, 14) })
			local function mk(txt, x, col)
				local b2 = Instance.new("TextButton")
				b2.Position = UDim2.fromOffset(x, 62); b2.Size = UDim2.fromOffset(105, 24); b2.BackgroundColor3 = T.off; b2.BorderSizePixel = 0; b2.AutoButtonColor = false
				b2.Text = txt; b2.TextSize = 10; b2.Font = Enum.Font.GothamBold; b2.TextColor3 = col; b2.Parent = card
				do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = b2 end
				return b2
			end
			local keep, clear = mk("Keep", 10, Color3.fromRGB(110, 255, 150)), mk("Clear", 121, Color3.fromRGB(255, 120, 120))
			local done = false
			local function finish(doKeep)
				if done then return end
				done = true
				if doKeep then
					for uid in pairs(tn) do Cfg.targets[uid] = true end
					for uid in pairs(wn) do Cfg.whitelist[uid] = true end
					toast("kept your targets and whitelist", 2.5, Color3.fromRGB(110, 255, 150))
				end
				pcall(function() card:Destroy() end)
			end
			core.track(keep.Activated:Connect(function() finish(true) end))
			core.track(clear.Activated:Connect(function() finish(false) end))
			for i = 30, 1, -1 do
				if done then return end
				cd.Text = i .. "s"
				task.wait(1)
			end
			finish(false)
		end)
	end

	------------------------------------------------------------ top dock + its panels (keys, configs)
	local function makeWindow(name, w, h, title, onClose)
		local gw = core.gui(name, 870)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(w, h); f.Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2); f.BorderSizePixel = 0; f.Active = true; f.Parent = gw
		paint(f, "BackgroundColor3", "bg"); stroke(f, T.ring, 1.2, 0)
		local _fc = Instance.new("UICorner"); _fc.CornerRadius = UDim.new(0, math.max(Cfg.uiRound - 2, 0)); _fc.Parent = f
		local sc = Instance.new("UIScale")
		sc.Scale = math.clamp(((CAM() and CAM().ViewportSize.Y or 400) - 20) / h, 0.5, 1); sc.Parent = f
		local hd = Instance.new("Frame")
		hd.Size = UDim2.new(1, 0, 0, 24); hd.BackgroundTransparency = 1; hd.Active = true; hd.Parent = f
		label(hd, { Text = title, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -30, 1, 0) })
		local x = Instance.new("TextButton")
		x.Size = UDim2.fromOffset(22, 20); x.Position = UDim2.new(1, -24, 0, 2); x.BackgroundTransparency = 1
		x.Text = "x"; x.TextSize = 12; x.Font = Enum.Font.GothamBold; x.TextColor3 = T.dim; x.Parent = f
		x.Activated:Connect(function()
			pcall(function() gw:Destroy() end)
			if onClose then onClose() end
		end)
		makeDraggable(core, f, hd, nil)
		return gw, f
	end

	local keysGui = nil
	local function openKeysPanel()
		if keysGui then pcall(function() keysGui:Destroy() end); keysGui = nil; return end
		local gw, f = makeWindow("DarkeyeKeys", 200, 34 + #KEYBIND_LIST * 15 + 20, "KEYBINDS", function() keysGui = nil end)
		keysGui = gw
		for i, kb in ipairs(KEYBIND_LIST) do
			label(f, { Text = kb[1], TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham,
				Position = UDim2.new(0, 10, 0, 26 + (i - 1) * 15), Size = UDim2.new(0.6, 0, 0, 14) })
			local k = label(f, { Text = tostring(Cfg.keys[kb[2]] or "None"), TextSize = 8, TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(0.55, 0, 0, 26 + (i - 1) * 15), Size = UDim2.new(0.45, -10, 0, 14) })
			paint(k, "TextColor3", "acc")
		end
		label(f, { Text = "change them in SETTINGS (PC only)", Font = Enum.Font.Gotham, TextSize = 7, TextColor3 = T.dim,
			Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 12) })
	end

	local cfgGui = nil
	local function openConfigsPanel()
		if cfgGui then pcall(function() cfgGui:Destroy() end); cfgGui = nil; return end
		local gw, f = makeWindow("DarkeyeConfigs", 250, 272, "CONFIGS", function() cfgGui = nil end)
		cfgGui = gw
		local nameBox = Instance.new("TextBox")
		nameBox.Position = UDim2.new(0, 8, 0, 30); nameBox.Size = UDim2.new(1, -78, 0, 20)
		nameBox.BackgroundColor3 = T.off; nameBox.BorderSizePixel = 0; nameBox.ClearTextOnFocus = false
		nameBox.PlaceholderText = "config name"; nameBox.PlaceholderColor3 = T.dim; nameBox.Text = ""
		nameBox.TextSize = 9; nameBox.Font = Enum.Font.Gotham; nameBox.TextColor3 = T.text; nameBox.Parent = f
		local saveB = Instance.new("TextButton")
		saveB.Position = UDim2.new(1, -66, 0, 30); saveB.Size = UDim2.fromOffset(58, 20)
		saveB.BackgroundColor3 = T.off; saveB.BorderSizePixel = 0; saveB.AutoButtonColor = false
		saveB.Text = "SAVE"; saveB.TextSize = 9; saveB.Font = Enum.Font.GothamBold; saveB.TextColor3 = T.text; saveB.Parent = f
		local list = Instance.new("ScrollingFrame")
		local codeBox = Instance.new("TextBox")
		codeBox.Position = UDim2.new(0, 8, 0, 54); codeBox.Size = UDim2.new(1, -78, 0, 20)
		codeBox.BackgroundColor3 = T.off; codeBox.BorderSizePixel = 0; codeBox.ClearTextOnFocus = false
		codeBox.PlaceholderText = "paste a share code"; codeBox.PlaceholderColor3 = T.dim; codeBox.Text = ""
		codeBox.TextSize = 9; codeBox.Font = Enum.Font.Gotham; codeBox.TextColor3 = T.text; codeBox.Parent = f
		local getB = Instance.new("TextButton")
		getB.Position = UDim2.new(1, -66, 0, 54); getB.Size = UDim2.fromOffset(58, 20)
		getB.BackgroundColor3 = T.off; getB.BorderSizePixel = 0; getB.AutoButtonColor = false
		getB.Text = "LOAD CODE"; getB.TextSize = 8; getB.Font = Enum.Font.GothamBold; getB.TextColor3 = T.text; getB.Parent = f
		getB.Activated:Connect(function() task.spawn(function() Configs.loadCode(codeBox.Text) end) end)
		list.Position = UDim2.new(0, 8, 0, 82); list.Size = UDim2.new(1, -16, 1, -90)
		list.BackgroundTransparency = 1; list.BorderSizePixel = 0; list.ScrollBarThickness = 2
		list.CanvasSize = UDim2.new(0, 0, 0, 0); list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = f
		local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 2); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = list
		local function rebuild()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("Frame") then c:Destroy() end
			end
			for i, n in ipairs(Configs.names()) do
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -4, 0, 24); row.BorderSizePixel = 0; row.LayoutOrder = i; row.Parent = list
				paint(row, "BackgroundColor3", "card")
				label(row, { Text = n, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.new(0, 7, 0, 0), Size = UDim2.new(1, -122, 1, 0) })
				local function rb(txt, x, w, fn)
					local b = Instance.new("TextButton")
					b.Position = UDim2.new(1, x, 0.5, -8); b.Size = UDim2.fromOffset(w, 16)
					b.BackgroundColor3 = T.off; b.BorderSizePixel = 0; b.AutoButtonColor = false
					b.Text = txt; b.TextSize = 8; b.Font = Enum.Font.GothamBold; b.TextColor3 = T.text; b.Parent = row
					b.Activated:Connect(fn)
				end
				rb("SHARE", -118, 38, function() task.spawn(function() Configs.share(n) end) end)
				rb("LOAD", -78, 36, function() Configs.load(n) end)
				rb("DEL", -38, 32, function()
					task.spawn(function()
						if popup("Delete config '" .. n .. "'?", "Delete", "Keep") then Configs.delete(n); rebuild() end
					end)
				end)
			end
		end
		saveB.Activated:Connect(function()
			if Configs.save(nameBox.Text) then nameBox.Text = ""; rebuild() end
		end)
		rebuild()
	end

	local dockGui = core.gui("DarkeyeDock", 880)
	local dock = Instance.new("Frame")
	dock.Size = UDim2.fromOffset(4 * 58 + 6, 28); dock.BorderSizePixel = 0; dock.Active = true; dock.Parent = dockGui
	paint(dock, "BackgroundColor3", "bg")
	local _dc = Instance.new("UICorner"); _dc.CornerRadius = UDim.new(0, 14); _dc.Parent = dock
	stroke(dock, T.ring, 1, 0.1)
	applyPos(dock, "dock", UDim2.new(0.5, -119, 0, 6))
	ResetPos.dock = function() dock.Position = UDim2.new(0.5, -119, 0, 6) end
	local DOCK = {
		{ "MENU", function() setOpen(not isOpen) end },
		(DeviceMode == "PC") and { "KEYS", openKeysPanel } or nil,
		{ "PLAYERS", function() openPlayers() end },
		{ "CONFIGS", openConfigsPanel },
	}
	local DOCKL = {}
	for _, d in pairs(DOCK) do DOCKL[#DOCKL + 1] = d end
	table.sort(DOCKL, function(a, b2) return (a[1] == "MENU" and 0 or a[1] == "KEYS" and 1 or a[1] == "PLAYERS" and 2 or 3) < (b2[1] == "MENU" and 0 or b2[1] == "KEYS" and 1 or b2[1] == "PLAYERS" and 2 or 3) end)
	DOCK = DOCKL
	dock.Size = UDim2.fromOffset(#DOCK * 58 + 6, 28)
	for i, d in ipairs(DOCK) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(54, 20); b.Position = UDim2.fromOffset(4 + (i - 1) * 58, 4)
		b.BackgroundColor3 = T.off; b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = d[1]; b.TextSize = 8; b.Font = Enum.Font.GothamBold; b.TextColor3 = T.text; b.Parent = dock
		local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, math.max(Cfg.uiRound - 4, 0)); bc.Parent = b
		local bs = Instance.new("UIScale"); bs.Parent = b
		core.track(b.MouseButton1Down:Connect(function() tw(bs, 0.08, { Scale = 0.9 }) end))
		core.track(b.MouseButton1Up:Connect(function() tw(bs, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end))
		core.track(b.MouseLeave:Connect(function() tw(bs, 0.15, { Scale = 1 }) end))
		core.track(b.Activated:Connect(d[2]))
	end
	makeDraggable(core, dock, dock, "dock", nil)
	core.launch(function()
		while hub.alive do
			dock.Visible = Cfg.dockOn and (Cfg.dockAlways or isOpen)
			task.wait(0.4)
		end
	end)

	------------------------------------------------------------ eye button: drawn eye (almond lids, iris that looks around, blinks)
	local EYE = 44
	local eye = Instance.new("TextButton")
	eye.Size = UDim2.fromOffset(EYE, EYE); eye.BackgroundColor3 = Color3.fromRGB(8, 8, 10); eye.BorderSizePixel = 0
	eye.AutoButtonColor = false; eye.Text = ""; eye.Parent = hubGui
	round(eye, EYE / 2)
	local eyeStroke = stroke(eye, T.acc, 1.8, 0)
	applyPos(eye, "eye", UDim2.new(0, 12, 0.4, 0))
	local N = 12
	local lids = {}
	for i = 1, N * 2 do
		local l = Instance.new("Frame")
		l.AnchorPoint = Vector2.new(0.5, 0.5); l.BorderSizePixel = 0; l.BackgroundColor3 = Color3.fromRGB(235, 235, 245); l.ZIndex = 3; l.Parent = eye
		lids[i] = l
	end
	local iris = Instance.new("Frame")
	iris.AnchorPoint = Vector2.new(0.5, 0.5); iris.Size = UDim2.fromOffset(12, 12); iris.BorderSizePixel = 0
	iris.BackgroundColor3 = T.acc; iris.ZIndex = 2; iris.Parent = eye
	round(iris, 6)
	local pupil = Instance.new("Frame")
	pupil.AnchorPoint = Vector2.new(0.5, 0.5); pupil.Position = UDim2.fromScale(0.5, 0.5); pupil.Size = UDim2.fromOffset(5, 5)
	pupil.BorderSizePixel = 0; pupil.BackgroundColor3 = Color3.fromRGB(4, 4, 6); pupil.ZIndex = 3; pupil.Parent = iris
	round(pupil, 3)
	local shine = Instance.new("Frame")
	shine.Position = UDim2.fromOffset(2, 2); shine.Size = UDim2.fromOffset(2, 2); shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1); shine.ZIndex = 4; shine.Parent = iris
	round(shine, 1)
	local lookX, lookY = 0, 0
	local function drawEye(open)
		local cx, cy, hw, hh = EYE / 2, EYE / 2, 16, 9 * open
		for k = 1, N do
			local function pt(kk, sign)
				return cx - hw + (2 * hw) * kk / N, cy + sign * hh * math.sin(math.pi * kk / N)
			end
			local x1, y1 = pt(k - 1, -1); local x2, y2 = pt(k, -1)
			setLine(lids[k], x1, y1, x2, y2, 1.8)
			local x3, y3 = pt(k - 1, 1); local x4, y4 = pt(k, 1)
			setLine(lids[N + k], x3, y3, x4, y4, 1.8)
		end
		local ih = math.max(1, math.min(12, hh * 2 - 2))
		iris.Size = UDim2.fromOffset(12, ih)
		iris.Position = UDim2.fromOffset(cx + lookX, cy + lookY * open)
		iris.Visible = open > 0.15
	end
	drawEye(1)
	core.launch(function()   -- blink
		while hub.alive and eye.Parent do
			task.wait(math.random(25, 60) / 10)
			for i = 10, 0, -2 do drawEye(i / 10); task.wait(0.016) end
			for i = 0, 10, 2 do drawEye(i / 10); task.wait(0.016) end
		end
	end)
	core.launch(function()   -- look around
		while hub.alive and eye.Parent do
			task.wait(math.random(15, 35) / 10)
			lookX, lookY = math.random(-4, 4), math.random(-2, 2)
			drawEye(1)
		end
	end)
	core.launch(function()   -- the ring slowly breathes
		local t = 0
		while hub.alive and eye.Parent do
			t = t + 0.06
			eyeStroke.Transparency = 0.1 + 0.25 * (0.5 + 0.5 * math.sin(t))
			task.wait(0.05)
		end
	end)
	makeDraggable(core, eye, eye, "eye", { tap = function() setOpen(not isOpen) end })

	------------------------------------------------------------ keybinds (PC)
	core.track(UIS.InputBegan:Connect(function(input, gp)
		if listening and input.UserInputType == Enum.UserInputType.Keyboard then
			local f = listening
			listening = nil
			f(input.KeyCode)
			return
		end
		if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		local nm, K = input.KeyCode.Name, Cfg.keys
		if nm == K.menu then
			setOpen(not isOpen)
		elseif nm == K.closeMenu then
			setOpen(false)
		elseif nm == K.lock then
			Lock.tap(); Lock.down()
		elseif nm == K.unlock then
			Lock.unlock()
		elseif nm == K.esp then
			Cfg.esp = not Cfg.esp; saveCfg()
			for _, fn in ipairs(renderers) do pcall(fn) end
		elseif nm == K.opt then
			Cfg.opt = not Cfg.opt; saveCfg(); Opt.sync()
			for _, fn in ipairs(renderers) do pcall(fn) end
			toast("optimizer " .. (Cfg.opt and "on" or "off"), 1.2)
		elseif nm == K.armor then
			Shop.buy({ "armor" })
		elseif nm == K.stim then
			Shop.buy({ "stim" })
		elseif nm == K.both then
			Shop.buy({ "armor", "stim" })
		elseif nm == K.equip then
			Gear.equip(Cfg.equipGun)
		elseif nm == K.macro then
			Gear.macro()
		elseif nm == K.fly then
			Move.toggleFly()
			for _, fn in ipairs(renderers) do pcall(fn) end
		elseif nm == K.trigger then
			Cfg.triggerbot = not Cfg.triggerbot; saveCfg()
			for _, fn in ipairs(renderers) do pcall(fn) end
			toast("triggerbot " .. (Cfg.triggerbot and "on" or "off"), 1.2)
		elseif nm == K.unload then
			unloadAll(true)
		end
	end))
	core.track(UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == Cfg.keys.lock then Lock.up() end
	end))
end

------------------------------------------------------------------ boot: terms -> console + key -> intro -> spinner -> hub
local function askDevice(onDone)
	local gui = core.gui("DarkeyeDevice", 1000)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = Color3.new(0, 0, 0); bg.BackgroundTransparency = 0.35; bg.Parent = gui
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5); box.Position = UDim2.fromScale(0.5, 0.5); box.Size = UDim2.fromOffset(300, 150)
	box.BackgroundColor3 = Color3.fromRGB(13, 13, 13); box.Parent = gui
	do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = box end
	label(box, { Text = "are you on PC or mobile?", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(235, 235, 235),
		Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 20) })
	local function mk(txt, x)
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(x, 70); b.Size = UDim2.fromOffset(126, 46); b.BackgroundColor3 = Color3.fromRGB(32, 32, 32); b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = txt; b.TextSize = 13; b.Font = Enum.Font.GothamBold; b.TextColor3 = Color3.fromRGB(235, 235, 235); b.Parent = box
		do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = b end
		return b
	end
	local pcBtn, mobBtn = mk("PC", 24), mk("Mobile", 154)
	local function pick(mode)
		core.click()
		DeviceMode = mode
		local firstTime = not Cfg.deviceAsked
		Cfg.deviceAsked = true
		if mode == "PC" then
			Cfg.menuScale = 1.15; Cfg.quickScale = 1
		else
			Cfg.menuScale = 0.85; Cfg.quickScale = 0.7
			if firstTime then Cfg.perfMode = true; Cfg.bgFx = false end   -- phones: start light, you can turn these back on in settings if yours handles it fine
		end
		saveCfg()
		pcall(function() gui:Destroy() end)
		onDone()
	end
	pcBtn.Activated:Connect(function() pick("PC") end)
	mobBtn.Activated:Connect(function() pick("Mobile") end)
end

;(function()
    local Wallbang = {}
    local WB_CFG = {
        enabled  = false,
        aimPart  = "Head",
        maxWalls = 12,
        debug    = false,
    }

    local Players          = game:GetService("Players")
    local RunService       = game:GetService("RunService")
    local RS               = game:GetService("ReplicatedStorage")
    local LP               = Players.LocalPlayer
    local Camera           = workspace.CurrentCamera

    local ShootRemote, ShootLayout

    do
        local known = {
            { RS:FindFirstChild("MainRemotes") and RS.MainRemotes:FindFirstChild("MainRemoteEvent"), "12arg", 10 },
            { RS:FindFirstChild("GameRemotes") and RS.GameRemotes:FindFirstChild("MainGameEvent"), "9arg", 9 },
            { RS:FindFirstChild("MainEvent"), "7arg", 8 },
        }
        for _, e in ipairs(known) do
            if e[1] and (e[1]:IsA("RemoteEvent") or e[1]:IsA("UnreliableRemoteEvent")) then
                ShootRemote, ShootLayout = e[1], e[2]
                break
            end
        end
    end

    if ShootRemote then
        local function applyAttrs()
            LP:SetAttribute("AimLock", true)
            LP:SetAttribute("AimbotInfRange", true)
            LP:SetAttribute("TargetLimb", WB_CFG.aimPart)
            LP:SetAttribute("AimLockFov", 200)
            local c = LP.Character
            if c then c:SetAttribute("AimLock", true); c:SetAttribute("AimbotInfRange", true) end
        end
        applyAttrs()
        LP.CharacterAdded:Connect(function() task.wait(0.4); applyAttrs() end)
        task.spawn(function() while task.wait(1) do applyAttrs() end end)

        local function isValidPlayer(plr)
            if plr == LP then return false end
            local char = plr.Character
            if not char then return false end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then return false end
            local be = char:FindFirstChild("BodyEffects")
            if be then
                local d = be:FindFirstChild("Dead"); local k = be:FindFirstChild("K.O")
                if (d and d.Value) or (k and k.Value) then return false end
            end
            return true
        end

        local function findTargetBehindWalls(range)
            local camPos = Camera.CFrame.Position
            local dir = Camera.CFrame.LookVector
            if dir.Magnitude < 0.001 then return nil end
            dir = dir.Unit

            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { LP.Character }
            params.IgnoreWater = true

            local startPos = camPos
            local remaining = range
            local penetrated = 0

            for i = 1, WB_CFG.maxWalls do
                if remaining <= 0 then break end
                local result = workspace:Raycast(startPos, dir * remaining, params)
                if not result then return nil end

                local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
                if hitModel then
                    local plr = Players:GetPlayerFromCharacter(hitModel)
                    if plr and isValidPlayer(plr) then
                        local part = hitModel:FindFirstChild(WB_CFG.aimPart)
                            or hitModel:FindFirstChild("UpperTorso")
                            or hitModel:FindFirstChild("HumanoidRootPart")
                            or hitModel:FindFirstChild("Torso")
                            or result.Instance
                        return { plr = plr, part = part, pos = part.Position, hum = hitModel:FindFirstChildOfClass("Humanoid"), walls = penetrated }
                    end
                end

                penetrated += 1
                remaining -= result.Distance + 0.2
                if remaining <= 0 then break end
                startPos = result.Position + dir * 0.2
            end
            return nil
        end

        local function fireWallbang(tool, target)
            local handle = tool:FindFirstChild("Handle")
            if not handle then return end
            local range  = (tool:FindFirstChild("Range")  and tool.Range.Value)  or 250
            local damage = (tool:FindFirstChild("Damage") and tool.Damage.Value) or 34.8

            local origin, hitPos, hitPart = target.pos, target.pos, target.part
            local normal = Vector3.new(0, 1, 0)
            local isShotgun = tool:FindFirstChild("RemoteEvent") ~= nil

            if isShotgun then
                local ts = workspace:GetServerTimeNow()
                pcall(function() ShootRemote:FireServer("ShootGun", handle, origin, hitPos, hitPart, normal, ts) end)
                local remote = tool:FindFirstChild("RemoteEvent")
                if remote then pcall(function() remote:FireServer("Shoot") end) end
            elseif ShootLayout == "12arg" then
                local cam = Camera
                local viewData = { cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 0.5, cam.CFrame.LookVector, target.pos }
                pcall(function()
                    ShootRemote:FireServer("ShootGun", handle, origin, nil, hitPos, hitPart, normal, range, damage, target.pos, target.part, viewData)
                end)
            elseif ShootLayout == "9arg" then
                pcall(function()
                    ShootRemote:FireServer("ShootGun", handle, origin, nil, hitPos, hitPart, normal, range, damage)
                end)
            else
                local ts = workspace:GetServerTimeNow()
                pcall(function() ShootRemote:FireServer("ShootGun", handle, origin, hitPos, hitPart, normal, ts) end)
            end

            if WB_CFG.debug then warn("[WB] wallbang ->", target.plr.Name, "| walls:", target.walls) end
        end

        local toolState = setmetatable({}, { __mode = "k" })
        local hooked = setmetatable({}, { __mode = "k" })
        local lastFireByTool = setmetatable({}, { __mode = "k" })

        local function getCooldown(tool)
            if tool:FindFirstChild("RemoteEvent") then return 1.2 end
            local sc = tool:FindFirstChild("ShootingCooldown")
            if sc and type(sc.Value) == "number" then return sc.Value + 0.03 end
            return 0.15
        end
        local function canFire(tool) return tick() - (lastFireByTool[tool] or 0) >= getCooldown(tool) end

        local function disableClientActivated(tool)
            local state = toolState[tool]
            if not state then state = { disabled = {}, ownConn = nil }; toolState[tool] = state end
            if state.ownConn then return end
            pcall(function()
                if getconnections then
                    for _, conn in ipairs(getconnections(tool.Activated)) do
                        if conn.Disable and conn.Enable then conn:Disable(); table.insert(state.disabled, conn) end
                    end
                end
            end)
            state.ownConn = tool.Activated:Connect(function()
                if not WB_CFG.enabled then return end
                if not LP.Character or tool.Parent ~= LP.Character then return end
                if not canFire(tool) then return end
                local range = (tool:FindFirstChild("Range") and tool.Range.Value) or 250
                local target = findTargetBehindWalls(range)
                if not target then
                    if WB_CFG.debug then warn("[WB] no target behind walls") end
                    return
                end
                lastFireByTool[tool] = tick()
                fireWallbang(tool, target)
            end)
        end

        local function enableClientActivated(tool)
            local state = toolState[tool]
            if not state then return end
            if state.ownConn then pcall(function() state.ownConn:Disconnect() end); state.ownConn = nil end
            for _, conn in ipairs(state.disabled) do pcall(function() conn:Enable() end) end
            state.disabled = {}
        end

        local function setupTool(tool)
            if not tool:IsA("Tool") or hooked[tool] then return end
            if not tool:FindFirstChild("Handle") then return end
            hooked[tool] = true
            task.wait(0.15)
            if WB_CFG.enabled then disableClientActivated(tool) end
        end

        local function setupChar(char)
            for _, c in ipairs(char:GetChildren()) do setupTool(c) end
            char.ChildAdded:Connect(setupTool)
        end
        if LP.Character then setupChar(LP.Character) end
        LP.CharacterAdded:Connect(function(c) task.wait(0.3); setupChar(c) end)

        function Wallbang.setEnabled(on)
            WB_CFG.enabled = on
            if on then
                for tool in pairs(hooked) do
                    if tool and tool.Parent then disableClientActivated(tool) end
                end
            else
                for tool in pairs(toolState) do
                    if tool and tool.Parent then enableClientActivated(tool) end
                end
            end
        end
        function Wallbang.isEnabled() return WB_CFG.enabled end
        function Wallbang.setDebug(on) WB_CFG.debug = on end

        warn("[Wallbang] core loaded | remote:", ShootRemote.Name, "| layout:", ShootLayout)
    else
        warn("[Wallbang] no shoot remote found")
    end

    getgenv().Wallbang = Wallbang
end)()
;(function()
    local function log(...) warn("[Syphon]", ...) end

    local bypassArmed = false

    local function armAdonisBypass()
        local getType = typeof or type
        local hasHookfunction = getType(hookfunction) == "function"
        local hasNewcclosure  = getType(newcclosure) == "function"
        local hasIshooked     = getType(isfunctionhooked) == "function"
        local hasGetgc        = getType(getgc) == "function"

        local rawgetFn = rawget
        local debug_info = debug.info or (debug.getinfo and function(f, what)
            local di = debug.getinfo(f, what)
            if not di then return nil end
            return di.source, di.currentline, di.name, di.nparams
        end)

        local function findDetected()
            if not hasGetgc then return nil end
            local ok, gc = pcall(getgc, true)
            if not ok or not gc then return nil end
            local n = #gc
            local i = 1
            while i <= n do
                local v = gc[i]
                if getType(v) == "table" then
                    local d = rawgetFn(v, "Detected")
                    if getType(d) == "function" then
                        if rawgetFn(v, "Detectors") ~= nil
                           and rawgetFn(v, "AddDetector") ~= nil then
                            return d
                        end
                    end
                end
                if i % 128 == 0 then task.wait(0.05) end
                i += 1
            end
            return nil
        end

        local detected, attempt = nil, 0
        while not detected and attempt < 40 do
            attempt += 1
            local ok, d = pcall(findDetected)
            if ok and d then
                detected = d
            else
                if attempt % 5 == 0 then log("Detected not found, attempt", attempt) end
                task.wait(2)
            end
        end

        if not detected then
            log("Detected not found — bypass not armed")
            return false
        end

        local g_s, g_l, g_a, g_n
        pcall(function()
            g_s, g_l, g_a, g_n = debug_info(detected, "slan")
        end)

        if not (hasHookfunction and hasNewcclosure) then
            log("hookfunction/newcclosure unavailable")
            return false
        end

        if hasIshooked and isfunctionhooked(detected) then
            bypassArmed = true
            log("Detected already hooked — bypass active")
            return true
        end

        local noop = newcclosure(function() return true end)

        if not pcall(hookfunction, detected, noop) then
            log("hookfunction(Detected) failed")
            return false
        end

        local transparent = true
        pcall(function()
            local s2, l2, a2, n2 = debug_info(detected, "slan")
            transparent = (s2 == g_s and l2 == g_l and a2 == g_a and n2 == g_n)
        end)

        if not transparent then
            log("non-transparent hookfunction — restoring")
            pcall(restorefunction, detected)
            return false
        end

        bypassArmed = true
        log("Adonis bypass armed | attempt=", attempt)
        return true
    end

    local function enable()
        if bypassArmed then return true end
        return armAdonisBypass()
    end

    getgenv().zhdBypassEnable = enable

    if getgenv().zhdBypassEnabled ~= false then
        task.spawn(enable)
    end
end)()
buildSilentAim()   -- first of everything, before any other feature or script touches the gun module
askDevice(function()
	runSpinner(function() buildHub() end)
end)
print("[DARKEYE] v" .. VERSION .. " ready")

task.spawn(function()   -- little button to get back to the new gui
	pcall(function()
		local HS = game:GetService("HttpService")
		local host = (gethui and gethui()) or game:GetService("CoreGui")
		local g = Instance.new("ScreenGui"); g.Name = "DarkeyeBack"; g.ResetOnSpawn = false; g.Parent = host
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(86, 22); b.Position = UDim2.new(0, 8, 1, -30); b.BackgroundColor3 = Color3.fromRGB(10, 10, 14); b.BorderSizePixel = 0
		b.TextColor3 = Color3.new(1, 1, 1); b.TextSize = 10; b.Font = Enum.Font.GothamMedium; b.Text = "new gui"; b.Parent = g
		b.Activated:Connect(function()
			pcall(function()
				local t = {}
				if isfile and isfile("DarkeyeHub7.json") then t = HS:JSONDecode(readfile("DarkeyeHub7.json")) end
				t.startOld = false
				writefile("DarkeyeHub7.json", HS:JSONEncode(t))
			end)
			b.Text = "re-execute darkeye"
		end)
	end)
end)

]====]
if Cfg.startOld and not (getgenv and getgenv().DARKEYE_NEW) then   -- "always start in the old gui": runs the old build instead. DARKEYE_NEW = true before executing skips this
	pcall(function() getgenv().__DarkeyeLogoB64 = LINKS.logoB64 end)
	local f = loadstring(LINKS.oldGui)
	if f then f(); return end
end
do   -- every run starts with every feature switched off (settings, colors and sliders are kept). only the plain interface helpers below survive as saved
	local keepOn = {}
	for k in string.gmatch("afCollide afSnap bgImgOn hintSeen blackout buyAsk centerMenu chkDist chkKnocked chkRagdoll cycleBtn cycleDouble cycleRevolver cycleTactical deathLock dmgOutline dockOn dynSmooth floatFall floatShow flyPanel fovFollowMouse fovShow hideWhitelisted hitboxShow holdUnlock lockButton meshFill nameOutline names tracers orbitPause pingComp quickPanel quickShowProfiles radar3dMap radarRotate rageForce rageLockCam rageReload rageShoot rageStompLink rageSwitch silentFovShow silentWall stickStop sticky trailOthers trailParticles trailSparks triggerWall unlockButton targetBtn rejoinSame startOld", "%S+") do keepOn[k] = true end
	if Cfg.startClean or not LINKS.hadCfg then   -- first run ever (or "start with everything off" on): all off. otherwise your toggles are remembered
		for k, v in pairs(Cfg) do
			if v == true and not keepOn[k] then Cfg[k] = false end
		end
	end
end

local savePending = false
local saveWarned = false
local function doSave()
	local copy = {}
	for k, v in pairs(Cfg) do if k ~= "targets" and k ~= "whitelist" and k ~= "flashbackCF" and k ~= "stickUserId" and k ~= "orbitUserId" then copy[k] = v end end
	if not writefile then
		if not saveWarned then saveWarned = true; warn("[DARKEYE] your executor has no writefile, settings can't be saved") end
		return false
	end
	local ok, json = pcall(HttpService.JSONEncode, HttpService, copy)
	if not ok then warn("[DARKEYE] couldn't encode settings: " .. tostring(json)); return false end
	local ok2, err = pcall(writefile, CFG_FILE, json)
	if not ok2 then warn("[DARKEYE] couldn't write settings: " .. tostring(err)); return false end
	return true
end
local function saveCfg()
	if savePending then return end
	savePending = true
	task.delay(0.3, function() savePending = false; doSave() end)
end
local C3   -- hex string -> Color3 (cached)
do
	local colCache = {}
	local function hex2c(h)
		if type(h) ~= "string" then return Color3.new(1, 1, 1) end
		h = (h:gsub("#", ""))
		if #h ~= 6 then return Color3.new(1, 1, 1) end
		local r, g, b = tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)
		if not (r and g and b) then return Color3.new(1, 1, 1) end
		return Color3.fromRGB(r, g, b)
	end
	C3 = function(h)
		local c = colCache[h]
		if not c then c = hex2c(h); colCache[h] = c end
		return c
	end
end

------------------------------------------------------------------ module system (so features can survive an unload)
local modules = {}
local urlAssetCache = {}
local function urlAsset(url, cacheName)   -- downloads a plain mp3 link once (cached after that) and hands back a playable asset id. retries the download if the file is missing or came back too small (a cut-off / failed download)
	if urlAssetCache[url] then return urlAssetCache[url] end
	if not (writefile and isfile and getcustomasset) then return nil end
	for _ = 1, 3 do
		local ok, res = pcall(function()
			if not isfile(cacheName) or #readfile(cacheName) < 2000 then
				local body = game:HttpGet(url)
				if not body or #body < 2000 then error("short download") end
				writefile(cacheName, body)
			end
			return getcustomasset(cacheName)
		end)
		if ok and res then urlAssetCache[url] = res; return res end
		pcall(function() if delfile and isfile(cacheName) then delfile(cacheName) end end)
		task.wait(0.3)
	end
	return nil
end

local function newModule(name)
	local m = { name = name, alive = true, conns = {}, threads = {}, guis = {} }
	function m.track(c) m.conns[#m.conns + 1] = c; return c end
	function m.launch(fn) local t = task.spawn(fn); m.threads[#m.threads + 1] = t; return t end
	function m.gui(gname, order) local g = makeGui(gname, order); m.guis[#m.guis + 1] = g; return g end
	function m.stop()
		if not m.alive then return end
		m.alive = false
		for _, c in ipairs(m.conns) do pcall(function() c:Disconnect() end) end
		for _, t in ipairs(m.threads) do pcall(task.cancel, t) end
		for _, g in ipairs(m.guis) do pcall(function() g:Destroy() end) end
		if m.onStop then pcall(m.onStop) end
	end
	modules[name] = m
	return m
end
local core = newModule("core")
function core.click()   -- the little click sound on the key screen: downloads once, cached after that
	task.spawn(function()
		pcall(function()
			if not (writefile and isfile and getcustomasset) then return end
			if not core.clickAsset then
				local fn = "DarkeyeClick.mp3"
				if not isfile(fn) then writefile(fn, game:HttpGet(LINKS.click)) end
				core.clickAsset = getcustomasset(fn)
			end
			local snd = Instance.new("Sound")
			snd.SoundId = core.clickAsset; snd.Volume = 0.7; snd.Parent = game:GetService("SoundService")
			snd:Play()
			game:GetService("Debris"):AddItem(snd, 5)
		end)
	end)
end

local unloadAll   -- assigned near the end
local ResetPos = {}   -- modules put their own "move me back" function here
local Hits = {}   -- filled in by the hit effects module (declared here so the preview can reach it)
local SilentAim = { target = nil, GunHandler = nil, aimFnName = nil, origAim = nil, foundModule = nil }   -- forward declared: the Gear floating button needs it before its module is built below
local showInfo = function() end
local openColor = function() end
local openList = function() end

------------------------------------------------------------------ shared game helpers
local function myChar() return LP.Character end
local function myRoot() local c = LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function myHum() local c = LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function CAM() return workspace.CurrentCamera end
local function isPC() return DeviceMode == "PC" end   -- what you pick at the start decides, not what the executor reports

local function aliveP(p)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

local function knockedP(p)
	local c = p.Character
	if not c then return true end
	local be = c:FindFirstChild("BodyEffects")
	if be then
		for _, v in ipairs(be:GetChildren()) do
			if v:IsA("BoolValue") and v.Value == true then
				local n = string.lower(v.Name)
				if n == "k.o" or n == "ko" or n == "dead" or string.find(n, "knock", 1, true) or string.find(n, "down", 1, true) then return true end
			end
		end
	end
	for _, inst in ipairs({ c, c:FindFirstChildOfClass("Humanoid") or c }) do
		local ok, attrs = pcall(function() return inst:GetAttributes() end)
		if ok then
			for k, v in pairs(attrs) do
				local n = string.lower(k)
				if (n == "ko" or n == "k.o" or n == "knocked" or n == "downed" or n == "dead") and v == true then return true end
			end
		end
	end
	local h = c:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 and h.Health <= 1 then return true end
	return false
end

local isRagdolled
do
local function flagged(inst)
	local ok, attrs = pcall(function() return inst:GetAttributes() end)
	if not ok then return false end
	for k, v in pairs(attrs) do
		if string.find(string.lower(k), "ragdoll", 1, true) then
			if v == true or (type(v) == "number" and v > 0) then return true end
		end
	end
	return false
end

local function computeRagdoll(p)
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return true end
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll
	or st == Enum.HumanoidStateType.FallingDown or hum.PlatformStand then
		return true
	end
	if flagged(char) or flagged(hum) or flagged(p) then return true end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("BoolValue") and string.find(string.lower(c.Name), "ragdoll", 1, true) and c.Value then return true end
	end
	local okT, tags = pcall(function() return CollectionService:GetTags(char) end)
	if okT then
		for _, tg in ipairs(tags) do
			if string.find(string.lower(tg), "ragdoll", 1, true) then return true end
		end
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") and not d.Enabled then return true end
	end
	return false
end

local ragCache = setmetatable({}, { __mode = "k" })
isRagdolled = function(p, fresh)
	local now = tick()
	local c = ragCache[p]
	if c and not fresh and now - c.t < 0.2 then return c.v end
	local v = computeRagdoll(p)
	ragCache[p] = { t = now, v = v }
	return v
end
end

------------------------------------------------------------------ shot events (shared by hit effects and shoot sfx)
local Shots = env.__DarkeyeShots
if type(Shots) ~= "table" then
	Shots = { listeners = {}, last = nil, hooked = false, installed = true }
	env.__DarkeyeShots = Shots
end
function Shots.add(fn)
	Shots.listeners[#Shots.listeners + 1] = fn
	return function()
		for i, f in ipairs(Shots.listeners) do
			if f == fn then table.remove(Shots.listeners, i); break end
		end
	end
end
function Shots.fire(info)
	Shots.last = info
	for _, fn in ipairs(Shots.listeners) do task.spawn(fn, info) end
end

------------------------------------------------------------------ theme
local T = {
	bg = Color3.fromRGB(10, 10, 15), card = Color3.fromRGB(17, 17, 25), line = Color3.fromRGB(38, 38, 54),
	text = Color3.fromRGB(232, 232, 244), dim = Color3.fromRGB(130, 130, 154), acc = Color3.fromRGB(230, 230, 238),
	off = Color3.fromRGB(30, 30, 42), ring = Color3.fromRGB(235, 235, 245),
}
local ACCENT_ORDER = { "Mono", "Ice", "Violet", "Crimson", "Emerald", "Amber", "Pink" }
local ACCENTS = { Mono = "#E6E6EE", Ice = "#78B4FF", Violet = "#A078FF", Crimson = "#FF4B5C", Emerald = "#3CDC8C", Amber = "#FFB432", Pink = "#FF78C8" }
local BG_ORDER = { "Black", "Graphite", "Navy", "Wine", "Forest", "Plum", "Slate", "Midnight", "Ocean", "Mocha", "Crimson", "Teal" }
local BGTONES = {
	Black    = { bg = Color3.fromRGB(10, 10, 15),  card = Color3.fromRGB(17, 17, 25) },
	Graphite = { bg = Color3.fromRGB(22, 22, 26), card = Color3.fromRGB(34, 34, 39) },
	Navy     = { bg = Color3.fromRGB(10, 13, 24),  card = Color3.fromRGB(18, 22, 38) },
	Wine     = { bg = Color3.fromRGB(20, 10, 13),  card = Color3.fromRGB(34, 18, 22) },
	Forest   = { bg = Color3.fromRGB(8, 16, 11),  card = Color3.fromRGB(16, 30, 21) },
	Plum     = { bg = Color3.fromRGB(16, 9, 22),  card = Color3.fromRGB(30, 18, 40) },
	Slate    = { bg = Color3.fromRGB(14, 17, 22), card = Color3.fromRGB(26, 31, 39) },
	Midnight = { bg = Color3.fromRGB(5, 7, 18),   card = Color3.fromRGB(12, 16, 34) },
	Ocean    = { bg = Color3.fromRGB(6, 15, 22),  card = Color3.fromRGB(13, 29, 41) },
	Mocha    = { bg = Color3.fromRGB(20, 14, 11), card = Color3.fromRGB(36, 26, 20) },
	Crimson  = { bg = Color3.fromRGB(22, 6, 8),   card = Color3.fromRGB(40, 12, 15) },
	Teal     = { bg = Color3.fromRGB(7, 18, 18),  card = Color3.fromRGB(14, 33, 33) },
}
local themed, renderers = {}, {}
local function paint(obj, prop, key)
	obj[prop] = T[key]
	themed[#themed + 1] = { obj = obj, prop = prop, key = key }
	return obj
end
local function applyTheme()
	T.acc = C3(Cfg.accent)
	local tone = BGTONES[Cfg.bgTone] or BGTONES.Black
	T.bg = tone.bg; T.card = tone.card
	for _, e in ipairs(themed) do pcall(function() e.obj[e.prop] = T[e.key] end) end
	for _, fn in ipairs(renderers) do pcall(fn) end
end
applyTheme()

------------------------------------------------------------------ positions
local function applyPos(obj, key, default)
	local p = Cfg.pos[key]
	if type(p) == "table" and #p == 4 then
		obj.Position = UDim2.new(p[1], p[2], p[3], p[4])
	else
		obj.Position = default
	end
end

------------------------------------------------------------------ black/white fading outline + glitch text
local function slosh(m, st, speed)   -- kept for old call sites: now just a flat thin outline, no animation
	st.Color = Color3.fromRGB(58, 58, 70); st.Thickness = 1; st.Transparency = 0
end

local function glitchLabel(m, parent, props)   -- plain flat text now (the glitch/ghost layers are gone)
	local l = label(parent, props)
	l.Font = Enum.Font.GothamMedium; l.ZIndex = 2
	return l
end

------------------------------------------------------------------ draggable + tap / hold
local function makeDraggable(m, obj, handle, key, o)
	o = o or {}
	local mine = {}
	local dragging, dragInput, startPos, startObj, travel, firedHold, downAt = false, nil, nil, nil, 0, false, 0

	mine[#mine + 1] = handle.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
		dragging = true; dragInput = input
		startPos = input.Position; startObj = obj.Position; travel = 0; firedHold = false
		local stamp = tick(); downAt = stamp
		if o.down then o.down() end
		local ht = (o.holdFn and o.holdFn()) or o.hold
		if ht and o.onHold then
			task.delay(ht, function()
				if dragging and downAt == stamp and travel < 10 and not firedHold then
					firedHold = true
					o.onHold()
				end
			end)
		end
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				conn:Disconnect()
				dragging = false
				if o.up then o.up() end
				if firedHold then return end
				if travel < 10 then
					if o.tap then o.tap() end
				elseif key and not Cfg.guiLocked then
					local p = obj.Position
					Cfg.pos[key] = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }
					saveCfg()
				end
			end
		end)
	end)

	mine[#mine + 1] = UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local d = input.Position - startPos
		travel = math.max(travel, d.Magnitude)
		if travel >= 10 and not Cfg.guiLocked then
			obj.Position = UDim2.new(startObj.X.Scale, startObj.X.Offset + d.X, startObj.Y.Scale, startObj.Y.Offset + d.Y)
		end
	end)

	for _, c in ipairs(mine) do m.track(c) end
	return function() for _, c in ipairs(mine) do pcall(function() c:Disconnect() end) end end
end

-- shared slider drag
local activeDrag = nil
core.track(UIS.InputChanged:Connect(function(i)
	if activeDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		activeDrag(i.Position.X)
	end
end))
core.track(UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then activeDrag = nil end
end))

------------------------------------------------------------------ toast (notification log) + popup
local NOTIF_POS = { "Top Left", "Top Right", "Bottom Left", "Bottom Right", "Top Center", "Bottom Center" }
local placeNotifs, toast, Discord
do
local notifGui, notifList, notifLayout, notifN = nil, nil, nil, 0
local function notifAlign()
	local p = tostring(Cfg.notifPos)
	if p:find("Center", 1, true) then return Enum.TextXAlignment.Center end
	if p:find("Right", 1, true) then return Enum.TextXAlignment.Right end
	return Enum.TextXAlignment.Left
end
placeNotifs = function()
	if not notifList then return end
	local p = tostring(Cfg.notifPos)
	local right, center, top = p:find("Right", 1, true) ~= nil, p:find("Center", 1, true) ~= nil, p:find("Top", 1, true) ~= nil
	local ax = center and 0.5 or (right and 1 or 0)
	notifList.AnchorPoint = Vector2.new(ax, top and 0 or 1)
	notifList.Position = UDim2.new(ax, center and 0 or (right and -10 or 10), top and 0 or 1, top and 74 or -70)
	notifLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
	notifLayout.HorizontalAlignment = center and Enum.HorizontalAlignment.Center or (right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left)
	for _, c in ipairs(notifList:GetChildren()) do
		if c:IsA("TextLabel") then c.TextXAlignment = notifAlign() end
	end
end
local lastCard = nil
toast = function(text, secs, col)
	if not hub.alive then return end
	if not notifGui or not notifGui.Parent then
		notifGui = core.gui("DarkeyeNotifs", 1000)
		notifList = Instance.new("Frame")
		notifList.Size = UDim2.fromOffset(340, 0); notifList.AutomaticSize = Enum.AutomaticSize.Y
		notifList.BackgroundTransparency = 1; notifList.Parent = notifGui
		notifLayout = Instance.new("UIListLayout")
		notifLayout.SortOrder = Enum.SortOrder.LayoutOrder; notifLayout.Padding = UDim.new(0, 3); notifLayout.Parent = notifList
		placeNotifs()
	end
	local accent = col or Color3.fromRGB(215, 220, 235)
	local pos = tostring(Cfg.notifPos)
	local dx = pos:find("Right", 1, true) and 46 or (pos:find("Left", 1, true) and -46 or 0)
	local dy = pos:find("Center", 1, true) and (pos:find("Top", 1, true) and -18 or 18) or 0
	local dur = secs or 3.5
	local function runTimer(st)
		st.token = st.token + 1
		local my = st.token
		st.bar.Size = UDim2.new(1, -24, 0, 2)
		tw(st.bar, dur, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
		task.delay(dur, function()
			if st.token ~= my or not st.slot.Parent then return end
			pcall(function()
				tw(st.body, 0.3, { BackgroundTransparency = 1, Position = UDim2.fromOffset(dx, dy) }, Enum.EasingStyle.Quint)
				tw(st.l, 0.25, { TextTransparency = 1 }); tw(st.dot, 0.25, { BackgroundTransparency = 1 }); tw(st.bar, 0.25, { BackgroundTransparency = 1 })
			end)
			task.delay(0.35, function() pcall(function() st.slot:Destroy() end) end)
		end)
	end
	if lastCard and lastCard.slot.Parent and lastCard.text == text and tick() - lastCard.t < 3 then   -- the same message again: count it instead of stacking it
		lastCard.count = lastCard.count + 1; lastCard.t = tick()
		lastCard.l.Text = text .. "  x" .. lastCard.count
		runTimer(lastCard)
		return
	end
	local slots = {}
	for _, c in ipairs(notifList:GetChildren()) do if c:IsA("Frame") then slots[#slots + 1] = c end end
	if #slots >= 6 then table.sort(slots, function(x, y) return x.LayoutOrder < y.LayoutOrder end); slots[1]:Destroy() end   -- never more than 6 at once
	notifN = notifN + 1
	local slot = Instance.new("Frame")
	slot.AutomaticSize = Enum.AutomaticSize.XY; slot.Size = UDim2.fromOffset(0, 0); slot.BackgroundTransparency = 1
	slot.LayoutOrder = notifN; slot.Parent = notifList
	local body = Instance.new("Frame")
	body.AutomaticSize = Enum.AutomaticSize.XY; body.Size = UDim2.fromOffset(0, 0)
	body.BackgroundColor3 = Color3.fromRGB(15, 15, 18); body.BackgroundTransparency = 1; body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(dx, dy); body.Parent = slot
	do
		local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 10); bc.Parent = body
		local bp = Instance.new("UIPadding")
		bp.PaddingLeft = UDim.new(0, 24); bp.PaddingRight = UDim.new(0, 12); bp.PaddingTop = UDim.new(0, 6); bp.PaddingBottom = UDim.new(0, 9); bp.Parent = body
	end
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(6, 6); dot.Position = UDim2.new(0, -14, 0.5, -6); dot.BackgroundColor3 = accent; dot.BackgroundTransparency = 1; dot.BorderSizePixel = 0; dot.Parent = body
	do local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(1, 0); dc.Parent = dot end
	local l = label(body, { Text = text, Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Color3.fromRGB(232, 232, 238), TextTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 14) })
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, 1); bar.Position = UDim2.new(0, -12, 1, 6); bar.Size = UDim2.new(1, -24, 0, 2)
	bar.BackgroundColor3 = accent; bar.BackgroundTransparency = 0.45; bar.BorderSizePixel = 0; bar.Parent = body
	do local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = bar end
	tw(body, 0.32, { BackgroundTransparency = 0.04, Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
	tw(l, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Quint)
	tw(dot, 0.3, { BackgroundTransparency = 0 }, Enum.EasingStyle.Back)
	local st = { slot = slot, body = body, l = l, dot = dot, bar = bar, text = text, count = 1, t = tick(), token = 0 }
	lastCard = st
	runTimer(st)
end
end

local function popup(text, yes, no)
	if not hub.alive then return false end
	local g = core.gui("DarkeyePopup", 1001)
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1); dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.5; dim.BorderSizePixel = 0; dim.Active = true; dim.Parent = g
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5); card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(270, 100); card.BackgroundColor3 = T.bg; card.BorderSizePixel = 0; card.Parent = dim
	stroke(card, T.ring, 1, 0.4)
	do local pcc = Instance.new("UICorner"); pcc.CornerRadius = UDim.new(0, 12); pcc.Parent = card end
	label(card, { Text = text, TextSize = 10, TextWrapped = true, Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -24, 0, 44) })
	local res = nil
	local function mkBtn(txt, x, col, val)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0.5, -18, 0, 26); b.Position = UDim2.new(x, x == 0 and 12 or 6, 1, -34)
		b.BackgroundColor3 = T.card; b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = txt; b.TextSize = 10; b.Font = Enum.Font.GothamBold; b.TextColor3 = col; b.Parent = card
		stroke(b, col, 1, 0.5)
		do local pbc = Instance.new("UICorner"); pbc.CornerRadius = UDim.new(0, 8); pbc.Parent = b end
		b.Activated:Connect(function() res = val end)
	end
	mkBtn(yes or "Yes", 0, Color3.fromRGB(70, 255, 120), true)
	mkBtn(no or "No", 0.5, Color3.fromRGB(255, 90, 90), false)
	while res == nil and hub.alive do task.wait(0.05) end
	pcall(function() g:Destroy() end)
	return res == true
end

------------------------------------------------------------------ row builders: boxes in two columns, hold a row ~1s to see what it does
local listening = nil   -- set by keybind rows
local ROW = 20
local pageState = setmetatable({}, { __mode = "k" })

local function initPage(page)
	local wrap = Instance.new("Frame")
	wrap.Size = UDim2.new(1, 0, 0, 0); wrap.AutomaticSize = Enum.AutomaticSize.Y; wrap.BackgroundTransparency = 1; wrap.Parent = page
	local st = { cols = {}, h = { 0, 0 }, cur = nil, boxN = 0 }
	for i = 1, 2 do
		local c = Instance.new("Frame")
		c.BackgroundTransparency = 1; c.AutomaticSize = Enum.AutomaticSize.Y
		c.Size = UDim2.new(0.5, -3, 0, 0); c.Position = UDim2.new((i - 1) * 0.5, (i - 1) * 3, 0, 0); c.Parent = wrap
		local l = Instance.new("UIListLayout"); l.Padding = UDim.new(0, 6); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Parent = c
		st.cols[i] = c
	end
	st.newBox = function(title)
		local idx = (st.h[1] <= st.h[2]) and 1 or 2
		st.boxN = st.boxN + 1
		local box = Instance.new("Frame")
		box.Size = UDim2.new(1, 0, 0, 0); box.AutomaticSize = Enum.AutomaticSize.Y; box.BorderSizePixel = 0
		box.LayoutOrder = st.boxN; box.Parent = st.cols[idx]
		paint(box, "BackgroundColor3", "card")
		box:SetAttribute("box", true)
		box.BackgroundTransparency = 0
		stroke(box, Color3.fromRGB(46, 46, 56), 1, 0)
		local lay = Instance.new("UIListLayout"); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Padding = UDim.new(0, 1); lay.Parent = box
		local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 3); pad.PaddingBottom = UDim.new(0, 4); pad.Parent = box
		st.cur = { frame = box, col = idx, n = 0 }
		if title then
			label(box, { Text = title, Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Center,
				Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 0 })
			st.h[idx] = st.h[idx] + 22
		else
			st.h[idx] = st.h[idx] + 10
		end
	end
	pageState[page] = st
end

local function slotIn(page, h)   -- returns the frame to parent into, and a layout order
	local st = pageState[page]
	if not st then return page, 0 end
	if st.isSub then st.n = st.n + 1; return st.frame, st.n end
	if not st.cur then st.newBox(nil) end
	st.cur.n = st.cur.n + 1
	st.h[st.cur.col] = st.h[st.cur.col] + h + 1
	return st.cur.frame, st.cur.n
end

local function attachHold(target, help, row, onFire)
	if not help then return end
	local n = 0
	core.track(target.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		n = n + 1
		local my = n
		local start = i.Position
		task.delay(0.85, function()
			if my == n and i.UserInputState ~= Enum.UserInputState.End and (i.Position - start).Magnitude < 12 then
				if onFire then onFire() end
				showInfo(help, row)
			end
		end)
	end))
	core.track(target.InputEnded:Connect(function() n = n + 1 end))
	if isPC() then   -- pc: hover the mouse over it for 1 second
		local hov = 0
		core.track(target.MouseEnter:Connect(function()
			hov = hov + 1
			local my = hov
			task.delay(1, function() if my == hov then showInfo(help, row) end end)
		end))
		core.track(target.MouseLeave:Connect(function() hov = hov + 1 end))
	end
end

local function newRow(page, h)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, h or ROW); row.BorderSizePixel = 0; row.BackgroundTransparency = 1
	local parent, order = slotIn(page, h or ROW)
	row.LayoutOrder = order; row.Parent = parent
	return row
end

local function rowLabel(row, text, rightPad, h, active)
	row:SetAttribute("n", string.lower(text))
	return label(row, { Text = text, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 7, 0, 0), Size = UDim2.new(1, -(7 + (rightPad or 8)), 0, h or ROW),
		TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Active = (active ~= false) })
end

local function addSection(page, text)
	local st = pageState[page]
	if st and st.newBox then st.newBox(text) end
end

local function addNote(page, text, h)
	local parent, order = slotIn(page, h or 22)
	local l = label(parent, { Text = text, Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, h or 22), LayoutOrder = order })
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 7); pad.PaddingRight = UDim.new(0, 6); pad.Parent = l
	l:SetAttribute("n", string.lower(text))
	return l
end

local function addToggle(page, text, key, help, onChange, subFn)
	local row = newRow(page)
	local hit = Instance.new("TextButton")
	hit.Size = UDim2.fromScale(1, 1); hit.BackgroundTransparency = 1; hit.Text = ""; hit.ZIndex = 1; hit.Parent = row
	local lab = rowLabel(row, text, (subFn and 46 or 26) + (isPC() and 34 or 0), nil, false)
	local pill = Instance.new("Frame")   -- square checkbox on the right
	pill.AnchorPoint = Vector2.new(1, 0.5); pill.Position = UDim2.new(1, -7, 0.5, 0)
	pill.Size = UDim2.fromOffset(11, 11); pill.BorderSizePixel = 0; pill.ZIndex = 2; pill.Parent = row
	stroke(pill, Color3.fromRGB(70, 70, 82), 1, 0)
	if isPC() and key then   -- pc: a little key chip on every toggle. click it, press a key, and that key flips the toggle
		local kb = Instance.new("TextButton")
		kb.Size = UDim2.fromOffset(30, 13); kb.Position = UDim2.new(1, subFn and -72 or -54, 0.5, -6)
		kb.BackgroundColor3 = Color3.fromRGB(22, 22, 28); kb.BorderSizePixel = 0; kb.AutoButtonColor = false
		kb.TextSize = 8; kb.Font = Enum.Font.Code; kb.TextColor3 = T.dim; kb.ZIndex = 4; kb.Parent = row
		stroke(kb, Color3.fromRGB(52, 52, 62), 1, 0)
		local function showKey() local b = Cfg.binds[key]; kb.Text = b and (#b > 5 and b:sub(1, 5) or b) or "+" end
		showKey()
		core.track(kb.Activated:Connect(function()
			kb.Text = "..."
			listening = function(kc)
				if kc == Enum.KeyCode.Escape then
				elseif kc == Enum.KeyCode.Backspace then Cfg.binds[key] = nil
				else Cfg.binds[key] = kc.Name end
				saveCfg(); showKey()
			end
		end))
	end
	local function render()
		local on = Cfg[key]
		pill.BackgroundColor3 = on and T.acc or Color3.fromRGB(22, 22, 28)
		lab.TextColor3 = on and T.text or T.dim
	end
	render()
	renderers[#renderers + 1] = render
	local fired = false
	local setSubOpen = nil   -- set below when the toggle has a settings group under it
	if Cfg.uiClassic then local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 6); pc.Parent = pill end
	core.track(hit.InputBegan:Connect(function() fired = false end))
	core.track(hit.Activated:Connect(function()
		if fired then fired = false; return end
		Cfg[key] = not Cfg[key]
		render(); saveCfg()
		if setSubOpen then setSubOpen(Cfg[key] == true) end   -- switching it on shows its settings, off tucks them away
		if onChange then onChange(Cfg[key]) end
	end))
	attachHold(hit, help, row, function() fired = true end)
	if subFn then   -- settings that belong to this toggle fold away under an arrow
		local arrow = Instance.new("TextButton")
		arrow.Size = UDim2.fromOffset(20, ROW); arrow.Position = UDim2.new(1, -40, 0, 0); arrow.BackgroundTransparency = 1
		arrow.Text = (Cfg[key] == true) and "^" or "v"; arrow.TextSize = 9; arrow.Font = Enum.Font.Gotham; arrow.TextColor3 = T.dim; arrow.ZIndex = 4; arrow.Parent = row
		local subFrame = Instance.new("Frame")
		subFrame.Size = UDim2.new(1, 0, 0, 0); subFrame.AutomaticSize = Enum.AutomaticSize.Y; subFrame.BackgroundTransparency = 1
		subFrame.BorderSizePixel = 0; subFrame.Visible = (Cfg[key] == true)
		subFrame:SetAttribute("sub", true); subFrame:SetAttribute("open", Cfg[key] == true)
		local parent, order = slotIn(page, 0)
		subFrame.LayoutOrder = order; subFrame.Parent = parent
		local lay = Instance.new("UIListLayout"); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Padding = UDim.new(0, 1); lay.Parent = subFrame
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 9); pad.PaddingBottom = UDim.new(0, 3); pad.Parent = subFrame
		pageState[subFrame] = { isSub = true, frame = subFrame, n = 0 }
		subFn(subFrame)
		setSubOpen = function(on) subFrame.Visible = on; subFrame:SetAttribute("open", on); arrow.Text = on and "^" or "v" end
		core.track(arrow.Activated:Connect(function()
			local on = not subFrame.Visible
			subFrame.Visible = on; subFrame:SetAttribute("open", on)
			arrow.Text = on and "^" or "v"
		end))
	end
	return row, render
end

local function addSlider(page, text, key, mn, mx, step, help, onChange, deferApply)
	local row = newRow(page, 26)
	local lab = rowLabel(row, text, 54, 14)
	local dec, s = 0, step
	while s < 1 and dec < 3 do s = s * 10; dec = dec + 1 end
	local fmt = "%." .. dec .. "f"
	local box = Instance.new("TextBox")   -- "Label / value": the value sits at the right of the label line
	box.Size = UDim2.fromOffset(46, 13); box.Position = UDim2.new(1, -52, 0, 0)
	box.BackgroundTransparency = 1; box.BorderSizePixel = 0; box.ClearTextOnFocus = false; box.TextXAlignment = Enum.TextXAlignment.Right
	box.TextSize = 9; box.Font = Enum.Font.Gotham; box.TextColor3 = T.dim; box.ZIndex = 2; box.Parent = row
	local bar = Instance.new("Frame")
	bar.Position = UDim2.new(0, 7, 0, 17); bar.Size = UDim2.new(1, -14, 0, 3)
	bar.BackgroundColor3 = Color3.fromRGB(34, 34, 42); bar.BorderSizePixel = 0; bar.ZIndex = 2; bar.Parent = row
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0); fill.BorderSizePixel = 0; fill.ZIndex = 2; fill.Parent = bar
	paint(fill, "BackgroundColor3", "acc")
	local knob = Instance.new("Frame")   -- invisible handle, kept so the rest of the code needs no change
	knob.Size = UDim2.fromOffset(1, 1); knob.BackgroundTransparency = 1; knob.BorderSizePixel = 0; knob.Parent = bar
	attachHold(lab, help, row)
	local function show()
		local v = Cfg[key]
		local f = math.clamp((v - mn) / (mx - mn), 0, 1)
		fill.Size = UDim2.new(f, 0, 1, 0); knob.Position = UDim2.new(f, 0, 0.5, 0)
		box.Text = string.format(fmt, v)
	end
	local function setV(v, fire)
		v = math.clamp(math.floor(v / step + 0.5) * step, mn, mx)
		Cfg[key] = v; show(); saveCfg()
		if onChange and (fire or not deferApply) then onChange(v) end
	end
	show()
	renderers[#renderers + 1] = show
	local dragging = false
	local sh = Instance.new("TextButton")   -- invisible, taller grab area over the bar
	sh.Position = UDim2.new(0, 0, 0, 12); sh.Size = UDim2.new(1, 0, 0, 14); sh.BackgroundTransparency = 1; sh.Text = ""; sh.AutoButtonColor = false; sh.ZIndex = 4; sh.Parent = row
	core.track(sh.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			-- while deferApply is set, the fraction is computed once per drag start (not every frame),
			-- so a slider that resizes its own container (like menu size) can't feed back into itself mid-drag
			local bx, bw = bar.AbsolutePosition.X, math.max(bar.AbsoluteSize.X, 1)
			local function upd(x)
				local f = math.clamp((x - bx) / bw, 0, 1)
				setV(mn + (mx - mn) * f, false)
			end
			upd(i.Position.X)
			activeDrag = upd
		end
	end))
	if deferApply then
		core.track(UIS.InputEnded:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				if onChange then onChange(Cfg[key]) end
			end
		end))
	end
	core.track(box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n then setV(n, true) else show() end
	end))
	return row
end

local function addDrop(page, text, key, options, help, onChange, asIndex)
	local row = newRow(page)
	local lab = rowLabel(row, text, 86)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(78, 15); btn.Position = UDim2.new(1, -84, 0.5, -7)
	btn.BackgroundColor3 = Color3.fromRGB(22, 22, 28); btn.BorderSizePixel = 0; btn.AutoButtonColor = false
	btn.TextSize = 8; btn.Font = Enum.Font.Gotham; btn.ZIndex = 2; btn.TextTruncate = Enum.TextTruncate.AtEnd; btn.TextColor3 = T.text; btn.Parent = row
	stroke(btn, Color3.fromRGB(52, 52, 62), 1, 0)
	attachHold(lab, help, row)
	local function curIndex()
		if asIndex then return math.clamp(tonumber(Cfg[key]) or 1, 1, #options) end
		for i, o in ipairs(options) do if o == Cfg[key] then return i end end
		return 1
	end
	local function refresh() btn.Text = tostring(options[curIndex()]) .. "  v" end
	refresh()
	renderers[#renderers + 1] = refresh
	core.track(btn.Activated:Connect(function()
		openList(text, options, function(choice)
			if asIndex then
				for i, o in ipairs(options) do if o == choice then Cfg[key] = i end end
			else
				Cfg[key] = choice
			end
			refresh(); saveCfg()
			if onChange then onChange(Cfg[key]) end
		end)
	end))
	return row, refresh
end

local function addColor(page, text, key, help, onChange)
	local row = newRow(page)
	local lab = rowLabel(row, text, 40)
	local sw = Instance.new("TextButton")
	sw.Size = UDim2.fromOffset(24, 11); sw.Position = UDim2.new(1, -31, 0.5, -5)
	sw.BackgroundColor3 = C3(Cfg[key]); sw.BorderSizePixel = 0; sw.AutoButtonColor = false
	sw.Text = ""; sw.ZIndex = 2; sw.Parent = row
	stroke(sw, Color3.fromRGB(70, 70, 82), 1, 0)
	attachHold(lab, help, row)
	core.track(sw.Activated:Connect(function()
		openColor(Cfg[key], function(hex)
			Cfg[key] = hex; sw.BackgroundColor3 = C3(hex); saveCfg()
			if onChange then onChange(hex) end
		end)
	end))
	return row
end

local function addButton(page, text, fn, col)
	local parent, order = slotIn(page, ROW + 2)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -10, 0, ROW); b.BorderSizePixel = 0; b.AutoButtonColor = false; b.LayoutOrder = order
	b.Text = text; b.TextSize = 9; b.Font = Enum.Font.Gotham; b.TextColor3 = col or T.text; b.Parent = parent
	b.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	stroke(b, Color3.fromRGB(52, 52, 62), 1, 0)
	b:SetAttribute("n", string.lower(text))
	local pad = Instance.new("UIPadding"); pad.Parent = b
	core.track(b.Activated:Connect(function()
		b.BackgroundColor3 = T.card
		task.delay(0.1, function() b.BackgroundColor3 = Color3.fromRGB(22, 22, 28) end)
		fn(b)
	end))
	if isPC() then   -- pc: a key chip on buttons too
		local bkey = "btn:" .. text
		LINKS.btnReg = LINKS.btnReg or {}
		LINKS.btnReg[bkey] = function() fn(b) end
		local kb = Instance.new("TextButton")
		kb.Size = UDim2.fromOffset(30, 13); kb.Position = UDim2.new(1, -34, 0.5, -6)
		kb.BackgroundColor3 = Color3.fromRGB(16, 16, 20); kb.BorderSizePixel = 0; kb.AutoButtonColor = false
		kb.TextSize = 8; kb.Font = Enum.Font.Code; kb.TextColor3 = T.dim; kb.ZIndex = 4; kb.Parent = b
		local function showKey() local v = Cfg.binds[bkey]; kb.Text = v and (#v > 5 and v:sub(1, 5) or v) or "+" end
		showKey()
		core.track(kb.Activated:Connect(function()
			kb.Text = "..."
			listening = function(kc)
				if kc == Enum.KeyCode.Escape then
				elseif kc == Enum.KeyCode.Backspace then Cfg.binds[bkey] = nil
				else Cfg.binds[bkey] = kc.Name end
				saveCfg(); showKey()
			end
		end))
	end
	return b
end

local function addInput(page, text, key, placeholder, help, onChange, numeric, width)
	local row = newRow(page)
	local w = width or 78
	local lab = rowLabel(row, text, w + 10)
	local box = Instance.new("TextBox")
	box.Size = UDim2.fromOffset(w, 15); box.Position = UDim2.new(1, -(w + 6), 0.5, -7)
	box.BackgroundColor3 = Color3.fromRGB(22, 22, 28); box.BorderSizePixel = 0; box.ClearTextOnFocus = false
	box.PlaceholderText = placeholder or ""; box.PlaceholderColor3 = T.dim
	box.Text = tostring(Cfg[key] or ""); box.TextSize = 9; box.Font = Enum.Font.Gotham; box.ZIndex = 2; box.TextColor3 = T.text; box.Parent = row
	stroke(box, Color3.fromRGB(52, 52, 62), 1, 0)
	attachHold(lab, help, row)
	core.track(box.FocusLost:Connect(function()
		if numeric then
			local n = tonumber(box.Text)
			if n then Cfg[key] = n end
			box.Text = tostring(Cfg[key])
		else
			Cfg[key] = box.Text
		end
		saveCfg()
		if onChange then onChange(Cfg[key]) end
	end))
	return row, box
end

local function addKeybind(page, text, action)
	local row = newRow(page)
	rowLabel(row, text, 78)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(70, 15); btn.Position = UDim2.new(1, -76, 0.5, -7)
	btn.BackgroundColor3 = T.off; btn.BorderSizePixel = 0; btn.AutoButtonColor = false
	btn.TextSize = 9; btn.Font = Enum.Font.GothamBold; btn.ZIndex = 2; btn.Parent = row
	paint(btn, "TextColor3", "acc")
	local function refresh() btn.Text = tostring(Cfg.keys[action] or "None") end
	refresh()
	core.track(btn.Activated:Connect(function()
		if not isPC() then toast("can't edit this, you're not on pc", 2.2, Color3.fromRGB(255, 120, 120)); return end
		btn.Text = "press a key..."
		listening = function(kc)
			if kc == Enum.KeyCode.Escape then
				-- cancel
			elseif kc == Enum.KeyCode.Backspace then
				Cfg.keys[action] = "None"
			else
				Cfg.keys[action] = kc.Name
			end
			saveCfg(); refresh()
		end
	end))
	return row
end

------------------------------------------------------------------ songs (intro + previews)
local SONGS = {
	{ name = "Darkeye Default", mode = "url", url = "https://files.catbox.moe/qhpfe5.mp3", file = "DarkeyeIntro1.mp3", pos = 0, len = 0 },
	{ name = "Nameless",        mode = "id",  id = "rbxassetid://126107591945718", pos = 34, len = 0 },
	{ name = "Truth Yandere",   mode = "id",  id = "rbxassetid://107290461972054", pos = 0, len = 0 },
	{ name = "Custom ID",       mode = "custom", pos = 0, len = 0 },
}
local SONG_NAMES = {}
for i, s in ipairs(SONGS) do SONG_NAMES[i] = s.name end

local function songCut(i)
	local c = Cfg.songCuts[tostring(i)]
	if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2] or 0 end
	return SONGS[i].pos, SONGS[i].len
end

local playSong
do
local function resolveSong(i)
	local s = SONGS[i]
	if s.mode == "id" then return s.id end
	if s.mode == "custom" then
		local d = tostring(Cfg.songCustomId or ""):match("%d+")
		return d and ("rbxassetid://" .. d) or nil
	end
	if s.asset then return s.asset end
	local asset
	pcall(function()
		if isfile and getcustomasset and isfile(s.file) then asset = getcustomasset(s.file) end
	end)
	if not asset then
		local ok, data = pcall(function() return game:HttpGet(s.url) end)
		if ok and type(data) == "string" and #data > 1000 then
			pcall(function() writefile(s.file, data) end)
			pcall(function() asset = getcustomasset(s.file) end)
		end
	end
	s.asset = asset
	return asset
end

-- plays song i from its cut start for its cut length. returns a handle with :stop(fade)
playSong = function(m, i, vol)
	local sound = Instance.new("Sound")
	sound.Name = "DarkeyeSong"; sound.Volume = vol; sound.Looped = false; sound.Parent = SoundService
	local pos, len = songCut(i)
	local stopped = false
	m.launch(function()
		local asset = resolveSong(i)
		if not asset or stopped then return end
		sound.SoundId = asset
		local t = 0
		while not sound.IsLoaded and t < 1.5 and not stopped do task.wait(0.05); t = t + 0.05 end
		if stopped then return end
		sound.TimePosition = pos
		pcall(function() sound:Play() end)
		if len and len > 0 then
			task.wait(len)
			if not stopped then pcall(function() sound:Stop() end) end
		end
	end)
	return {
		sound = sound,
		stop = function(fade)
			stopped = true
			pcall(function() tw(sound, fade or 0.2, { Volume = 0 }) end)
			task.delay((fade or 0.2) + 0.05, function() pcall(function() sound:Stop(); sound:Destroy() end) end)
		end,
	}
end
end

------------------------------------------------------------------ terms of service

local function soften(root, r)   -- gives every control the same (small) corners so the whole hub blends together
	r = math.min(r or 6, Cfg.uiRound)
	if r <= 0 then return end
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("TextButton") or d:IsA("TextBox") or d:IsA("Frame")) and not d:FindFirstChildOfClass("UICorner") then
			local sz = d.Size
			if d.BackgroundTransparency < 1 and sz.Y.Scale == 0 and sz.Y.Offset >= 10 and sz.Y.Offset <= 64 and d.ClassName ~= "ScrollingFrame" then
				local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = d
			end
		end
	end
end

------------------------------------------------------------------ discord: copy the invite, and ask the Discord desktop app to open it
Discord = {}
do
	local function httpReq(opts)
		local fn = (request or http_request or (syn and syn.request) or (fluxus and fluxus.request))
		if not fn then return nil end
		local ok, res = pcall(fn, opts)
		return ok and res or nil
	end
	function Discord.copy()
		local done = false
		pcall(function() if setclipboard then setclipboard(LINKS.discord); done = true end end)
		pcall(function() if not done and toclipboard then toclipboard(LINKS.discord); done = true end end)
		return done
	end
	-- the Discord client listens on a local port (6463-6472); INVITE_BROWSER makes the app open the invite itself
	function Discord.rpc()
		local code = tostring(LINKS.discord):match("discord%.gg/([%w%-]+)") or tostring(LINKS.discord):match("invite/([%w%-]+)")
		if not code then return false end
		local HttpService = game:GetService("HttpService")
		for port = 6463, 6472 do
			local body = HttpService:JSONEncode({ cmd = "INVITE_BROWSER", args = { code = code }, nonce = HttpService:GenerateGUID(false) })
			local res = httpReq({ Url = "http://127.0.0.1:" .. port .. "/rpc?v=1", Method = "POST", Headers = { ["Content-Type"] = "application/json", ["Origin"] = "https://discord.com" }, Body = body })
			if res and (res.StatusCode == 200 or res.Success) then return true end
		end
		return false
	end
	function Discord.openApp()   -- hands the link to whatever can open it: executor helpers, roblox's own browser opener (works on phones), then the desktop app
		local code = tostring(LINKS.discord):match("discord%.gg/([%w%-]+)") or tostring(LINKS.discord):match("invite/([%w%-]+)")
		local full = code and ("https://discord.com/invite/" .. code) or tostring(LINKS.discord)
		local env = (getgenv and getgenv()) or _G
		for _, nm in ipairs({ "openurl", "open_url", "OpenURL", "openbrowser", "open_browser", "browseropen" }) do
			local fn = env[nm]
			if type(fn) == "function" then
				if pcall(fn, full) then return true end
			end
		end
		if pcall(function() if syn and syn.open_url then syn.open_url(full) else error("no") end end) then return true end
		local okG = pcall(function() game:GetService("GuiService"):OpenBrowserWindow(full) end)
		if okG then return true end
		if pcall(function() game:GetService("GuiService"):OpenNativeOverlay("Discord", full) end) then return true end
		if Discord.rpc() then return true end
		return false
	end
	function Discord.open(announce)   -- tap = copies the link (and also tries to open it)
		task.spawn(function()
			local copied = Discord.copy()
			local opened = Discord.openApp()
			if announce and toast then
				if copied then toast("discord link copied" .. (opened and " (opening it too)" or ""), 3)
				elseif opened then toast("opening discord...", 3)
				else toast("couldn't copy it, the link is " .. LINKS.discord, 4) end
			end
		end)
	end
end

local Logo = {}   -- your darkeye logo (transparent image written next to the executor), falls back to a line-drawn crown
do
	local LOGO_URL = "https://files.catbox.moe/6wwqtn.jpg"   -- old jpg with a black square: only used if the built-in transparent logo can't be written
	local LOGO_B64 = LINKS.logoB64   -- the darkeye logo as a transparent png, built into the script
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local function b64decode(s)
		local lut = {}
		for i = 1, 64 do lut[string.byte(B64, i)] = i - 1 end
		local out, n, buf, bits = {}, 0, 0, 0
		for i = 1, #s do
			local v = lut[string.byte(s, i)]
			if v then
				buf = buf * 64 + v; bits = bits + 6
				if bits >= 8 then
					bits = bits - 8
					local pw = 2 ^ bits
					local byte = math.floor(buf / pw)
					buf = buf % pw
					n = n + 1; out[n] = string.char(byte)
				end
			end
		end
		return table.concat(out)
	end
	local logoAsset, logoFallback = nil, false
	local function embeddedLogo()
		if not (writefile and getcustomasset) then return nil end
		local ok, res = pcall(function()
			local name = "DarkeyeLogoV3.png"
			if not (isfile and isfile(name)) or #readfile(name) < 1000 then
				local data = (LOGO_B64:gsub("%s", ""))
				local bytes
				local f = (crypt and crypt.base64decode) or (crypt and crypt.base64 and (crypt.base64.decode or crypt.base64.Decode)) or base64_decode or (base64 and (base64.decode or base64.Decode))
				if f then local ok2, r = pcall(f, data); if ok2 and type(r) == "string" and #r > 1000 then bytes = r end end
				writefile(name, bytes or b64decode(data))
			end
			return getcustomasset(name)
		end)
		return ok and res or nil
	end
	local function logoImage()
		if logoAsset ~= nil then return logoAsset, logoFallback end
		logoAsset = embeddedLogo()
		if not logoAsset then logoAsset = urlAsset(LOGO_URL, "DarkeyeLogo.jpg") or false; logoFallback = true end
		return logoAsset, logoFallback
	end
	function Logo.new(parent, w, h, kind)
		local holder = Instance.new("Frame")
		holder.AnchorPoint = Vector2.new(0.5, 0.5); holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Size = UDim2.fromOffset(w, h); holder.BackgroundTransparency = 1; holder.Parent = parent
		local custom = tostring(Cfg.logoId or ""):match("%d+")
		if custom == "119498269551532" then custom = nil end   -- that old id has the black square baked in
		local ASPECT = 380 / 227
		local dw = math.min(w, h * ASPECT)
		local dh = dw / ASPECT
		local N = 24
		local strips = {}
		for i = 1, N do   -- the picture is cut into N vertical slices. each slice is squeezed and scaled on its own, so the whole thing really turns around the Y axis (near edge bigger, far edge smaller, mirrored on the back)
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0, 0.5); f.BackgroundColor3 = Color3.new(0, 0, 0); f.BackgroundTransparency = 1
			f.BorderSizePixel = 0; f.ClipsDescendants = true; f.Parent = holder
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1; im.BorderSizePixel = 0; im.ScaleType = Enum.ScaleType.Stretch; im.Parent = f
			strips[i] = { f = f, im = im }
		end
		local function setImage(a, fb)
			for _, s in ipairs(strips) do
				s.im.Image = a
				if fb then s.f.BackgroundTransparency = 0 end   -- only the old jpg needs a black backing
			end
		end
		if custom then
			setImage("rbxassetid://" .. custom)
			task.spawn(function()
				local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. custom) end)
				local d = ok and objs and objs[1]
				if d and (d:IsA("Decal") or d:IsA("Texture")) and d.Texture ~= "" and holder.Parent then setImage(d.Texture) end
			end)
		else
			task.spawn(function()
				local asset, fb = logoImage()
				if asset and holder.Parent then setImage(asset, fb) end
			end)
		end
		local obj = { frame = holder }
		function obj.step(angle)
			local c, sn = math.cos(angle), math.sin(angle)
			for i = 1, N do
				local u0, u1 = -1 + 2 * (i - 1) / N, -1 + 2 * i / N
				local p0, p1 = 1 / (1 - 0.22 * u0 * sn), 1 / (1 - 0.22 * u1 * sn)
				local x0, x1 = u0 * c * p0 * dw / 2, u1 * c * p1 * dw / 2
				local pm = (p0 + p1) / 2
				local wd = math.abs(x1 - x0)
				local s = strips[i]
				s.f.Position = UDim2.fromOffset(w / 2 + math.min(x0, x1), h / 2)
				s.f.Size = UDim2.fromOffset(wd + 0.8, dh * pm)
				s.im.Size = UDim2.fromOffset(math.max(wd * N, 1), dh * pm)
				s.im.Position = UDim2.fromOffset(-(i - 1) * wd, 0)
				local sh = 0.55 + 0.45 * math.clamp((pm - 0.8) / 0.4, 0, 1)
				s.im.ImageColor3 = Color3.new(sh, sh, sh)
			end
		end
		function obj.setAlpha(a3) for _, s in ipairs(strips) do s.im.ImageTransparency = 1 - a3 end end
		obj.step(0)
		return obj
	end
end

------------------------------------------------------------------ spinner (starts only after the intro is gone)
local function runSpinner(onDone)
	local g = core.gui("DarkeyeLoad", 999998)
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1); dim.BackgroundColor3 = Color3.new(1, 1, 1); dim.BackgroundTransparency = 1; dim.BorderSizePixel = 0; dim.Parent = g
	local dg = Instance.new("UIGradient")
	dg.Rotation = 90; dg.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.new(0, 0, 0)); dg.Parent = dim
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5); box.Position = UDim2.fromScale(0.5, 0.5); box.Size = UDim2.fromOffset(560, 230); box.BackgroundTransparency = 1; box.Parent = g

	-- left: welcome, your avatar, your display name, then the same client info the key screen used to show
	local avatar = Instance.new("ImageLabel")
	avatar.Position = UDim2.fromOffset(0, 16); avatar.Size = UDim2.fromOffset(64, 64); avatar.BackgroundColor3 = Color3.fromRGB(24, 24, 24); avatar.BorderSizePixel = 0; avatar.Parent = box
	do local ac = Instance.new("UICorner"); ac.CornerRadius = UDim.new(1, 0); ac.Parent = avatar end
	task.spawn(function()
		local ok, url = pcall(function() return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok and url then avatar.Image = url end
	end)
	label(box, { Text = "welcome back", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.fromRGB(145, 145, 145), TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(94, 20), Size = UDim2.fromOffset(190, 14) })
	label(box, { Text = LP.DisplayName, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(235, 235, 235), TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(94, 36), Size = UDim2.fromOffset(190, 20) })
	if LP.DisplayName ~= LP.Name then
		label(box, { Text = "@" .. LP.Name, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.fromRGB(135, 135, 135), TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(94, 58), Size = UDim2.fromOffset(190, 14) })
	end
	local info = label(box, { Text = "", Font = Enum.Font.Code, TextSize = 9, RichText = true, TextColor3 = Color3.fromRGB(130, 130, 130),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(0, 96), Size = UDim2.fromOffset(250, 110) })
	task.spawn(function()
		local exe = "unknown"
		pcall(function() if identifyexecutor then exe = (identifyexecutor()) end end)
		local gname = "unknown"
		pcall(function() gname = MarketplaceService:GetProductInfo(game.PlaceId).Name end)
		local lines = {
			"roblox client / " .. tostring(exe),
			"user: " .. LP.Name,
			"game: " .. tostring(gname),
			"game id: " .. tostring(game.GameId),
			"place id: " .. tostring(game.PlaceId),
		}
		info.Text = table.concat(lines, "\n")
	end)

	-- middle: the turning crown + progress bar
	local logo = Logo.new(box, 90, 46, "crown")
	logo.frame.Position = UDim2.fromOffset(280, 36)
	local barBg = Instance.new("Frame")
	barBg.Position = UDim2.fromOffset(190, 96); barBg.Size = UDim2.fromOffset(180, 5); barBg.BackgroundColor3 = Color3.fromRGB(32, 32, 32); barBg.BorderSizePixel = 0; barBg.Parent = box
	do local c1 = Instance.new("UICorner"); c1.CornerRadius = UDim.new(1, 0); c1.Parent = barBg end
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0); fill.BorderSizePixel = 0; fill.BackgroundColor3 = Color3.fromRGB(235, 235, 235); fill.Parent = barBg
	do local c2 = Instance.new("UICorner"); c2.CornerRadius = UDim.new(1, 0); c2.Parent = fill end
	local status = label(box, { Text = "starting up", Font = Enum.Font.Code, TextSize = 9, TextColor3 = Color3.fromRGB(135, 135, 135),
		Position = UDim2.fromOffset(190, 108), Size = UDim2.fromOffset(180, 14) })

	-- right: thanks for using darkeye, share it
	label(box, { Text = "thanks for using darkeye", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(235, 235, 235), TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -210, 0, 20), Size = UDim2.fromOffset(210, 20) })
	label(box, { Text = "share it if you can!", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(150, 150, 150), TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -210, 0, 42), Size = UDim2.fromOffset(210, 16) })

	local dcL = Instance.new("TextButton")
	dcL.Position = UDim2.new(1, -230, 0, 66); dcL.Size = UDim2.fromOffset(230, 16); dcL.BackgroundTransparency = 1; dcL.AutoButtonColor = false
	dcL.Text = LINKS.discord .. "  (tap to copy)"; dcL.Font = Enum.Font.Gotham; dcL.TextSize = 10; dcL.TextColor3 = Color3.fromRGB(196, 170, 255)
	dcL.TextXAlignment = Enum.TextXAlignment.Right; dcL.Parent = box
	dcL.Activated:Connect(function() Discord.open(true) end)
	local STEPS = { "starting up", "loading modules", "building the interface", "applying your settings", "almost there" }
	tw(dim, 0.3, { BackgroundTransparency = 0 })
	core.launch(function()
		local dur = math.clamp(Cfg.loadTime, 3, 12)
		local t0, prog = tick(), 0
		while hub.alive and tick() - t0 < dur do
			local f = (tick() - t0) / dur
			prog = math.max(prog, math.clamp(f + math.sin(f * 11) * 0.025, 0, 1))
			logo.step((tick() - t0) * 3.2)
			fill.Size = UDim2.new(prog, 0, 1, 0)
			status.Text = STEPS[math.clamp(math.floor(prog * #STEPS) + 1, 1, #STEPS)] .. "  " .. math.floor(prog * 100) .. "%"
			task.wait()
		end
		fill.Size = UDim2.new(1, 0, 1, 0)
		if not hub.alive then return end
		tw(dim, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.35)
		if not hub.alive then return end
		pcall(function() g:Destroy() end)
		onDone()
	end)
end
------------------------------------------------------------------ fps / ping / opt / time bar
local function buildBar()
	local m = newModule("bar")
	local g = m.gui("DarkeyeBar", 700)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(252, 20); f.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
	f.BackgroundTransparency = 0.1; f.BorderSizePixel = 0; f.Parent = g
	stroke(f, Color3.fromRGB(70, 70, 78), 1, 0)
	applyPos(f, "bar", UDim2.new(0.6, 0, 1, -32))

	local function seg(x, w, text, col)
		return label(f, { Text = text, TextSize = 9, TextColor3 = col or Color3.fromRGB(215, 220, 235),
			Position = UDim2.new(0, x, 0, 0), Size = UDim2.new(0, w, 1, 0) })
	end
	seg(4, 52, "DARKEYE", Color3.fromRGB(150, 155, 170))
	local fpsL = seg(58, 44, "fps 0")
	local pingL = seg(104, 54, "ping 0")
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(7, 7); dot.Position = UDim2.new(0, 164, 0, 6); dot.BorderSizePixel = 0
	dot.BackgroundColor3 = Color3.fromRGB(255, 70, 70); dot.Parent = f
	round(dot, 4)
	seg(174, 28, "opt")
	local timeL = seg(200, 52, "00:00")

	local acc, frames = 0, 0
	m.track(RunService.RenderStepped:Connect(function(dt) acc = acc + dt; frames = frames + 1 end))
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			local fps = math.floor(frames / math.max(acc, 0.001) + 0.5)
			acc, frames = 0, 0
			local ping = 0
			pcall(function() ping = math.floor(LP:GetNetworkPing() * 1000 + 0.5) end)
			fpsL.Text = "fps " .. fps
			fpsL.TextColor3 = fps < 30 and Color3.fromRGB(255, 90, 90) or (fps < 50 and Color3.fromRGB(255, 200, 70) or Color3.fromRGB(110, 255, 150))
			pingL.Text = "ping " .. ping
			dot.BackgroundColor3 = (Cfg.opt or Cfg.optExtreme) and Color3.fromRGB(70, 255, 120) or Color3.fromRGB(255, 70, 70)
			timeL.Text = os.date("%I:%M %p")
			f.Visible = Cfg.barOn
		end
	end)
	makeDraggable(m, f, f, "bar")
	return m
end

------------------------------------------------------------------ shared esp helpers
-- the lock also uses this: same name rules (names / usernames / both, falls back to the display name)
local function nameText(p)
	if Cfg.names and Cfg.usernames then return p.DisplayName .. " (@" .. p.Name .. ")" end
	if Cfg.usernames then return "@" .. p.Name end
	return p.DisplayName
end
local function espNameText(p)   -- ESP text only shows when names or usernames is on
	if not (Cfg.names or Cfg.usernames) then return "" end
	return nameText(p)
end
local function isTargeted(p) return Cfg.targets[tostring(p.UserId)] == true end
local function isWhitelisted(p) return Cfg.whitelist[tostring(p.UserId)] == true end
local function hexOf(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local function espRich(p, force)   -- name and username in their own colors (force = one colour for both, used for targets)
	local function br(c, k) if k == 1 then return c end return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1)) end
	local dn, un = p.DisplayName, p.Name
	local cs = Cfg.nameCase
	if cs == "UPPER" then dn, un = dn:upper(), un:upper() elseif cs == "lower" then dn, un = dn:lower(), un:lower() end
	local parts, plain = {}, {}
	if Cfg.names then
		parts[#parts + 1] = '<font color="' .. hexOf(force or br(C3(Cfg.nameColor), Cfg.nameBright)) .. '">' .. dn .. '</font>'
		plain[#plain + 1] = dn
	end
	if Cfg.usernames then
		local t = Cfg.names and ("(@" .. un .. ")") or ("@" .. un)
		parts[#parts + 1] = '<font color="' .. hexOf(force or br(C3(Cfg.userColor), Cfg.nameBright)) .. '">' .. t .. '</font>'
		plain[#plain + 1] = t
	end
	return table.concat(parts, " "), table.concat(plain, " ")
end

local function targetsActive()   -- true only while at least one targeted player is really in the server
	for uid in pairs(Cfg.targets) do
		if Players:GetPlayerByUserId(tonumber(uid) or 0) then return true end
	end
	return false
end

local function espAllowed(p)
	if isWhitelisted(p) then return not Cfg.hideWhitelisted end   -- hidden, or shown tagged "whitelisted"
	if targetsActive() and not isTargeted(p) and Cfg.hideOthersOnTarget then return false end
	return true
end
local RED_TARGET = Color3.fromRGB(255, 70, 70)
local WL_COLOR = Color3.fromRGB(110, 255, 150)
local function bright(c, k)
	if k == 1 then return c end
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local FONT_NAMES = { "Gotham", "GothamMedium", "GothamBold", "GothamBlack", "Code", "RobotoMono", "Arial", "SourceSans", "Fantasy", "Bangers", "SciFi", "Oswald", "Ubuntu", "FredokaOne" }
local function fontOf(n)
	local ok, f = pcall(function() return Enum.Font[n] end)
	return (ok and f) or Enum.Font.GothamMedium
end

local BONES = {}
BONES.R15 = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
BONES.R6 = {
	{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function setLine(f, ax, ay, bx, by, th)
	local dx, dy = bx - ax, by - ay
	f.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
	f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), th)
	f.Rotation = math.deg(math.atan2(dy, dx))
end

local function setCorners(frames, x, y, w, h, t, col)
	t = math.min(t, math.max(1, w / 4))
	local cw, ch = math.max(t, w * (Cfg.espCornerLen / 100)), math.max(t, h * (Cfg.espCornerLen / 100) * 0.72)
	local segs = {
		{ x, y, cw, t }, { x, y, t, ch },
		{ x + w - cw, y, cw, t }, { x + w - t, y, t, ch },
		{ x, y + h - t, cw, t }, { x, y + h - ch, t, ch },
		{ x + w - cw, y + h - t, cw, t }, { x + w - t, y + h - ch, t, ch },
	}
	for i, s in ipairs(segs) do
		local f = frames[i]
		f.Visible = true; f.BackgroundColor3 = col; f.BackgroundTransparency = Cfg.boxAlpha
		f.Position = UDim2.fromOffset(s[1], s[2]); f.Size = UDim2.fromOffset(s[3], s[4])
	end
end

-- health bar: red to green, on any side of the box
local function layoutHealth(bg, fill, x, y, w, h, ratio, pos, t, off, col)
	off = off or 0
	ratio = math.clamp(ratio, 0, 1)
	bg.Visible = true; fill.Visible = true
	fill.BackgroundColor3 = col or C3(Cfg.hpColLow):Lerp(C3(Cfg.hpColHigh), ratio)
	if pos == "Top" or pos == "Bottom" then
		local by = (pos == "Top") and (y - 3 - t - off) or (y + h + 3 + off)
		bg.Position = UDim2.fromOffset(x, by); bg.Size = UDim2.fromOffset(w, t)
		fill.Position = UDim2.fromOffset(x, by); fill.Size = UDim2.fromOffset(math.max(w * ratio, 0), t)
	else
		local bx = (pos == "Right") and (x + w + 3 + off) or (x - 3 - t - off)
		bg.Position = UDim2.fromOffset(bx, y); bg.Size = UDim2.fromOffset(t, h)
		fill.Position = UDim2.fromOffset(bx, y + h * (1 - ratio)); fill.Size = UDim2.fromOffset(t, math.max(h * ratio, 0))
	end
end

local EspBar = {
	col = Color3.fromRGB(70, 150, 255),
	armor = function(ch)
		local be = ch and ch:FindFirstChild("BodyEffects")
		local a = be and be:FindFirstChild("Armor")
		return a and type(a.Value) == "number" and a.Value or nil
	end,
}

------------------------------------------------------------------ visuals module
local function buildEsp()
	local m = newModule("esp")
	local g = m.gui("DarkeyeESP", 5)
	local objs = {}

	local function mkFrame(col)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = col or Color3.new(1, 1, 1); f.BorderSizePixel = 0; f.Visible = false; f.Parent = g
		return f
	end

	local function makeFor(p)
		if p == LP or objs[p] then return end
		local o = { corners = {}, skel = {} }
		o.box = mkFrame(); o.box.BackgroundTransparency = 1
		o.boxStroke = stroke(o.box, Color3.new(1, 1, 1), 1, 0)
		o.glow = mkFrame(); o.glow.ZIndex = 0; o.glow.BackgroundTransparency = 1   -- the glow lives on the box LINES: wide soft strokes under the thin box outline
		o.glowS1 = stroke(o.glow, Color3.new(1, 1, 1), 9, 0.9)
		o.glowS2 = stroke(o.glow, Color3.new(1, 1, 1), 5, 0.78)
		o.gc1, o.gc2 = {}, {}
		for i = 1, 8 do
			o.gc1[i] = mkFrame(); o.gc1[i].ZIndex = 0
			o.gc2[i] = mkFrame(); o.gc2[i].ZIndex = 0
		end
		for i = 1, 8 do o.corners[i] = mkFrame() end
		o.name = label(g, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(260, 12), TextSize = 11,
			Font = Enum.Font.GothamMedium, TextStrokeTransparency = 0.35, Visible = false, ZIndex = 4 })
		o.info = label(g, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(200, 11), TextSize = 9,
			Font = Enum.Font.Gotham, TextStrokeTransparency = 0.4, Visible = false, ZIndex = 4 })
		o.hbBg = mkFrame(Color3.fromRGB(35, 35, 38))
		o.hb = mkFrame(Color3.fromRGB(50, 255, 80))
		o.abBg = mkFrame(Color3.fromRGB(35, 35, 38))
		o.ab = mkFrame(EspBar.col)
		o.hpText = label(g, { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(40, 10), TextSize = 8,
			Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 4 })
		o.tracer = mkFrame(); o.tracer.AnchorPoint = Vector2.new(0.5, 0.5)
		o.oov1 = mkFrame(); o.oov1.AnchorPoint = Vector2.new(0.5, 0.5)
		o.oov2 = mkFrame(); o.oov2.AnchorPoint = Vector2.new(0.5, 0.5)
		o.cube = {}
		o.fill = mkFrame()
		o.headDot = mkFrame(); round(o.headDot, 99); o.headDot.AnchorPoint = Vector2.new(0.5, 0.5)
		o.look = mkFrame(); o.look.AnchorPoint = Vector2.new(0.5, 0.5)
		objs[p] = o
	end
	local function killTrail(o)
		for _, k in ipairs({ "trail", "a0", "a1", "pe" }) do
			if o[k] then pcall(function() o[k]:Destroy() end); o[k] = nil end
		end
	end
	local function drop(p)
		local o = objs[p]
		if not o then return end
		killTrail(o)
		for _, v in pairs(o) do
			if typeof(v) == "Instance" then pcall(function() v:Destroy() end) end
		end
		for _, v in ipairs(o.corners) do pcall(function() v:Destroy() end) end
		for _, v in ipairs(o.gc1 or {}) do pcall(function() v:Destroy() end) end
		for _, v in ipairs(o.gc2 or {}) do pcall(function() v:Destroy() end) end
		for _, v in ipairs(o.skel) do pcall(function() v:Destroy() end) end
		for _, v in ipairs(o.cube or {}) do pcall(function() v:Destroy() end) end
		objs[p] = nil
	end
	local function hideAll(o)
		o.box.Visible = false; o.glow.Visible = false; o.name.Visible = false; o.info.Visible = false
		for i = 1, 8 do o.gc1[i].Visible = false; o.gc2[i].Visible = false end
		o.hbBg.Visible = false; o.hb.Visible = false; o.abBg.Visible = false; o.ab.Visible = false; o.tracer.Visible = false
		o.oov1.Visible = false; o.oov2.Visible = false
		for _, c in ipairs(o.corners) do c.Visible = false end
		for _, s in ipairs(o.skel) do s.Visible = false end
		for _, c in ipairs(o.cube) do c.Visible = false end
		o.fill.Visible = false; o.headDot.Visible = false; o.look.Visible = false
	end

	local CUBE_EDGES = { { 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 }, { 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
	local function hideCube(o) for _, c in ipairs(o.cube) do c.Visible = false end end
	local function drawCube(o, hrp, cam, col, th)   -- a real 3D box around the player
		local cf = hrp.CFrame
		local pts, idx = {}, 0
		for xi = -1, 1, 2 do
			for yi = -1, 1, 2 do
				for zi = -1, 1, 2 do
					idx = idx + 1
					pts[idx] = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(xi * 1.6, yi * 3, zi * 1.1)))
				end
			end
		end
		for i, e in ipairs(CUBE_EDGES) do
			local line = o.cube[i]
			if not line then line = mkFrame(); line.AnchorPoint = Vector2.new(0.5, 0.5); o.cube[i] = line end
			local a, b = pts[e[1]], pts[e[2]]
			if a.Z > 0 and b.Z > 0 then
				line.Visible = true; line.BackgroundColor3 = col; line.BackgroundTransparency = Cfg.boxAlpha
				setLine(line, a.X, a.Y, b.X, b.Y, th)
			else
				line.Visible = false
			end
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do makeFor(p) end
	m.track(Players.PlayerAdded:Connect(makeFor))
	m.track(Players.PlayerRemoving:Connect(drop))
	m.launch(function()   -- keeps every player covered, even if an event was missed
		while m.alive do
			task.wait(1)
			for _, p in ipairs(Players:GetPlayers()) do makeFor(p) end
		end
	end)

	local wireFolder = Instance.new("Folder")
	wireFolder.Parent = g

	local function updChams(o, char, on, t)
		if on and char then
			if not o.hl then
				o.hl = Instance.new("Highlight")
				o.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				o.hl.Parent = g
			end
			local fillT = Cfg.meshFill and Cfg.chamsFillT or 1
			local fillC = C3(Cfg.chamsFill)
			local sh = Cfg.chamsShader
			if sh == "Pulse" then
				fillT = math.clamp(fillT + math.sin(t * 3) * 0.25, 0, 1)
			elseif sh == "Rainbow" then
				fillC = Color3.fromHSV((t * 0.3) % 1, 0.8, 1)
			elseif sh == "Glow" then
				fillT = math.clamp(fillT * 0.5, 0, 1)
			end
			o.hl.Adornee = char
			o.hl.FillColor = fillC; o.hl.OutlineColor = (sh == "Rainbow") and fillC or C3(Cfg.chamsOutline)
			o.hl.FillTransparency = fillT; o.hl.OutlineTransparency = 0
			o.hl.Enabled = true
		elseif o.hl then
			o.hl.Enabled = false
		end
	end

	-- short smooth trail behind players (a real Trail object on their root part, only you see it)
	local function updTrail(o, hrp, on)
		if on and hrp then
			if not o.trail or o.trail.Parent ~= hrp then
				killTrail(o)
				o.a0 = Instance.new("Attachment"); o.a0.Parent = hrp
				o.a1 = Instance.new("Attachment"); o.a1.Parent = hrp
				o.trail = Instance.new("Trail")
				o.trail.Attachment0 = o.a0; o.trail.Attachment1 = o.a1
				o.trail.FaceCamera = true; o.trail.LightEmission = 0.4; o.trail.MinLength = 0.05
				o.trail.Parent = hrp
			end
			local th = Cfg.trailThick
			o.a0.Position = Vector3.new(0, th / 2 - 1.2, 0); o.a1.Position = Vector3.new(0, -th / 2 - 1.2, 0)
			o.trail.Lifetime = Cfg.trailFade
			o.trail.Color = ColorSequence.new(C3(Cfg.trailColor))
			o.trail.Transparency = NumberSequence.new(0.1, 1)
			o.trail.WidthScale = NumberSequence.new(1, 0.2)
			o.trail.Enabled = true
			if Cfg.trailParticles then   -- little glowing sparks that drift off the trail while they move
				if not o.pe or o.pe.Parent ~= hrp then
					if o.pe then pcall(function() o.pe:Destroy() end) end
					o.pe = Instance.new("ParticleEmitter")
					o.pe.Rate = 26; o.pe.Lifetime = NumberRange.new(0.4, 0.9); o.pe.Speed = NumberRange.new(0.5, 2.5)
					o.pe.SpreadAngle = Vector2.new(180, 180); o.pe.LightEmission = 1; o.pe.Drag = 2
					o.pe.Size = NumberSequence.new(0.28, 0); o.pe.Transparency = NumberSequence.new(0.15, 1)
					o.pe.Parent = hrp
				end
				o.pe.Color = ColorSequence.new(C3(Cfg.trailColor))
				o.pe.Enabled = hrp.AssemblyLinearVelocity.Magnitude > 2
			elseif o.pe then
				o.pe.Enabled = false
			end
		else
			if o.trail then o.trail.Enabled = false end
			if o.pe then o.pe.Enabled = false end
		end
	end

	local function declutter(list)
		table.sort(list, function(a, b) return a.dist < b.dist end)
		local placed = {}
		for _, e in ipairs(list) do
			local w = #(e.plain or e.text) * e.size * 0.56 + 6
			local h = e.size + 3
			local cy = e.y - h / 2
			local shifts, hit = 0, true
			while hit and shifts < 6 do
				hit = false
				for _, r in ipairs(placed) do
					if math.abs(e.x - r.x) < (w + r.w) / 2 and math.abs(cy - r.y) < (h + r.h) / 2 then
						hit = true; cy = r.y - (r.h + h) / 2 - 1; shifts = shifts + 1
						break
					end
				end
			end
			if hit then
				e.o.name.Visible = false
			else
				e.o.name.Visible = true; e.o.name.Text = e.text; e.o.name.TextSize = e.size
				e.o.name.TextTransparency = math.clamp(e.fade + Cfg.nameAlpha, 0, 1)
				e.o.name.Position = UDim2.fromOffset(e.x, cy + h / 2)
				placed[#placed + 1] = { x = e.x, y = cy, w = w, h = h }
			end
		end
	end

	local espFrame, espErr = 0, nil
	local function espStep()
		espFrame = espFrame + 1
		if Cfg.perfMode and espFrame % 2 == 0 then return end   -- smooth mode: every other frame
		if DeviceMode == "Mobile" and espFrame % 2 ~= 0 then return end   -- phones: esp always updates at half rate, smooth mode or not
		local cam = CAM()
		if not cam then return end
		local vp = cam.ViewportSize
		local root = myRoot()
		local myPos = root and root.Position or cam.CFrame.Position
		local any = Cfg.esp or Cfg.names or Cfg.usernames or Cfg.espDist or Cfg.espTool or Cfg.health
			or Cfg.tracers or Cfg.skeleton or Cfg.chams or Cfg.trail or Cfg.oov
		local labels = {}
		local t = tick()

		for p, o in pairs(objs) do
			local char = p.Character
			if not char then local wp = workspace:FindFirstChild("Players"); char = wp and wp:FindFirstChild(p.Name) end   -- da hood keeps characters in workspace.Players
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
			local valid = any and hum ~= nil and hrp ~= nil and hum.Health > 0 and espAllowed(p)
			local dist = 0
			if valid then
				dist = (hrp.Position - myPos).Magnitude
				if dist > Cfg.espRenderDist then valid = false end
			end
			updChams(o, char, false, t)
			updTrail(o, hrp, false)

			local top, bot, onScreen = nil, nil, false
			if valid then
				top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0))
				bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.5, 0))
				onScreen = top.Z > 0 and bot.Z > 0 and top.X > -50 and top.X < vp.X + 50 and top.Y > -50 and top.Y < vp.Y + 50
			end

			if not valid then
				hideAll(o)
			elseif not onScreen then
				hideAll(o)
				if Cfg.oov then   -- arrow at the edge pointing to players you can't see
					local rel = cam.CFrame:PointToObjectSpace(hrp.Position)
					local dir = Vector2.new(rel.X, -rel.Y)
					if dir.Magnitude < 0.001 then dir = Vector2.new(0, 1) end
					dir = dir.Unit
					local r = math.max(math.min(vp.X, vp.Y) / 2 - Cfg.oovOffset, 40)
					local tip = Vector2.new(vp.X / 2 + dir.X * r, vp.Y / 2 + dir.Y * r)
					local s = Cfg.oovSize
					local base = tip - dir * s
					local perp = Vector2.new(-dir.Y, dir.X)
					local a, b = base + perp * (s * 0.6), base - perp * (s * 0.6)
					local col = isTargeted(p) and RED_TARGET or C3(Cfg.oovColor)
					o.oov1.Visible = true; o.oov2.Visible = true
					o.oov1.BackgroundColor3 = col; o.oov2.BackgroundColor3 = col
					setLine(o.oov1, tip.X, tip.Y, a.X, a.Y, 2); setLine(o.oov2, tip.X, tip.Y, b.X, b.Y, 2)
				end
			else
				o.oov1.Visible = false; o.oov2.Visible = false
				local h = math.max(math.abs(bot.Y - top.Y), 4)
				local w = h * 0.55
				local cx = (top.X + bot.X) / 2
				local x, y = cx - w / 2, top.Y
				local targeted = isTargeted(p)
				local wl = isWhitelisted(p)

				local bcol = wl and WL_COLOR or (targeted and RED_TARGET or bright(C3(Cfg.espColor), Cfg.boxBright))
				-- glow: a soft halo that follows the box LINES (full box = wide strokes behind the outline, corners = wider copies of the corner lines)
				local gcol = C3(Cfg.espGlowColor)
				local gpulse = 0.06 * math.sin(tick() * Cfg.espGlowSpeed + (p.UserId % 10))
				local glowOn = Cfg.esp and Cfg.espGlow
				local btg = Cfg.espBoxType
				if glowOn and btg ~= "Corner" and btg ~= "Cube" then
					o.glow.Position = UDim2.fromOffset(x, y); o.glow.Size = UDim2.fromOffset(w, h)
					o.glowS1.Color = gcol; o.glowS2.Color = gcol
					o.glowS1.Thickness = Cfg.espThick + 8; o.glowS2.Thickness = Cfg.espThick + 4
					o.glowS1.Transparency = math.clamp(0.9 + gpulse, 0, 1); o.glowS2.Transparency = math.clamp(0.76 + gpulse, 0, 1)
					o.glow.Visible = true
				else
					o.glow.Visible = false
				end
				if glowOn and btg == "Corner" then
					setCorners(o.gc1, x - 4, y - 4, w + 8, h + 8, Cfg.espThick + 8, gcol)
					setCorners(o.gc2, x - 2, y - 2, w + 4, h + 4, Cfg.espThick + 4, gcol)
					for i = 1, 8 do
						o.gc1[i].BackgroundTransparency = math.clamp(0.88 + gpulse, 0, 1); o.gc2[i].BackgroundTransparency = math.clamp(0.74 + gpulse, 0, 1)
					end
				else
					for i = 1, 8 do o.gc1[i].Visible = false; o.gc2[i].Visible = false end
				end
				if Cfg.esp then
					local bt = Cfg.espBoxType
					if bt == "Corner" then
						o.box.Visible = false
						setCorners(o.corners, x, y, w, h, Cfg.espThick, bcol)
						hideCube(o)
					elseif bt == "Cube" then
						o.box.Visible = false
						for _, c in ipairs(o.corners) do c.Visible = false end
						drawCube(o, hrp, cam, bcol, Cfg.espThick)
					else   -- Full / Filled
						for _, c in ipairs(o.corners) do c.Visible = false end
						hideCube(o)
						o.box.Visible = (bt ~= "Filled")
						o.box.Position = UDim2.fromOffset(x, y); o.box.Size = UDim2.fromOffset(w, h)
						o.boxStroke.Color = bcol; o.boxStroke.Thickness = Cfg.espThick; o.boxStroke.Transparency = Cfg.boxAlpha
					end
				else
					o.box.Visible = false
					for _, c in ipairs(o.corners) do c.Visible = false end
					hideCube(o)
					o.glow.Visible = false
					for i = 1, 8 do o.gc1[i].Visible = false; o.gc2[i].Visible = false end
				end
				if Cfg.esp and (Cfg.espFill or Cfg.espBoxType == "Filled") then
					o.fill.Visible = true
					o.fill.Position = UDim2.fromOffset(x, y); o.fill.Size = UDim2.fromOffset(w, h)
					o.fill.BackgroundColor3 = wl and WL_COLOR or (targeted and RED_TARGET or C3(Cfg.espFillColor))
					o.fill.BackgroundTransparency = Cfg.espFillT
				else
					o.fill.Visible = false
				end

				local text, plain
				if wl then
					text = "whitelisted"; plain = text
				else
					text, plain = espRich(p, targeted and RED_TARGET or nil)
					if targeted then text = '<font color="#FF5050">TARGET</font>  ' .. text; plain = "TARGET  " .. plain end
				end
				if text ~= "" then
					local scale = math.clamp(90 / math.max(dist, 1), 0.6, 1)
					labels[#labels + 1] = {
						o = o, text = text, plain = plain, x = cx, y = y - 2 - ((Cfg.health and Cfg.espHealthPos == "Top") and (Cfg.espHealthThick + 3) or 0),
						dist = dist, size = math.max(7, math.floor(Cfg.espTextSize * scale)),
						fade = math.clamp((dist - 300) / 900, 0, 0.6),
					}
					o.name.TextColor3 = wl and WL_COLOR or (targeted and RED_TARGET or bright(C3(Cfg.nameColor), Cfg.nameBright))
					o.name.RichText = true; o.name.Font = fontOf(Cfg.nameFont); o.name.TextStrokeTransparency = Cfg.nameOutline and 0.35 or 1
				else
					o.name.Visible = false
				end

				local parts = {}
				if Cfg.espDist then parts[#parts + 1] = math.floor(dist) .. " studs" end
				if Cfg.espTool then
					local tool = char:FindFirstChildOfClass("Tool")
					if tool then parts[#parts + 1] = tool.Name end
				end
				if #parts > 0 then
					o.info.Visible = true; o.info.Text = table.concat(parts, "  |  ")
					o.info.TextColor3 = C3(Cfg.infoColor); o.info.TextSize = Cfg.infoSize
					o.info.Position = UDim2.fromOffset(cx, y + h + 1 + ((Cfg.health and Cfg.espHealthPos == "Bottom") and (Cfg.espHealthThick + 3) or 0))
				else
					o.info.Visible = false
				end

				if Cfg.health then
					local mh = hum.MaxHealth
					if mh ~= mh or mh <= 0 then mh = 100 end
					local hp = hum.Health
					if hp ~= hp then hp = 0 end
					local showH, showA = Cfg.barMode ~= "Armor", Cfg.barMode ~= "Health"
					local showBars, showText = Cfg.barStyle ~= "Text", Cfg.barStyle ~= "Bars"
					local av = showA and EspBar.armor(hum.Parent) or nil
					if showH and showBars then
						layoutHealth(o.hbBg, o.hb, x, y, w, h, hp / mh, Cfg.espHealthPos, Cfg.espHealthThick)
					else
						o.hbBg.Visible = false; o.hb.Visible = false
					end
					if av and showBars then
						layoutHealth(o.abBg, o.ab, x, y, w, h, av / 100, Cfg.espHealthPos, Cfg.espHealthThick, (showH and showBars) and (Cfg.espHealthThick + 2) or 0, EspBar.col)
					else
						o.abBg.Visible = false; o.ab.Visible = false
					end
					if showText then   -- the numbers as plain text, next to the box, instead of (or alongside) the bars
						local bits = {}
						if showH then bits[#bits + 1] = math.floor(hp) .. "hp" end
						if av then bits[#bits + 1] = math.floor(av) .. "ar" end
						if #bits > 0 then
							o.hpText.Visible = true; o.hpText.Text = table.concat(bits, " ")
							o.hpText.TextColor3 = showH and C3(Cfg.hpColHigh):Lerp(C3(Cfg.hpColLow), 1 - hp / mh) or EspBar.col
							local tx = (Cfg.espHealthPos == "Right") and (x + w + (showBars and 7 or 3)) or (x - (showBars and 44 or 40))
							o.hpText.Position = UDim2.fromOffset(tx, y + h / 2)
						else
							o.hpText.Visible = false
						end
					else
						o.hpText.Visible = false
					end
				else
					o.hbBg.Visible = false; o.hb.Visible = false; o.abBg.Visible = false; o.ab.Visible = false; o.hpText.Visible = false
				end

				if Cfg.tracers or targeted then   -- a target always gets a red tracer
					local sx, sy = vp.X / 2, vp.Y
					if Cfg.tracerOrigin == "Center" then sy = vp.Y / 2 elseif Cfg.tracerOrigin == "Top" then sy = 0 end
					o.tracer.Visible = true
					o.tracer.BackgroundColor3 = targeted and RED_TARGET or C3(Cfg.tracerColor)
					o.tracer.BackgroundTransparency = Cfg.tracerAlpha
					setLine(o.tracer, sx, sy, cx, y + h, Cfg.tracerThick)
				else
					o.tracer.Visible = false
				end

				if Cfg.skeleton then
					local bones = char:FindFirstChild("UpperTorso") and BONES.R15 or BONES.R6
					local scol = C3(Cfg.skelColor)
					for i, b in ipairs(bones) do
						local a, c = char:FindFirstChild(b[1]), char:FindFirstChild(b[2])
						local line = o.skel[i]
						if not line then
							line = mkFrame(); line.AnchorPoint = Vector2.new(0.5, 0.5); o.skel[i] = line
						end
						if a and c then
							local pa, pb = cam:WorldToViewportPoint(a.Position), cam:WorldToViewportPoint(c.Position)
							if pa.Z > 0 and pb.Z > 0 then
								line.Visible = true; line.BackgroundColor3 = scol
								setLine(line, pa.X, pa.Y, pb.X, pb.Y, 1)
							else
								line.Visible = false
							end
						else
							line.Visible = false
						end
					end
				else
					for _, s in ipairs(o.skel) do s.Visible = false end
				end

				local headPart = (Cfg.headDot or Cfg.lookLine) and char:FindFirstChild("Head")
				if Cfg.headDot and headPart then
					local hs = cam:WorldToViewportPoint(headPart.Position)
					if hs.Z > 0 then
						local r = math.max(3, h * 0.07) * Cfg.headDotSize
						local shape = Cfg.headDotShape
						local dot = o.headDot
						local cr = dot:FindFirstChildOfClass("UICorner")
						if cr then cr.CornerRadius = (shape == "Square") and UDim.new(0, 0) or UDim.new(0, 99) end
						local st = dot:FindFirstChildOfClass("UIStroke")
						local col = C3(Cfg.headDotColor)
						dot.Visible = true
						dot.Position = UDim2.fromOffset(hs.X, hs.Y); dot.Size = UDim2.fromOffset(r * 2, r * 2)
						if shape == "Ring" then
							dot.BackgroundTransparency = 1
							if not st then st = stroke(dot, col, Cfg.headDotThick, 0) end
							st.Transparency = 0; st.Color = col; st.Thickness = Cfg.headDotThick
						else
							dot.BackgroundTransparency = 0; dot.BackgroundColor3 = col
							if st then st.Transparency = 1 end
						end
					else
						o.headDot.Visible = false
					end
				else
					o.headDot.Visible = false
				end
				if Cfg.lookLine and headPart then   -- aim viewer: where they are really aiming (their camera / mouse), ending on what it hits
					local dir
					local be = char:FindFirstChild("BodyEffects")
					local mp = be and be:FindFirstChild("MousePos")
					local mpv = mp and mp:IsA("ValueBase") and mp.Value
					if typeof(mpv) == "Vector3" then
						local d = mpv - headPart.Position
						if d.Magnitude > 0.5 then dir = d.Unit end
					end
					local holding = char:FindFirstChildOfClass("Tool")
					if not dir then
						if Cfg.lookSource == "Gun" and holding and holding:FindFirstChild("Handle") then dir = holding.Handle.CFrame.LookVector end
						if not dir then dir = headPart.CFrame.LookVector end
					end
					if Cfg.lookSource == "Gun" and not holding then dir = nil end
					if dir then
						if Cfg.lookFlip then dir = -dir end
						local origin = headPart.Position
						local tNow = tick()
						if tNow - (o.lookT or 0) > 0.07 or not o.lookEnd then   -- the aim viewer's raycast runs ~14x a second, not every frame
							o.lookT = tNow
							local rp = RaycastParams.new()
							rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { char }
							local res = workspace:Raycast(origin, dir * Cfg.lookLen, rp)
							o.lookEnd = res and res.Position or (origin + dir * Cfg.lookLen)
						end
						local endPos = o.lookEnd
						local a0 = cam:WorldToViewportPoint(origin)
						local a1 = cam:WorldToViewportPoint(endPos)
						if a0.Z > 0 and a1.Z > 0 then
							o.look.Visible = true; o.look.BackgroundColor3 = C3(Cfg.lookLineColor)
							setLine(o.look, a0.X, a0.Y, a1.X, a1.Y, Cfg.lookThick)
						else
							o.look.Visible = false
						end
					else
						o.look.Visible = false
					end
				else
					o.look.Visible = false
				end
			end
		end
		declutter(labels)
	end
	m.track(RunService.RenderStepped:Connect(function()
		local ok, err = pcall(espStep)
		if not ok and err ~= espErr then espErr = err; warn("[DARKEYE] esp: " .. tostring(err)); if toast then pcall(toast, "esp error: " .. tostring(err), 8, Color3.fromRGB(255, 120, 120)) end end
	end))

	-- local-only cosmetics
	local korbOrig, headOrig = {}, {}
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			local c = LP.Character
			if c then
				for _, n in ipairs({ "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }) do
					local p = c:FindFirstChild(n)
					if p and p:IsA("BasePart") then
						if Cfg.korblox then
							if korbOrig[p] == nil then korbOrig[p] = p.Transparency end
							p.Transparency = 1
						elseif korbOrig[p] ~= nil then
							p.Transparency = korbOrig[p]; korbOrig[p] = nil
						end
					end
				end
				local head = c:FindFirstChild("Head")
				if head and head:IsA("BasePart") then
					local face = head:FindFirstChildOfClass("Decal")
					if Cfg.headless then
						if headOrig[head] == nil then headOrig[head] = head.Transparency end
						head.Transparency = 1
						if face then
							if headOrig[face] == nil then headOrig[face] = face.Transparency end
							face.Transparency = 1
						end
					else
						if headOrig[head] ~= nil then head.Transparency = headOrig[head]; headOrig[head] = nil end
						if face and headOrig[face] ~= nil then face.Transparency = headOrig[face]; headOrig[face] = nil end
					end
				end
			end
		end
	end)
	m.onStop = function()
		for p, v in pairs(korbOrig) do pcall(function() p.Transparency = v end) end
		for p, v in pairs(headOrig) do pcall(function() p.Transparency = v end) end
		for p in pairs(objs) do drop(p) end
	end
	return m
end

------------------------------------------------------------------ esp preview (your own character, updates live, drag to rotate)
local previewGui = nil
local PreviewHost = nil
local PreviewFx = {}   -- trail and test effects inside the preview window   -- set by the hub window so the preview can dock beside it
local function closePreview()
	if previewGui then pcall(function() previewGui:Destroy() end); previewGui = nil end
end

local function openPreview(onlyOpen)
	if previewGui and previewGui.Parent then
		if not onlyOpen then closePreview() end
		return
	end
	local char = LP.Character
	if not char then toast("no character yet", 2); return end
	local ok, cl = pcall(function()
		local old = char.Archivable
		char.Archivable = true
		local c = char:Clone()
		char.Archivable = old
		return c
	end)
	if not ok or not cl then toast("couldn't clone your character", 2); return end
	for _, d in ipairs(cl:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then pcall(function() d:Destroy() end) end
	end

	local host = nil
	local g = host and host.win or core.gui("DarkeyePreview", 850)
	local W, H = 170, 212
	local win = Instance.new("Frame")
	win.Size = UDim2.fromOffset(184, 262)
	win.BorderSizePixel = 0; win.Active = true; win.Parent = g
	previewGui = host and win or g
	if host then
		win.Position = UDim2.fromOffset(host.w + 6, 0)   -- sits right beside the menu and moves with it
		host.shift()
	else
		applyPos(win, "preview", UDim2.new(1, -226, 0, 70))
	end
	paint(win, "BackgroundColor3", "bg"); stroke(win, T.line, 1, 0)
	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(1, 0, 0, 22); hdr.BackgroundTransparency = 1; hdr.Active = true; hdr.Parent = win
	label(hdr, { Text = "ESP PREVIEW", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -76, 1, 0) })
	local testB = Instance.new("TextButton")
	testB.Size = UDim2.fromOffset(38, 16); testB.Position = UDim2.new(1, -66, 0, 3)
	testB.BackgroundColor3 = T.off; testB.BorderSizePixel = 0; testB.AutoButtonColor = false
	testB.Text = "TEST"; testB.TextSize = 8; testB.Font = Enum.Font.GothamBold; testB.TextColor3 = T.text; testB.Parent = win
	testB.Activated:Connect(function() Hits.test(); if PreviewFx.run then PreviewFx.run() end end)
	local x = Instance.new("TextButton")
	x.Size = UDim2.fromOffset(22, 20); x.Position = UDim2.new(1, -24, 0, 1); x.BackgroundTransparency = 1
	x.Text = "x"; x.TextSize = 12; x.Font = Enum.Font.GothamBold; x.TextColor3 = T.dim; x.Parent = win
	x.Activated:Connect(closePreview)
	makeDraggable(core, win, hdr, "preview", nil)

	local vf = Instance.new("ViewportFrame")
	vf.Position = UDim2.new(0, 6, 0, 24); vf.Size = UDim2.fromOffset(W, H)
	vf.BackgroundColor3 = Color3.fromRGB(14, 14, 17); vf.BorderSizePixel = 0; vf.Parent = win
	local cam = Instance.new("Camera")
	cam.FieldOfView = 50; cam.CFrame = CFrame.lookAt(Vector3.new(0, 5.5, 12), Vector3.new(0, 5, 0)); cam.Parent = vf
	vf.CurrentCamera = cam
	local angle = math.pi   -- faces the camera, stays still (drag to turn it)
	local origColor, curChar, lastSigText = {}, nil, nil
	local poseMap = {}
	local function pose() pcall(function() cl:PivotTo(CFrame.new(0, 5, 0) * CFrame.Angles(0, angle, 0)) end) end
	local function setupClone(c)
		if cl and cl ~= c then pcall(function() cl:Destroy() end) end
		cl = c
		for _, d in ipairs(cl:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then pcall(function() d:Destroy() end) end
		end
		cl.Parent = vf
		local r = cl:FindFirstChild("HumanoidRootPart")
		if r then r.Anchored = true; r.Transparency = 1 end
		origColor = {}
		poseMap = {}
		local src = LP.Character
		for _, d in ipairs(cl:GetDescendants()) do
			if d:IsA("BasePart") and d ~= r then
				origColor[d] = { d.Color, d.Material, d.Transparency }
				if src then   -- find the matching part on your real character so its animation can be copied
					local path, cur = {}, d
					while cur and cur ~= cl do table.insert(path, 1, cur.Name); cur = cur.Parent end
					local o = src
					for _, n in ipairs(path) do o = o and o:FindFirstChild(n) end
					if o and o:IsA("BasePart") then poseMap[d] = o end
				end
			end
		end
	end
	setupClone(cl)
	local function syncClone()   -- re-clones when you equip / unequip a tool, change accessories or respawn
		local c = LP.Character
		if not c then return end
		local list = {}
		for _, ch in ipairs(c:GetChildren()) do
			if ch:IsA("Tool") or ch:IsA("Accessory") or ch:IsA("Shirt") or ch:IsA("Pants") then list[#list + 1] = ch.ClassName .. ch.Name end
		end
		table.sort(list)
		local sig = table.concat(list, "|")
		if c ~= curChar or sig ~= lastSigText then
			curChar, lastSigText = c, sig
			local okc, nc = pcall(function()
				local old = c.Archivable
				c.Archivable = true
				local x = c:Clone()
				c.Archivable = old
				return x
			end)
			if okc and nc then setupClone(nc) end
		end
	end

	local function proj(p)
		local rel = cam.CFrame:PointToObjectSpace(p)
		local d = math.max(-rel.Z, 0.01)
		local f = 1 / math.tan(math.rad(cam.FieldOfView / 2))
		return Vector2.new((0.5 + (rel.X / d) * f / (W / H) / 2) * W, (0.5 - (rel.Y / d) * f / 2) * H)
	end

	local function ov(col)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = col or Color3.new(1, 1, 1); f.BorderSizePixel = 0; f.Visible = false; f.ZIndex = 5; f.Parent = vf
		return f
	end
	local box = ov(); box.BackgroundTransparency = 1
	local boxStroke = stroke(box, Color3.new(1, 1, 1), 1, 0)
	local corners = {}
	for i = 1, 8 do corners[i] = ov() end
	local nameL = label(vf, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(190, 12), TextSize = 10,
		Font = Enum.Font.GothamMedium, TextStrokeTransparency = 0.35, ZIndex = 6 })
	local infoL = label(vf, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(190, 11), TextSize = 9,
		Font = Enum.Font.Gotham, TextStrokeTransparency = 0.4, ZIndex = 6, TextColor3 = Color3.fromRGB(200, 205, 220) })
	local hbBg, hb = ov(Color3.fromRGB(35, 35, 38)), ov(Color3.fromRGB(50, 255, 80))
	local tracer = ov(); tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	local skel = {}
	for i = 1, 14 do skel[i] = ov(); skel[i].AnchorPoint = Vector2.new(0.5, 0.5) end
	local trailLines = {}
	for i = 1, 16 do trailLines[i] = ov(); trailLines[i].AnchorPoint = Vector2.new(0.5, 0.5); trailLines[i].ZIndex = 4 end
	local oovA, oovB = ov(), ov()
	oovA.AnchorPoint = Vector2.new(0.5, 0.5); oovB.AnchorPoint = Vector2.new(0.5, 0.5)
	local fillF = ov(); fillF.ZIndex = 3
	local cubeL = {}
	for i = 1, 12 do cubeL[i] = ov(); cubeL[i].AnchorPoint = Vector2.new(0.5, 0.5) end
	local headDotF = ov(); round(headDotF, 99); headDotF.AnchorPoint = Vector2.new(0.5, 0.5)
	local lookF = ov(); lookF.AnchorPoint = Vector2.new(0.5, 0.5)
	local PCUBE = { { 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 }, { 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
	local hist = {}

	local trailF = {}
	for i = 1, 16 do
		local f = ov(); f.AnchorPoint = Vector2.new(0.5, 0.5); f.ZIndex = 2; round(f, 99); trailF[i] = f
	end
	PreviewFx.trail = function(t)   -- your trail settings, drawn behind the model
		for i, f in ipairs(trailF) do
			if Cfg.trail then
				local k = i / #trailF
				local sz = math.max(2, Cfg.trailThick * 7 * (1 - k * 0.8))
				f.Visible = true
				f.Position = UDim2.fromOffset(W * 0.5 - k * W * 0.42 + math.sin(t * 4 + i * 0.6) * 3, H * 0.86 + math.sin(t * 3 + i) * 2)
				f.Size = UDim2.fromOffset(sz, sz)
				f.BackgroundColor3 = Cfg.trailRainbow and Color3.fromHSV((t * 0.3 + k) % 1, 0.8, 1) or C3(Cfg.trailColor):Lerp(C3(Cfg.trailColor2), k)
				f.BackgroundTransparency = math.clamp(Cfg.trailAlpha + k * 0.9, 0, 1)
			else
				f.Visible = false
			end
		end
	end
	PreviewFx.run = function()   -- TEST: shows the hit effects you turned on inside the preview
		local cx, cy = W * 0.5, H * 0.38
		if Cfg.dmgNums then
			local d = label(vf, { Text = "-27", Font = Enum.Font.GothamBlack, TextSize = math.floor(20 * Cfg.dmgScale), ZIndex = 30,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(80, 28) })
			local gr = Instance.new("UIGradient")
			gr.Color = ColorSequence.new(C3(Cfg.dmgColHigh), C3(Cfg.dmgColLow)); gr.Rotation = (Cfg.dmgFlow == "Vertical") and 90 or 0; gr.Parent = d
			tw(d, Cfg.dmgDur, { Position = UDim2.fromOffset(cx, cy - 36), TextTransparency = 1 })
			task.delay(Cfg.dmgDur + 0.1, function() d:Destroy() end)
		end
		if Cfg.hitParticles then
			for i = 1, math.min(Cfg.hitPartCount, 24) do
				local pnt = ov(C3(Cfg.hitPartColor)); pnt.ZIndex = 28; pnt.Size = UDim2.fromOffset(4, 4); pnt.Position = UDim2.fromOffset(cx, cy); pnt.Visible = true
				local ang, dist = math.random() * 6.28, math.random(20, 60) * Cfg.hitPartSize
				tw(pnt, Cfg.hitPartDur, { Position = UDim2.fromOffset(cx + math.cos(ang) * dist, cy + math.sin(ang) * dist), BackgroundTransparency = 1 })
				task.delay(Cfg.hitPartDur + 0.1, function() pnt:Destroy() end)
			end
		end
		if Cfg.hitmarker then
			for i = 1, 4 do
				local sx, sy = (i % 2 == 1) and -1 or 1, (i <= 2) and -1 or 1
				local b = ov(C3(Cfg.hmColor)); b.ZIndex = 29; b.Visible = true; b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Size = UDim2.fromOffset(Cfg.hmSize * 0.6, 3); b.Rotation = (sx * sy == 1) and 45 or -45
				b.Position = UDim2.fromOffset(cx + sx * Cfg.hmSize * 0.4, cy + sy * Cfg.hmSize * 0.4)
				tw(b, 0.3, { BackgroundTransparency = 1, Position = UDim2.fromOffset(cx + sx * Cfg.hmSize * 0.8, cy + sy * Cfg.hmSize * 0.8) })
				task.delay(0.35, function() b:Destroy() end)
			end
		end
		if Cfg.worldFx then
			local ring = ov(); ring.BackgroundTransparency = 1; ring.ZIndex = 27; ring.Visible = true; ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromOffset(cx, cy); ring.Size = UDim2.fromOffset(6, 6); round(ring, 99)
			local st = stroke(ring, C3(Cfg.wfxColor), 2, 0)
			tw(ring, 0.6 / math.max(Cfg.wfxSpeed, 0.1), { Size = UDim2.fromOffset(70 * Cfg.wfxScale, 70 * Cfg.wfxScale) })
			tw(st, 0.6 / math.max(Cfg.wfxSpeed, 0.1), { Transparency = 1 })
			task.delay(0.8, function() ring:Destroy() end)
		end
		if Cfg.screenFlash then
			local fl = ov(C3(Cfg.flashColor)); fl.Size = UDim2.fromScale(1, 1); fl.Position = UDim2.fromScale(0, 0); fl.ZIndex = 26; fl.Visible = true; fl.BackgroundTransparency = 0.7
			tw(fl, 0.3, { BackgroundTransparency = 1 }); task.delay(0.35, function() fl:Destroy() end)
		end
		if Cfg.hitTracers then
			local ln = ov(C3(Cfg.hitTracerColor)); ln.AnchorPoint = Vector2.new(0.5, 0.5); ln.ZIndex = 25; ln.Visible = true
			setLine(ln, W * 0.08, H * 0.92, cx, cy, math.max(Cfg.hitTracerThick, 1.5))
			tw(ln, math.min(Cfg.hitTracerDur, 1.5), { BackgroundTransparency = 1 }); task.delay(math.min(Cfg.hitTracerDur, 1.5) + 0.1, function() ln:Destroy() end)
		end
	end

	local lastSync = 0
	local function draw(t)
		if t - lastSync > 0.35 then lastSync = t; syncClone() end
		pose()
		if PreviewFx.trail then PreviewFx.trail(t) end

		-- chams on the clone (same look as in the world)
		for part, o in pairs(origColor) do
			if Cfg.chams then
				local fc = (Cfg.chamsShader == "Rainbow") and Color3.fromHSV((t * 0.3) % 1, 0.8, 1) or C3(Cfg.chamsFill)
				part.Color = fc; part.Material = Enum.Material.Neon
				part.Transparency = Cfg.meshFill and Cfg.chamsFillT * 0.5 or 0.85
			else
				part.Color = o[1]; part.Material = o[2]; part.Transparency = o[3]
			end
		end

		local topP = proj(Vector3.new(0, 8, 0))
		local botP = proj(Vector3.new(0, 1.5, 0))
		local h = math.abs(botP.Y - topP.Y)
		local w = h * 0.55
		local cx = (topP.X + botP.X) / 2
		local bx0, by0 = cx - w / 2, topP.Y
		local col = C3(Cfg.espColor)

		for _, l in ipairs(cubeL) do l.Visible = false end
		if Cfg.esp then
			local bt = Cfg.espBoxType
			if bt == "Corner" then
				box.Visible = false
				setCorners(corners, bx0, by0, w, h, Cfg.espThick, col)
			elseif bt == "Cube" then
				box.Visible = false
				for _, c in ipairs(corners) do c.Visible = false end
				local pts, idx = {}, 0
				for xi = -1, 1, 2 do
					for yi = -1, 1, 2 do
						for zi = -1, 1, 2 do
							idx = idx + 1
							pts[idx] = proj(Vector3.new(xi * 1.6, 5 + yi * 3, zi * 1.1))
						end
					end
				end
				for i, e in ipairs(PCUBE) do
					local a, b = pts[e[1]], pts[e[2]]
					cubeL[i].Visible = true; cubeL[i].BackgroundColor3 = col
					setLine(cubeL[i], a.X, a.Y, b.X, b.Y, Cfg.espThick)
				end
			else
				for _, c in ipairs(corners) do c.Visible = false end
				box.Visible = true; box.Position = UDim2.fromOffset(bx0, by0); box.Size = UDim2.fromOffset(w, h)
				boxStroke.Color = col; boxStroke.Thickness = Cfg.espThick
			end
		else
			box.Visible = false
			for _, c in ipairs(corners) do c.Visible = false end
		end
		if Cfg.esp and (Cfg.espFill or Cfg.espBoxType == "Filled") then
			fillF.Visible = true; fillF.Position = UDim2.fromOffset(bx0, by0); fillF.Size = UDim2.fromOffset(w, h)
			fillF.BackgroundColor3 = C3(Cfg.espFillColor); fillF.BackgroundTransparency = Cfg.espFillT
		else
			fillF.Visible = false
		end
		local hp3 = proj(Vector3.new(0, 7.6, 0))
		if Cfg.headDot then
			local r = math.max(3, h * 0.07)
			headDotF.Visible = true; headDotF.Position = UDim2.fromOffset(hp3.X, hp3.Y); headDotF.Size = UDim2.fromOffset(r * 2, r * 2)
			headDotF.BackgroundColor3 = C3(Cfg.headDotColor)
		else
			headDotF.Visible = false
		end
		if Cfg.lookLine then
			local lp3 = proj(Vector3.new(0, 7.6, 4))
			lookF.Visible = true; lookF.BackgroundColor3 = C3(Cfg.lookLineColor)
			setLine(lookF, hp3.X, hp3.Y, lp3.X, lp3.Y, 1.5)
		else
			lookF.Visible = false
		end

		local text = espNameText(LP)
		nameL.Visible = text ~= ""; nameL.Text = text; nameL.TextColor3 = col; nameL.TextSize = Cfg.espTextSize
		nameL.Position = UDim2.fromOffset(cx, by0 - 2 - ((Cfg.health and Cfg.espHealthPos == "Top") and (Cfg.espHealthThick + 3) or 0))
		local parts = {}
		if Cfg.espDist then parts[#parts + 1] = "24 studs" end
		if Cfg.espTool then parts[#parts + 1] = "Tool" end
		infoL.Visible = #parts > 0; infoL.Text = table.concat(parts, "  |  ")
		infoL.Position = UDim2.fromOffset(cx, by0 + h + 1 + ((Cfg.health and Cfg.espHealthPos == "Bottom") and (Cfg.espHealthThick + 3) or 0))

		if Cfg.health then   -- moves red <-> green so you can see the colors
			local ratio = 0.5 + 0.5 * math.sin(t * 1.3)
			layoutHealth(hbBg, hb, bx0, by0, w, h, ratio, Cfg.espHealthPos, Cfg.espHealthThick)
		else
			hbBg.Visible = false; hb.Visible = false
		end

		if Cfg.tracers then
			local sy = (Cfg.tracerOrigin == "Center") and H / 2 or ((Cfg.tracerOrigin == "Top") and 0 or H)
			tracer.Visible = true; tracer.BackgroundColor3 = C3(Cfg.tracerColor)
			setLine(tracer, W / 2, sy, cx, by0 + h, Cfg.tracerThick)
		else
			tracer.Visible = false
		end

		if Cfg.skeleton then
			local bones = cl:FindFirstChild("UpperTorso") and BONES.R15 or BONES.R6
			for i, b in ipairs(bones) do
				local a, c = cl:FindFirstChild(b[1]), cl:FindFirstChild(b[2])
				local line = skel[i]
				if a and c and line then
					local pa, pb = proj(a.Position), proj(c.Position)
					line.Visible = true; line.BackgroundColor3 = C3(Cfg.skelColor)
					setLine(line, pa.X, pa.Y, pb.X, pb.Y, 1)
				elseif line then
					line.Visible = false
				end
			end
		else
			for _, l in ipairs(skel) do l.Visible = false end
		end

		-- trail: where the model has just been
		table.insert(hist, 1, Vector2.new(cx, by0 + h - 6))
		if #hist > 16 then table.remove(hist) end
		for i = 1, 16 do
			local line = trailLines[i]
			local a, b = hist[i], hist[i + 1]
			if Cfg.trail and a and b then
				line.Visible = true; line.BackgroundColor3 = C3(Cfg.trailColor)
				line.BackgroundTransparency = math.clamp(i / 16 * (1 / math.max(Cfg.trailFade, 0.1)) * 0.5, 0, 1)
				setLine(line, a.X, a.Y, b.X, b.Y, math.max(Cfg.trailThick * 3, 1))
			else
				line.Visible = false
			end
		end

		if Cfg.oov then   -- sample arrow at the right edge
			local tip = Vector2.new(W - 12, H / 2)
			local s = Cfg.oovSize * 0.6
			oovA.Visible = true; oovB.Visible = true
			oovA.BackgroundColor3 = C3(Cfg.oovColor); oovB.BackgroundColor3 = C3(Cfg.oovColor)
			setLine(oovA, tip.X, tip.Y, tip.X - s, tip.Y - s * 0.6, 2)
			setLine(oovB, tip.X, tip.Y, tip.X - s, tip.Y + s * 0.6, 2)
		else
			oovA.Visible = false; oovB.Visible = false
		end
	end

	local spinning, lastX, spinInput = false, 0, nil
	local pc = {}
	pc[#pc + 1] = vf.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			spinning = true; lastX = i.Position.X; spinInput = i
		end
	end)
	pc[#pc + 1] = UIS.InputChanged:Connect(function(i)
		if spinning and (i == spinInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
			angle = angle + (i.Position.X - lastX) * 0.02
			lastX = i.Position.X
		end
	end)
	pc[#pc + 1] = UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then spinning = false end
	end)
	label(win, { Text = "drag the model to rotate", Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim,
		Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 14) })

	core.launch(function()
		local t0 = tick()
		while hub.alive and win.Parent do
			draw(tick() - t0)
			task.wait(0.03)
		end
		for _, c in ipairs(pc) do pcall(function() c:Disconnect() end) end
	end)
end

------------------------------------------------------------------ aim lock
local function styleBtn(root, btns)   -- applies the button look from settings (colors, size, roundness)
	local us = root:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	us.Scale = Cfg.btnScale; us.Parent = root
	for _, b in ipairs(btns) do
		if b then
			b.BackgroundColor3 = C3(Cfg.btnBg); b.BackgroundTransparency = Cfg.btnAlpha
			local cr = b:FindFirstChildOfClass("UICorner")
			if Cfg.btnRound > 0 then
				cr = cr or Instance.new("UICorner")
				cr.CornerRadius = UDim.new(0, Cfg.btnRound); cr.Parent = b
			elseif cr then
				cr:Destroy()
			end
			if b:IsA("TextButton") and b.Text ~= "" then b.TextColor3 = C3(Cfg.btnText) end
			for _, d in ipairs(b:GetDescendants()) do
				if d:IsA("TextLabel") and d.ZIndex == 2 and d.Font == Enum.Font.GothamBlack then d.TextColor3 = C3(Cfg.btnText) end
			end
		end
	end
end

local Lock = {}
function Lock.isDown(p)   -- knocked, ragdolled, dead or falling over
	local c = p and p.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return true end
	if knockedP(p) or isRagdolled(p) then return true end
	local st = hum:GetState()
	return hum.PlatformStand or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.Physics
end

local function buildLock()
	local m = newModule("lock")
	local g = m.gui("DarkeyeLock", 800)
	local L = { target = nil, active = false, lastPos = nil, paused = false, lastPick = 0, rand = {}, deathPending = false, autoBlock = 0 }
	Lock.state = L
	local holder, lockBtn, unlockBtn, statusL, cleanup
	local lastStatus = ""

	local function setStatus(t)
		if statusL and t ~= lastStatus then lastStatus = t; statusL.Text = t end
	end

	-- fov circle
	local fovF = Instance.new("Frame")
	fovF.AnchorPoint = Vector2.new(0.5, 0.5); fovF.BackgroundTransparency = 1; fovF.BorderSizePixel = 0
	fovF.Visible = false; fovF.Parent = g
	local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0.5, 0); fc.Parent = fovF
	local fovStroke = stroke(fovF, Color3.new(1, 1, 1), 1.5, 0)

	local function fovCenter()
		local cam = CAM()
		local vp = cam.ViewportSize
		if isPC() and (Cfg.targetMode == "Mouse" or Cfg.fovFollowMouse) then return UIS:GetMouseLocation() end
		return Vector2.new(vp.X / 2, vp.Y / 2)
	end

	local MAP = {
		Head = { "Head" },
		Torso = { "UpperTorso", "Torso", "HumanoidRootPart" },
		["Left Leg"] = { "LeftUpperLeg", "Left Leg", "LeftFoot" },
		["Right Leg"] = { "RightUpperLeg", "Right Leg", "RightFoot" },
	}
	local RANDOM_SET = { "Head", "Torso", "Left Leg", "Right Leg" }
	local function byName(c, key)
		for _, n in ipairs(MAP[key] or MAP.Head) do
			local p = c:FindFirstChild(n)
			if p and p:IsA("BasePart") then return p end
		end
		return nil
	end

	local function getPart(p, c)
		local mode = Lock.partOverride or Cfg.targetPart
		if mode == "Random" then
			local r = L.rand
			local now = tick()
			if r.p ~= p or now - (r.t or 0) > 0.5 then
				r.p = p; r.t = now; r.key = RANDOM_SET[math.random(1, #RANDOM_SET)]
			end
			return byName(c, r.key) or byName(c, "Torso")
		elseif mode == "Closest" then
			local cam = CAM()
			local center = fovCenter()
			local best, bd
			for _, key in ipairs(RANDOM_SET) do
				local part = byName(c, key)
				if part then
					local sp = cam:WorldToViewportPoint(part.Position)
					local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
					if not bd or d < bd then bd = d; best = part end
				end
			end
			return best
		end
		return byName(c, mode) or byName(c, "Torso")
	end

	local function isClear(part, c)
		local cam = CAM()
		local origin = cam.CFrame.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LP.Character, c }
		params.IgnoreWater = true
		return workspace:Raycast(origin, part.Position - origin, params) == nil
	end

	-- returns the part to aim at, or nil if this player is not a valid target
	local function valid(p)
		if p == LP then return nil end
		if isWhitelisted(p) then return nil end
		local c = p.Character
		if not c then return nil end
		local hum = c:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return nil end
		if Cfg.chkKnocked and knockedP(p) then return nil end
		if Cfg.chkRagdoll and isRagdolled(p) then return nil end
		if Cfg.chkFF and c:FindFirstChildOfClass("ForceField") then return nil end
		local part = getPart(p, c)
		if not part then return nil end
		if Cfg.chkDist then
			local r = myRoot()
			if r and (part.Position - r.Position).Magnitude > Cfg.maxDist then return nil end
		end
		if Cfg.chkWall and not isClear(part, c) then return nil end
		return part
	end

	-- best player: crosshair / camera / mouse (inside the fov circle when fov is on), or nearest to a world position
	local function pick(exclude, nearPos)
		local cam = CAM()
		if not cam then return nil end
		local center = fovCenter()
		local onlyTargets = targetsActive()
		local best, bs
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= exclude and ((not onlyTargets) or isTargeted(p)) then
				local part = valid(p)
				if part then
					local score
					if nearPos then
						score = (part.Position - nearPos).Magnitude
					else
						local sp = cam:WorldToViewportPoint(part.Position)
						local dir = part.Position - cam.CFrame.Position
						local ang = (dir.Magnitude > 0.01) and math.acos(math.clamp(cam.CFrame.LookVector:Dot(dir.Unit), -1, 1)) * 1000 or nil
						if Cfg.targetMode == "Camera" then
							score = ang                                   -- whoever you are looking at
						elseif Cfg.fovOn then
							if sp.Z > 0 then
								local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
								if d <= Cfg.fovRadius then score = d end    -- nearest to the crosshair / mouse inside the circle
							end
						else
							score = ang
						end
					end
					if score and (not bs or score < bs) then bs = score; best = p end
				end
			end
		end
		return best
	end

	local function engage(p)
		L.target = p; L.lastPos = nil
		setStatus("Locked: " .. nameText(p))
	end
	local function release(msg)
		L.target = nil; L.active = false; L.deathPending = false
		setStatus(msg or "No target")
	end

	-- resolver: measures how the target really moves (reported velocity can be faked by desync / anti-aim)
	L.hist = {}
	local function measuredVel(part)
		local h = L.hist
		if h.part ~= part then h.part = part; h.list = {} end
		local now = tick()
		h.list[#h.list + 1] = { now, part.Position }
		while #h.list > 2 and now - h.list[1][1] > 0.25 do table.remove(h.list, 1) end
		local first = h.list[1]
		local dtm = now - first[1]
		if dtm < 0.04 then return nil end
		return (part.Position - first[2]) / dtm
	end

	local function aimAt(part, dt)
		local pos = part.Position
		local cam = CAM()
		if Cfg.predict then
			local rp = part.Parent and part.Parent:FindFirstChild("HumanoidRootPart")
			if rp then
				local v = rp.AssemblyLinearVelocity
				if Cfg.resolver then
					local mv = measuredVel(part)
					if mv and ((mv - v).Magnitude > 25 or v.Magnitude < 1) then v = mv end   -- reported velocity looks fake: trust what we measured
				end
				local lead = Cfg.predictAmt
				if Cfg.pingComp then
					local ping = 0
					pcall(function() ping = LP:GetNetworkPing() end)
					lead = lead + math.clamp(ping, 0, 0.3) * 0.6
				end
				pos = pos + Vector3.new(v.X, v.Y * 0.5, v.Z) * lead
			end
		end
		local alpha = (Cfg.smooth <= 0.01) and 1 or (1 - Cfg.smooth ^ (dt * 60))
		if Cfg.dynSmooth and alpha < 1 and Cfg.aimMethod ~= "Mouse" then
			local dir = pos - cam.CFrame.Position
			if dir.Magnitude > 0.1 then
				local ang = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(dir.Unit), -1, 1)))
				alpha = math.clamp(alpha * (1 + math.clamp(ang / 25, 0, 1) * 1.5), 0, 1)   -- far from the target = catches up faster, close = stays smooth
			end
		end
		if Cfg.aimMethod == "Mouse" and mousemoverel and isPC() then
			local sp = cam:WorldToViewportPoint(pos)
			if sp.Z > 0 then
				local ml = UIS:GetMouseLocation()
				mousemoverel((sp.X - ml.X) * alpha, (sp.Y - ml.Y) * alpha)
			end
		else
			local goal = CFrame.lookAt(cam.CFrame.Position, pos)
			cam.CFrame = (alpha >= 0.999) and goal or cam.CFrame:Lerp(goal, alpha)
		end
		if false and Cfg.lockNoBodyTurn then   -- (replaced by Move.buildNoTurn), so it overrides shiftlock's "face the camera" for this frame
			local hum0 = myHum()
			if hum0 then
				pcall(function()
					hum0.RotationType = Enum.RotationType.MovementRelative   -- shiftlock switches this to CameraRelative: switch it back
					hum0.AutoRotate = true
				end)
			end
			local hrp = myRoot()
			if hrp then
				local vel = hrp.AssemblyLinearVelocity
				local flat = Vector3.new(vel.X, 0, vel.Z)
				if flat.Magnitude > 0.5 then
					hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + flat.Unit)
				else
					local look = hrp.CFrame.LookVector
					hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(look.X, 0, look.Z))
				end
			end
		end
	end

	-- actions (buttons and keybinds both call these)
	function Lock.tap()
		if not Cfg.lockEnable then return end
		local mode = Cfg.lockMode
		if mode == "Always" then
			L.paused = not L.paused
			setStatus(L.paused and "Paused" or "Auto")
		elseif mode == "Toggle" then
			if L.target then
				if Cfg.tapUnlocks then
					Lock.unlock()   -- tap again = unlock, no switching
					return
				end
				local np = pick(L.target, nil)
				if np then engage(np) else setStatus("No other target") end
			else
				local np = pick(nil, nil)
				if np then
					engage(np)
				else
					setStatus("No valid target")
					task.delay(1, function() if statusL and not L.target then setStatus("No target") end end)
				end
			end
		end
	end
	function Lock.down()
		if not Cfg.lockEnable or Cfg.lockMode ~= "Hold" then return end
		L.active = true
		if not L.target or not Cfg.sticky then
			local np = pick(nil, nil)
			if np then engage(np) end
		end
	end
	function Lock.up()
		if Cfg.lockMode ~= "Hold" then return end
		L.active = false
		if not Cfg.sticky then release() end
	end
	function Lock.unlock()
		L.autoBlock = tick() + 4
		release("Unlocked")
	end
	function Lock.holdUnlock()
		if Cfg.lockMode == "Hold" then return end
		if Cfg.holdUnlock or not Cfg.unlockButton then Lock.unlock() end
	end
	local PRESETS = {
		Legit    = { smooth = 0.6,  predict = true, predictAmt = 0.08, fovOn = true,  fovRadius = 70,  targetPart = "Closest", sticky = false, chkWall = true,  dynSmooth = true,  autoSwitch = false },
		Smooth   = { smooth = 0.4,  predict = true, predictAmt = 0.11, fovOn = true,  fovRadius = 110, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = true,  autoSwitch = false },
		Balanced = { smooth = 0.25, predict = true, predictAmt = 0.13, fovOn = true,  fovRadius = 140, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = true,  autoSwitch = false },
		Blatant  = { smooth = 0.06, predict = true, predictAmt = 0.15, fovOn = true,  fovRadius = 200, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = false, autoSwitch = false },
		Rage     = { smooth = 0,    predict = false, predictAmt = 0.16, fovOn = false, fovRadius = 200, targetPart = "Head",    sticky = true,  chkWall = false, dynSmooth = false, autoSwitch = false },
	}
	Lock.presetNames = { "Legit", "Smooth", "Balanced", "Blatant", "Rage" }
	function Lock.preset(name)
		local pr = PRESETS[name]
		if not pr then return end
		for k, v in pairs(pr) do Cfg[k] = v end
		Cfg.preset = name; Cfg.chkKnocked = true; Cfg.chkRagdoll = true; Cfg.pingComp = true; Cfg.resolver = true
		saveCfg()
		for _, fn in ipairs(renderers) do pcall(fn) end
		toast("aim preset: " .. name, 2.5, Color3.fromRGB(110, 255, 150))
	end
	function Lock.suggest() Lock.preset("Balanced") end

	local function destroyButtons()
		if cleanup then cleanup(); cleanup = nil end
		if holder then holder:Destroy(); holder = nil end
		lockBtn, unlockBtn, statusL = nil, nil, nil
	end
	function Lock.refresh()
		destroyButtons()
		if not Cfg.lockEnable then release(); return end
		if not Cfg.lockButton or DeviceMode == "PC" then return end
		holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(132, 76); holder.BackgroundTransparency = 1; holder.Parent = g
		applyPos(holder, "lock", UDim2.new(0, 12, 0.6, 0))

		lockBtn = Instance.new("TextButton")
		lockBtn.Size = UDim2.fromOffset(132, 46); lockBtn.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
		lockBtn.BackgroundTransparency = 0.05; lockBtn.BorderSizePixel = 0; lockBtn.AutoButtonColor = false
		lockBtn.Text = ""; lockBtn.Parent = holder
		stroke(lockBtn, Color3.fromRGB(58, 58, 70), 1, 0)
		glitchLabel(m, lockBtn, { Text = "lock", Font = Enum.Font.GothamMedium, TextSize = 13,
			TextColor3 = Color3.new(1, 1, 1), Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, 0, 0, 22) })
		statusL = label(lockBtn, { Text = "No target", Font = Enum.Font.Code, TextSize = 9, TextColor3 = Color3.fromRGB(150, 156, 180),
			Position = UDim2.new(0, 4, 0, 28), Size = UDim2.new(1, -8, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd })
		lastStatus = "No target"
		if L.target then setStatus("Locked: " .. nameText(L.target)) end

		if Cfg.unlockButton then
			unlockBtn = Instance.new("TextButton")
			unlockBtn.Position = UDim2.new(0, 0, 0, 50); unlockBtn.Size = UDim2.fromOffset(132, 24)
			unlockBtn.BackgroundColor3 = Color3.fromRGB(10, 10, 12); unlockBtn.BackgroundTransparency = 0.05
			unlockBtn.BorderSizePixel = 0; unlockBtn.AutoButtonColor = false
			unlockBtn.Text = "unlock target"; unlockBtn.TextSize = 10; unlockBtn.Font = Enum.Font.GothamBold
			unlockBtn.TextColor3 = Color3.fromRGB(215, 220, 235); unlockBtn.Parent = holder
			stroke(unlockBtn, Color3.fromRGB(58, 58, 70), 1, 0)
			m.track(unlockBtn.Activated:Connect(Lock.unlock))
		end

		styleBtn(holder, { lockBtn, unlockBtn })
		cleanup = makeDraggable(m, holder, lockBtn, "lock", {
			tap = Lock.tap, down = Lock.down, up = Lock.up,
			holdFn = function() return Cfg.unlockHold end, onHold = Lock.holdUnlock,
		})
	end

	-- after YOU die the lock stays on them, but the camera stays free until you walk close
	m.track(LP.CharacterAdded:Connect(function()
		if L.target then
			if Cfg.deathLock then L.deathPending = true else release() end
		end
	end))

	local orbitAngle = 0
	m.track(RunService.Heartbeat:Connect(function(dt)
		if not Cfg.orbit then return end
		local p = (Cfg.orbitUseLock and L.target) or (Cfg.orbitUserId and Players:GetPlayerByUserId(tonumber(Cfg.orbitUserId) or -1))
		local root = myRoot()
		local theirRoot = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not p or not root or not theirRoot then return end
		if Cfg.orbitPause and Lock.isDown(p) then return end   -- pauses while they are down, carries on when they get up
		orbitAngle = (orbitAngle + math.rad(Cfg.orbitSpeed) * math.min(dt, 0.05)) % (math.pi * 2)   -- a lag spike can't throw you around the circle
		local vel = theirRoot.AssemblyLinearVelocity
		local center = theirRoot.Position + vel * math.min(dt * 2, 0.08)   -- orbits where they are about to be, so a fast runner can't shake you off
		local r = Cfg.orbitRadius
		local pos = center + Vector3.new(math.cos(orbitAngle) * r, Cfg.orbitHeight, math.sin(orbitAngle) * r)
		root.CFrame = CFrame.new(pos, Vector3.new(theirRoot.Position.X, pos.Y, theirRoot.Position.Z))
		root.AssemblyLinearVelocity = vel
		root.AssemblyAngularVelocity = Vector3.zero
	end))

	local function hookFlashback(char)
		local hum = char:WaitForChild("Humanoid", 5)
		local root = char:WaitForChild("HumanoidRootPart", 5)
		if not hum or not root then return end
		local conn
		conn = hum.Died:Connect(function()
			Cfg.flashbackCF = root.CFrame
			conn:Disconnect()
		end)
	end
	m.track(LP.CharacterRemoving:Connect(function(char)   -- the last place you stood, in case the death event is missed
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then Cfg.flashbackCF = r.CFrame end
	end))
	m.track(LP.CharacterAdded:Connect(function(char)
		if Cfg.flashback and Cfg.flashbackCF then
			local root = char:WaitForChild("HumanoidRootPart", 5)
			if root then
				local target = Cfg.flashbackCF
				task.wait(0.2)   -- let the game finish placing you at its own spawn first
				toast("flashback: back to where you died", 2, Color3.fromRGB(110, 255, 150))
				local t0 = tick()
				while tick() - t0 < 1.6 and root.Parent do   -- games snap you back to spawn for a moment, so it is held for a short while
					if (root.Position - target.Position).Magnitude > 4 then root.CFrame = target; root.AssemblyLinearVelocity = Vector3.zero end
					RunService.Heartbeat:Wait()
				end
			end
		end
		task.spawn(hookFlashback, char)
	end))
	if LP.Character then task.spawn(hookFlashback, LP.Character) end

	m.track(RunService.RenderStepped:Connect(function(dt)
		local cam = CAM()
		if not cam then return end
		if Cfg.lockEnable and Cfg.fovOn and Cfg.fovShow then
			local c = fovCenter()
			fovF.Visible = true
			fovF.Position = UDim2.fromOffset(c.X, c.Y)
			fovF.Size = UDim2.fromOffset(Cfg.fovRadius * 2, Cfg.fovRadius * 2)
			fovStroke.Color = C3(Cfg.fovColor); fovStroke.Thickness = Cfg.fovThick
			fovF.BackgroundColor3 = C3(Cfg.fovColor); fovF.BackgroundTransparency = Cfg.fovFill and 0.88 or 1
		else
			fovF.Visible = false
		end
		if not Cfg.lockEnable then
			if L.target then release() end
			return
		end

		local now = tick()
		local hasTargets = targetsActive()
		if not L.target and now > L.autoBlock then
			-- Always mode, or any player you picked in the player list: lock them as soon as they are in range
			if (Cfg.lockMode == "Always" and not L.paused) or (hasTargets and Cfg.autoLockTargets) then
				if now - L.lastPick > 0.1 then
					L.lastPick = now
					local np = pick(nil, nil)
					if np then engage(np) end
				end
			end
		elseif L.target and Cfg.lockMode == "Always" and not L.paused and not Cfg.sticky and now - L.lastPick > 0.12 then
			L.lastPick = now
			local np = pick(nil, nil)
			if np and np ~= L.target then engage(np) end
		end

		local p = L.target
		if not p then return end
		if not p.Parent then release(); return end
		local part = valid(p)
		if not part then
			if Cfg.autoSwitch then
				local np = pick(p, L.lastPos)   -- the player nearest to where the old target was
				if np then engage(np) else release("No target") end
			else
				setStatus("Target invalid")
			end
			return
		end
		L.lastPos = part.Position

		local hum, root = myHum(), myRoot()
		if not hum or hum.Health <= 0 or not root then
			setStatus("Locked: " .. nameText(p) .. " (waiting for respawn)")
			return
		end
		if L.deathPending then
			if (part.Position - root.Position).Magnitude <= Cfg.deathStuds then
				L.deathPending = false
			else
				setStatus("Locked: " .. nameText(p) .. " (walk closer)")
				return
			end
		end
		setStatus("Locked: " .. nameText(p))
		if Cfg.lockMode == "Hold" and not L.active then return end
		if Cfg.lockMode == "Always" and L.paused then return end
		aimAt(part, dt)
	end))

	Lock.refresh()
	return m
end

------------------------------------------------------------------ floating gun buttons: equip + auto macro
local GUN_KEYS = { Revolver = "revolver", ["Double Barrel"] = "double", ["Tactical Shotgun"] = "tactical", Knife = "knife" }
local GUN_NAMES = { "Revolver", "Double Barrel", "Tactical Shotgun", "Knife" }
local GunCycle = { on = false }
local function toolEmpty(tool)   -- true when the tool's ammo counter reads 0. the plain "Ammo" value wins, "max / total / reserve" counters never count
	local direct = tool:FindFirstChild("Ammo")
	if direct and (direct:IsA("IntValue") or direct:IsA("NumberValue")) then return direct.Value <= 0 end
	for _, d in ipairs(tool:GetDescendants()) do
		local n = d.Name:lower()
		if (n:find("ammo", 1, true) or n:find("clip", 1, true) or n:find("magazine", 1, true)) and not (n:find("max", 1, true) or n:find("total", 1, true) or n:find("reserve", 1, true))
			and (d:IsA("IntValue") or d:IsA("NumberValue")) then
			return d.Value <= 0
		end
	end
	return false
end
local Gear = {}

local function buildGear()
	local m = newModule("gear")
	local g = m.gui("DarkeyeGear", 790)

	local function findTool(choice)
		local kw = GUN_KEYS[choice]
		if not kw then return nil end
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), kw, 1, true) then return t end
				end
			end
		end
		return nil
	end
	function Gear.equip(choice)
		local hum = myHum()
		local tool = findTool(choice)
		if hum and tool then
			pcall(function() hum:EquipTool(tool) end)
			return true
		end
		return false
	end
	-- macro: equips the tool you chose, waits 0.2s, then plays the greet (the game's own, or the Yungblud Happier Jump emote)
	local function resolvePath(path)
		local cur = game
		for part in tostring(path):gmatch("[^%.]+") do
			if part ~= "game" then cur = cur and cur:FindFirstChild(part) end
		end
		return cur
	end
	function Gear.findRemote()
		if Cfg.macroRemote ~= "" then
			local r = resolvePath(Cfg.macroRemote)
			if r and r:IsA("RemoteEvent") then return r end
		end
		local mr = RS:FindFirstChild("MainRemotes")
		local ev = mr and mr:FindFirstChild("MainRemoteEvent")
		if ev and ev:IsA("RemoteEvent") then return ev end
		for _, d in ipairs(RS:GetDescendants()) do
			if d:IsA("RemoteEvent") then
				local n = string.lower(d.Name)
				if n == "mainremoteevent" or n:find("mainremote", 1, true) then return d end
			end
		end
		return nil
	end
	function Gear.playEmote()   -- Roblox catalog emote 15610015346, you don't need to own it
		local hum = myHum()
		if not hum then return end
		local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 2)
		if not animator then return end
		local anim = Instance.new("Animation")
		local animId = "rbxassetid://15610015346"
		pcall(function()   -- catalog emotes hold the real animation id inside
			local objs = game:GetObjects("rbxassetid://15610015346")
			local o1 = objs and objs[1]
			if o1 then
				local a2 = o1:IsA("Animation") and o1 or o1:FindFirstChildWhichIsA("Animation", true)
				if a2 and a2.AnimationId ~= "" then animId = a2.AnimationId end
			end
		end)
		anim.AnimationId = animId
		local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
		if not ok or not track then toast("couldn't load the emote", 2.5, Color3.fromRGB(255, 120, 120)); return end
		track.Priority = Enum.AnimationPriority.Action4
		track.Looped = false
		track:Play(0.1)
		task.spawn(function()
			local t0 = tick()
			task.wait(0.35)
			if track.Length == 0 then toast("that emote didn't load (the animation might not be public)", 3, Color3.fromRGB(255, 160, 120)) end
			while track.IsPlaying and tick() - t0 < 12 do
				task.wait(0.1)
				local h = myHum()
				if not h or h.MoveDirection.Magnitude > 0.3 or h.Jump then track:Stop(0.2); break end   -- stops when you move, like a normal emote
			end
		end)
	end
	-- emote scanner: looks through the game for anything that plays an emote / greet and remembers it
	Gear.emoteCands = nil
	function Gear.scanEmote(report)
		local found, seen = {}, {}
		local words = { "emote", "greet", "wave", "dance", "taunt", "animationpack", "animpack" }
		for _, root in ipairs({ RS, workspace }) do
			for _, d in ipairs(root:GetDescendants()) do
				if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) and not seen[d] then
					local n = d.Name:lower()
					local hit = (n == "maingameevent" or n == "mainevent" or n == "mainremoteevent")
					for _, w in ipairs(words) do if n:find(w, 1, true) then hit = true; break end end
					if hit then seen[d] = true; found[#found + 1] = d end
				end
			end
		end
		Gear.emoteCands = found
		print("[DARKEYE] emote scan found " .. #found .. " remote(s):")
		for _, d in ipairs(found) do print("   " .. d:GetFullName()) end
		if report then
			local names = {}
			for i, d in ipairs(found) do if i <= 5 then names[#names + 1] = d.Name end end
			toast("emote scan: " .. #found .. " remote(s)" .. (#names > 0 and (": " .. table.concat(names, ", ")) or ""), 5)
		end
		return found
	end
	function Gear.defaultEmote()
		local cands = Gear.emoteCands or Gear.scanEmote(false)
		for _, d in ipairs(cands) do
			if d:IsA("RemoteEvent") then
				local n = d.Name:lower()
				if n == "maingameevent" or n == "mainevent" or n == "mainremoteevent" then   -- the usual shapes for the game's own greet
					pcall(function() d:FireServer("AnimationPack", "Greet") end)
					pcall(function() d:FireServer(Cfg.macroArg1, Cfg.macroArg2) end)
				else
					pcall(function() d:FireServer("wave") end)
					pcall(function() d:FireServer("Greet") end)
				end
			end
		end
		local hum = myHum()
		if not hum then return end
		local played = false
		pcall(function() played = hum:PlayEmote("wave") end)   -- roblox's own emotes
		if not played then pcall(function() played = hum:PlayEmote("cheer") end) end
		if played then return end
		local animator = hum:FindFirstChildOfClass("Animator")   -- last resort: the plain wave animation
		if animator then
			local a = Instance.new("Animation")
			a.AnimationId = (hum.RigType == Enum.HumanoidRigType.R15) and "rbxassetid://507770239" or "rbxassetid://128777973"
			local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
			if ok and tr then tr.Priority = Enum.AnimationPriority.Action4; tr.Looped = false; tr:Play(0.1) end
		end
	end
	function Gear.macro()   -- the emote first, half a second later the tool (and, if you want, quickly unequipped again)
		task.spawn(function()
			if Cfg.macroEmote == "Yungblud Happier Jump" then Gear.playEmote() else Gear.defaultEmote() end
			task.wait(0.5)
			Gear.equip(Cfg.macroTool)
			if Cfg.macroUnequip then
				task.wait(0.15)
				local hum = myHum()
				if hum then pcall(function() hum:UnequipTools() end) end
			end
		end)
	end

	local made = {}
	local function floating(key, title, posKey, defaultPos, tapFn, statusFn, kact)
		local f = Instance.new("TextButton")
		f.Size = UDim2.fromOffset(118, 40); f.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
		f.BackgroundTransparency = 0.05; f.BorderSizePixel = 0; f.AutoButtonColor = false; f.Text = ""; f.Parent = g
		applyPos(f, posKey, defaultPos)
		stroke(f, Color3.fromRGB(58, 58, 70), 1, 0)
		glitchLabel(m, f, { Text = string.lower(title), Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
			Position = UDim2.new(0, 0, 0, 3), Size = UDim2.new(1, 0, 0, 18) })
		local st = label(f, { Text = statusFn(), Font = Enum.Font.Code, TextSize = 8, TextColor3 = Color3.fromRGB(150, 156, 180),
			Position = UDim2.new(0, 3, 0, 24), Size = UDim2.new(1, -6, 0, 12), TextTruncate = Enum.TextTruncate.AtEnd })
		styleBtn(f, { f })
		if kact and isPC() then   -- pc: the key for this button sits in the corner. click it to change
			local kc = Instance.new("TextButton")
			kc.Size = UDim2.fromOffset(36, 13); kc.Position = UDim2.new(1, -39, 0, 2)
			kc.BackgroundColor3 = Color3.fromRGB(22, 22, 28); kc.BorderSizePixel = 0; kc.AutoButtonColor = false
			kc.Font = Enum.Font.Code; kc.TextSize = 8; kc.TextColor3 = Color3.fromRGB(190, 195, 220); kc.ZIndex = 6; kc.Parent = f
			local function showKey() local v = Cfg.keys[kact] or "None"; kc.Text = "[" .. (#v > 5 and v:sub(1, 5) or v) .. "]" end
			showKey()
			kc.Activated:Connect(function()
				kc.Text = "..."
				listening = function(k2)
					if k2 == Enum.KeyCode.Escape then
					elseif k2 == Enum.KeyCode.Backspace then Cfg.keys[kact] = "None"
					else Cfg.keys[kact] = k2.Name end
					saveCfg(); showKey()
				end
			end)
		end
		local clean = makeDraggable(m, f, f, posKey, { tap = function() tapFn(); st.Text = statusFn() end })
		made[key] = { frame = f, clean = clean, st = st, status = statusFn }
	end
	local function kill(key)
		local e = made[key]
		if e then e.clean(); e.frame:Destroy(); made[key] = nil end
	end
	local function flip(key)
		Cfg[key] = not Cfg[key]; saveCfg()
		for _, fn in ipairs(renderers) do pcall(fn) end
	end
	function Gear.pickTarget()   -- the TARGET button: choose who silent aim (and the ragebot) lock onto
		local names, map = { "(nobody: clear)" }, {}
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP then local nm = pl.DisplayName .. " (@" .. pl.Name .. ")"; names[#names + 1] = nm; map[nm] = pl end
		end
		openList("Lock silent aim onto who?", names, function(choice)
			local pl = map[choice]
			SilentAim.picked = pl; SilentAim.target = pl
			toast(pl and ("silent aim locked on " .. pl.DisplayName) or "silent aim target cleared", 2)
			for _, e in pairs(made) do e.st.Text = e.status() end
		end)
	end
	function Gear.refresh()
		for _, k in ipairs({ "equip", "macro", "speed", "jump", "trigger", "stomp", "carry", "silent", "cycle", "target" }) do kill(k) end
		if DeviceMode == "PC" and not LINKS.pcNoted and (Cfg.equipBtn or Cfg.macroBtn or Cfg.speedBtn or Cfg.jumpBtn or Cfg.targetBtn or Cfg.cycleBtn or Cfg.triggerBtn) then
			LINKS.pcNoted = true
			toast("floating buttons were designed for mobile players but u can try on pc", 5)
		end
		if Cfg.equipBtn then
			floating("equip", "EQUIP", "equipBtn", UDim2.new(0, 12, 0.72, 0),
				function() Gear.equip(Cfg.equipGun) end, function() return Cfg.equipGun end, "equip")
		end
		if Cfg.macroBtn then
			floating("macro", "MACRO", "macroBtn", UDim2.new(0, 140, 0.72, 0),
				Gear.macro, function() return Cfg.macroTool .. " + " .. (Cfg.macroEmote == "Yungblud Happier Jump" and "yungblud" or "emote") end, "macro")
		end
		if Cfg.speedBtn then
			floating("speed", "SPEED", "speedBtn", UDim2.new(0, 268, 0.72, 0),
				function() flip("speedOn") end, function() return (Cfg.speedOn and "ON  " or "OFF  ") .. Cfg.walkSpeed end, "speed")
		end
		if Cfg.jumpBtn then
			floating("jump", "JUMP", "jumpBtn", UDim2.new(0, 396, 0.72, 0),
				function() flip("jumpOn") end, function() return (Cfg.jumpOn and "ON  " or "OFF  ") .. Cfg.jumpPower end, "jump")
		end
		if Cfg.targetBtn then
			floating("target", "TARGET", "targetBtn", UDim2.new(0, 140, 0.82, 0),
				function() Gear.pickTarget() end, function() return (SilentAim.picked and SilentAim.picked.Parent) and SilentAim.picked.DisplayName or "closest" end, "target")
		end
		if Cfg.cycleBtn then
			floating("cycle", "CYCLE", "cycleBtn", UDim2.new(0, 12, 0.82, 0),
				function() GunCycle.toggle() end, function() return GunCycle.on and ("ON  " .. Cfg.cycleMode) or "OFF" end, "gunCycle")
		end
		if Cfg.triggerBtn then
			floating("trigger", "TRIGGER", "triggerBtn", UDim2.new(0, 524, 0.72, 0),
				function() flip("triggerbot") end, function() return Cfg.triggerbot and "ON" or "OFF" end, "trigger")
		end
	end
	m.launch(function()   -- keep the little status text in sync with the menu dropdowns
		while m.alive do
			task.wait(0.5)
			for _, e in pairs(made) do e.st.Text = e.status() end
		end
	end)
	Gear.refresh()
	return m
end

------------------------------------------------------------------ gun cycle: swaps between your revolver / double barrel / tactical shotgun
local function buildGunCycle()
	local m = newModule("guncycle")
	Cfg.cycleOn = false; GunCycle.on = false   -- an action, never starts on
	local idx = 0
	local function list()
		local out = {}
		if Cfg.cycleRevolver then out[#out + 1] = "revolver" end
		if Cfg.cycleDouble then out[#out + 1] = "double" end
		if Cfg.cycleTactical then out[#out + 1] = "tactical" end
		return out
	end
	local function find(kw)
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), kw, 1, true) then return t end
				end
			end
		end
		return nil
	end
	function GunCycle.toggle(v, quiet)
		if v == nil then v = not GunCycle.on end
		GunCycle.on = v; Cfg.cycleOn = v
		if not quiet then toast("gun cycle " .. (v and "on" or "off"), 1.2) end
		for _, fn in ipairs(renderers) do pcall(fn) end
	end
	m.launch(function()
		while m.alive do
			local hum = myHum()
			local kws = list()
			if GunCycle.on and hum and hum.Health > 0 and #kws > 0 then
				if Cfg.cycleMode == "On empty" then   -- stays on a gun until it's empty, then moves to the next one that still has ammo
					local cur = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
					if not cur or toolEmpty(cur) then
						for _ = 1, #kws do
							idx = idx % #kws + 1
							local t = find(kws[idx])
							if t and t ~= cur and not toolEmpty(t) then pcall(function() hum:EquipTool(t) end); break end
						end
					end
					task.wait(0.08)
				else   -- fast: all of them, one after the other, until you press it again
					idx = idx % #kws + 1
					local t = find(kws[idx])
					if t then pcall(function() hum:EquipTool(t) end) end
					task.wait(math.max(Cfg.cycleSpeed, 0.03))
				end
			else
				task.wait(0.15)
			end
		end
	end)
	m.onStop = function() GunCycle.on = false; Cfg.cycleOn = false end
	return m
end

------------------------------------------------------------------ jump circle + auto jump
local function buildJumpFx()
	local m = newModule("jumpfx")
	local function ring(root, hum)
		local n = math.clamp(Cfg.jcCount, 1, 3)
		local feet = root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2 - 0.1, 0)
		local cols = { C3(Cfg.jcColor1), C3(Cfg.jcColor2), C3(Cfg.jcColor3) }
		for i = 1, n do   -- one ring per color, each a little behind the last, so several colors read as ripples
			task.delay((i - 1) * 0.08, function()
				local part = Instance.new("Part")
				part.Name = "DarkeyeJumpRing"; part.Shape = Enum.PartType.Cylinder; part.Material = Enum.Material.Neon; part.Color = cols[i]
				part.Anchored = true; part.CanCollide = false; part.CanQuery = false; part.CanTouch = false; part.CastShadow = false
				part.Size = Vector3.new(0.15, 1, 1); part.Transparency = 0.15
				part.CFrame = CFrame.new(feet) * CFrame.Angles(0, 0, math.rad(90))
				part.Parent = workspace
				local d = Cfg.jcSize * (1 - (i - 1) * 0.15)
				local tw = TweenService:Create(part, TweenInfo.new(Cfg.jcTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, d, d), Transparency = 1 })
				tw:Play()
				tw.Completed:Once(function() part:Destroy() end)
			end)
		end
	end
	local conn
	local function bind(char)
		if conn then conn:Disconnect() end
		local hum = char:WaitForChild("Humanoid", 5)
		if not hum then return end
		conn = hum.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Jumping and Cfg.jumpCircle then
				local root = myRoot()
				if root then pcall(ring, root, hum) end
			end
		end)
	end
	if LP.Character then task.spawn(bind, LP.Character) end
	m.track(LP.CharacterAdded:Connect(function(c) task.spawn(bind, c) end))
	local last = 0
	m.launch(function()   -- auto jump: jumps again once you're on the ground and the cooldown has passed
		while m.alive do
			task.wait(0.05)
			if Cfg.autoJump then
				local hum = myHum()
				if hum and hum.Health > 0 and hum.FloorMaterial ~= Enum.Material.Air and tick() - last >= Cfg.autoJumpCd and not UIS:GetFocusedTextBox() then
					last = tick()
					pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
				end
			end
		end
	end)
	m.onStop = function() if conn then conn:Disconnect() end end
	return m
end

------------------------------------------------------------------ defense: anti fling + anti void
local function buildDefense()
	local m = newModule("defense")
	local lastSafe, lastSafeT, lastPos, lastVoidToast = nil, 0, nil, 0
	local touched = setmetatable({}, { __mode = "k" })
	local function ownMove()   -- anything of mine that moves me on purpose: never fight it
		return Cfg.orbit or Cfg.fly or Cfg.spin or Cfg.rageOn or Cfg.voidHide or Cfg.autoStompOn or Cfg.stickUserId ~= nil or Cfg.orbitUserId ~= nil
	end
	local function restoreCollide()
		for part in pairs(touched) do pcall(function() part.CanCollide = true end) end
		touched = setmetatable({}, { __mode = "k" })
	end
	m.track(RunService.Stepped:Connect(function()   -- other players stop being solid to you, so nobody can bump you into a fling
		if not (Cfg.antiFling and Cfg.afCollide) then
			if next(touched) then restoreCollide() end
			return
		end
		for _, pl in ipairs(Players:GetPlayers()) do
			local c = pl ~= LP and pl.Character
			if c then
				for _, d in ipairs(c:GetChildren()) do
					if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false; touched[d] = true end
				end
			end
		end
	end))
	m.track(LP.CharacterAdded:Connect(function() lastSafe, lastPos = nil, nil end))
	m.track(RunService.Heartbeat:Connect(function()
		local root, hum = myRoot(), myHum()
		if not root or not hum or hum.Health <= 0 then lastPos = nil; return end
		local now = tick()
		-- anti void
		if Cfg.antiVoid then
			local dh = workspace.FallenPartsDestroyHeight
			local y = root.Position.Y
			if hum.FloorMaterial ~= Enum.Material.Air and y > dh + 200 and not Cfg.voidHide then
				if now - lastSafeT > 0.3 then lastSafe = root.CFrame + Vector3.new(0, 2.5, 0); lastSafeT = now end
			end
			if lastSafe and not Cfg.voidHide and y < dh + Cfg.avMargin then   -- under the map: straight back to the last place you stood on
				root.CFrame = lastSafe
				root.AssemblyLinearVelocity = Vector3.zero; root.AssemblyAngularVelocity = Vector3.zero
				if now - lastVoidToast > 2 then lastVoidToast = now; toast("anti void: sent you back", 1.5) end
			end
		end
		-- anti fling: only reacts to speeds no feature of mine can make, and never while one of my own movers is running
		if Cfg.antiFling and Cfg.afSnap and not ownMove() then
			local ceil = Cfg.afVel
			if Cfg.speedOn then ceil = math.max(ceil, Cfg.walkSpeed * 3) end
			if Cfg.jumpOn then ceil = math.max(ceil, Cfg.jumpPower * 3) end
			local v = root.AssemblyLinearVelocity
			if v.Magnitude > ceil then
				root.AssemblyLinearVelocity = Vector3.new(0, math.clamp(v.Y, -80, 80), 0)
				root.AssemblyAngularVelocity = Vector3.zero
				if lastPos and (root.Position - lastPos).Magnitude > 40 then root.CFrame = CFrame.new(lastPos) * root.CFrame.Rotation end
			else
				if root.AssemblyAngularVelocity.Magnitude > 60 then root.AssemblyAngularVelocity = Vector3.zero end
				lastPos = root.Position
			end
		else
			lastPos = root.Position
		end
	end))
	m.onStop = restoreCollide
	return m
end

------------------------------------------------------------------ shop: finds Fullarmor / stim in the whole game, teleports to one nobody is near
local Shop = { busy = false, cancel = false }

local function buildShop()
	local m = newModule("shop")
	local GREEN, RED, AMBER = Color3.fromRGB(110, 255, 150), Color3.fromRGB(255, 110, 110), Color3.fromRGB(255, 200, 70)

	local function candidates(kind)
		local function scan(words)
			local out, seen = {}, {}
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ClickDetector") then
					local node, found = d.Parent, false
					for _ = 1, 4 do
						if not node or node == workspace then break end
						local n = string.lower(node.Name)
						for _, w in ipairs(words) do
							if string.find(n, w, 1, true) then found = true end
						end
						if found then break end
						node = node.Parent
					end
					if found and node and not seen[node] then
						seen[node] = true
						out[#out + 1] = { cd = d, node = node }
					end
				end
			end
			return out
		end
		local out
		if kind == "armor" then
			out = scan({ "fullarmor", "full armor" })
			if #out == 0 then out = scan({ "armor" }) end
		elseif kind == "mask" then
			out = scan({ Cfg.maskName ~= "" and string.lower(Cfg.maskName) or "mask" })
		elseif kind == "food" then
			out = scan(Cfg.foodName ~= "" and { string.lower(Cfg.foodName) } or { "food", "burger", "pizza", "taco", "chicken", "donut", "cookie", "popcorn", "sandwich", "apple" })
		else
			out = scan({ "stim" })
		end
		return out
	end
	function Shop.describe(kind)
		local c = candidates(kind)
		return #c .. " found"
	end

	local function standPart(node)
		if node:IsA("BasePart") then return node end
		return node:FindFirstChild("Head") or node:FindFirstChildWhichIsA("BasePart", true)
	end
	local function fireClick(cd)
		if fireclickdetector then pcall(fireclickdetector, cd); return true end
		return false
	end
	local function armorVal()
		local c = LP.Character
		local be = c and c:FindFirstChild("BodyEffects")
		local a = be and be:FindFirstChild("Armor")
		return a and a.Value
	end
	local function stimCount()
		local n = 0
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and t.Name:lower():find("stim", 1, true) then n = n + 1 end
				end
			end
		end
		return n
	end
	local function snap(kind) return (kind == "armor") and armorVal() or stimCount() end
	local function countNear(pos, studs)
		local n = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and aliveP(p) then
				local r = p.Character:FindFirstChild("HumanoidRootPart")
				if r and (r.Position - pos).Magnitude <= studs then n = n + 1 end
			end
		end
		return n
	end

	function Shop.buy(kinds)
		if Shop.busy then toast("already buying...", 1.5); return end
		Shop.busy = true; Shop.cancel = false
		m.launch(function()
			local items = {}
			for _, kind in ipairs(kinds) do
				local cands = candidates(kind)
				if #cands == 0 then
					toast("no " .. kind .. " found in this game (check the name in dex)", 3, RED)
				else
					items[#items + 1] = { kind = kind, cands = cands }
				end
			end
			if #items == 0 then Shop.busy = false; return end

			-- go through every copy until one has nobody near it (waits if all of them do)
			local chosen = {}
			for _, it in ipairs(items) do
				local pickC, pickSp
				while m.alive do
					if Shop.cancel then
						Shop.cancel = false; toast("buy cancelled", 1.5)
						Shop.busy = false
						return
					end
					for _, c in ipairs(it.cands) do
						local sp = c.node.Parent and standPart(c.node)
						if sp and countNear(sp.Position, Cfg.buyStuds) == 0 then pickC, pickSp = c, sp; break end
					end
					if pickC then break end
					toast("every " .. it.kind .. " has a player within " .. Cfg.buyStuds .. " studs - waiting", 1.2, AMBER)
					task.wait(1)
				end
				if not pickC then Shop.busy = false; return end
				chosen[#chosen + 1] = { kind = it.kind, cd = pickC.cd, sp = pickSp }
			end

			if Cfg.buyAsk and not popup("Shop is clear. Do you still want to proceed?", "Yes", "No") then
				Shop.busy = false
				return
			end
			local root = myRoot()
			if not root then Shop.busy = false; return end
			local saved = root.CFrame
			for _, c in ipairs(chosen) do
				root = myRoot()
				if root and c.sp then
					root.CFrame = CFrame.new(c.sp.Position + Vector3.new(0, 3, 0))
					task.wait(0.25)
					fireClick(c.cd)
					task.wait(0.5)
					toast("bought " .. c.kind, 1.6, GREEN)
				end
			end
			root = myRoot()
			if root then
				if Cfg.buyAsk then
					if popup("Go back to your last position?", "Yes", "No") then root.CFrame = saved end
				else
					root.CFrame = saved
				end
			end
			Shop.busy = false
		end)
	end

	function Shop.useStim()   -- equips a stim you already own, uses it, then puts your gun back
		local char, bp, hum = LP.Character, LP:FindFirstChild("Backpack"), myHum()
		if not hum then return false end
		local tool
		for _, holder in ipairs({ char, bp }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), "stim", 1, true) then tool = t; break end
				end
			end
			if tool then break end
		end
		if not tool then return false end
		local prev = char and char:FindFirstChildOfClass("Tool")
		if prev == tool then prev = nil end
		pcall(function() hum:EquipTool(tool) end)
		task.wait(0.15)
		pcall(function() tool:Activate() end)
		task.wait(0.35)
		if prev and bp and prev.Parent == bp then pcall(function() hum:EquipTool(prev) end) end
		return true
	end
	-- masks: auto buy when you own none, auto equip (and use) it once per life
	local function maskWord() return Cfg.maskName ~= "" and string.lower(Cfg.maskName) or "mask" end
	local function findMask()
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), maskWord(), 1, true) then return t end
				end
			end
		end
		return nil
	end
	function Shop.equipMask()
		local hum, tool = myHum(), findMask()
		if not hum or not tool then return false end
		local char, bp = LP.Character, LP:FindFirstChild("Backpack")
		local prev = char and char:FindFirstChildOfClass("Tool")
		if prev == tool then prev = nil end
		pcall(function() hum:EquipTool(tool) end)
		task.wait(0.2)
		pcall(function() tool:Activate() end)
		task.wait(0.35)
		if prev and bp and prev.Parent == bp then pcall(function() hum:EquipTool(prev) end) end
		return true
	end
	local maskLife = { buy = nil, equip = nil }
	m.launch(function()
		while m.alive do
			task.wait(1)
			local c, h = LP.Character, myHum()
			if c and h and h.Health > 0 then
				if Cfg.autoMaskEquip and maskLife.equip ~= c and findMask() then
					maskLife.equip = c
					task.wait(1)
					Shop.equipMask()
				end
				if Cfg.autoMaskBuy and not findMask() and not Shop.busy and maskLife.buy ~= c then
					maskLife.buy = c
					Shop.buy({ "mask" })
				end
			end
		end
	end)
	-- food: auto buy when you own none, auto eat until your health (or armor) reaches the number you set
	local FOOD_WORDS = { "food", "burger", "pizza", "taco", "chicken", "donut", "cookie", "popcorn", "sandwich", "apple" }
	local function isFood(name)
		name = string.lower(name)
		if Cfg.foodName ~= "" then return string.find(name, string.lower(Cfg.foodName), 1, true) ~= nil end
		for _, w in ipairs(FOOD_WORDS) do if string.find(name, w, 1, true) then return true end end
		return false
	end
	local function findFood()
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and isFood(t.Name) then return t end
				end
			end
		end
		return nil
	end
	local function eatStat()
		if Cfg.eatStat == "Armor" then return armorVal() end
		local h = myHum()
		return h and (h.Health / math.max(h.MaxHealth, 1) * 100) or nil
	end
	local eating = false
	function Shop.eat()   -- eats one food after another until the stat reaches "Eat until", then gives your gun back
		if eating then return end
		eating = true
		task.spawn(function()
			local char, bp = LP.Character, LP:FindFirstChild("Backpack")
			local prev = char and char:FindFirstChildOfClass("Tool")
			local guard = 0
			while m.alive and guard < 80 do
				guard = guard + 1
				local hum, s = myHum(), eatStat()
				if not hum or hum.Health <= 0 or not s or s >= Cfg.eatTo then break end
				local t = findFood()
				if not t then break end
				if t.Parent ~= LP.Character then pcall(function() hum:EquipTool(t) end); task.wait(0.15) end
				pcall(function() t:Activate() end)
				task.wait(0.45)
			end
			local hum = myHum()
			if hum and prev and prev.Parent == bp then pcall(function() hum:EquipTool(prev) end) end
			eating = false
		end)
	end
	local foodLife = { buy = nil }
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			local c, h = LP.Character, myHum()
			if c and h and h.Health > 0 then
				if Cfg.autoEat and not eating then
					local s = eatStat()
					if s and s < Cfg.eatBelow and findFood() then Shop.eat() end
				end
				if Cfg.autoFoodBuy and not Shop.busy and foodLife.buy ~= c and not findFood() then
					foodLife.buy = c
					Shop.buy({ "food" })
				end
			end
		end
	end)
	-- instant auto armor / stim / use stim: reacts the frame the value drops, skips if you already have enough, checks it really arrived
	local lastAuto = { armor = 0, stim = 0, use = 0 }
	local tries = { armor = 0, stim = 0 }
	local function haveStim()
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and string.find(string.lower(t.Name), "stim", 1, true) then return true end
				end
			end
		end
		return false
	end
	m.track(RunService.Heartbeat:Connect(function()
		local now = tick()
		local h = myHum()
		if Cfg.autoUseStim and h and h.Health > 0 and (h.Health / math.max(h.MaxHealth, 1) * 100) < Cfg.useStimBelow and now - lastAuto.use > 2.5 and not isRagdolled(LP) then
			lastAuto.use = now
			task.spawn(Shop.useStim)
		end
		if Shop.busy then return end
		if Cfg.autoArmor then
			local a2 = armorVal()
			if a2 ~= nil and a2 < Cfg.armorBelow and now - lastAuto.armor > 1.5 then
				lastAuto.armor = now
				task.spawn(function()
					local before = a2
					toast("auto armor: buying (armor " .. math.floor(a2) .. ")", 2, AMBER)
					Shop.buy({ "armor" })
					while Shop.busy do task.wait(0.1) end
					task.wait(0.4)
					local after = armorVal()
					if after ~= nil and after <= before then
						tries.armor = tries.armor + 1
						if tries.armor < 3 then lastAuto.armor = 0 else tries.armor = 0; toast("armor didn't arrive", 3, RED) end
					else
						tries.armor = 0
						toast("armor bought", 2, GREEN)
					end
				end)
			end
		end
		if Cfg.autoStim and h and h.Health > 0 and (h.Health / math.max(h.MaxHealth, 1) * 100) < Cfg.stimBelow and not haveStim() and now - lastAuto.stim > 1.5 then
			lastAuto.stim = now
			task.spawn(function()
				toast("auto stim: buying", 2, AMBER)
				Shop.buy({ "stim" })
				while Shop.busy do task.wait(0.1) end
				task.wait(0.4)
				if haveStim() then
					tries.stim = 0
					toast("stim bought", 2, GREEN)
				else
					tries.stim = tries.stim + 1
					if tries.stim < 3 then lastAuto.stim = 0 else tries.stim = 0; toast("stim didn't arrive", 3, RED) end
				end
			end)
		end
	end))
	return m
end

------------------------------------------------------------------ shots fallback (only when the namecall hook is unavailable)
local function buildShots()
	local m = newModule("shots")
	local function hookTool(tool)
		if not tool:IsA("Tool") then return end
		m.track(tool.Activated:Connect(function()
			local handle = tool:FindFirstChild("Handle")
			local info = { t = tick(), muzzle = handle and handle.Position or nil, points = {}, melee = string.find(string.lower(tool.Name), "knife", 1, true) ~= nil }
			local cam = CAM()
			if cam then
				local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
				local bestD
				for _, pl in ipairs(Players:GetPlayers()) do
					local r = pl ~= LP and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					if r then
						local sp, on = cam:WorldToViewportPoint(r.Position)
						if on then
							local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
							if d < 160 and (not bestD or d < bestD) then bestD = d; info.aim = pl end
						end
					end
				end
				local ray = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { LP.Character }
				local res = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
				info.points[1] = res and res.Position or (ray.Origin + ray.Direction * 600)
			end
			Shots.fire(info)
		end))
	end
	local function hookChar(c)
		for _, t in ipairs(c:GetChildren()) do hookTool(t) end
		m.track(c.ChildAdded:Connect(hookTool))
	end
	if LP.Character then hookChar(LP.Character) end
	m.track(LP.CharacterAdded:Connect(hookChar))
	return m
end

local function sid(s)
	s = tostring(s or "")
	if s == "" then return nil end
	if s:find("rbxassetid", 1, true) or s:find("rbxasset://", 1, true) or s:find("http", 1, true) then return s end
	local digits = s:match("%d+")
	return digits and ("rbxassetid://" .. digits) or nil
end


------------------------------------------------------------------ hit effects (every effect has real logic)
local HIT_SOUND_NAMES = { "Off", "Kaiden", "Bubble", "Lazer", "Pick", "Pop", "Rust", "Sans", "Fart", "Big", "Vine", "UwU", "Bruh", "Skeet", "Neverlose", "Fatality", "Bonk", "Minecraft", "Gamesense", "RIFK7", "Bamboo", "Crowbar", "Weeb", "Beep", "Bambi", "Stone", "Old Fatality", "Click", "Ding", "Snow", "Laser", "Mario", "Steve", "Call of Duty", "Bat", "TF2 Critical", "Saber", "Baimware", "Osu", "TF2", "Slime", "Among Us", "One", "Custom" }
Hits.SOUNDS = {
	["Bubble"] = "rbxassetid://6534947588",
	["Lazer"] = "rbxassetid://130791043",
	["Pick"] = "rbxassetid://1347140027",
	["Pop"] = "rbxassetid://198598793",
	["Rust"] = "rbxassetid://1255040462",
	["Sans"] = "rbxassetid://3188795283",
	["Fart"] = "rbxassetid://130833677",
	["Big"] = "rbxassetid://5332005053",
	["Vine"] = "rbxassetid://5332680810",
	["UwU"] = "rbxassetid://8679659744",
	["Bruh"] = "rbxassetid://4578740568",
	["Skeet"] = "rbxassetid://5633695679",
	["Neverlose"] = "rbxassetid://6534948092",
	["Fatality"] = "rbxassetid://6534947869",
	["Bonk"] = "rbxassetid://5766898159",
	["Minecraft"] = "rbxassetid://5869422451",
	["Gamesense"] = "rbxassetid://4817809188",
	["RIFK7"] = "rbxassetid://9102080552",
	["Bamboo"] = "rbxassetid://3769434519",
	["Crowbar"] = "rbxassetid://546410481",
	["Weeb"] = "rbxassetid://6442965016",
	["Beep"] = "rbxassetid://8177256015",
	["Bambi"] = "rbxassetid://8437203821",
	["Stone"] = "rbxassetid://3581383408",
	["Old Fatality"] = "rbxassetid://6607142036",
	["Click"] = "rbxassetid://8053704437",
	["Ding"] = "rbxassetid://7149516994",
	["Snow"] = "rbxassetid://6455527632",
	["Laser"] = "rbxassetid://7837461331",
	["Mario"] = "rbxassetid://2815207981",
	["Steve"] = "rbxassetid://4965083997",
	["Call of Duty"] = "rbxassetid://5952120301",
	["Bat"] = "rbxassetid://3333907347",
	["TF2 Critical"] = "rbxassetid://296102734",
	["Saber"] = "rbxassetid://8415678813",
	["Baimware"] = "rbxassetid://3124331820",
	["Osu"] = "rbxassetid://7149255551",
	["TF2"] = "rbxassetid://2868331684",
	["Slime"] = "rbxassetid://6916371803",
	["Among Us"] = "rbxassetid://5700183626",
	["One"] = "rbxassetid://7380502345",
}
-- (the Hits table is declared near the top)

local function buildHits()
	local m = newModule("hits")
	local fx = Instance.new("Folder")
	fx.Name = "DarkeyeFX"; fx.Parent = workspace
	local g = m.gui("DarkeyeHits", 600)

	local function mkPart(cf, size, col, transp, shape)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Locked = true
		p.CastShadow = false; p.Material = Enum.Material.Neon; p.Color = col; p.Transparency = transp or 0
		if shape then p.Shape = shape end
		p.Size = size; p.CFrame = cf; p.Parent = fx
		return p
	end
	local function life(inst, t) task.delay(t, function() pcall(function() inst:Destroy() end) end) end

	-- on-screen pieces
	-- hit feed: one card per player, rapid hits stack into "-54 x3", with their health bar underneath
	local feedList = Instance.new("Frame")
	feedList.BackgroundTransparency = 1; feedList.Size = UDim2.fromOffset(220, 0); feedList.AutomaticSize = Enum.AutomaticSize.Y; feedList.Parent = g
	local feedLayout = Instance.new("UIListLayout")
	feedLayout.SortOrder = Enum.SortOrder.LayoutOrder; feedLayout.Padding = UDim.new(0, 3); feedLayout.Parent = feedList
	local function placeFeed()
		local pp = tostring(Cfg.hitLogPos)
		local right, center, top = pp:find("Right", 1, true) ~= nil, pp:find("Center", 1, true) ~= nil, pp:find("Top", 1, true) ~= nil
		local ax = center and 0.5 or (right and 1 or 0)
		feedList.AnchorPoint = Vector2.new(ax, top and 0 or 1)
		feedList.Position = UDim2.new(ax, center and 0 or (right and -10 or 10), top and 0 or 1, top and 58 or -90)
		feedLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
		feedLayout.HorizontalAlignment = center and Enum.HorizontalAlignment.Center or (right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left)
	end
	placeFeed()
	local feedLast, feedN = nil, 0
	local function feedFade(e)
		e.token = e.token + 1
		local my = e.token
		task.delay(3.2, function()
			if e.token ~= my or not e.card.Parent then return end
			pcall(function()
				tw(e.card, 0.4, { BackgroundTransparency = 1 }); tw(e.cs, 0.4, { Transparency = 1 })
				for _, d in ipairs({ e.dmgL, e.nameL, e.cntL, e.hpL }) do tw(d, 0.4, { TextTransparency = 1 }) end
				tw(e.fill, 0.4, { BackgroundTransparency = 1 }); tw(e.bar, 0.4, { BackgroundTransparency = 1 })
			end)
			task.delay(0.45, function() pcall(function() e.card:Destroy() end) end)
		end)
	end
	local function addLog(name, dmg, hp, maxhp)
		if not feedList.Parent then return end
		placeFeed()
		local now = tick()
		local frac = math.clamp(hp / math.max(maxhp, 1), 0, 1)
		local hpCol = Color3.fromHSV(frac * 0.33, 0.85, 0.95)
		if feedLast and feedLast.name == name and now - feedLast.t < 1.4 and feedLast.card.Parent then
			feedLast.total = feedLast.total + dmg; feedLast.count = feedLast.count + 1; feedLast.t = now
			feedLast.dmgL.Text = "-" .. feedLast.total; feedLast.cntL.Text = "x" .. feedLast.count
			feedLast.hpL.Text = hp .. " hp"; feedLast.fill.Size = UDim2.new(frac, 0, 1, 0); feedLast.fill.BackgroundColor3 = hpCol
			feedFade(feedLast)
			return
		end
		local cards = {}
		for _, c in ipairs(feedList:GetChildren()) do if c:IsA("Frame") then cards[#cards + 1] = c end end
		if #cards >= 5 then table.sort(cards, function(x, y) return x.LayoutOrder < y.LayoutOrder end); cards[1]:Destroy() end
		feedN = feedN + 1
		local col = dmg >= 40 and Color3.fromRGB(255, 90, 90) or (dmg >= 20 and Color3.fromRGB(255, 170, 80) or Color3.fromRGB(255, 220, 120))
		local card = Instance.new("Frame")
		card.Size = UDim2.fromOffset(212, 30); card.BackgroundColor3 = Color3.fromRGB(14, 14, 21); card.BackgroundTransparency = 0.1
		card.BorderSizePixel = 0; card.LayoutOrder = feedN; card.Parent = feedList
		local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = card
		local cs = stroke(card, col, 1, 0.65)
		local dmgL = label(card, { Text = "-" .. dmg, Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(9, 2), Size = UDim2.fromOffset(52, 22) })
		local nameL = label(card, { Text = name, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.fromRGB(225, 225, 240), TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(60, 2), Size = UDim2.fromOffset(92, 22) })
		local cntL = label(card, { Text = "", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.fromRGB(150, 150, 175), TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromOffset(120, 2), Size = UDim2.fromOffset(34, 22) })
		local hpL = label(card, { Text = hp .. " hp", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = hpCol, TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromOffset(150, 2), Size = UDim2.fromOffset(54, 22) })
		local bar = Instance.new("Frame")
		bar.Position = UDim2.fromOffset(9, 25); bar.Size = UDim2.fromOffset(194, 2); bar.BackgroundColor3 = Color3.fromRGB(34, 34, 48); bar.BorderSizePixel = 0; bar.Parent = card
		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(frac, 0, 1, 0); fill.BackgroundColor3 = hpCol; fill.BorderSizePixel = 0; fill.Parent = bar
		local e = { name = name, total = dmg, count = 1, t = now, card = card, cs = cs, dmgL = dmgL, nameL = nameL, cntL = cntL, hpL = hpL, fill = fill, bar = bar, token = 0 }
		feedLast = e
		feedFade(e)
	end

	local notifL = label(g, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(300, 18),
		TextSize = 14, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.3, Visible = false })
	local notifStamp = 0
	local function notify(text, col)
		notifL.Text = text; notifL.TextColor3 = col; notifL.Visible = true
		notifStamp = notifStamp + 1
		local my = notifStamp
		task.delay(Cfg.hitNotifTime, function() if my == notifStamp then notifL.Visible = false end end)
	end

	local flashF = Instance.new("Frame")
	flashF.Size = UDim2.fromScale(1, 1); flashF.BackgroundTransparency = 1; flashF.BorderSizePixel = 0; flashF.Parent = g
	local function doFlash()
		flashF.BackgroundColor3 = C3(Cfg.flashColor); flashF.BackgroundTransparency = 0.8
		tw(flashF, 0.28, { BackgroundTransparency = 1 })
	end

	local function showMarker()   -- four little ticks around the crosshair that pop outward and fade
		local sz = Cfg.hmSize
		local col = C3(Cfg.hmColor)
		for i = 1, 4 do
			local sx, sy = (i % 2 == 1) and -1 or 1, (i <= 2) and -1 or 1
			local b = Instance.new("Frame")
			b.AnchorPoint = Vector2.new(0.5, 0.5); b.BorderSizePixel = 0; b.BackgroundColor3 = col; b.ZIndex = 20
			b.Size = UDim2.fromOffset(sz * 0.9, 3)
			b.Position = UDim2.new(0.5, sx * sz * 0.55, 0.5, sy * sz * 0.55)
			b.Rotation = (sx * sy == 1) and 45 or -45
			b.Parent = g
			tw(b, 0.3, { BackgroundTransparency = 1, Position = UDim2.new(0.5, sx * sz * 0.95, 0.5, sy * sz * 0.95) })
			life(b, 0.35)
		end
	end

	-- sounds
	local function playHitSound()
		local id
		if Cfg.hitSound == "Custom" then
			id = sid(Cfg.hitCustomId)
		elseif Cfg.hitSound == "Kaiden" then
			id = urlAsset("https://files.catbox.moe/6jl79n.mp3", "DarkeyeKaiden.mp3")
			if not id then return end
		else
			id = Hits.SOUNDS[Cfg.hitSound]
		end
		if not id then return end
		local s = Instance.new("Sound")
		s.SoundId = id; s.Volume = (Cfg.hitSound == "Kaiden") and math.min(Cfg.hitVol * 2.2, 10) or Cfg.hitVol; s.Parent = SoundService
		pcall(function() s:Play() end)
		life(s, 3)
	end

	-- tracer: a line on your screen from your gun to where you hit (stays visible at any distance)
	local function drawBeam(a, b, col, thick, dur, cross)
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5); line.BorderSizePixel = 0; line.BackgroundColor3 = col; line.ZIndex = 15; line.Parent = g
		local x1, x2
		if cross then
			x1, x2 = Instance.new("Frame"), Instance.new("Frame")
			for _, x in ipairs({ x1, x2 }) do
				x.AnchorPoint = Vector2.new(0.5, 0.5); x.BorderSizePixel = 0; x.BackgroundColor3 = col; x.ZIndex = 15; x.Size = UDim2.fromOffset(14, 2); x.Parent = g
			end
			x1.Rotation = 45; x2.Rotation = -45
		end
		local t0 = tick()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local age = tick() - t0
			if age >= dur or not line.Parent then
				conn:Disconnect()
				pcall(function() line:Destroy() end)
				if x1 then pcall(function() x1:Destroy(); x2:Destroy() end) end
				return
			end
			local cam = CAM()
			local pa, pb = cam:WorldToViewportPoint(a), cam:WorldToViewportPoint(b)
			local fade = math.clamp((age / dur) ^ 2, 0, 1)
			if pa.Z > 0 and pb.Z > 0 then
				line.Visible = true
				setLine(line, pa.X, pa.Y, pb.X, pb.Y, math.max(thick, 1.5))
				line.BackgroundTransparency = fade
			else
				line.Visible = false
			end
			if x1 then
				x1.Visible = pb.Z > 0; x2.Visible = pb.Z > 0
				x1.Position = UDim2.fromOffset(pb.X, pb.Y); x2.Position = UDim2.fromOffset(pb.X, pb.Y)
				x1.BackgroundTransparency = fade; x2.BackgroundTransparency = fade
			end
		end)
		m.track(conn)
	end

	local function dmgNumber(pos, dmg)
		local sc = Cfg.dmgScatter
		local anchor = mkPart(CFrame.new(pos + Vector3.new((math.random() - 0.5) * sc * 2, 1.5, (math.random() - 0.5) * sc * 2)),
			Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1), 1)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(110 * Cfg.dmgScale, 34 * Cfg.dmgScale); bb.AlwaysOnTop = true
		bb.Adornee = anchor; bb.Parent = anchor
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.GothamBlack
		t.TextScaled = true; t.Text = "-" .. math.floor(dmg + 0.5); t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeColor3 = Color3.new(0, 0, 0); t.TextStrokeTransparency = Cfg.dmgOutline and 0.1 or 1; t.Parent = bb
		local gr = Instance.new("UIGradient")
		gr.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C3(Cfg.dmgColHigh)),
			ColorSequenceKeypoint.new(0.5, C3(Cfg.dmgColMid)),
			ColorSequenceKeypoint.new(1, C3(Cfg.dmgColLow)),
		})
		gr.Rotation = (Cfg.dmgFlow == "Vertical") and 90 or 0
		gr.Parent = t
		tw(bb, Cfg.dmgDur, { StudsOffsetWorldSpace = Vector3.new(0, Cfg.dmgFloat, 0) }, Enum.EasingStyle.Quad)
		tw(t, Cfg.dmgDur, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		life(anchor, Cfg.dmgDur + 0.15)
	end

	local function burst(pos, col, count, size, dur)
		local a = mkPart(CFrame.new(pos), Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1), 1)
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(col); e.Size = NumberSequence.new(0.35 * size, 0)
		e.Lifetime = NumberRange.new(dur * 0.6, dur); e.Speed = NumberRange.new(8, 20)
		e.SpreadAngle = Vector2.new(360, 360); e.Rate = 0; e.LightEmission = 1; e.Drag = 3
		e.Transparency = NumberSequence.new(0, 1); e.Parent = a
		e:Emit(count)
		life(a, dur + 0.5)
	end

	local function worldFx(pos)
		local col, sc, sp = C3(Cfg.wfxColor), Cfg.wfxScale, math.max(Cfg.wfxSpeed, 0.1)
		local style = Cfg.wfxStyle
		if style == "Ring" then
			local r = mkPart(CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.15, 0.5, 0.5), col, 0.1, Enum.PartType.Cylinder)
			tw(r, 0.5 / sp, { Size = Vector3.new(0.15, 9 * sc, 9 * sc), Transparency = 1 })
			life(r, 0.7 / sp)
		elseif style == "Burst" then
			burst(pos, col, math.floor(30 * sc), 1.2 * sc, 0.8 / sp)
		else
			local s = mkPart(CFrame.new(pos), Vector3.new(0.4, 0.4, 0.4), Color3.new(0, 0, 0), 0, Enum.PartType.Ball)
			s.Material = Enum.Material.SmoothPlastic
			tw(s, 0.25 / sp, { Size = Vector3.new(3.2 * sc, 3.2 * sc, 3.2 * sc) })
			local ring = mkPart(CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.12, 1, 1), col, 0.1, Enum.PartType.Cylinder)
			tw(ring, 0.6 / sp, { Size = Vector3.new(0.12, 8 * sc, 8 * sc), Transparency = 1 })
			task.delay(0.35 / sp, function()
				pcall(function() tw(s, 0.3 / sp, { Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }) end)
			end)
			life(s, 1.2 / sp); life(ring, 0.8 / sp)
		end
	end

	local function originPoint(info)
		if info and info.muzzle then return info.muzzle end
		local r = myRoot()
		if r then return r.Position + Vector3.new(0, 1.5, 0) end
		local cam = CAM()
		return cam and cam.CFrame.Position or Vector3.new()
	end

	local ghosts = setmetatable({}, { __mode = "k" })
	local BONES15 = { { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" }, { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
		{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" }, { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" },
		{ "LeftLowerLeg", "LeftFoot" }, { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" } }
	local BONES6 = { { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" } }
	local function ghostStick(p)   -- fallback: thin stick-figure copy: every hit leaves a thin stick-figure copy of them where they were standing, and they pile up
		local ch = p.Character
		if not ch then return end
		local function pos(n) local d = ch:FindFirstChild(n); return (d and d:IsA("BasePart")) and d.Position or nil end
		local bones = ch:FindFirstChild("UpperTorso") and BONES15 or BONES6
		local folder = Instance.new("Folder"); folder.Name = "DarkeyeGhost"
		local col = C3(Cfg.hitGhostColor)
		local function mk(a, b)
			local part = Instance.new("Part")
			part.Anchored = true; part.CanCollide = false; part.CanQuery = false; part.CanTouch = false; part.CastShadow = false
			part.Material = Enum.Material.Neon; part.Color = col; part.Transparency = Cfg.hitGhostAlpha
			if b then
				local d = (b - a).Magnitude
				if d < 0.05 then part:Destroy(); return end
				part.Size = Vector3.new(0.14, 0.14, d); part.CFrame = CFrame.lookAt((a + b) / 2, b)
			else
				part.Shape = Enum.PartType.Ball; part.Size = Vector3.new(1.1, 1.1, 1.1); part.Position = a
			end
			part.Parent = folder
		end
		for _, bn in ipairs(bones) do
			local a, b = pos(bn[1]), pos(bn[2])
			if a and b then mk(a, b) end
		end
		local hp = pos("Head")
		if hp then mk(hp, nil) end
		folder.Parent = workspace
		ghosts[p] = ghosts[p] or {}
		table.insert(ghosts[p], folder)
		while #ghosts[p] > 40 do local old = table.remove(ghosts[p], 1); pcall(function() old:Destroy() end) end
		task.delay(Cfg.hitGhostTime, function()
			if not folder.Parent then return end
			for _, d in ipairs(folder:GetChildren()) do TweenService:Create(d, TweenInfo.new(0.4), { Transparency = 1 }):Play() end
			task.wait(0.45)
			pcall(function() folder:Destroy() end)
		end)
	end

	local function ghost(p)   -- every hit leaves a copy of their REAL body (their actual character model) where they stood, tinted, fading out
		local ch = p.Character
		if not ch then return end
		local oldA = ch.Archivable; ch.Archivable = true
		local okC, cl = pcall(function() return ch:Clone() end)
		ch.Archivable = oldA
		if not okC or not cl then return ghostStick(p) end
		cl.Name = "DarkeyeGhost"
		local col = C3(Cfg.hitGhostColor)
		local parts = {}
		for _, d in ipairs(cl:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false; d.CastShadow = false; d.Massless = true
				if d.Name == "HumanoidRootPart" then
					d.Transparency = 1
				else
					d.Material = Enum.Material.ForceField; d.Color = col; d.Transparency = math.clamp(Cfg.hitGhostAlpha, 0, 0.95)
					parts[#parts + 1] = d
				end
			elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") or d:IsA("Humanoid") or d:IsA("BaseScript") or d:IsA("Sound")
				or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Highlight") or d:IsA("ForceField") or d:IsA("Animator") then
				pcall(function() d:Destroy() end)
			end
		end
		if #parts == 0 then pcall(function() cl:Destroy() end); return ghostStick(p) end
		cl.Parent = workspace
		ghosts[p] = ghosts[p] or {}
		table.insert(ghosts[p], cl)
		while #ghosts[p] > 14 do local old = table.remove(ghosts[p], 1); pcall(function() old:Destroy() end) end
		task.delay(Cfg.hitGhostTime, function()
			if not cl.Parent then return end
			for _, d in ipairs(parts) do pcall(function() TweenService:Create(d, TweenInfo.new(0.4), { Transparency = 1 }):Play() end) end
			task.wait(0.45)
			pcall(function() cl:Destroy() end)
		end)
	end

	local function onHit(p, hum, dmg, pos)
		local info = Shots.last
		if Cfg.hitGhost then pcall(ghost, p) end
		local name = p.DisplayName
		local hp = math.max(math.floor(hum.Health + 0.5), 0)
		if Cfg.hitSound ~= "Off" then playHitSound() end
		if Cfg.hitLogs then
			addLog(name, math.floor(dmg + 0.5), hp, hum.MaxHealth)
		end
		if Cfg.hitNotif then notify("Hit " .. name .. "  -" .. math.floor(dmg + 0.5), Color3.fromRGB(255, 255, 255)) end
		if Cfg.hitParticles then burst(pos, C3(Cfg.hitPartColor), Cfg.hitPartCount, Cfg.hitPartSize, Cfg.hitPartDur) end
		if Cfg.screenFlash then doFlash() end
		if Cfg.dmgNums then dmgNumber(pos, dmg) end
		if Cfg.hitTracers then
			local col = Cfg.hitTracerRainbow and Color3.fromHSV((tick() * 0.5) % 1, 1, 1) or C3(Cfg.hitTracerColor)
			drawBeam(originPoint(info), pos, col, Cfg.hitTracerThick, Cfg.hitTracerDur, Cfg.hitTracerStyle == "Line+Cross")
		end
		if Cfg.hitmarker then showMarker() end
		if Cfg.worldFx then worldFx(pos) end
	end

	-- did my last shot cause this damage? returns ok, hitPosition
	local function attributed(root, p)
		local info = Shots.last
		if not info then return false, nil end
		local ping = 0
		pcall(function() ping = LP:GetNetworkPing() end)
		if tick() - info.t > math.clamp(0.45 + ping * 1.5, 0.45, 1.2) then return false, nil end
		info.claims = info.claims or {}
		if info.melee then
			local mr = myRoot()
			if mr and (mr.Position - root.Position).Magnitude < 9 and not info.claims[p] then info.claims[p] = true; return true, root.Position end
			return false, nil
		end
		local best, bd
		for _, pt in ipairs(info.points or {}) do
			local d = (pt - root.Position).Magnitude
			if d <= 8 and (not bd or d < bd) then bd = d; best = pt end
		end
		if best then return true, best end                   -- the bullet landed on them
		if info.aim == p then                                  -- closest player to your crosshair, and your crosshair was really on them
			local cam = CAM()
			if cam then
				local dir = root.Position - cam.CFrame.Position
				if dir.Magnitude > 0.1 and cam.CFrame.LookVector:Dot(dir.Unit) > 0.97 then return true, root.Position end
			end
		end
		return false, nil
	end

	local function trackPlayer(p)
		if p == LP then return end
		local function onChar(c)
			local hum = c:WaitForChild("Humanoid", 8)
			if not hum then return end
			local last = hum.Health
			m.track(hum.HealthChanged:Connect(function(h)
				local dmg = last - h
				last = h
				if dmg > 0.5 then
					local root = c:FindFirstChild("HumanoidRootPart")
					if root then
						local ok, pos = attributed(root, p)
						if ok then onHit(p, hum, dmg, pos) end
					end
				end
			end))
		end
		if p.Character then task.spawn(onChar, p.Character) end
		m.track(p.CharacterAdded:Connect(onChar))
	end
	for _, p in ipairs(Players:GetPlayers()) do trackPlayer(p) end
	m.track(Players.PlayerAdded:Connect(trackPlayer))

	m.onStop = function() pcall(function() fx:Destroy() end) end

	function Hits.test()   -- fake hit on yourself so you can see every enabled effect
		local r = myRoot()
		local hum = myHum()
		if not r or not hum then return end
		local pos = r.Position + Vector3.new(0, 1, -6)
		onHit(LP, hum, 27, pos)
	end
	return m
end

------------------------------------------------------------------ shoot sfx + muting the game's own gun sounds
local SFX = {
	{ name = "Sound 1", id = "rbxassetid://213603013" },
	{ name = "Sound 2", id = "rbxassetid://77281211872190" },
	{ name = "Custom ID", custom = true },
}
local SFX_NAMES = {}
for i, s in ipairs(SFX) do SFX_NAMES[i] = s.name end
local Sfx = {}

function Sfx.play(i, vol)
	local s = SFX[i] or SFX[1]
	local id = s.custom and sid(Cfg.sfxCustomId) or s.id
	if not id then return false end
	local snd = Instance.new("Sound")
	snd.SoundId = id; snd.Volume = vol; snd.Name = "DarkeyeShot"; snd.Parent = SoundService
	pcall(function() snd:Play() end)
	snd.Ended:Connect(function() pcall(function() snd:Destroy() end) end)
	task.delay(8, function() pcall(function() snd:Destroy() end) end)
	return true
end
function Sfx.preview()
	if not Sfx.play(Cfg.sfxChoice, Cfg.sfxVol) then toast("no sound id set for this option", 2, Color3.fromRGB(255, 120, 120)) end
end

function Sfx.remotes()   -- remotes this game uses to play sounds / gun effects
	local out = {}
	for _, d in ipairs(RS:GetDescendants()) do
		if d:IsA("RemoteEvent") then
			local n = string.lower(d.Name)
			if n:find("sound", 1, true) or n:find("audio", 1, true) or n:find("gunshot", 1, true) or n:find("shoot", 1, true) then
				out[#out + 1] = d
			end
		end
	end
	return out
end
function Sfx.scan()
	local list = Sfx.remotes()
	local names = {}
	for _, r in ipairs(list) do names[#names + 1] = r.Name end
	toast("sound remotes found: " .. (#names > 0 and table.concat(names, ", ") or "none"), 5, Color3.fromRGB(110, 255, 150))
	return list
end

local function buildSfx()
	local m = newModule("sfx")
	local origVol = setmetatable({}, { __mode = "k" })
	local learned, shotAt = {}, 0   -- sound ids the game plays right after one of your shots
	local GUN_WORDS = { "shoot", "fire", "shot", "gunshot", "bang", "blast", "boom", "gun" }
	local SKIP_WORDS = { "reload", "equip", "unequip", "click", "empty", "pump", "cock" }
	local function nameMatch(s)
		local n = string.lower(s.Name)
		for _, w in ipairs(SKIP_WORDS) do if n:find(w, 1, true) then return false end end
		for _, w in ipairs(GUN_WORDS) do if n:find(w, 1, true) then return true end end
		return false
	end
	local function mine(s)
		return (LP.Character and s:IsDescendantOf(LP.Character)) or (LP:FindFirstChild("Backpack") and s:IsDescendantOf(LP.Backpack))
	end
	local function shouldMute(s)
		if not Cfg.sfxMute or not s:IsA("Sound") then return false end
		if s.Name == "DarkeyeShot" then return false end
		if learned[s.SoundId] and tick() - shotAt < 0.4 then return true end
		if not (nameMatch(s) or learned[s.SoundId]) then return false end
		if mine(s) then return true end
		if Cfg.sfxMuteAll then
			return s:FindFirstAncestorOfClass("Tool") ~= nil or s:FindFirstAncestorOfClass("Model") ~= nil or s:IsDescendantOf(workspace)
		end
		return false
	end
	local function mute(s)
		if origVol[s] == nil then origVol[s] = s.Volume end
		s.Volume = 0
		if s.IsPlaying then pcall(function() s:Stop() end) end
	end
	local function restore()
		for s, v in pairs(origVol) do pcall(function() s.Volume = v end) end
		origVol = setmetatable({}, { __mode = "k" })
	end
	local function setRemotes(disable)
		if not getconnections then return end
		for _, r in ipairs(Sfx.remotes()) do
			local ok, list = pcall(getconnections, r.OnClientEvent)
			if ok and list then
				for _, c in ipairs(list) do pcall(function() if disable then c:Disable() else c:Enable() end end) end
			end
		end
	end

	-- every sound the game creates while a shot is fired is checked the moment it appears
	m.track(workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") then
			if tick() - shotAt < 0.4 and d.SoundId ~= "" and d.Name ~= "DarkeyeShot" then learned[d.SoundId] = true end
			if shouldMute(d) then mute(d) end
		end
	end))
	m.track(LP.CharacterAdded:Connect(function(c)
		c.DescendantAdded:Connect(function(d) if d:IsA("Sound") and shouldMute(d) then mute(d) end end)
	end))

	local removeShot = Shots.add(function(info)
		shotAt = tick()
		if Cfg.sfxOn and not (info and info.melee) then Sfx.play(Cfg.sfxChoice, Cfg.sfxVol) end   -- no shoot sound for the knife
	end)

	m.launch(function()
		local n, wasMuted = 0, false
		while m.alive do
			task.wait(0.4)
			n = n + 1
			if Cfg.sfxMute then
				wasMuted = true
				local roots = { LP:FindFirstChild("Backpack"), LP.Character }
				if Cfg.sfxMuteAll then
					for _, p in ipairs(Players:GetPlayers()) do if p ~= LP and p.Character then roots[#roots + 1] = p.Character end end
				end
				for _, root in ipairs(roots) do
					for _, d in ipairs(root:GetDescendants()) do
						if d:IsA("Sound") and shouldMute(d) then mute(d) end
					end
				end
				if n % 10 == 1 then
					setRemotes(Cfg.sfxMuteAll)
					local rs = { "SkinAssets", "Assets", "Weapons", "Guns", "Tools" }
					for _, nme in ipairs(rs) do
						local f = RS:FindFirstChild(nme)
						if f then for _, d in ipairs(f:GetDescendants()) do if d:IsA("Sound") and shouldMute(d) then mute(d) end end end
					end
				end
			elseif wasMuted then
				wasMuted = false
				restore(); setRemotes(false)
			end
		end
	end)
	m.onStop = function() removeShot(); restore(); setRemotes(false) end
	return m
end

------------------------------------------------------------------ optimizer (normal + extreme, restorable)
local Opt = {}
local function buildOpt()
	local m = newModule("opt")
	local token = 0
	local light = {}      -- lighting values to put back
	local emitters = {}   -- emitters / effects we switched off
	local saved = {}      -- { object, property, original value } for everything else we touched (post effects, atmosphere, water)
	local mats = {}       -- { part, material, reflectance } only for parts that really changed
	local decals = {}
	local queue, qh, qt = {}, 1, 0
	local addedConn = nil
	local EFFECT = { ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true }
	local function isChar(d)
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character and d:IsDescendantOf(p.Character) then return true end
		end
		return false
	end
	local function handle(d, extreme)
		if d.Parent and d.Parent.Name == "DarkeyeFX" then return end
		local cn = d.ClassName
		if EFFECT[cn] then
			if d.Enabled then emitters[#emitters + 1] = d; d.Enabled = false end
		elseif extreme then
			if d:IsA("BasePart") then
				if d.Material ~= Enum.Material.SmoothPlastic and not isChar(d) then
					mats[#mats + 1] = { d, d.Material, d.Reflectance }
					d.Material = Enum.Material.SmoothPlastic; d.Reflectance = 0
				end
				if d.CastShadow then d.CastShadow = false end
			elseif cn == "Decal" or cn == "Texture" then
				if d.Transparency < 1 then decals[#decals + 1] = { d, d.Transparency }; d.Transparency = 1 end
			end
		end
	end
	local function restoreAll()
		token = token + 1
		for k, v in pairs(light) do pcall(function() k[v[1]] = v[2] end) end
		light = {}
		for _, e in ipairs(emitters) do pcall(function() e.Enabled = true end) end
		for i = #saved, 1, -1 do local t = saved[i]; pcall(function() t[1][t[2]] = t[3] end) end   -- every effect goes back to exactly what it was (a blur the game keeps off stays off)
		saved = {}
		for _, t in ipairs(mats) do pcall(function() t[1].Material = t[2]; t[1].Reflectance = t[3] end) end
		for _, t in ipairs(decals) do pcall(function() t[1].Transparency = t[2] end) end
		emitters, mats, decals = {}, {}, {}
		queue, qh, qt = {}, 1, 0
	end
	local function setL(obj, prop, val)
		pcall(function()
			light[obj] = light[obj] or { prop, obj[prop] }
			obj[prop] = val
		end)
	end
	local function applyAll(extreme)
		local my = token
		pcall(function() light[Lighting] = light[Lighting] or { "GlobalShadows", Lighting.GlobalShadows }; Lighting.GlobalShadows = false end)
		pcall(function() setL(settings().Rendering, "QualityLevel", Enum.QualityLevel.Level01) end)
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("PostEffect") and c.Enabled then saved[#saved + 1] = { c, "Enabled", true }; c.Enabled = false end
			if c:IsA("Atmosphere") then pcall(function() saved[#saved + 1] = { c, "Density", c.Density }; c.Density = 0 end) end
		end
		local terr = workspace:FindFirstChildOfClass("Terrain")
		if terr then
			pcall(function()
				saved[#saved + 1] = { terr, "WaterWaveSize", terr.WaterWaveSize }; saved[#saved + 1] = { terr, "WaterWaveSpeed", terr.WaterWaveSpeed }
				terr.WaterWaveSize = 0; terr.WaterWaveSpeed = 0
			end)
			pcall(function() if sethiddenproperty then sethiddenproperty(terr, "Decoration", false) end end)
		end
		local list = workspace:GetDescendants()
		for i = 1, #list do
			if my ~= token then return end
			handle(list[i], extreme)
			if i % 250 == 0 then task.wait() end   -- spread over frames so the game never freezes
		end
	end
	function Opt.sync()
		restoreAll()
		if addedConn then addedConn:Disconnect(); addedConn = nil end
		if Cfg.opt or Cfg.optExtreme then
			addedConn = workspace.DescendantAdded:Connect(function(d)
				if EFFECT[d.ClassName] or (Cfg.optExtreme and (d:IsA("BasePart") or d.ClassName == "Decal" or d.ClassName == "Texture")) then
					qt = qt + 1; queue[qt] = d
				end
			end)
			m.track(addedConn)
			local my = token
			m.launch(function() applyAll(Cfg.optExtreme) end)
		end
	end
	m.track(RunService.Heartbeat:Connect(function()   -- new things are handled a few per frame, never all at once
		if qh > qt then return end
		local n = 0
		while qh <= qt and n < 12 do
			local d = queue[qh]; queue[qh] = nil; qh = qh + 1; n = n + 1
			if d and d.Parent then pcall(handle, d, Cfg.optExtreme) end
		end
		if qh > qt then queue, qh, qt = {}, 1, 0 end
	end))
	function Opt.setCap(n)
		if setfpscap then
			pcall(setfpscap, n)
			return true
		end
		return false
	end
	m.onStop = restoreAll
	return m
end

------------------------------------------------------------------ animation packs
local PACKS
do
local function P(W, R, J, F, SI, S, C, I1, I2) return { Walk = W, Run = R, Jump = J, Fall = F, SwimIdle = SI, Swim = S, Climb = C, Idle = { I1, I2 } } end
PACKS = {
	["Adidas Sports"] = P(18537392113, 18537384940, 18537380791, 18537367238, 18537387180, 18537389531, 18537363391, 18537376492, 18537371272),
	["Adidas Community"] = P(122150855457006, 82598234841035, 75290611992385, 98600215928904, 109346520324160, 133308483266208, 88763136693023, 122257458498464, 102357151005774),
	["Adidas Aura"] = P(83842218823011, 118320322718866, 109996626521204, 95603166884636, 94922130551805, 134530128383903, 97824616490448, 110211186840347, 114191137265065),
	["Wicked Popular"] = P(92072849924640, 72301599441680, 104325245285198, 121152442762481, 113199415118199, 99384245425157, 131326830509784, 118832222982049, 76049494037641),
	["Elder"] = P(10921111375, 10921104374, 10921107367, 10921105765, 10921110146, 10921108971, 10921100400, 10921101664, 10921102574),
	["Zombie"] = P(10921355261, 616163682, 10921351278, 10921350320, 10921353442, 10921352344, 10921343576, 10921344533, 10921345304),
	["Mage"] = P(10921152678, 10921148209, 10921149743, 10921148939, 10921151661, 10921150788, 10921143404, 10921144709, 10921145797),
	["Catwalk Glam"] = P(109168724482748, 81024476153754, 116936326516985, 92294537340807, 98854111361360, 134591743181628, 119377220967554, 133806214992291, 94970088341563),
	["Astronaut"] = P(10921046031, 10921039308, 10921042494, 10921040576, 10921045006, 10921044000, 10921032124, 10921034824, 10921036806),
	["Wicked Dancing"] = P(73718308412641, 135515454877967, 78508480717326, 78147885297412, 129183123083281, 110657013921774, 129447497744818, 92849173543269, 132238900951109),
	["Werewolf"] = P(10921342074, 10921336997, nil, 10921337907, 10921341319, 10921340419, 10921329322, 10921330408, 10921333667),
	["Superhero"] = P(10921298616, 10921291831, 10921294559, 10921293373, 10921297391, 10921295495, 10921286911, 10921288909, 10921290167),
	["Toy"] = P(10921312010, 10921306285, 10921308158, 10921307241, 10921310341, 10921309319, 10921300839, 10921301576, nil),
	["No Boundaries"] = P(18747074203, 18747070484, 18747069148, 18747062535, 18747071682, 18747073181, 18747060903, 18747067405, 18747063918),
	["NFL"] = P(110358958299415, 117333533048078, 119846112151352, 129773241321032, 79090109939093, 132697394189921, 134630013742019, 92080889861410, 74451233229259),
	["Amazon Unboxed"] = P(90478085024465, 134824450619865, 121454505477205, 94788218468396, 129126268464847, 105962919001086, 121145883950231, 98281136301627, nil),
	["Vampire"] = P(10921326949, 10921320299, 10921322186, 10921321317, 10921325443, 10921324408, 10921314188, 10921315373, nil),
	["Ninja"] = P(656121766, 656118852, 656117878, 656115606, 656121397, 656119721, 656114359, 656117400, 656118341),
	["Robot"] = P(616095330, 616091570, 616090535, 616087089, 616094091, 616092998, 616086039, 616088211, 616089559),
	["Levitation"] = P(616013216, 616010382, 616008936, 616005863, 616012453, 616011509, 616003713, 616006778, 616008087),
	["Stylish"] = P(616146177, 616140816, 616139451, 616134815, 616144772, 616143378, 616133594, 616136790, 616138447),
	["Bubbly"] = P(910034870, 910025107, 910016857, 910001910, 910030921, 910028158, 909997997, 910004836, 910009958),
	["Cartoon"] = P(742640026, 742638842, 742637942, 742637151, 742639812, 742639220, 742636889, 742637544, 742638445),
}
end
local PACK_NAMES = {}
for n in pairs(PACKS) do PACK_NAMES[#PACK_NAMES + 1] = n end
table.sort(PACK_NAMES, function(a, b)
	local aa, bb = a:sub(1, 6) == "Adidas", b:sub(1, 6) == "Adidas"
	if aa ~= bb then return aa end
	return a:lower() < b:lower()
end)

local ANIM_SLOTS = { "Idle", "Walk", "Run", "Jump", "Fall", "Climb", "Swim" }
local Anim = {}
local function buildAnim()
	local m = newModule("anim")
	local orig = setmetatable({}, { __mode = "k" })
	local function ensure(folder, name)
		if not folder then return nil end
		local a = folder:FindFirstChild(name)
		if not a then a = Instance.new("Animation"); a.Name = name; a.Parent = folder end
		return a
	end
	local function setId(obj, id)
		if obj and id then
			if orig[obj] == nil then orig[obj] = obj.AnimationId end
			obj.AnimationId = "rbxassetid://" .. tostring(id)
		end
	end
	local function reset(obj)
		if obj and orig[obj] ~= nil then obj.AnimationId = orig[obj] end
	end
	local function animateOf(char)
		for _ = 1, 40 do
			local a = char:FindFirstChild("Animate")
			if a and a:FindFirstChild("idle") and a:FindFirstChild("walk") and a:FindFirstChild("run") then return a end
			task.wait(0.1)
		end
		return nil
	end
	local function applySlot(animate, slot, pack)   -- pack nil = back to the game's default
		if slot == "Idle" then
			local idle = animate:FindFirstChild("idle")
			local a1, a2 = ensure(idle, "Animation1"), ensure(idle, "Animation2")
			if pack then
				local i1 = pack.Idle[1] or pack.Idle[2]
				setId(a1, i1); setId(a2, pack.Idle[2] or i1)
			else
				reset(a1); reset(a2)
			end
		else
			local map = {
				Walk = { "walk", "WalkAnim", "Walk" }, Run = { "run", "RunAnim", "Run" }, Jump = { "jump", "JumpAnim", "Jump" },
				Fall = { "fall", "FallAnim", "Fall" }, Climb = { "climb", "ClimbAnim", "Climb" },
			}
			if map[slot] then
				local o = ensure(animate:FindFirstChild(map[slot][1]), map[slot][2])
				if pack then setId(o, pack[map[slot][3]]) else reset(o) end
			elseif slot == "Swim" then
				local s1 = ensure(animate:FindFirstChild("swim"), "Swim")
				local s2 = ensure(animate:FindFirstChild("swimidle"), "SwimIdle")
				if pack then setId(s1, pack.Swim); setId(s2, pack.SwimIdle or pack.Swim) else reset(s1); reset(s2) end
			end
		end
	end
	local function refreshAnimate(char, animate)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			for _, t in ipairs(hum:GetPlayingAnimationTracks()) do pcall(function() t:Stop(0) end) end
		end
		animate.Disabled = true
		task.wait(0.06)
		animate.Disabled = false
	end
	function Anim.setSlot(slot, packName)   -- packName "Default" resets that slot
		Cfg.animSlots[slot] = packName; saveCfg()
		local char = LP.Character
		if not char then return false end
		local animate = animateOf(char)
		if not animate then return false end
		applySlot(animate, slot, PACKS[packName])
		refreshAnimate(char, animate)
		return true
	end
	local function applyAll()
		local char = LP.Character
		if not char then return end
		local animate = animateOf(char)
		if not animate then return end
		local any = false
		for slot, name in pairs(Cfg.animSlots) do
			if PACKS[name] then applySlot(animate, slot, PACKS[name]); any = true end
		end
		if any then refreshAnimate(char, animate) end
	end
	local MAPS = { Walk = { "walk", "WalkAnim", "Walk" }, Run = { "run", "RunAnim", "Run" }, Jump = { "jump", "JumpAnim", "Jump" }, Fall = { "fall", "FallAnim", "Fall" }, Climb = { "climb", "ClimbAnim", "Climb" } }
	local function wanted(animate, slot, pack)
		local list = {}
		if slot == "Idle" then
			local idle = animate:FindFirstChild("idle")
			if idle then
				list[#list + 1] = { idle:FindFirstChild("Animation1"), pack.Idle[1] or pack.Idle[2] }
				list[#list + 1] = { idle:FindFirstChild("Animation2"), pack.Idle[2] or pack.Idle[1] }
			end
		elseif MAPS[slot] then
			local f = animate:FindFirstChild(MAPS[slot][1])
			local o = f and f:FindFirstChild(MAPS[slot][2])
			list[1] = { o, pack[MAPS[slot][3]] }
		elseif slot == "Swim" then
			local s1, s2 = animate:FindFirstChild("swim"), animate:FindFirstChild("swimidle")
			list[1] = { s1 and s1:FindFirstChild("Swim"), pack.Swim }
			list[2] = { s2 and s2:FindFirstChild("SwimIdle"), pack.SwimIdle or pack.Swim }
		end
		return list
	end
	local function enforce()   -- whatever resets the animations (respawn, new avatar, the game), they get put straight back
		local char = LP.Character
		local animate = char and char:FindFirstChild("Animate")
		if not animate then return end
		local changed = false
		for slot, name in pairs(Cfg.animSlots) do
			local pack = PACKS[name]
			if pack then
				for _, tgt in ipairs(wanted(animate, slot, pack)) do
					local obj, id = tgt[1], tgt[2]
					if obj and id and obj.AnimationId ~= "rbxassetid://" .. tostring(id) then
						obj.AnimationId = "rbxassetid://" .. tostring(id); changed = true
					end
				end
			end
		end
		if changed then pcall(refreshAnimate, char, animate) end
	end
	m.launch(function() while m.alive do task.wait(0.7); pcall(enforce) end end)
	m.track(LP.CharacterAdded:Connect(function() task.wait(0.8); applyAll() end))
	m.launch(function() task.wait(0.5); applyAll() end)
	return m
end

------------------------------------------------------------------ world / themes (lighting only, restored on unload)
local World = {}
World.SKIES = {
	["Black Storm"] = { Bk = "15502511288", Dn = "15502508460", Ft = "15502510289", Lf = "15502507918", Rt = "15502509398", Up = "15502511911" },
	["Blue Space"] = { Bk = "15536110634", Dn = "15536112543", Ft = "15536116141", Lf = "15536114370", Rt = "15536118762", Up = "15536117282" },
	["Realistic"] = { Bk = "653719502", Dn = "653718790", Ft = "653719067", Lf = "653719190", Rt = "653718931", Up = "653719321" },
	["Pink"] = { Bk = "12216109205", Dn = "12216109875", Ft = "12216109489", Lf = "12216110170", Rt = "12216110471", Up = "12216108877" },
	["Sunset"] = { Bk = "600830446", Dn = "600831635", Ft = "600832720", Lf = "600886090", Rt = "600833862", Up = "600835177" },
	["Purple Sunset"] = { Bk = "264908339", Dn = "264907909", Ft = "264909420", Lf = "264909758", Rt = "264908886", Up = "264907379" },
	["Blue Planet"] = { Bk = "218955819", Dn = "218953419", Ft = "218954524", Lf = "218958493", Rt = "218957134", Up = "218950090" },
	["Summer"] = { Bk = "16648590964", Dn = "16648617436", Ft = "16648595424", Lf = "16648566370", Rt = "16648577071", Up = "16648598180" },
	["Galaxy"] = { Bk = "15983968922", Dn = "15983966825", Ft = "15983965025", Lf = "15983967420", Rt = "15983966246", Up = "15983964246" },
	["Stylized"] = { Bk = "18351376859", Dn = "18351374919", Ft = "18351376800", Lf = "18351376469", Rt = "18351376457", Up = "18351377189" },
	["Classic Clouds"] = { Bk = "144933338", Dn = "144931530", Ft = "144933262", Lf = "144933244", Rt = "144933299", Up = "144931564" },
}
-- sky looks: built from lighting + stars + moon (no asset ids, so they can never go dead)
World.LOOKS = {
	["Galaxy"]   = { night = true, stars = 5000, moon = 24, sun = 4, clock = 0, tint = Color3.fromRGB(165, 120, 255), ambient = Color3.fromRGB(45, 28, 90), fog = Color3.fromRGB(40, 20, 80), sat = 0.25 },
	["Moon"]     = { night = true, stars = 3200, moon = 48, sun = 4, clock = 0, tint = Color3.fromRGB(190, 205, 255), ambient = Color3.fromRGB(60, 72, 105), fog = Color3.fromRGB(35, 45, 75), sat = 0.05 },
	["Sakura"]   = { clock = 17.4, tint = Color3.fromRGB(255, 175, 205), ambient = Color3.fromRGB(160, 100, 130), fog = Color3.fromRGB(255, 185, 210), sat = 0.2 },
	["Aurora"]   = { night = true, stars = 4000, moon = 14, sun = 4, clock = 0, tint = Color3.fromRGB(120, 255, 200), ambient = Color3.fromRGB(20, 70, 70), fog = Color3.fromRGB(15, 60, 70), sat = 0.3 },
	["Crimson"]  = { night = true, stars = 2500, moon = 32, sun = 4, clock = 0, tint = Color3.fromRGB(255, 90, 90), ambient = Color3.fromRGB(90, 20, 25), fog = Color3.fromRGB(70, 10, 15), sat = 0.2 },
	["Midnight"] = { night = true, stars = 6000, moon = 10, sun = 4, clock = 0, tint = Color3.fromRGB(110, 140, 255), ambient = Color3.fromRGB(15, 18, 45), fog = Color3.fromRGB(10, 12, 30), sat = 0.1 },
	["Ocean"]    = { clock = 13, tint = Color3.fromRGB(150, 220, 255), ambient = Color3.fromRGB(70, 120, 150), fog = Color3.fromRGB(140, 210, 240), sat = 0.2 },
	["Dusk"]     = { clock = 18.6, tint = Color3.fromRGB(255, 160, 110), ambient = Color3.fromRGB(130, 75, 70), fog = Color3.fromRGB(255, 150, 100), sat = 0.25 },
}
local SKY_NAMES = { "None", "Black Storm", "Blue Space", "Realistic", "Pink", "Sunset", "Purple Sunset", "Blue Planet", "Summer", "Galaxy", "Stylized", "Classic Clouds", "Custom ID" }
local function buildWorld()
	local m = newModule("world")
	local orig = {}
	local stashed = {}
	local function set(prop, val)
		if orig[prop] == nil then
			local ok, cur = pcall(function() return Lighting[prop] end)
			if ok then orig[prop] = cur end
		end
		pcall(function() Lighting[prop] = val end)
	end
	local PRESETS = {
		Day = { ClockTime = 14, Brightness = 2, Ambient = Color3.fromRGB(70, 70, 70), OutdoorAmbient = Color3.fromRGB(120, 120, 120), FogEnd = 100000 },
		Night = { ClockTime = 0, Brightness = 1, Ambient = Color3.fromRGB(18, 18, 34), OutdoorAmbient = Color3.fromRGB(30, 30, 50) },
		Sunset = { ClockTime = 18, Brightness = 2, Ambient = Color3.fromRGB(120, 70, 50), OutdoorAmbient = Color3.fromRGB(170, 100, 70) },
		Fog = { FogStart = 0, FogEnd = 250, FogColor = Color3.fromRGB(150, 150, 160) },
		Fullbright = { Brightness = 3, ClockTime = 14, GlobalShadows = false, Ambient = Color3.fromRGB(255, 255, 255), OutdoorAmbient = Color3.fromRGB(255, 255, 255) },
	}
	World.presetNames = { "Day", "Night", "Sunset", "Fog", "Fullbright" }
	function World.preset(name)
		local p = PRESETS[name]
		if not p then return end
		for k, v in pairs(p) do set(k, v) end
	end
	function World.clock(t) set("ClockTime", t) end
	function World.bright(b) set("Brightness", b) end
	local function clearSky()
		local old = Lighting:FindFirstChild("DarkeyeSky")
		if old then old:Destroy() end
	end
	local lookKeys = {}
	local function clearLook()
		for k in pairs(lookKeys) do
			if orig[k] ~= nil then pcall(function() Lighting[k] = orig[k] end) end
		end
		lookKeys = {}
		local cc = Lighting:FindFirstChild("DarkeyeCC")
		if cc then cc:Destroy() end
	end
	function World.look(L)
		local function lset(k, v) lookKeys[k] = true; set(k, v) end
		lset("ClockTime", L.clock); lset("Ambient", L.ambient); lset("OutdoorAmbient", L.ambient)
		lset("FogColor", L.fog); lset("FogStart", 0); lset("FogEnd", 2200)
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "DarkeyeCC"; cc.TintColor = L.tint; cc.Saturation = L.sat or 0.1; cc.Contrast = 0.05; cc.Parent = Lighting
		if L.night then   -- blank sky faces = black sky with only the stars and a big moon
			for _, c in ipairs(Lighting:GetChildren()) do
				if c:IsA("Sky") and c.Name ~= "DarkeyeSky" then stashed[c] = c.Parent; c.Parent = nil end
			end
			local sky = Instance.new("Sky")
			sky.Name = "DarkeyeSky"
			sky.SkyboxBk = ""; sky.SkyboxDn = ""; sky.SkyboxFt = ""; sky.SkyboxLf = ""; sky.SkyboxRt = ""; sky.SkyboxUp = ""
			sky.StarCount = L.stars or 3000; sky.MoonAngularSize = L.moon or 20; sky.SunAngularSize = L.sun or 8
			sky.Parent = Lighting
		end
	end
	function World.sky(choice)   -- "None", a look, a name from SKIES, or "Custom ID" (uses Cfg.skyCustom)
		clearSky()
		clearLook()
		if World.LOOKS[choice] then World.look(World.LOOKS[choice]); return end
		local faces
		if choice == "Custom ID" then
			local d = tostring(Cfg.skyCustom or ""):match("%d+")
			if d then faces = { Bk = d, Dn = d, Ft = d, Lf = d, Rt = d, Up = d } end
		else
			faces = World.SKIES[choice]
		end
		if not faces then
			for s, parent in pairs(stashed) do pcall(function() s.Parent = parent end) end
			stashed = {}
			return
		end
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("Sky") and c.Name ~= "DarkeyeSky" then stashed[c] = c.Parent; c.Parent = nil end
		end
		local sky = Instance.new("Sky")
		sky.Name = "DarkeyeSky"
		sky.SkyboxBk = "rbxassetid://" .. faces.Bk; sky.SkyboxDn = "rbxassetid://" .. faces.Dn
		sky.SkyboxFt = "rbxassetid://" .. faces.Ft; sky.SkyboxLf = "rbxassetid://" .. faces.Lf
		sky.SkyboxRt = "rbxassetid://" .. faces.Rt; sky.SkyboxUp = "rbxassetid://" .. faces.Up
		sky.Parent = Lighting
	end
	function World.reset()
		clearLook()
		for k, v in pairs(orig) do pcall(function() Lighting[k] = v end) end
		orig = {}
		World.sky("None")
	end
	m.onStop = World.reset
	if Cfg.clockTime >= 0 then World.clock(Cfg.clockTime) end
	if Cfg.worldBright >= 0 then World.bright(Cfg.worldBright) end
	if Cfg.skyPreset ~= "None" then World.sky(Cfg.skyPreset) end
	return m
end

------------------------------------------------------------------ movement (fly, speed, jump, gravity, wall jump, noclip, no jump cooldown, hitbox)
------------------------------------------------------------------ scanner helpers (silent aim, wrench, 1tap): case-insensitive names + probe-test fallback
local ScanUtil = {}
ScanUtil.BAD = { "shoot", "fire", "reload", "trace", "equip", "destroy", "remove", "kick", "damage", "hit", "play", "stop", "drop", "spawn", "create", "init",
	"setup", "connect", "send", "invoke", "wait", "delay", "clear", "cleanup", "kill", "give", "buy", "sell", "load", "save", "toggle", "enable", "disable",
	"update", "render", "step", "bind", "cancel", "start", "finish", "charge", "release", "set", "add", "new" }
function ScanUtil.badName(n)   -- functions that do something instead of just returning a value are never called while probing
	n = string.lower(n)
	for _, b in ipairs(ScanUtil.BAD) do if string.find(n, b, 1, true) then return true end end
	return false
end
function ScanUtil.field(t, name)   -- exact field first, then the same name in any letter case. returns fn, realKey
	local ok, v = pcall(function() return t[name] end)
	if ok and type(v) == "function" then return v, name end
	local ln = string.lower(name)
	local ok2, fn, key = pcall(function()
		for k, x in pairs(t) do
			if type(k) == "string" and type(x) == "function" and string.lower(k) == ln then return x, k end
		end
	end)
	if ok2 and fn then return fn, key end
	return nil
end
function ScanUtil.fieldsByName(t, names)   -- every function field whose lowercase name is one of names (lowercased)
	local want, out = {}, {}
	for _, n in ipairs(names) do want[string.lower(n)] = true end
	pcall(function()
		for k, x in pairs(t) do
			if type(k) == "string" and type(x) == "function" and want[string.lower(k)] then out[#out + 1] = k end
		end
	end)
	return out
end
function ScanUtil.probeAim(fn, name)   -- fallback: calls it with a zero origin and accepts it only if it hands back a unit Vector3 (an aim direction)
	if ScanUtil.badName(name) then return false end
	local okN, n = pcall(function() return debug.info(fn, "a") end)
	if okN and type(n) == "number" and n > 4 then return false end
	local ok, res = pcall(fn, Vector3.new(0, 0, 0))
	return ok and typeof(res) == "Vector3" and math.abs(res.Magnitude - 1) < 0.05
end
function ScanUtil.hintedModules(hints)   -- every ModuleScript (ReplicatedStorage + anything the executor reports as loaded) whose name hints at guns
	local out, seen = {}, {}
	local function consider(ms)
		if seen[ms] or typeof(ms) ~= "Instance" or not ms:IsA("ModuleScript") then return end
		seen[ms] = true
		local n = string.lower(ms.Name)
		if n == "gh" then out[#out + 1] = ms; return end
		for _, h in ipairs(hints) do
			if string.find(n, h, 1, true) then out[#out + 1] = ms; return end
		end
	end
	pcall(function() for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do consider(d) end end)
	pcall(function() if getloadedmodules then for _, ms in ipairs(getloadedmodules()) do consider(ms) end end end)
	return out
end

local Move = {}

local function buildMove()
	local m = newModule("move")
	local g = m.gui("DarkeyeFly", 780)
	local flying, landed, upHeld, downHeld = false, 0, false, false
	local orig = { gravity = workspace.Gravity }
	local origWs, origJp = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
	local expected = nil
	local voidState = nil
	Cfg.voidHide = false; Cfg.desync = false   -- these are actions, they never start switched on
	Cfg.infJump = false; Cfg.noJumpCd = false
	local gravApplied = false
	local ncOrig, hbOrig = {}, setmetatable({}, { __mode = "k" })

	-- mobile fly panel: walk with the stick, hold UP / DOWN
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(78, 108); panel.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
	panel.BackgroundTransparency = 0.1; panel.BorderSizePixel = 0; panel.Visible = false; panel.Parent = g
	stroke(panel, Color3.fromRGB(80, 80, 90), 1, 0)
	applyPos(panel, "flyPanel", UDim2.new(1, -92, 0.5, -54))
	local function pbtn(text, y)
		local b = Instance.new("TextButton")
		b.Position = UDim2.new(0, 5, 0, y); b.Size = UDim2.new(1, -10, 0, 30)
		b.BackgroundColor3 = Color3.fromRGB(26, 26, 30); b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = text; b.TextSize = 10; b.Font = Enum.Font.GothamBold; b.TextColor3 = Color3.fromRGB(225, 225, 232); b.Parent = panel
		return b
	end
	local fbtn, ubtn, dbtn = pbtn("FLY", 5), pbtn("UP", 40), pbtn("DOWN", 73)
	m.track(fbtn.Activated:Connect(function() flying = not flying; landed = 0 end))
	m.track(ubtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then upHeld = true end
	end))
	m.track(ubtn.InputEnded:Connect(function() upHeld = false end))
	m.track(dbtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then downHeld = true end
	end))
	m.track(dbtn.InputEnded:Connect(function() downHeld = false end))
	makeDraggable(m, panel, panel, "flyPanel", nil)

	function Move.toggleFly()
		if Cfg.flyMode == "Toggle" then flying = not flying; landed = 0 else Cfg.fly = not Cfg.fly; saveCfg() end
	end

	local lastGroundT = 0
	m.track(UIS.JumpRequest:Connect(function()
		local hum, root = myHum(), myRoot()
		if not hum or not root or flying then return end
		local grounded = hum.FloorMaterial ~= Enum.Material.Air or tick() - lastGroundT < 0.2
		local power = Cfg.jumpOn and Cfg.jumpPower or math.max(hum.JumpPower, 50)
		if Cfg.infJump or Cfg.noJumpCd or (Cfg.jumpOn and grounded) then
			if Cfg.infJump or grounded then
				pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end)
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, power, v.Z)
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
				if Cfg.jumpOn then   -- make sure the full jump power really applies (carrying someone / standing still can cut it short)
					task.delay(0.05, function()
						local r2 = myRoot()
						if r2 then
							local v2 = r2.AssemblyLinearVelocity
							if v2.Y > 0 and v2.Y < power * 0.9 then r2.AssemblyLinearVelocity = Vector3.new(v2.X, power, v2.Z) end
						end
					end)
				end
			end
		end
	end))

	local function step(dt)
		panel.Visible = Cfg.fly and Cfg.flyPanel and not isPC()
		local hum, root = myHum(), myRoot()
		if not hum or not root or hum.Health <= 0 then expected = nil; return end
		local char = LP.Character
		if hum.FloorMaterial ~= Enum.Material.Air then lastGroundT = tick() end

		-- speed / jump are re-applied every frame at the last render priority, so the game can't overwrite them
		if Cfg.speedOn and Cfg.speedMethod == "WalkSpeed" then
			if origWs[hum] == nil then origWs[hum] = hum.WalkSpeed end
			if hum.WalkSpeed ~= Cfg.walkSpeed then hum.WalkSpeed = Cfg.walkSpeed end
		else
			if origWs[hum] ~= nil then hum.WalkSpeed = origWs[hum]; origWs[hum] = nil end
			local md = hum.MoveDirection
			if Cfg.speedOn and md.Magnitude > 0.1 then
				if Cfg.speedMethod == "Velocity" then   -- sets your sideways speed directly
					local v = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(md.X * Cfg.walkSpeed, v.Y, md.Z * Cfg.walkSpeed)
				elseif Cfg.speedMethod == "CFrame" then   -- slides you forward every frame (adds on top of normal walking)
					root.CFrame = root.CFrame + md * math.max(Cfg.walkSpeed - hum.WalkSpeed, 0) * dt
				end
			end
		end
		if Cfg.jumpOn and Cfg.jumpMethod == "JumpPower" then
			if origJp[hum] == nil then origJp[hum] = { hum.UseJumpPower, hum.JumpPower, hum.JumpHeight } end
			hum.UseJumpPower = true
			if hum.JumpPower ~= Cfg.jumpPower then hum.JumpPower = Cfg.jumpPower end
		elseif origJp[hum] ~= nil then
			local o = origJp[hum]
			hum.UseJumpPower = o[1]; hum.JumpPower = o[2]; hum.JumpHeight = o[3]; origJp[hum] = nil
		end
		if Cfg.gravityOn then
			workspace.Gravity = Cfg.gravity; gravApplied = true
		elseif gravApplied then
			workspace.Gravity = orig.gravity; gravApplied = false
		end
		if Cfg.noJumpCd then pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end) end

		if voidState and voidState.plat then   -- the hidden floor follows you
			voidState.plat.Position = Vector3.new(root.Position.X, voidState.y - 3, root.Position.Z)
		end

		if Cfg.fly then
			if Cfg.flyMode == "Always" then flying = true end
			if flying then
				local up = upHeld or (isPC() and UIS:IsKeyDown(Enum.KeyCode.Space))
				local down = downHeld or (isPC() and (UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.LeftControl)))
				local vert = up and 1 or (down and -1 or 0)
				local move = hum.MoveDirection * Cfg.flySpeed + Vector3.new(0, vert * Cfg.flySpeed, 0)
				if Cfg.flyMethod == "Velocity" then
					root.AssemblyLinearVelocity = move
					expected = nil
				else
					-- CFrame fly: no velocity for the server to flag, and if the game snaps you back we put you where you were
					if expected and (root.Position - expected).Magnitude > 14 then
						root.CFrame = CFrame.new(expected) * root.CFrame.Rotation
					end
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = root.CFrame + move * dt
					expected = root.Position
				end
				if Cfg.flyMode == "Jump" then
					if hum.FloorMaterial ~= Enum.Material.Air and not up then
						landed = landed + dt
						if landed > 0.25 then flying = false; expected = nil end
					else
						landed = 0
					end
				end
			else
				expected = nil
			end
		else
			flying = false; expected = nil
		end

		if Cfg.wallJump and (hum.Jump or (isPC() and UIS:IsKeyDown(Enum.KeyCode.Space))) then
			local dir = (hum.MoveDirection.Magnitude > 0.1) and hum.MoveDirection or root.CFrame.LookVector
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local flat = Vector3.new(dir.X, 0, dir.Z)
			if flat.Magnitude < 0.01 then flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) end
			flat = flat.Unit
			local low = workspace:Raycast(root.Position, flat * 3, params)
			local high = workspace:Raycast(root.Position + Vector3.new(0, 3.2, 0), flat * 3, params)
			local v = root.AssemblyLinearVelocity
			if low and high then
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, Cfg.wallPower, v.Z * 0.2)   -- climbing the wall
			elseif low and not high then
				root.AssemblyLinearVelocity = flat * 14 + Vector3.new(0, 24, 0)                  -- top reached: hop over the edge, no more sticking to roofs
			end
		end
	end
	pcall(function() RunService:UnbindFromRenderStep("DarkeyeMove") end)
	RunService:BindToRenderStep("DarkeyeMove", Enum.RenderPriority.Last.Value, step)

	m.track(RunService.Stepped:Connect(function()
		local char = LP.Character
		if not char then return end
		if Cfg.noclip then
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide then ncOrig[p] = true; p.CanCollide = false end
			end
		elseif next(ncOrig) ~= nil then
			for p in pairs(ncOrig) do pcall(function() p.CanCollide = true end) end
			ncOrig = {}
		end
	end))

	-- hitbox expander: originals are kept on the part itself, so turning it off always puts everything back
	-- void hide: puts you under the map on a hidden floor, turning it off puts you back where you were	-- void hide: puts you under the map on a hidden floor, turning it off puts you back where you were
	function Move.voidHide(on)
		local root = myRoot()
		if on then
			if voidState or not root then Cfg.voidHide = voidState ~= nil; return end
			local y = (workspace.FallenPartsDestroyHeight or -500) + 80
			local plat = Instance.new("Part")
			plat.Anchored = true; plat.Size = Vector3.new(60, 2, 60); plat.Transparency = 1; plat.CanCollide = true
			plat.Position = Vector3.new(root.Position.X, y - 3, root.Position.Z); plat.Parent = workspace
			voidState = { cf = root.CFrame, plat = plat, y = y }
			Move.voidPlat = plat; Move.voidY = y; Move.voidBase = plat.Position
			root.CFrame = CFrame.new(root.Position.X, y + 3, root.Position.Z)
			root.AssemblyLinearVelocity = Vector3.zero
			Cfg.voidHide = true
		else
			if not voidState then Cfg.voidHide = false; return end
			local r2 = myRoot()
			if r2 then r2.CFrame = voidState.cf; r2.AssemblyLinearVelocity = Vector3.zero end
			pcall(function() voidState.plat:Destroy() end)
			voidState = nil
			Cfg.voidHide = false
		end
	end

	-- desync: slows how often your position is sent to the server (needs an executor with setfflag)
	function Move.desync(on)
		if not setfflag then
			toast("your executor can't set fflags so desync won't work", 3.5, Color3.fromRGB(255, 120, 120))
			Cfg.desync = false
			for _, fn in ipairs(renderers) do pcall(fn) end
			return
		end
		pcall(function() setfflag("DFIntS2PhysicsSenderRate", on and "1" or "15") end)
		Cfg.desync = on
		toast(on and "desync on (others see you lag behind)" or "desync off", 2.5)
	end

	m.onStop = function()
		pcall(function() RunService:UnbindFromRenderStep("DarkeyeMove") end)
		pcall(Move.voidHide, false)
		pcall(function() if setfflag and Cfg.desync then setfflag("DFIntS2PhysicsSenderRate", "15") end end)
		local hum = myHum()
		if hum then
			if origWs[hum] ~= nil then hum.WalkSpeed = origWs[hum] end
			if origJp[hum] ~= nil then local o = origJp[hum]; hum.UseJumpPower = o[1]; hum.JumpPower = o[2]; hum.JumpHeight = o[3] end
		end
		if gravApplied then workspace.Gravity = orig.gravity end
		for p in pairs(ncOrig) do pcall(function() p.CanCollide = true end) end
	end
	return m
end

------------------------------------------------------------------ anonymous mode (event driven: no lag, rewrites text the moment it appears)
local Anon = {}
local ANON_NAME = "Anonymous"
do
local LEET = { ["0"] = "o", ["1"] = "i", ["3"] = "e", ["4"] = "a", ["5"] = "s", ["7"] = "t", ["8"] = "b", ["@"] = "a", ["$"] = "s", ["!"] = "i" }
local function normName(s)
	s = tostring(s or ""):lower()
	s = s:gsub("[0134578@%$!]", function(c) return LEET[c] end)
	s = s:gsub("[^%a]", "")
	s = s:gsub("(.)%1+", "%1")
	return s
end
local function lev(a, b)
	local la, lb = #a, #b
	if la == 0 then return lb end
	if lb == 0 then return la end
	local prev, cur = {}, {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		cur[0] = i
		for j = 1, lb do
			local cost = (a:byte(i) == b:byte(j)) and 0 or 1
			cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
		end
		prev, cur = cur, prev
	end
	return prev[lb]
end
local formsCache = { key = "", list = {} }
local function myForms()
	local key = LP.DisplayName .. "|" .. LP.Name
	if formsCache.key ~= key then
		formsCache.key = key
		formsCache.list = {}
		for _, n in ipairs({ LP.DisplayName, LP.Name }) do
			local f = normName(n)
			if #f >= 3 then formsCache.list[#formsCache.list + 1] = f end
		end
	end
	return formsCache.list
end
local wordCache = {}
local wordCount = 0
local function matchesMe(word)
	local hit = wordCache[word]
	if hit ~= nil then return hit end
	local w = normName(word)
	local M = #w
	local res = false
	if M >= 3 then
		for _, nn in ipairs(myForms()) do
			local L = #nn
			if w == nn then res = true; break end
			if L >= 4 and M >= 4 then
				if w:find(nn, 1, true) or nn:find(w, 1, true) then res = true; break end
				if math.abs(M - L) <= 2 and lev(w, nn) <= math.max(1, math.floor(L / 4)) then res = true; break end
			end
		end
	end
	wordCount = wordCount + 1
	if wordCount > 4000 then wordCache = {}; wordCount = 0 end
	wordCache[word] = res
	return res
end
function Anon.scrub(text)
	text = tostring(text or "")
	for _, name in ipairs({ LP.DisplayName, LP.Name }) do
		if #name >= 2 then
			local lower, nl, out, i = text:lower(), name:lower(), "", 1
			while true do
				local a, b = lower:find(nl, i, true)
				if not a then out = out .. text:sub(i); break end
				out = out .. text:sub(i, a - 1) .. ANON_NAME
				i = b + 1
			end
			text = out
		end
	end
	return (text:gsub("%S+", function(word)
		if word == ANON_NAME then return word end
		local pre, core2, post = word:match("^([^%w]*)(.-)([^%w]*)$")
		if core2 ~= "" and matchesMe(core2) then return pre .. ANON_NAME .. post end
		return word
	end))
end
function Anon.scrubRich(text)
	if not text:find("<", 1, true) then return Anon.scrub(text) end
	local out, i = {}, 1
	while i <= #text do
		local a, b = text:find("<[^>]*>", i)
		if not a then out[#out + 1] = Anon.scrub(text:sub(i)); break end
		if a > i then out[#out + 1] = Anon.scrub(text:sub(i, a - 1)) end
		out[#out + 1] = text:sub(a, b)
		i = b + 1
	end
	return table.concat(out)
end
end

local function isDarkeyeGui(inst)   -- our own guis are never touched
	local cur = inst
	while cur and cur.Parent do
		if cur:IsA("ScreenGui") and cur.Name:sub(1, 7) == "Darkeye" then return true end
		cur = cur.Parent
	end
	return false
end

local function buildAnon()
	local m = newModule("anon")
	local saved = setmetatable({}, { __mode = "k" })
	local stash = setmetatable({}, { __mode = "k" })
	local textOrig = setmetatable({}, { __mode = "k" })
	local hooked = setmetatable({}, { __mode = "k" })
	local busy = false
	local uid = tostring(LP.UserId)
	local function keep(inst, prop, val)
		saved[inst] = saved[inst] or {}
		if saved[inst][prop] == nil then saved[inst][prop] = inst[prop] end
		inst[prop] = val
	end
	local function fixText(d)
		if busy or not Cfg.anon then return end
		local t = d.Text
		if t == "" or #t > 400 then return end
		local ns = Anon.scrubRich(t)
		if ns ~= t then
			textOrig[d] = textOrig[d] or {}
			if textOrig[d].text == nil then textOrig[d].text = t end
			busy = true; d.Text = ns; busy = false
		end
	end
	local function fixImage(d)
		if busy or not Cfg.anon then return end
		local img = d.Image
		if img ~= "" and img:find(uid, 1, true) then
			textOrig[d] = textOrig[d] or {}
			if textOrig[d].image == nil then textOrig[d].image = img end
			busy = true; d.Image = ""; busy = false
		end
	end
	local function hookText(d)
		if hooked[d] then return end
		hooked[d] = d:GetPropertyChangedSignal("Text"):Connect(function() fixText(d) end)
	end
	local function hookImage(d)
		if hooked[d] then return end
		hooked[d] = d:GetPropertyChangedSignal("Image"):Connect(function() fixImage(d) end)
	end
	local function watch(d)   -- only labels that contained your name are watched afterwards
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			if isDarkeyeGui(d) then return end
			fixText(d)
			if textOrig[d] then hookText(d) end
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			if isDarkeyeGui(d) then return end
			fixImage(d)
			if textOrig[d] and textOrig[d].image then hookImage(d) end
		end
	end
	local function restoreAll()
		for inst, props in pairs(saved) do
			for k, v in pairs(props) do pcall(function() inst[k] = v end) end
		end
		saved = setmetatable({}, { __mode = "k" })
		for inst, parent in pairs(stash) do pcall(function() inst.Parent = parent end) end
		stash = setmetatable({}, { __mode = "k" })
		busy = true
		for inst, o in pairs(textOrig) do
			pcall(function()
				if o.text ~= nil then inst.Text = o.text end
				if o.image ~= nil then inst.Image = o.image end
			end)
		end
		busy = false
		textOrig = setmetatable({}, { __mode = "k" })
	end
	local function apply(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.DisplayName ~= ANON_NAME then keep(hum, "DisplayName", ANON_NAME) end
		for _, d in ipairs(char:GetChildren()) do
			if d:IsA("Accessory") then
				local h = d:FindFirstChild("Handle")
				if h and h:IsA("BasePart") and h.Transparency ~= 1 then keep(h, "Transparency", 1) end
			elseif d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
				if stash[d] == nil then stash[d] = d.Parent end
				d.Parent = nil
			elseif d:IsA("BodyColors") then
				local fake = Color3.fromRGB(163, 162, 165)
				for _, prop in ipairs({ "HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3" }) do
					if d[prop] ~= fake then keep(d, prop, fake) end
				end
			end
		end
		local head = char:FindFirstChild("Head")
		local face = head and head:FindFirstChildOfClass("Decal")
		if face and face.Transparency ~= 1 then keep(face, "Transparency", 1) end
	end

	-- new things are put in a queue and looked at a few per frame, so it never causes a lag spike
	local roots = { CoreGui, PG }
	if gethui then pcall(function() local h = gethui(); if h and h ~= CoreGui then roots[#roots + 1] = h end end) end
	local queue, qh, qt = {}, 1, 0
	local function isUiText(d) return d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("ImageLabel") or d:IsA("ImageButton") end
	for _, root in ipairs(roots) do
		m.track(root.DescendantAdded:Connect(function(d)
			if Cfg.anon and isUiText(d) then qt = qt + 1; queue[qt] = d end
		end))
	end
	m.track(RunService.Heartbeat:Connect(function()
		local n = 0
		while qh <= qt and n < 20 do
			local d = queue[qh]; queue[qh] = nil; qh = qh + 1; n = n + 1
			if d and d.Parent then pcall(watch, d) end
		end
		if qh > qt then queue, qh, qt = {}, 1, 0 end
	end))
	local function sweep()
		local n = 0
		for _, root in ipairs(roots) do
			for _, d in ipairs(root:GetDescendants()) do
				if isUiText(d) then qt = qt + 1; queue[qt] = d end
				n = n + 1
				if n % 300 == 0 then task.wait() end
			end
		end
	end

	local TCS = game:GetService("TextChatService")
	local origCb = nil
	pcall(function()
		origCb = TCS.OnIncomingMessage
		TCS.OnIncomingMessage = function(msg)
			local props = Instance.new("TextChatMessageProperties")
			if origCb then
				local ok, r = pcall(origCb, msg)
				if ok and typeof(r) == "Instance" then props = r end
			end
			if Cfg.anon then
				props.Text = Anon.scrub(props.Text ~= "" and props.Text or msg.Text)
				if msg.TextSource and msg.TextSource.UserId == LP.UserId then
					props.PrefixText = ANON_NAME .. ":"
				else
					props.PrefixText = Anon.scrub(props.PrefixText ~= "" and props.PrefixText or msg.PrefixText)
				end
			end
			return props
		end
	end)

	local was = false
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			if Cfg.anon then
				if not was then was = true; task.spawn(sweep) end
				local c = LP.Character
				if c then pcall(apply, c) end
			elseif was then
				was = false
				restoreAll()
				for d, conn in pairs(hooked) do pcall(function() conn:Disconnect() end) end
				hooked = setmetatable({}, { __mode = "k" })
			end
		end
	end)
	function Anon.name() return Cfg.anon and ANON_NAME or LP.DisplayName end
	m.onStop = function()
		restoreAll()
		for d, conn in pairs(hooked) do pcall(function() conn:Disconnect() end) end
		pcall(function() TCS.OnIncomingMessage = origCb end)
	end
	return m
end

------------------------------------------------------------------ safety: anti-afk, auto uncap, lag notifier, watermark (movable)
local Safety = {}
local function buildSafety()
	local m = newModule("safety")
	local VU = game:GetService("VirtualUser")
	m.track(LP.Idled:Connect(function()
		if Cfg.antiAfk then pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end) end
	end))
	local function uncap() if Cfg.autoUncap and setfpscap then pcall(setfpscap, 9999) end end
	uncap()
	m.track(LP.CharacterAdded:Connect(function() task.wait(1); uncap() end))
	m.launch(function() while m.alive do task.wait(30); uncap() end end)

	local g = m.gui("DarkeyeWatermark", 650)
	local wm = label(g, { Text = Cfg.watermarkText, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 0.25, TextStrokeTransparency = 0.6, Size = UDim2.fromOffset(260, 14) })
	local function placeWm()
		local p = tostring(Cfg.watermarkPos)
		local right, center, top = p:find("Right", 1, true) ~= nil, p:find("Center", 1, true) ~= nil, p:find("Top", 1, true) ~= nil
		local ax = center and 0.5 or (right and 1 or 0)
		wm.AnchorPoint = Vector2.new(ax, top and 0 or 1)
		wm.Position = UDim2.new(ax, center and 0 or (right and -10 or 10), top and 0 or 1, top and 4 or -6)
		wm.TextXAlignment = center and Enum.TextXAlignment.Center or (right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left)
		wm.Text = Cfg.watermarkText
		wm.Visible = Cfg.watermark
	end
	placeWm()
	Safety.placeWm = placeWm

	local lastLag, acc, frames = 0, 0, 0
	local AMBER2 = Color3.fromRGB(255, 200, 70)
	m.track(RunService.Heartbeat:Connect(function(dt)
		acc = acc + dt; frames = frames + 1
		if dt > 0.6 and Cfg.lagNotify and tick() - lastLag > 8 then
			lastLag = tick()
			toast("lag spike: the game froze for " .. string.format("%.1f", dt) .. "s", 4, AMBER2)
		end
	end))
	m.launch(function()
		local lastFps = 0
		while m.alive do
			task.wait(2)
			placeWm()
			if Cfg.lagNotify then
				local ping = 0
				pcall(function() ping = LP:GetNetworkPing() * 1000 end)
				local fps = frames / math.max(acc, 0.001)
				acc, frames = 0, 0
				if ping > Cfg.lagPing and tick() - lastLag > 10 then lastLag = tick(); toast("high ping: " .. math.floor(ping) .. " ms", 4, AMBER2) end
				if fps < Cfg.lagFps and tick() - lastFps > 10 then lastFps = tick(); toast("low fps: " .. math.floor(fps), 4, AMBER2) end
			else
				acc, frames = 0, 0
			end
		end
	end)
	return m
end

------------------------------------------------------------------ radar: 2D circle + 3D radar, air indicator, everything adjustable
local function buildRadar()
	local m = newModule("radar")
	local g = m.gui("DarkeyeRadar", 640)
	local f2, dots2, f3, vf3, dots3, cam3
	local envPool, envFolder, envT, envCenter = {}, nil, 0, nil
	ResetPos.radar = function()
		if f2 then f2.Position = UDim2.new(0, 14, 0.28, 0) end
		if f3 then f3.Position = UDim2.new(0, 14, 0.62, 0) end
	end
	local airCache = setmetatable({}, { __mode = "k" })
	local function airborne(p, root, char, now)
		local c = airCache[p]
		if c and now - c.t < 0.15 then return c.v end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char }
		local res = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params)
		local v = res == nil
		airCache[p] = { t = now, v = v }
		return v
	end
	local function dotColor(p)
		if isTargeted(p) then return RED_TARGET end
		if isWhitelisted(p) then return WL_COLOR end
		return C3(Cfg.radarColor)
	end
	local function rel(root, cam, p, range, now)
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not r or not hum or hum.Health <= 0 then return nil end
		local d = r.Position - root.Position
		local x, y
		if Cfg.radarRotate then
			local look = cam.CFrame.LookVector
			local fwd = Vector3.new(look.X, 0, look.Z)
			if fwd.Magnitude < 0.01 then fwd = Vector3.new(0, 0, -1) else fwd = fwd.Unit end
			local right = Vector3.new(-fwd.Z, 0, fwd.X)
			x, y = d:Dot(right) / range, -d:Dot(fwd) / range
		else
			x, y = d.X / range, d.Z / range
		end
		return x, y, d.Y, airborne(p, r, c, now)
	end
	local function build2()
		local R = Cfg.radarSize
		f2 = Instance.new("Frame")
		f2.Size = UDim2.fromOffset(R, R); f2.BackgroundColor3 = C3(Cfg.radarBg); f2.BackgroundTransparency = Cfg.radarAlpha; f2.BorderSizePixel = 0; f2.Parent = g
		round(f2, R / 2)
		stroke(f2, C3(Cfg.radarRing), 1.4, 0.15)
		applyPos(f2, "radar", UDim2.new(0, 14, 0.28, 0))
		for _, fr in ipairs({ 0.66, 0.33 }) do
			local ring = Instance.new("Frame")
			ring.AnchorPoint = Vector2.new(0.5, 0.5); ring.Position = UDim2.fromScale(0.5, 0.5); ring.Size = UDim2.fromScale(fr, fr)
			ring.BackgroundTransparency = 1; ring.Parent = f2
			round(ring, 999); stroke(ring, Color3.fromRGB(120, 120, 135), 1, 0.6)
		end
		for _, a in ipairs({ 0, 90 }) do
			local ln = Instance.new("Frame")
			ln.AnchorPoint = Vector2.new(0.5, 0.5); ln.Position = UDim2.fromScale(0.5, 0.5); ln.Size = UDim2.new(1, -8, 0, 1)
			ln.Rotation = a; ln.BorderSizePixel = 0; ln.BackgroundColor3 = Color3.fromRGB(120, 120, 135); ln.BackgroundTransparency = 0.7; ln.Parent = f2
		end
		local me = Instance.new("Frame")
		me.Name = "me"; me.AnchorPoint = Vector2.new(0.5, 0.5); me.Position = UDim2.fromScale(0.5, 0.5)
		me.BorderSizePixel = 0; me.ZIndex = 5; me.Parent = f2
		round(me, 6)
		dots2 = {}
		makeDraggable(m, f2, f2, "radar", nil)
	end
	local function build3()
		local S = Cfg.radar3dSize
		f3 = Instance.new("Frame")
		f3.Size = UDim2.fromOffset(S, S); f3.BackgroundColor3 = C3(Cfg.radarBg); f3.BackgroundTransparency = Cfg.radarAlpha; f3.BorderSizePixel = 0; f3.Parent = g
		stroke(f3, C3(Cfg.radarRing), 1.4, 0.15)
		applyPos(f3, "radar3d", UDim2.new(0, 14, 0.62, 0))
		vf3 = Instance.new("ViewportFrame")
		vf3.Size = UDim2.fromScale(1, 1); vf3.BackgroundTransparency = 1; vf3.Parent = f3
		cam3 = Instance.new("Camera")
		cam3.FieldOfView = 40; cam3.Parent = vf3
		vf3.CurrentCamera = cam3
		local disc = Instance.new("Part")
		disc.Anchored = true; disc.CanCollide = false; disc.Shape = Enum.PartType.Cylinder
		disc.Size = Vector3.new(0.2, 20, 20); disc.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
		disc.Color = Color3.fromRGB(35, 38, 52); disc.Material = Enum.Material.SmoothPlastic; disc.Transparency = 0.3; disc.Parent = vf3
		for _, rr in ipairs({ 20, 13, 6.5 }) do
			local ring = Instance.new("Part")
			ring.Anchored = true; ring.CanCollide = false; ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.12, rr, rr); ring.CFrame = CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Color = Color3.fromRGB(150, 155, 180); ring.Material = Enum.Material.Neon; ring.Transparency = 0.8; ring.Parent = vf3
		end
		local me = Instance.new("Part")
		me.Name = "me"; me.Anchored = true; me.CanCollide = false; me.Shape = Enum.PartType.Ball
		me.Material = Enum.Material.Neon; me.Parent = vf3
		local cone = Instance.new("Part")   -- where you are looking
		cone.Name = "cone"; cone.Anchored = true; cone.CanCollide = false; cone.Material = Enum.Material.Neon; cone.Transparency = 0.5
		cone.Size = Vector3.new(0.15, 0.15, 7); cone.Color = Color3.fromRGB(70, 255, 120); cone.Parent = vf3
		dots3 = {}
		envPool, envT, envCenter = {}, 0, nil
		envFolder = Instance.new("Model"); envFolder.Name = "env"; envFolder.Parent = vf3
		makeDraggable(m, f3, f3, "radar3d", nil)
	end
	local function kill2() if f2 then f2:Destroy(); f2 = nil; dots2 = nil end end
	local function kill3() if f3 then f3:Destroy(); f3 = nil; vf3 = nil; dots3 = nil; envPool = {}; envFolder = nil end end

	m.track(RunService.RenderStepped:Connect(function()
		local root, cam = myRoot(), CAM()
		local want2, want3 = Cfg.radar, Cfg.radar3d
		if want2 and not f2 then build2() elseif not want2 and f2 then kill2() end
		if want3 and not f3 then build3() elseif not want3 and f3 then kill3() end
		if not root or not cam then return end
		local range, now = Cfg.radarRange, tick()
		local ds = Cfg.radarDot
		if f2 then
			local R = Cfg.radarSize
			if f2.Size.X.Offset ~= R then f2.Size = UDim2.fromOffset(R, R); round(f2, R / 2) end
			f2.BackgroundColor3 = C3(Cfg.radarBg); f2.BackgroundTransparency = Cfg.radarAlpha
			local me = f2:FindFirstChild("me")
			if me then me.Size = UDim2.fromOffset(ds + 2, ds + 2); me.BackgroundColor3 = C3(Cfg.radarSelf) end
			local seen = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and espAllowed(p) then
					local x, y, dy, air = rel(root, cam, p, range, now)
					if x then
						seen[p] = true
						local dot = dots2[p]
						if not dot then
							dot = Instance.new("Frame")
							dot.AnchorPoint = Vector2.new(0.5, 0.5); dot.BorderSizePixel = 0; dot.ZIndex = 4; dot.Parent = f2
							round(dot, 99)
							dot.Name = "dot"
							local st = stroke(dot, Color3.new(1, 1, 1), 1.5, 1)
							dots2[p] = dot
						end
						local mag = math.sqrt(x * x + y * y)
						local far = mag > 1
						if far then x, y = x / mag, y / mag end
						dot.Position = UDim2.new(0.5, x * (R / 2 - 5), 0.5, y * (R / 2 - 5))
						local col = dotColor(p)
						local sz = air and ds + 3 or ds
						dot.Size = UDim2.fromOffset(sz, sz)
						dot.BackgroundTransparency = (far and 0.6) or (air and 1 or 0)   -- in the air = hollow ring
						dot.BackgroundColor3 = col
						local st = dot:FindFirstChildOfClass("UIStroke")
						if st then st.Transparency = air and 0 or 1; st.Color = C3(Cfg.radarAir); st.Thickness = 2 end
					end
				end
			end
			for p, dot in pairs(dots2) do
				if not seen[p] then dot:Destroy(); dots2[p] = nil end
			end
		end
		if f3 then
			local S = Cfg.radar3dSize
			if f3.Size.X.Offset ~= S then f3.Size = UDim2.fromOffset(S, S) end
			f3.BackgroundColor3 = C3(Cfg.radarBg); f3.BackgroundTransparency = Cfg.radarAlpha
			local k = 9.5 / math.max(range, 1)   -- studs -> radar units
			local tilt = math.rad(Cfg.radar3dTilt)
			local look = Vector3.new(0, 0, -1)
			if Cfg.radarRotate then
				local lv = cam.CFrame.LookVector
				local flat = Vector3.new(lv.X, 0, lv.Z)
				if flat.Magnitude > 0.01 then look = flat.Unit end
			end
			-- the camera circles the map instead of the map being turned, so the map and the dots always agree
			cam3.CFrame = CFrame.lookAt(Vector3.new(-look.X * math.cos(tilt) * 22, math.sin(tilt) * 22, -look.Z * math.cos(tilt) * 22), Vector3.new(0, 0, 0))
			local me = vf3:FindFirstChild("me")
			if me then me.Size = Vector3.new(ds / 5 + 0.4, ds / 5 + 0.4, ds / 5 + 0.4); me.Color = C3(Cfg.radarSelf); me.Position = Vector3.new(0, 0.6, 0) end
			local cone = vf3:FindFirstChild("cone")
			if cone then cone.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, 0) + look * 3.7, Vector3.new(0, 0.6, 0) + look * 8) end

			-- the real map around you: the biggest solid parts near you are copied in as simple blocks (refreshed ~1.5x a second)
			if Cfg.radar3dMap then
				if now - envT > 1.2 then
					envT = now
					local op = OverlapParams.new()
					op.FilterType = Enum.RaycastFilterType.Exclude
					local skip = { cam }
					for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then skip[#skip + 1] = pl.Character end end
					op.FilterDescendantsInstances = skip
					local ok, found = pcall(function() return workspace:GetPartBoundsInRadius(root.Position, range, op) end)
					local list = {}
					if ok and found then
						for _, pt in ipairs(found) do
							local sz = pt.Size
							local big = math.max(sz.X, sz.Y, sz.Z)
							if pt.CanCollide and pt.Transparency < 0.9 and sz.Magnitude > 5 and big < range * 1.6 then
								list[#list + 1] = { pt = pt, vol = sz.X * sz.Y * sz.Z }
							end
						end
						table.sort(list, function(a, b2) return a.vol > b2.vol end)
					end
					for i = 1, 110 do
						local e = list[i]
						local clone = envPool[i]
						if e then
							if not clone then
								clone = Instance.new("Part")
								clone.Anchored = true; clone.CanCollide = false; clone.CanQuery = false; clone.CastShadow = false
								clone.Material = Enum.Material.SmoothPlastic; clone.Parent = envFolder
								envPool[i] = clone
							end
							local pt = e.pt
							clone.Shape = (pt:IsA("Part") and pt.Shape) or Enum.PartType.Block
							clone.Size = Vector3.new(math.max(pt.Size.X * k, 0.04), math.max(pt.Size.Y * k, 0.04), math.max(pt.Size.Z * k, 0.04))
							clone.CFrame = CFrame.new((pt.Position - root.Position) * k) * (pt.CFrame - pt.CFrame.Position)
							clone.Color = pt.Color:Lerp(Color3.fromRGB(110, 120, 150), 0.45)
							clone.Transparency = math.max(pt.Transparency, 0.25)
						elseif clone then
							clone.Transparency = 1
						end
					end
					envCenter = root.Position
				end
				-- between refreshes the copied map slides with you so it never lags behind
				if envCenter then envFolder:PivotTo(CFrame.new((envCenter - root.Position) * k)) end
			else
				for _, clone in ipairs(envPool) do clone.Transparency = 1 end
			end

			local seen = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP and espAllowed(p) then
					local c = p.Character
					local r2 = c and c:FindFirstChild("HumanoidRootPart")
					local hum2 = c and c:FindFirstChildOfClass("Humanoid")
					if r2 and hum2 and hum2.Health > 0 then
						seen[p] = true
						local d = (r2.Position - root.Position)
						local o = dots3[p]
						if not o then
							local part = Instance.new("Part")
							part.Anchored = true; part.CanCollide = false; part.Shape = Enum.PartType.Ball; part.Material = Enum.Material.Neon; part.Parent = vf3
							local stem = Instance.new("Part")   -- line down to the floor shows how high they are
							stem.Anchored = true; stem.CanCollide = false; stem.Material = Enum.Material.Neon; stem.Transparency = 0.5; stem.Parent = vf3
							o = { part = part, stem = stem }
							dots3[p] = o
						end
						local air = airborne(p, r2, c, now)
						local px, py, pz = d.X * k, d.Y * k, d.Z * k
						local mag = math.sqrt(px * px + pz * pz)
						if mag > 9.5 then px, pz = px / mag * 9.5, pz / mag * 9.5 end
						py = math.clamp(py, -8, 8)
						local col = dotColor(p)
						local d3 = ds / 5 + 0.3
						o.part.Size = Vector3.new(d3, d3, d3)
						o.part.Position = Vector3.new(px, 0.6 + py, pz)
						o.part.Color = air and C3(Cfg.radarAir) or col
						local top, bottom = 0.6 + py, -0.4
						local len = math.max(math.abs(top - bottom), 0.05)
						o.stem.Size = Vector3.new(0.08, len, 0.08)
						o.stem.CFrame = CFrame.new(px, (top + bottom) / 2, pz)
						o.stem.Color = col
					end
				end
			end
			for p, o in pairs(dots3) do
				if not seen[p] then o.part:Destroy(); o.stem:Destroy(); dots3[p] = nil end
			end
		end
	end))
	m.onStop = function() kill2(); kill3() end
	return m
end

------------------------------------------------------------------ triggerbot (stops when you are dead or ragdolled)
local function buildTrigger()
	local m = newModule("trigger")
	local lastShot, onFor = 0, 0
	local function inRange(c)
		if not Cfg.triggerRangeOn then return true end
		local r, mr = c:FindFirstChild("HumanoidRootPart"), myRoot()
		return r and mr and (r.Position - mr.Position).Magnitude <= Cfg.triggerRange
	end
	local function visible(part, c)
		local cam = CAM()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LP.Character, c }
		params.IgnoreWater = true
		return workspace:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, params) == nil
	end
	m.track(RunService.Heartbeat:Connect(function(dt)
		if not Cfg.triggerbot then onFor = 0; return end
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or isRagdolled(LP) or knockedP(LP) then onFor = 0; return end   -- dead / ragdolled / knocked: stays on but doesn't shoot
		local tool = char:FindFirstChildOfClass("Tool")
		if not tool or tool.Enabled == false then onFor = 0; return end
		if tool.Name:lower():find("knife", 1, true) then onFor = 0; return end   -- never triggerbots a knife
		local cam = CAM()
		if not cam then return end
		local center = cam.ViewportSize / 2
		if isPC() and Cfg.targetMode == "Mouse" then center = UIS:GetMouseLocation() end
		local names = (Cfg.triggerPart == "Head") and { "Head" } or ((Cfg.triggerPart == "Torso") and { "UpperTorso", "Torso", "HumanoidRootPart" } or { "Head", "UpperTorso", "Torso", "HumanoidRootPart" })
		local onlyT = Cfg.triggerOnlyTargets and targetsActive()
		local found = false
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and not isWhitelisted(p) and ((not onlyT) or isTargeted(p)) then
				local c = p.Character
				local h2 = c and c:FindFirstChildOfClass("Humanoid")
				if h2 and h2.Health > 0 and inRange(c) and not (Cfg.chkKnocked and knockedP(p)) and not c:FindFirstChildOfClass("ForceField") then
					for _, nm in ipairs(names) do
						local part = c:FindFirstChild(nm)
						if part then
							local sp = cam:WorldToViewportPoint(part.Position)
							if sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - center).Magnitude <= Cfg.triggerFov then
								if (not Cfg.triggerWall) or visible(part, c) then found = true; break end
							end
						end
					end
				end
			end
			if found then break end
		end
		if found then
			onFor = onFor + dt
			local now = tick()
			if onFor * 1000 >= Cfg.triggerDelay and (now - lastShot) * 1000 >= Cfg.triggerInterval then
				lastShot = now
				pcall(function() tool:Activate() end)
			end
		else
			onFor = 0
		end
	end))
	return m
end

------------------------------------------------------------------ auto air (only shoots targets you can see)
local function buildAutoAir()
	local m = newModule("autoair")
	local lastShot, airSince, lastTarget = 0, nil, nil
	local function groundDist(root, char)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char, LP.Character }
		local res = workspace:Raycast(root.Position, Vector3.new(0, -90, 0), params)
		return res and (root.Position.Y - res.Position.Y - 3) or 999
	end
	m.track(RunService.Heartbeat:Connect(function()
		if not Cfg.autoAir then airSince = nil; Lock.partOverride = nil; return end
		Lock.partOverride = nil
		local mh = myHum()
		if not mh or mh.Health <= 0 or isRagdolled(LP) or knockedP(LP) then return end
		local L = Lock.state
		local p = L and L.target
		if not p then airSince, lastTarget = nil, nil; return end
		if p ~= lastTarget then lastTarget = p; airSince = nil end
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 or knockedP(p) then airSince = nil; return end
		local cam = CAM()
		local sp, onScreen = cam:WorldToViewportPoint(root.Position)   -- they have to be in your view
		if not onScreen or sp.Z <= 0 then return end
		local now = tick()
		local gd = groundDist(root, c)
		if gd > 2.2 then airSince = airSince or now else airSince = nil end
		if not airSince then return end
		local st = hum:GetState()
		if st == Enum.HumanoidStateType.Climbing or st == Enum.HumanoidStateType.Swimming or st == Enum.HumanoidStateType.Seated then return end
		local air = now - airSince
		local vy = root.AssemblyLinearVelocity.Y
		if air > Cfg.autoAirMax or gd > 26 or (air > 0.45 and math.abs(vy) < 4) then return end
		local char = LP.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not tool or tool.Enabled == false then return end
		Lock.partOverride = (Cfg.autoAirPart ~= "Same as aimbot") and Cfg.autoAirPart or nil   -- aim at the part you picked while they are in the air
		if (now - lastShot) * 1000 < Cfg.autoAirInterval then return end
		lastShot = now
		pcall(function() tool:Activate() end)
	end))
	return m
end

------------------------------------------------------------------ RAPID FIRE  (toggle = Cfg.rapidFire in the TRIGGER tab; might not work in some games)
local function buildRapid()
	local rapidM = newModule("rapidfire")
	local tapBurstTime = 0

	local function getGun()
		local char = LP.Character
		if not char then return nil end
		for _, t in ipairs(char:GetChildren()) do
			if t:IsA("Tool") and t:FindFirstChild("Ammo") then
				return t
			end
		end
		return nil
	end

	local function patchGun(tool)
		pcall(function()
			for _, conn in pairs(getconnections(tool.Activated)) do
				local info = debug.getinfo(conn.Function)
				for i = 1, info.nups do
					local val = debug.getupvalue(conn.Function, i)
					-- zero out the hidden fire delays (0.1, 0.5, etc)
					if type(val) == "number" and val > 0 and val < 10 and math.floor(val) ~= val then
						debug.setupvalue(conn.Function, i, 0)
					end
				end
			end
		end)
	end

	-- a tap starts a burst
	rapidM.track(UIS.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if Cfg.rapidFire then
				tapBurstTime = tick() + 1.5   -- unloads for 1.5 seconds on a single tap
				local gun = getGun()
				if gun then patchGun(gun) end
			end
		end
	end))

	-- the firing loop
	rapidM.track(RunService.Heartbeat:Connect(function()
		if Cfg.rapidFire and tick() < tapBurstTime then
			local gun = getGun()
			if gun then
				patchGun(gun)
				gun:Activate()
			end
		end
	end))
	return rapidM
end

------------------------------------------------------------------ chat: make it visible, log it, copy the log
local Chat = { lines = {} }
local function buildChat()
	local m = newModule("chat")
	local TCS = game:GetService("TextChatService")
	local SG = game:GetService("StarterGui")
	function Chat.copy()
		if setclipboard then
			pcall(setclipboard, table.concat(Chat.lines, "\n"))
			toast("copied " .. #Chat.lines .. " chat messages", 2.5, Color3.fromRGB(110, 255, 150))
		else
			toast("your executor can't copy to the clipboard", 3, Color3.fromRGB(255, 120, 120))
		end
	end
	local function addLine(display, user, text)
		if not Cfg.chatLog then return end
		Chat.lines[#Chat.lines + 1] = os.date("[%H:%M:%S] ") .. display .. (user ~= "" and (" (@" .. user .. ")") or "") .. ": " .. tostring(text)
		if #Chat.lines > 400 then table.remove(Chat.lines, 1) end
	end
	local modern = false
	pcall(function() modern = (TCS.ChatVersion == Enum.ChatVersion.TextChatService) end)
	if modern then
		pcall(function()
			m.track(TCS.MessageReceived:Connect(function(msg)
				local src = msg.TextSource
				local pl = src and Players:GetPlayerByUserId(src.UserId)
				addLine(pl and pl.DisplayName or "system", pl and pl.Name or "", msg.Text)
			end))
		end)
	else
		local function hook(p) m.track(p.Chatted:Connect(function(text) addLine(p.DisplayName, p.Name, text) end)) end
		for _, p in ipairs(Players:GetPlayers()) do hook(p) end
		m.track(Players.PlayerAdded:Connect(hook))
	end
	m.launch(function()
		while m.alive do
			task.wait(1)
			if Cfg.chatShow then   -- many games hide the chat, this puts it back
				pcall(function() SG:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true) end)
				pcall(function() TCS.ChatWindowConfiguration.Enabled = true end)
				pcall(function() TCS.ChatInputBarConfiguration.Enabled = true end)
			end
		end
	end)
	return m
end

------------------------------------------------------------------ spinbot
local function buildStick()   -- stays glued to one chosen player (player list -> Stick), through deaths and respawns
	local m = newModule("stick")
	m.track(RunService.Heartbeat:Connect(function(dt)
		local uid = Cfg.stickUserId
		if not uid then return end
		local p = Players:GetPlayerByUserId(tonumber(uid) or -1)
		if not p then return end
		local theirRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local myR = myRoot()
		if not theirRoot or not myR then return end
		if Cfg.stickStop and Lock.isDown(p) then return end   -- they are down: wait, and carry on once they are back up
		local vel = theirRoot.AssemblyLinearVelocity
		local ahead = theirRoot.Position + vel * math.min(dt * 2, 0.08)   -- a touch ahead of a fast runner so it never lags behind
		local look = theirRoot.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = (flat.Magnitude < 0.01) and Vector3.new(0, 0, -1) or flat.Unit
		local target = ahead - flat * Cfg.stickDist + Vector3.new(0, 0.2, 0)
		myR.CFrame = CFrame.new(target, Vector3.new(theirRoot.Position.X, target.Y, theirRoot.Position.Z))
		myR.AssemblyLinearVelocity = vel   -- moves with them instead of fighting the physics
		myR.AssemblyAngularVelocity = Vector3.zero
	end))
	return m
end

local function buildSpin()
	local m = newModule("spin")
	local angle = 0
	local wasOn = false
	m.track(RunService.Heartbeat:Connect(function(dt)
		local root, hum = myRoot(), myHum()
		if not Cfg.spin or not root or not hum or hum.Health <= 0 then
			if wasOn and hum then hum.AutoRotate = true; wasOn = false end
			return
		end
		wasOn = true
		hum.AutoRotate = false
		local mode = Cfg.spinMode
		local step
		if mode == "Backwards" then step = -Cfg.spinSpeed
		elseif mode == "Jitter" then step = (math.random() < 0.5 and 1 or -1) * math.random(60, 180) / dt
		elseif mode == "Random" then step = math.random(-Cfg.spinSpeed, Cfg.spinSpeed)
		else step = Cfg.spinSpeed end
		root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(step * dt), 0)
	end))
	m.onStop = function() local hum = myHum(); if hum then hum.AutoRotate = true end end
	return m
end

------------------------------------------------------------------ trails (two looks, on yourself and / or others)
local function buildTrails()
	local m = newModule("trails")
	local objs = setmetatable({}, { __mode = "k" })
	local function destroyFx(o)
		for _, k in ipairs({ "trail", "trail2", "a0", "a1", "a2", "a3", "pe" }) do
			if o[k] then pcall(function() o[k]:Destroy() end); o[k] = nil end
		end
		if o.extra then
			for _, e in ipairs(o.extra) do pcall(function() e:Destroy() end) end
			o.extra = nil; o.limbTrails = nil
		end
	end
	local function want(p)
		if p == LP then return Cfg.trailSelf end
		return Cfg.trailOthers and espAllowed(p)
	end
	local function mkTrail(parent, a0, a1)
		local t = Instance.new("Trail")
		t.Attachment0 = a0; t.Attachment1 = a1; t.MinLength = 0.05; t.FaceCamera = true; t.Parent = parent
		return t
	end
	local function att(parent, pos)
		local a = Instance.new("Attachment"); a.Position = pos; a.Parent = parent
		return a
	end
	local function build(o, hrp, style)
		if style == "Ribbon" then   -- wide flat ribbon on the ground behind them
			o.a0 = att(hrp, Vector3.new(-1.2, -2.7, 0)); o.a1 = att(hrp, Vector3.new(1.2, -2.7, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1); o.trail.FaceCamera = false
		elseif style == "Neon" then   -- two glowing lines
			o.a0 = att(hrp, Vector3.new(-0.9, 0.5, 0)); o.a1 = att(hrp, Vector3.new(-0.9, -0.5, 0))
			o.a2 = att(hrp, Vector3.new(0.9, 0.5, 0)); o.a3 = att(hrp, Vector3.new(0.9, -0.5, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1); o.trail2 = mkTrail(hrp, o.a2, o.a3)
		elseif style == "Limbs" then   -- old trail 1: every body part trails back to the root
			o.extra, o.limbTrails = {}, {}
			local a1 = att(hrp, Vector3.zero)
			o.extra[#o.extra + 1] = a1
			for _, part in ipairs(hrp.Parent:GetChildren()) do
				if part:IsA("BasePart") and part ~= hrp then
					local a0 = att(part, Vector3.zero)
					local tr = Instance.new("Trail")
					tr.Texture = "rbxassetid://1390780157"
					tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Parent = part
					o.extra[#o.extra + 1] = a0; o.extra[#o.extra + 1] = tr
					o.limbTrails[#o.limbTrails + 1] = tr
				end
			end
		elseif style == "Comet" then   -- short tail with a cloud of sparks
			o.a0 = att(hrp, Vector3.new(0, 1, 0)); o.a1 = att(hrp, Vector3.new(0, -1, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1)
			o.pe = Instance.new("ParticleEmitter")
			o.pe.Rate = 60; o.pe.Lifetime = NumberRange.new(0.4, 0.9); o.pe.Speed = NumberRange.new(1, 4)
			o.pe.SpreadAngle = Vector2.new(180, 180); o.pe.LightEmission = 1; o.pe.Drag = 2
			o.pe.Size = NumberSequence.new(0.35, 0); o.pe.Transparency = NumberSequence.new(0.1, 1); o.pe.Parent = hrp
		else   -- Smooth
			o.a0 = att(hrp, Vector3.new(0, 1, 0)); o.a1 = att(hrp, Vector3.new(0, -1, 0))
			o.trail = mkTrail(hrp, o.a0, o.a1)
		end
	end
	local function upd(p, t)
		local o = objs[p]
		local c = p.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not Cfg.trail or not hrp or not hum or hum.Health <= 0 or not want(p) then
			if o then destroyFx(o); objs[p] = nil end
			return
		end
		if not o or o.root ~= hrp or o.style ~= Cfg.trailStyle then
			if o then destroyFx(o) end
			o = { root = hrp, style = Cfg.trailStyle }
			objs[p] = o
			build(o, hrp, Cfg.trailStyle)
		end
		local seq
		if Cfg.trailRainbow or Cfg.trailStyle == "Neon" and Cfg.trailRainbow then
			seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHSV((t * 0.25) % 1, 0.85, 1)), ColorSequenceKeypoint.new(1, Color3.fromHSV((t * 0.25 + 0.4) % 1, 0.85, 1)) })
		else
			local c1 = C3(Cfg.trailColor)
			seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(1, C3(Cfg.trailColor2)) })
		end
		if Cfg.trailStyle == "Limbs" then
			local lseq = Cfg.trailRainbow and seq or ColorSequence.new(C3(Cfg.trailColor))
			for _, tr in ipairs(o.limbTrails or {}) do tr.Color = lseq; tr.Lifetime = Cfg.trailFade end
			return
		end
		local th = Cfg.trailThick
		if Cfg.trailStyle == "Gradient" then   -- old trail 2: gradient line on the root that thins out
			th = 1
			if o.trail then
				o.trail.Transparency = NumberSequence.new(0, 0); o.trail.LightEmission = 0.2; o.trail.Brightness = 10
				o.trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(Cfg.trailThick, 0.05, 5)), NumberSequenceKeypoint.new(1, 0) })
			end
		end
		for _, tr in ipairs({ o.trail, o.trail2 }) do
			if tr then
				tr.Color = seq; tr.Lifetime = Cfg.trailFade
				tr.LightEmission = (Cfg.trailStyle == "Smooth") and 0.4 or 1
				tr.Transparency = NumberSequence.new(Cfg.trailAlpha, 1)
				tr.WidthScale = NumberSequence.new(1, 0.15)
			end
		end
		if Cfg.trailStyle == "Ribbon" then
			if o.a0 then o.a0.Position = Vector3.new(-th, -2.7, 0); o.a1.Position = Vector3.new(th, -2.7, 0) end
		elseif Cfg.trailStyle == "Neon" then
			if o.a0 then o.a0.Position = Vector3.new(-th, 0.5, 0); o.a1.Position = Vector3.new(-th, -0.5, 0); o.a2.Position = Vector3.new(th, 0.5, 0); o.a3.Position = Vector3.new(th, -0.5, 0) end
		else
			if o.a0 then o.a0.Position = Vector3.new(0, th, 0); o.a1.Position = Vector3.new(0, -th, 0) end
		end
		if o.pe then o.pe.Color = seq; o.pe.Enabled = hrp.AssemblyLinearVelocity.Magnitude > 2 end
		if Cfg.trailSparks and not o.pe and Cfg.trailStyle ~= "Comet" then
			-- extra sparks on any style
			o.pe = Instance.new("ParticleEmitter")
			o.pe.Rate = 24; o.pe.Lifetime = NumberRange.new(0.4, 0.9); o.pe.Speed = NumberRange.new(0.5, 2.5)
			o.pe.SpreadAngle = Vector2.new(180, 180); o.pe.LightEmission = 1; o.pe.Drag = 2
			o.pe.Size = NumberSequence.new(0.28, 0); o.pe.Transparency = NumberSequence.new(0.15, 1); o.pe.Parent = hrp
		elseif not Cfg.trailSparks and o.pe and Cfg.trailStyle ~= "Comet" then
			o.pe:Destroy(); o.pe = nil
		end
	end
	m.launch(function()
		while m.alive do
			task.wait(0.1)
			local t = tick()
			for _, p in ipairs(Players:GetPlayers()) do pcall(upd, p, t) end
			for p, o in pairs(objs) do
				if not p.Parent then destroyFx(o); objs[p] = nil end
			end
		end
	end)
	m.onStop = function() for _, o in pairs(objs) do destroyFx(o) end end
	return m
end

------------------------------------------------------------------ chams: body + gun, on others / yourself / both
local function buildChams2()
	local m = newModule("chams2")
	local g = m.gui("DarkeyeChams", 4)
	local objs = setmetatable({}, { __mode = "k" })
	local function style(h, fillHex, outHex, fillT, shader, t)
		h.DepthMode = (Cfg.chamsDepth == "Occluded") and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
		local fc, ft = C3(fillHex), fillT
		if shader == "Pulse" then ft = math.clamp(ft + math.sin(t * 3) * 0.25, 0, 1)
		elseif shader == "Rainbow" then fc = Color3.fromHSV((t * 0.3) % 1, 0.8, 1)
		elseif shader == "Glow" then ft = math.clamp(ft * 0.5, 0, 1) end
		h.FillColor = fc; h.OutlineColor = (shader == "Rainbow") and fc or C3(outHex)
		h.FillTransparency = Cfg.meshFill and ft or 1; h.OutlineTransparency = 0
		h.Enabled = true
	end
	local function includes(p, sel)
		if p == LP then return sel == "Self" or sel == "Both" end
		return (sel == "Others" or sel == "Both") and espAllowed(p)
	end
	m.launch(function()
		while m.alive do
			task.wait(Cfg.perfMode and 0.25 or 0.12)
			local t = tick()
			for _, p in ipairs(Players:GetPlayers()) do
				local o = objs[p]
				local c = p.Character
				local hum = c and c:FindFirstChildOfClass("Humanoid")
				local alive = c and hum and hum.Health > 0
				if Cfg.chams and alive and includes(p, Cfg.chamsTarget) then
					if not o then o = {}; objs[p] = o end
					if not o.body then o.body = Instance.new("Highlight"); o.body.Parent = g end
					o.body.Adornee = c
					style(o.body, Cfg.chamsFill, Cfg.chamsOutline, Cfg.chamsFillT, Cfg.chamsShader, t)
				elseif o and o.body then
					o.body.Enabled = false
				end
				local tool = alive and c:FindFirstChildOfClass("Tool")
				local handle = tool and tool:FindFirstChild("Handle")
				if Cfg.gunChams and handle and includes(p, Cfg.gunTarget) then
					if not o then o = {}; objs[p] = o end
					if not o.gun then o.gun = Instance.new("Highlight"); o.gun.Parent = g end
					o.gun.Adornee = handle
					style(o.gun, Cfg.gunFill, Cfg.gunOutline, Cfg.gunFillT, Cfg.gunShader, t)
				elseif o and o.gun then
					o.gun.Enabled = false
				end
			end
			for p, o in pairs(objs) do
				if not p.Parent then
					pcall(function() if o.body then o.body:Destroy() end; if o.gun then o.gun:Destroy() end end)
					objs[p] = nil
				end
			end
		end
	end)
	return m
end

------------------------------------------------------------------ weather: rain / snow that falls where you are (client only)
local function buildWeather()
	local m = newModule("weather")
	local emitterPart, emitter
	local lastKind = nil
	local function clear()
		if emitterPart then emitterPart:Destroy(); emitterPart = nil; emitter = nil end
	end
	local function make(kind)
		clear()
		emitterPart = Instance.new("Part")
		emitterPart.Anchored = true; emitterPart.CanCollide = false; emitterPart.CanQuery = false; emitterPart.CanTouch = false
		emitterPart.Transparency = 1; emitterPart.Size = Vector3.new(100, 1, 100); emitterPart.Parent = workspace
		emitter = Instance.new("ParticleEmitter")
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Parent = emitterPart
		lastKind = kind
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	m.launch(function()
		while m.alive do
			task.wait(0.25)
			local kind = Cfg.weather
			local cam = CAM()
			if kind == "Off" or not cam then
				if emitterPart then clear(); lastKind = nil end
			else
				if kind ~= lastKind or not emitterPart or not emitterPart.Parent then make(kind) end
				local char = LP.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local pos = root and root.Position or cam.CFrame.Position
				params.FilterDescendantsInstances = { char, emitterPart }
				local top = pos.Y + 55
				local ground = workspace:Raycast(pos, Vector3.new(0, -500, 0), params)
				local groundY = ground and ground.Position.Y or (pos.Y - 20)
				local roofHit = workspace:Raycast(pos, Vector3.new(0, 45, 0), params)
				local roof = roofHit and roofHit.Instance.CanCollide and roofHit.Instance.Transparency < 0.9 and roofHit.Instance.Size.Magnitude > 12 and roofHit or nil   -- indoors: nothing falls on you
				emitterPart.CFrame = CFrame.new(pos.X, top, pos.Z)
				local speed = Cfg.weatherSpeed
				local fall = math.max(top - groundY, 5)
				emitter.Speed = NumberRange.new(speed, speed * 1.15)
				emitter.Lifetime = NumberRange.new(fall / speed, fall / speed)   -- they live exactly as long as it takes to reach the ground
				emitter.Rate = roof and 0 or Cfg.weatherAmount
				emitter.Color = ColorSequence.new(C3(Cfg.weatherColor))
				emitter.Acceleration = Vector3.new(Cfg.weatherWind, 0, 0)
				emitter.LockedToPart = false
				if kind == "Rain" then
					emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
					emitter.Size = NumberSequence.new(Cfg.weatherSize * 0.12)
					emitter.Squash = NumberSequence.new(-6)
					emitter.Transparency = NumberSequence.new(0.35)
					emitter.LightEmission = 0.3
					emitter.Drag = 0
				else
					emitter.Orientation = Enum.ParticleOrientation.FacingCamera
					emitter.Size = NumberSequence.new(Cfg.weatherSize * 0.3)
					emitter.Squash = NumberSequence.new(0)
					emitter.Transparency = NumberSequence.new(0.1)
					emitter.LightEmission = 0.5
					emitter.RotSpeed = NumberRange.new(-60, 60)
					emitter.Drag = 0.4
				end
			end
		end
	end)
	m.onStop = clear
	return m
end

local function mainEvent()
	local gr = RS:FindFirstChild("GameRemotes")
	local ev = gr and gr:FindFirstChild("MainGameEvent")
	if ev and ev:IsA("RemoteEvent") then return ev end
	local mr = RS:FindFirstChild("MainRemotes")
	ev = mr and mr:FindFirstChild("MainRemoteEvent")
	if ev and ev:IsA("RemoteEvent") then return ev end
	for _, d in ipairs(RS:GetDescendants()) do
		if d:IsA("RemoteEvent") then
			local n = d.Name:lower()
			if n == "maingameevent" or n == "mainevent" or n == "mainremoteevent" then return d end
		end
	end
	return nil
end

------------------------------------------------------------------ auto stomp / auto carry: each only acts on one player you pick, from their own small list (not the main player list)
local AutoCombat = { stompTarget = nil, carryTarget = nil, carrying = nil }
function AutoCombat.stompHold(tR)   -- they're down: stand ON their body (not inside the hitbox) and stomp
	local myR = myRoot()
	if not myR or not tR then return end
	local pos = tR.Position + Vector3.new(0, 3, 0)
	if Cfg.rageStance == "Spin around" then
		myR.CFrame = CFrame.new(pos) * CFrame.Angles(0, (tick() * 25) % (math.pi * 2), 0)
	else
		local flat = Vector3.new(tR.CFrame.LookVector.X, 0, tR.CFrame.LookVector.Z)
		if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
		myR.CFrame = CFrame.lookAt(pos, pos + flat.Unit)
	end
	myR.AssemblyLinearVelocity = Vector3.zero; myR.AssemblyAngularVelocity = Vector3.zero
end
function AutoCombat.fightPos(tR)   -- where the ragebot puts you while it's shooting: returns the position and the point to face
	local tp = tR.Position
	local mode = Cfg.rageStance
	if mode == "Stand above" then
		local flat = Vector3.new(tR.CFrame.LookVector.X, 0, tR.CFrame.LookVector.Z)
		if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
		local pos = tp + Vector3.new(0, Cfg.rageHover, 0)
		return pos, pos + flat.Unit
	elseif mode == "Spin around" then
		local a = math.rad(Cfg.rageSpinSpeed) * tick()
		local pos = tp + Vector3.new(math.cos(a) * Cfg.rageSpinRadius, Cfg.rageHover, math.sin(a) * Cfg.rageSpinRadius)
		return pos, Vector3.new(tp.X, pos.Y, tp.Z)
	end
	local pos = (tR.CFrame * CFrame.new(0, 0, Cfg.rageDist)).Position
	return pos, Vector3.new(tp.X, pos.Y, tp.Z)
end
local function buildAutoStomp()
	local m = newModule("autostomp")
	local lastStomp, lastCarry = 0, 0
	local function flag(model, name)
		local be = model:FindFirstChild("BodyEffects")
		local v = be and be:FindFirstChild(name)
		return v and v:IsA("ValueBase") and v.Value or nil
	end
	local function able()
		local c = LP.Character
		if not c then return false end
		if c:FindFirstChild("GRABBING_CONSTRAINT") then return false end
		if flag(c, "Dead") == true then return false end
		if knockedP(LP) then return false end
		return true
	end
	local function near(model, radius)
		local myR = myRoot()
		local r = model and model:FindFirstChild("HumanoidRootPart")
		return myR and r and (myR.Position - r.Position).Magnitude <= radius
	end
	m.track(RunService.Heartbeat:Connect(function()
		if not able() then return end
		local ev = mainEvent()
		if not ev then return end
		local now = tick()
		if Cfg.autoStompOn then
			local p = AutoCombat.stompTarget and Players:GetPlayerByUserId(tonumber(AutoCombat.stompTarget) or -1)
			if not p then   -- nobody picked: the closest knocked player near you counts
				local best, bd = nil, Cfg.autoStompRadius
				for _, pl in ipairs(Players:GetPlayers()) do
					if pl ~= LP and not isWhitelisted(pl) and knockedP(pl) then
						local c2 = pl.Character
						local d = c2 and near(c2, bd) and ((myRoot().Position - c2.HumanoidRootPart.Position).Magnitude)
						if d and d < bd then bd, best = d, pl end
					end
				end
				p = best
			end
			local c = p and p.Character
			if c and near(c, Cfg.autoStompRadius + math.max(Cfg.rageHover, 3)) and (flag(c, "Dead") ~= true) and knockedP(p) then
				local tR2 = c:FindFirstChild("HumanoidRootPart")
				if Cfg.autoStompMove and not Cfg.rageOn and tR2 then AutoCombat.stompHold(tR2) end
				if now - lastStomp > Cfg.autoStompCd then
					lastStomp = now
					pcall(function() ev:FireServer("Stomp") end)
				end
			end
		end
		if Cfg.autoCarryOn then
			-- once you have a hold of someone, leave it alone until you actually let go (fixes it re-firing and dropping them)
			local holding, hc = nil, LP.Character
			if hc then
				for _, pl in ipairs(Players:GetPlayers()) do
					local c2 = pl ~= LP and pl.Character
					if c2 and c2:FindFirstChild("GRABBING_CONSTRAINT") then holding = pl; break end
				end
			end
			if holding then
				AutoCombat.carrying = holding
			elseif AutoCombat.carrying then
				AutoCombat.carrying = nil   -- they were dropped, so a new carry attempt is allowed again
			end
			if not AutoCombat.carrying then
				local p = AutoCombat.carryTarget and Players:GetPlayerByUserId(tonumber(AutoCombat.carryTarget) or -1)
				if not p then
					local best, bd = nil, Cfg.autoCarryRadius
					for _, pl in ipairs(Players:GetPlayers()) do
						if pl ~= LP and not isWhitelisted(pl) and knockedP(pl) then
							local c2 = pl.Character
							local d = c2 and near(c2, bd) and ((myRoot().Position - c2.HumanoidRootPart.Position).Magnitude)
							if d and d < bd then bd, best = d, pl end
						end
					end
					p = best
				end
				local c = p and p.Character
				if c and near(c, Cfg.autoCarryRadius) and now - lastCarry > Cfg.autoCarryCd and (flag(c, "Dead") ~= true) and knockedP(p) then
					lastCarry = now
					pcall(function() ev:FireServer("Grabbing", false) end)
				end
			end
		end
	end))
	return m
end

------------------------------------------------------------------ SILENT AIM (its own button: marks a target without touching your camera; might not work in every game)
function Move.buildRage()   -- stays on the target and shoots. only when EVERY gun is empty does it go to the void, reload all of them, check they're full, and come back
	local m = newModule("rage")
	local target, phase, stompUntil = nil, "fight", 0
	local reloading, reloadT0, lastRel, roamAt, lastEquip = false, 0, {}, 0, 0
	local wasOn, saved, lastStompFire, errOnce, announced = false, nil, 0, false, ""
	local nextShot = 0
	local function deadP(p)
		local be = p and p.Character and p.Character:FindFirstChild("BodyEffects")
		local d = be and be:FindFirstChild("Dead")
		return d and d:IsA("ValueBase") and d.Value == true
	end
	local function valid(p)
		if not p or p == LP or isWhitelisted(p) then return false end
		local c = p.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		if knockedP(p) then return false end
		if c:FindFirstChildOfClass("ForceField") then return false end
		return c:FindFirstChild("HumanoidRootPart") ~= nil
	end
	local function findTarget()   -- the TARGET button's pick wins, otherwise whoever is closest
		local pk = SilentAim.picked
		if pk and pk.Parent and valid(pk) then return pk end
		local myR = myRoot()
		if not myR then return nil end
		local best, bd = nil, math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			if valid(p) then
				local d = (p.Character.HumanoidRootPart.Position - myR.Position).Magnitude
				if d < bd then best, bd = p, d end
			end
		end
		return best
	end
	-- turning it on also turns on silent aim, rapid fire, no spread and infinite range (and puts them back the way they were when it goes off)
	local function force(on)
		if on then
			if not saved then saved = { silentAim = Cfg.silentAim, rapidFire = Cfg.rapidFire, noSpread = Cfg.noSpread, infRange = Cfg.infRange } end
			Cfg.silentAim = true; Cfg.rapidFire = true; Cfg.noSpread = true; Cfg.infRange = true
		elseif saved then
			Cfg.silentAim, Cfg.rapidFire, Cfg.noSpread, Cfg.infRange = saved.silentAim, saved.rapidFire, saved.noSpread, saved.infRange
			saved = nil
		end
		saveCfg()
		for _, fn in ipairs(renderers) do pcall(fn) end
	end
	local function hasCounter(tool)   -- a gun = a tool with an ammo number on it
		local direct = tool:FindFirstChild("Ammo")
		if direct and (direct:IsA("IntValue") or direct:IsA("NumberValue")) then return true end
		for _, d in ipairs(tool:GetDescendants()) do
			local n = d.Name:lower()
			if (n:find("ammo", 1, true) or n:find("clip", 1, true) or n:find("magazine", 1, true)) and not (n:find("max", 1, true) or n:find("total", 1, true) or n:find("reserve", 1, true))
				and (d:IsA("IntValue") or d:IsA("NumberValue")) then return true end
		end
		return false
	end
	local function guns()   -- every gun you carry (equipped + backpack)
		local out = {}
		for _, holder in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and hasCounter(t) then out[#out + 1] = t end
				end
			end
		end
		return out
	end
	local function endReload()
		if reloading then reloading = false; Move.voidHide(false) end
	end
	local function cleanup()
		wasOn = false
		force(false)
		SilentAim.setTarget(SilentAim.picked)
		endReload()
		local hum = myHum()
		if hum then hum.AutoRotate = true end
		target = nil; phase = "fight"; announced = ""
	end
	local function reloadTool(tool)   -- the tool's reload remotes + the game's Reload event + the R key
		for _, r in ipairs(tool:GetDescendants()) do
			if r:IsA("RemoteEvent") then
				local n = r.Name:lower()
				if n:find("reload", 1, true) or n:find("amm", 1, true) then pcall(function() r:FireServer() end) end
			end
		end
		local ev = mainEvent()
		if ev then pcall(function() ev:FireServer("Reload", tool) end) end
		pcall(function()
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, Enum.KeyCode.R, false, game); vim:SendKeyEvent(false, Enum.KeyCode.R, false, game)
		end)
	end
	local function roam()   -- in the void you keep jumping around instead of standing still
		local plat, y, base, myR = Move.voidPlat, Move.voidY, Move.voidBase, myRoot()
		if not (plat and plat.Parent and y and base and myR) then return end
		local p = Vector3.new(base.X + (math.random() - 0.5) * 500, y + 3, base.Z + (math.random() - 0.5) * 500)
		plat.Position = p - Vector3.new(0, 6, 0)
		myR.CFrame = CFrame.new(p); myR.AssemblyLinearVelocity = Vector3.zero; myR.AssemblyAngularVelocity = Vector3.zero
	end
	local function reloadStep(hum, now)   -- reload EVERY gun one after the other, then check that they really are full before leaving the void
		if now - roamAt > 0.12 then roamAt = now; roam() end
		local pending
		for _, t in ipairs(guns()) do
			if toolEmpty(t) then pending = t; break end
		end
		if not pending then
			if now - reloadT0 >= Cfg.rageReloadTime then endReload(); toast("all guns reloaded, back on them", 1.6) end
			return
		end
		if now - reloadT0 > 15 then endReload(); toast("reload took too long, going back", 2.5); return end
		if pending.Parent ~= LP.Character and now - lastEquip > 0.25 then lastEquip = now; pcall(function() hum:EquipTool(pending) end) end
		if pending.Parent == LP.Character and now - (lastRel[pending] or 0) > 0.9 then lastRel[pending] = now; reloadTool(pending) end
	end
	local function fire(tool, tC, tR)
		pcall(function() tool:Activate() end)
		local head = tC:FindFirstChild("Head")
		for _, d in ipairs(tool:GetDescendants()) do
			if d:IsA("RemoteEvent") then
				local n = d.Name:lower()
				if n:find("shoot", 1, true) or n:find("fire", 1, true) or n:find("hit", 1, true) or n:find("gun", 1, true) then
					pcall(function() d:FireServer(head and head.Position or tR.Position, head or tR, tC) end)
				end
			end
		end
	end
	local function step()
		if not Cfg.rageOn then
			if wasOn then cleanup() end
			return
		end
		if not wasOn then
			wasOn = true; force(true); phase = "fight"
			toast("ragebot on. silent aim " .. (SilentAim.GunHandler and "is hooked" or "is NOT hooked (gun module not found in this game)"), 3.5, SilentAim.GunHandler and Color3.fromRGB(110, 255, 150) or Color3.fromRGB(255, 200, 70))
		end
		local myR, hum = myRoot(), myHum()
		if not myR or not hum or hum.Health <= 0 then return end
		local now = tick()
		if reloading then reloadStep(hum, now); return end
		if target and Cfg.rageStompLink and knockedP(target) and not deadP(target) then
			if phase ~= "stomp" then phase = "stomp"; stompUntil = now + 8 end
			if now > stompUntil then target = nil; phase = "fight" end
		elseif not target or not valid(target) or (SilentAim.picked and SilentAim.picked ~= target and valid(SilentAim.picked)) then
			target = findTarget()
			phase = "fight"
		end
		if not target then SilentAim.setTarget(SilentAim.picked); return end
		if announced ~= tostring(target.UserId) then announced = tostring(target.UserId); toast("ragebot target: " .. target.DisplayName, 1.6) end
		local tC = target.Character
		local tR = tC and tC:FindFirstChild("HumanoidRootPart")
		if not tR then target = nil; return end
		hum.AutoRotate = false
		if phase == "stomp" then   -- they're down: stand on their body and stomp
			local tool0 = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
			if tool0 and now - lastEquip > 0.3 then lastEquip = now; pcall(function() hum:UnequipTools() end) end   -- hands free so the stomp isn't blocked by a gun
			AutoCombat.stompHold(tR)
			if now - lastStompFire > Cfg.autoStompCd then
				lastStompFire = now
				local ev = mainEvent()
				if ev then pcall(function() ev:FireServer("Stomp") end) end
			end
			return
		end
		SilentAim.setTarget(target)
		if not Cfg.silentAim then Cfg.silentAim = true end
		local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
		if Cfg.rageReload then
			local gs = guns()
			if #gs > 0 then
				local ready
				for _, t in ipairs(gs) do if not toolEmpty(t) then ready = t; break end end
				if not ready then   -- EVERY gun is empty: only now do we leave
					reloading = true; reloadT0 = now; lastRel = {}; roamAt = 0
					Move.voidHide(true)
					return
				end
				if (not tool or not hasCounter(tool) or toolEmpty(tool)) and Cfg.rageSwitch then   -- this one is dry: grab one that still has ammo
					if now - lastEquip > 0.25 then lastEquip = now; pcall(function() hum:EquipTool(ready) end) end
					return
				end
			end
		end
		if not tool then
			if Cfg.rageSwitch and now - lastEquip > 0.25 then
				lastEquip = now
				local bp = LP:FindFirstChild("Backpack")
				local t1 = bp and bp:FindFirstChildOfClass("Tool")
				if t1 then pcall(function() hum:EquipTool(t1) end) end
			end
			return
		end
		local pos, face = AutoCombat.fightPos(tR)   -- you just stay on them and keep shooting
		myR.CFrame = CFrame.lookAt(pos, face)
		myR.AssemblyLinearVelocity = Vector3.zero; myR.AssemblyAngularVelocity = Vector3.zero
		if now >= nextShot then
			nextShot = now + 0.05
			fire(tool, tC, tR)
		end
	end
	m.track(RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok and not errOnce then   -- shows the first error instead of failing silently
			errOnce = true
			warn("[darkeye ragebot] " .. tostring(err))
			toast("ragebot error: " .. tostring(err), 8, Color3.fromRGB(255, 120, 120))
		end
	end))
	m.track(RunService.RenderStepped:Connect(function()   -- the camera stays on their head
		if not (Cfg.rageOn and target and phase ~= "stomp" and not reloading) then return end
		local cam = CAM()
		local h = target.Character and (target.Character:FindFirstChild("Head") or target.Character:FindFirstChild("HumanoidRootPart"))
		if cam and h then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, h.Position) end
	end))
	m.onStop = cleanup
	return m
end

function Move.buildFeeds()   -- kill feed, who-hit-me feed, auto rejoin
	local m = newModule("feeds")
	local g = m.gui("DarkeyeFeeds", 870)
	local list = Instance.new("Frame")
	list.BackgroundTransparency = 1; list.Position = UDim2.new(0, 10, 0.35, 0); list.Size = UDim2.fromOffset(260, 200); list.Parent = g
	local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 2); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = list
	local n = 0
	local function push(text, col)
		n = n + 1
		local kids = {}
		for _, c in ipairs(list:GetChildren()) do if c:IsA("TextLabel") then kids[#kids + 1] = c end end
		if #kids >= 8 then
			table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
			kids[1]:Destroy()
		end
		local l = Instance.new("TextLabel")
		l.BackgroundColor3 = Color3.fromRGB(10, 10, 14); l.BackgroundTransparency = 0.25; l.BorderSizePixel = 0
		l.Size = UDim2.fromOffset(0, 16); l.AutomaticSize = Enum.AutomaticSize.X; l.LayoutOrder = n
		l.Text = " " .. text .. " "; l.TextSize = 11; l.Font = Enum.Font.GothamMedium; l.TextColor3 = col; l.Parent = list
		task.delay(6, function() if l.Parent then l:Destroy() end end)
	end
	local function guessAttacker(hum, pos)   -- the game's own "creator" tag if it has one, otherwise the nearest player holding a tool and facing that spot
		local tag = hum:FindFirstChild("creator")
		if tag and typeof(tag.Value) == "Instance" and tag.Value:IsA("Player") then return tag.Value end
		local best, bs = nil, math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			if p ~= LP and r and ch:FindFirstChildOfClass("Tool") then
				local v = pos - r.Position
				local d = v.Magnitude
				if d > 0.1 and d < 400 then
					local dot = r.CFrame.LookVector:Dot(v.Unit)
					if dot > 0.6 and d * (2 - dot) < bs then best, bs = p, d * (2 - dot) end
				end
			end
		end
		return best
	end
	local function hookMine(ch)
		local hum = ch:WaitForChild("Humanoid", 10)
		if not hum then return end
		local last = hum.Health
		m.track(hum.HealthChanged:Connect(function(hp)
			local d = last - hp
			last = hp
			if d >= 1 and Cfg.hitMeFeed then
				local root = ch:FindFirstChild("HumanoidRootPart")
				local who = root and guessAttacker(hum, root.Position)
				push((who and who.DisplayName or "someone") .. " hit you  -" .. math.floor(d + 0.5), Color3.fromRGB(255, 120, 120))
			end
		end))
	end
	local function watch(p)
		local function onChar(ch)
			local hum = ch:WaitForChild("Humanoid", 10)
			if not hum then return end
			local told = false
			local function who()
				local root = ch:FindFirstChild("HumanoidRootPart")
				local k = root and guessAttacker(hum, root.Position)
				return (k ~= p) and k or nil
			end
			m.track(hum.Died:Connect(function()
				if told or not Cfg.killFeed then return end
				told = true
				local k = who()
				push(k and (k.DisplayName .. " killed " .. p.DisplayName) or (p.DisplayName .. " died"), (k == LP) and Color3.fromRGB(110, 255, 150) or Color3.fromRGB(235, 235, 245))
			end))
			local be = ch:FindFirstChild("BodyEffects")
			local ko = be and be:FindFirstChild("K.O")
			if ko then
				m.track(ko.Changed:Connect(function(v)
					if v == true and Cfg.killFeed then
						local k = who()
						push(k and (k.DisplayName .. " knocked " .. p.DisplayName) or (p.DisplayName .. " got knocked"), (k == LP) and Color3.fromRGB(110, 255, 150) or Color3.fromRGB(255, 200, 70))
					end
				end))
			end
		end
		if p.Character then task.spawn(onChar, p.Character) end
		m.track(p.CharacterAdded:Connect(function(ch) task.spawn(onChar, ch) end))
	end
	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	m.track(Players.PlayerAdded:Connect(watch))
	if LP.Character then task.spawn(hookMine, LP.Character) end
	m.track(LP.CharacterAdded:Connect(function(ch) task.spawn(hookMine, ch) end))
	local rejoining = false
	m.track(game:GetService("GuiService").ErrorMessageChanged:Connect(function(msg)   -- kicked / disconnected: the error box shows up, we rejoin
		if not Cfg.autoRejoin or rejoining or tostring(msg or "") == "" then return end
		rejoining = true
		task.delay(1.5, function()
			local TS = game:GetService("TeleportService")
			if Cfg.rejoinSame then pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end) else pcall(function() TS:Teleport(game.PlaceId, LP) end) end
			task.wait(8)   -- that server may be gone: fall back to any server
			pcall(function() TS:Teleport(game.PlaceId, LP) end)
		end)
	end))
	return m
end

function Move.buildWrench()   -- inf range / no spread / rapid fire: hooks the game's gun module (names in any letter case, e.g. da hood's getAim + shoot)
	local m = newModule("wrench")
	local AIM_NAMES = { "getaim", "getaimdirection", "getdirection" }
	local SHOT_NAMES = { "trace", "shoot", "raycast", "fire" }
	local HINTS = { "gun", "weapon", "shoot" }
	local wrapped = {}
	local function fnField(t, n)   -- returns the function and its real key, whatever the letter case
		local want = string.lower(n)
		local fn, key
		pcall(function()
			for k, v in pairs(t) do
				if type(k) == "string" and type(v) == "function" and string.lower(k) == want then fn, key = v, k; break end
			end
		end)
		if not fn then
			local ok, v = pcall(function() return t[n] end)
			if ok and type(v) == "function" then fn, key = v, n end
		end
		if not fn then   -- class-style modules: the functions sit behind a metatable, so pairs() can't see them. try the usual spellings
			local CAMEL = { getaim = "getAim", getaimdirection = "getAimDirection", getdirection = "getDirection" }
			for _, k in ipairs({ CAMEL[want] or want, want:sub(1, 1):upper() .. want:sub(2), want }) do
				local ok2, v2 = pcall(function() return t[k] end)
				if ok2 and type(v2) == "function" then fn, key = v2, k; break end
			end
		end
		return fn, key
	end
	local function score(mod, name)
		if type(mod) ~= "table" then return 0 end
		local aimKey, shots = nil, {}
		for _, n in ipairs(AIM_NAMES) do
			if not aimKey then local f, k = fnField(mod, n); if f then aimKey = k end end
		end
		for _, n in ipairs(SHOT_NAMES) do local f, k = fnField(mod, n); if f then shots[#shots + 1] = k end end
		if not aimKey or #shots == 0 then return 0 end
		local sc = 1 + #shots
		if name:lower():find("gun", 1, true) then sc = sc + 5 end
		return sc, aimKey, shots
	end
	local function modules()
		local list, seen = {}, {}
		local function add(x) if not seen[x] then seen[x] = true; list[#list + 1] = x end end
		pcall(function()   -- da hood keeps it right here
			local mm = RS:FindFirstChild("Modules")
			local gh = mm and mm:FindFirstChild("GunHandler")
			if gh and gh:IsA("ModuleScript") then add(gh) end
		end)
		if getloadedmodules then
			local ok, l = pcall(getloadedmodules)
			if ok and l then for _, mm in ipairs(l) do add(mm) end end
		end
		for _, d in ipairs(RS:GetDescendants()) do
			if d:IsA("ModuleScript") then
				local n = d.Name:lower()
				for _, h in ipairs(HINTS) do if n:find(h, 1, true) then add(d); break end end
			end
		end
		return list
	end
	local function find()
		local best, bs
		for _, ms in ipairs(modules()) do
			if typeof(ms) == "Instance" and ms:IsA("ModuleScript") then
				local ok, mod = pcall(require, ms)
				if ok then
					local sc, aim, shots = score(mod, ms.Name)
					if sc > 0 and (not bs or sc > bs) then best, bs = { mod = mod, aim = aim, shots = shots, ms = ms }, sc end
				end
			end
		end
		return best
	end
	local function crosshairDir(origin)   -- straight at what your crosshair (or cursor on pc) is on: no spread
		local cam = CAM()
		if not cam then return nil end
		local vp = cam.ViewportSize
		local sp = isPC() and UIS:GetMouseLocation() or Vector2.new(vp.X / 2, vp.Y / 2)
		local ray = cam:ViewportPointToRay(sp.X, sp.Y)
		local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { LP.Character }
		local r = workspace:Raycast(ray.Origin, ray.Direction * 3000, rp)
		local pt = r and r.Position or (ray.Origin + ray.Direction * 3000)
		local d = pt - origin
		return d.Magnitude > 0.01 and d.Unit or nil
	end
	local function install()
		if #wrapped > 0 then return true end
		local f = find()
		if not f then return false end
		if setreadonly then pcall(setreadonly, f.mod, false) end
		local aimFn = fnField(f.mod, f.aim)
		if not aimFn then return false end
		for _, n in ipairs(f.shots) do
			local orig = fnField(f.mod, n)
			local w = function(params, ...)
				local silentOn = false
				if type(params) == "table" and not params.Precomputed then
					if Cfg.infRange then params.Range = Cfg.infRangeDist end
					if Cfg.noSpread and params.Hit == nil and params.AimLockPart == nil then
						local o = params.ForcedOrigin
						if typeof(o) == "Vector3" then
							local dir
							if Cfg.silentAim then   -- silent aim's own direction already points at the target
								local okA, aim = pcall(aimFn, o)
								if okA and typeof(aim) == "Vector3" and aim.Magnitude > 0 then dir = aim.Unit end
							end
							dir = dir or crosshairDir(o)
							if dir then params.AimPosition = o + dir * math.min(params.Range or 1000, 3000) end
						end
					end
				end
				local a, b, c = orig(params, ...)
				if type(params) == "table" and typeof(params.ForcedOrigin) == "Vector3" and typeof(params.AimPosition) == "Vector3" then
					local o = params.ForcedOrigin
					if Cfg.noSpread then   -- what we tell the server we hit is the exact straight line, not the spread one
						local d = params.AimPosition - o
						if d.Magnitude > 0.01 then
							local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { LP.Character }
							local r = workspace:Raycast(o, d.Unit * (params.Range or 1000), rp)
							if r then a, b, c = r.Position, r.Instance, r.Normal end
						end
					end
					if Cfg.rapidFire and not Cfg.oneTap and params.Handle and typeof(a) == "Vector3" then   -- extra shot packets per tap (1tap already does this itself)
						local ev = mainEvent()
						if ev then
							for i = 1, 3 do
								task.delay(i * 0.04, function() pcall(function() ev:FireServer("ShootGun", params.Handle, o, a, b, c) end) end)
							end
						end
					end
				end
				return a, b, c
			end
			if pcall(function() f.mod[n] = w end) then wrapped[#wrapped + 1] = { mod = f.mod, name = n, orig = orig, w = w } end
		end
		if #wrapped > 0 then toast("gun hooks in: " .. f.ms.Name .. " (" .. table.concat(f.shots, ", ") .. ")", 3, Color3.fromRGB(110, 255, 150)) end
		return #wrapped > 0
	end
	m.launch(function()
		for _ = 1, 15 do
			if not m.alive or install() then break end
			task.wait(2)
		end
	end)
	m.onStop = function()
		for _, x in ipairs(wrapped) do pcall(function() if x.mod[x.name] == x.w then x.mod[x.name] = x.orig end end) end
	end
	return m
end


function Move.buildVelDesync()   -- velocity desync: the fake velocity is set after physics (Heartbeat, that's what gets sent) and your real one is put back before the next physics step
	local m = newModule("veldesync")
	local saved
	m.track(RunService.Heartbeat:Connect(function()
		if not Cfg.velDesync then saved = nil; return end
		local r = myRoot()
		if not r then return end
		saved = r.AssemblyLinearVelocity
		local a = Cfg.velDesyncPower
		local mode = Cfg.velDesyncMode
		local v
		if mode == "Up" then v = Vector3.new(0, a, 0)
		elseif mode == "Sideways" then
			local ang = math.random() * math.pi * 2
			v = Vector3.new(math.cos(ang) * a, 0, math.sin(ang) * a)
		else
			local ang, el = math.random() * math.pi * 2, (math.random() - 0.5) * 2
			v = Vector3.new(math.cos(ang) * a, el * a, math.sin(ang) * a)
		end
		r.AssemblyLinearVelocity = v
	end))
	m.track(RunService.RenderStepped:Connect(function()
		if saved then
			local r = myRoot()
			if r then r.AssemblyLinearVelocity = saved end
			saved = nil
		end
	end))
	m.onStop = function()
		if saved then local r = myRoot(); if r then r.AssemblyLinearVelocity = saved end; saved = nil end
	end
	return m
end

function Move.buildNoTurn()   -- "don't turn my body": runs right after the camera script every frame, so shiftlock can't spin you to face the camera
	local m = newModule("noturn")
	local on, yaw = false, nil
	local BN = "DarkeyeNoTurn"
	pcall(function() RunService:UnbindFromRenderStep(BN) end)
	RunService:BindToRenderStep(BN, Enum.RenderPriority.Camera.Value + 1, function()
		local hum, root = myHum(), myRoot()
		if not Cfg.lockNoBodyTurn or Cfg.rageOn or not hum or not root or hum.Health <= 0 then
			if on then
				on = false; yaw = nil
				if hum then pcall(function() hum.AutoRotate = true end) end
			end
			return
		end
		on = true
		pcall(function() hum.AutoRotate = false; hum.RotationType = Enum.RotationType.MovementRelative end)
		local md = hum.MoveDirection
		local lv = root.CFrame.LookVector
		local cur = Vector3.new(lv.X, 0, lv.Z)
		cur = cur.Magnitude > 0.01 and cur.Unit or Vector3.new(0, 0, -1)
		if md.Magnitude > 0.05 then
			local want = Vector3.new(md.X, 0, md.Z).Unit
			local mix = cur:Lerp(want, 0.4)
			yaw = mix.Magnitude > 0.05 and mix.Unit or want   -- smooth turn toward where you walk
		end
		yaw = yaw or cur   -- standing still: keep facing the way you were
		root.CFrame = CFrame.lookAt(root.Position, root.Position + yaw)
	end)
	m.onStop = function()
		pcall(function() RunService:UnbindFromRenderStep(BN) end)
		local h = myHum(); if h then pcall(function() h.AutoRotate = true end) end
	end
	return m
end

function Move.buildNJC()   -- no jump cooldown + infinite jump (the same idea as the r9qbx script: press = jump, no matter what the game's cooldown says)
	local m = newModule("njc")
	local held, airPress, lastJump, bound = false, false, 0, false
	local function press() held = true; airPress = true end
	local function release() held = false end
	m.track(UIS.InputBegan:Connect(function(i, gp)
		if i.KeyCode == Enum.KeyCode.Space and not UIS:GetFocusedTextBox() then press() end
	end))
	m.track(UIS.InputEnded:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.Space then release() end
	end))
	local function bindBtn()   -- the touch jump button
		if bound then return end
		local pg = LP:FindFirstChild("PlayerGui")
		local tg = pg and pg:FindFirstChild("TouchGui")
		local fr = tg and tg:FindFirstChild("TouchControlFrame")
		local jb = fr and fr:FindFirstChild("JumpButton")
		if not jb then return end
		bound = true
		m.track(jb.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then press() end end))
		m.track(jb.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then release() end end))
	end
	local function doJump(hum, root)
		lastJump = tick()
		local power = 50
		pcall(function()
			if hum.UseJumpPower then power = hum.JumpPower else power = math.sqrt(2 * workspace.Gravity * hum.JumpHeight) end
		end)
		if not power or power <= 0 then power = 50 end
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, power, v.Z)
	end
	local acc = 0
	m.track(RunService.Heartbeat:Connect(function(dt)
		if not (Cfg.noJumpCd or Cfg.infJump) then airPress = false; return end
		acc = acc + dt
		if acc > 1.5 then acc = 0; pcall(bindBtn) end
		local hum, root = myHum(), myRoot()
		if not hum or not root or hum.Health <= 0 then airPress = false; return end
		local now = tick()
		local grounded = hum.FloorMaterial ~= Enum.Material.Air
		if grounded then
			airPress = false
			if Cfg.noJumpCd and held and now - lastJump >= Cfg.njcGap then doJump(hum, root) end
		elseif Cfg.infJump and airPress and now - lastJump >= 0.1 then
			airPress = false
			doJump(hum, root)
		end
	end))
	return m
end

function Move.buildOneTap()   -- extra shot packets on every hit your gun registers (found with a wide, case-insensitive scan, nothing is dumped)
	local m = newModule("onetap")
	local remote, layout, hooked
	local function ci(s, sub) return string.find(string.lower(s), sub, 1, true) ~= nil end
	local function scanRemote()
		local known = {
			{ "GameRemotes", "MainGameEvent", "9arg" },
			{ "MainRemotes", "MainRemoteEvent", "12arg" },
			{ nil, "MainEvent", "7arg" },
		}
		for _, k in ipairs(known) do
			local par = k[1] and RS:FindFirstChild(k[1]) or RS
			local r = par and par:FindFirstChild(k[2])
			if r and (r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent")) then remote, layout = r, k[3]; return true end
		end
		for _, d in ipairs(RS:GetDescendants()) do   -- wide: any remote that hints at a shot, layout guessed from its name
			if d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") then
				for _, h in ipairs({ "shoot", "gun", "fire", "weapon", "bullet", "main" }) do
					if ci(d.Name, h) then
						local n = string.lower(d.Name)
						remote = d
						layout = n:find("mainremote", 1, true) and "12arg" or ((n:find("mainevent", 1, true) and not n:find("game", 1, true)) and "7arg" or "9arg")
						return true
					end
				end
			end
		end
		return false
	end
	local function findShoot()   -- same idea as the reference: every module that looks like a gun module is scored by how many shoot-ish functions it has, best one wins
		local best, bestEv
		for _, ms in ipairs(ScanUtil.hintedModules({ "gun", "weapon", "handler", "gh", "shoot", "firearm", "bullet", "ballistic", "trace" })) do
			local ok, mod = pcall(require, ms)
			if ok and type(mod) == "table" then
				local ev = 0
				pcall(function()
					for k, v in pairs(mod) do
						if type(k) == "string" and type(v) == "function" then
							local key = string.lower(k)
							if key:find("shoot", 1, true) or key:find("trace", 1, true) or key:find("aim", 1, true) or key:find("fire", 1, true) or key:find("raycast", 1, true) then ev = ev + 1 end
						end
					end
				end)
				if ev > 0 and (not bestEv or ev > bestEv) then
					local fnKey
					for _, want in ipairs({ "shoot", "fire", "trace", "raycast" }) do
						pcall(function()
							for k, v in pairs(mod) do
								if not fnKey and type(k) == "string" and type(v) == "function" and string.lower(k) == want then fnKey = k end
							end
						end)
						if fnKey then break end
					end
					if fnKey then best, bestEv = { mod, fnKey }, ev end
				end
			end
		end
		if best then return best[1], best[2], rawget(best[1], best[2]) or best[1][best[2]] end
	end
	local function fireExtra(handle, origin, hitPos, hitPart, normal, range, damage, count)
		local cam = workspace.CurrentCamera
		for i = 1, count do
			if layout == "9arg" then
				pcall(function() remote:FireServer("ShootGun", handle, origin, nil, hitPos, hitPart, normal, range, damage) end)
			elseif layout == "12arg" then
				local viewData = { cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 0.5, cam.CFrame.LookVector, hitPos }
				pcall(function() remote:FireServer("ShootGun", handle, origin, nil, hitPos, hitPart, normal, range, damage, hitPos, hitPart, viewData) end)
			else
				local ts = workspace:GetServerTimeNow()
				pcall(function() remote:FireServer("ShootGun", handle, origin, hitPos, hitPart, normal, ts) end)
			end
			if i < count then task.wait(0.01) end
		end
	end
	local function install()
		if hooked then return true end
		if not scanRemote() then return false end
		local mod, key, orig = findShoot()
		if not mod or type(orig) ~= "function" then return false end
		if setreadonly then pcall(setreadonly, mod, false) end
		local w = function(data, ...)
			local a, b, c = orig(data, ...)
			if m.alive and Cfg.oneTap and typeof(a) == "Vector3" and typeof(b) == "Instance" and type(data) == "table" and data.Handle then
				local handle = data.Handle
				local tool = handle.Parent
				if tool and tool:IsA("Tool") then
					local range = (type(data.Range) == "number" and data.Range) or (tool:FindFirstChild("Range") and tool.Range.Value) or 250
					local damage = (tool:FindFirstChild("Damage") and tool.Damage.Value) or 34
					local origin = data.ForcedOrigin or handle.Position
					local normal = c or Vector3.new(0, 1, 0)
					task.spawn(function()
						task.wait()
						fireExtra(handle, origin, a, b, normal, range, damage, Cfg.oneTapExtra)
					end)
				end
			end
			return a, b, c
		end
		if pcall(function() mod[key] = w end) then hooked = { mod = mod, key = key, orig = orig, w = w }; return true end
		return false
	end
	function Move.oneTapCheck()   -- called when you switch 1tap on: tells you if it found the gun module + remote
		task.spawn(function()
			local ok = install()
			if ok and hooked then
				toast("1tap hooked: " .. tostring(hooked.key) .. "  ->  " .. tostring(remote and remote.Name) .. " (" .. tostring(layout) .. ")", 4, Color3.fromRGB(110, 255, 150))
			else
				toast("1tap: couldn't find this game's gun module or shoot remote", 4, Color3.fromRGB(255, 200, 70))
			end
		end)
	end
	m.launch(function()
		for _ = 1, 15 do
			if not m.alive or install() then break end
			task.wait(2)
		end
	end)
	m.onStop = function()
		if hooked then pcall(function() if hooked.mod[hooked.key] == hooked.w then hooked.mod[hooked.key] = hooked.orig end end) end
	end
	return m
end

function Move.buildHitbox()
	local m = newModule("hitbox")
	local saved = setmetatable({}, { __mode = "k" })    -- part -> its original look, so turning it off puts everything back
	local boxes = setmetatable({}, { __mode = "k" })    -- part -> the red box drawn on it
	local function wanted(ch)
		local out = {}
		local mode = Cfg.hitboxPart
		local function add(n) local x = ch:FindFirstChild(n); if x and x:IsA("BasePart") then out[#out + 1] = x end end
		if mode == "Head" then add("Head")
		elseif mode == "Both" then add("HumanoidRootPart"); add("Head")
		elseif mode == "Torso" then add("UpperTorso"); add("Torso")
		else add("HumanoidRootPart") end
		return out
	end
	local function restore(part)
		local o = saved[part]
		if o then
			saved[part] = nil
			pcall(function()
				part.Size = o.size; part.Transparency = o.tr; part.CanCollide = o.cc; part.Massless = o.ms; part.Material = o.mat
			end)
		end
		local b = boxes[part]
		if b then boxes[part] = nil; pcall(function() b:Destroy() end) end
	end
	local function apply(part, size)
		if not saved[part] then
			saved[part] = { size = part.Size, tr = part.Transparency, cc = part.CanCollide, ms = part.Massless, mat = part.Material }
		end
		if part.Size ~= size then part.Size = size end
		if part.CanCollide then part.CanCollide = false end
		if not part.Massless then part.Massless = true end
		if Cfg.hitboxShow then
			if part.Transparency > 0.75 or part.Transparency < 0.45 then part.Transparency = 0.6 end
			if part.Material ~= Enum.Material.ForceField then part.Material = Enum.Material.ForceField end
			local b = boxes[part]
			if not b or not b.Parent then
				b = Instance.new("BoxHandleAdornment")
				b.Adornee = part; b.AlwaysOnTop = true; b.ZIndex = 2; b.Color3 = Color3.fromRGB(255, 60, 60); b.Transparency = 0.7
				b.Parent = part
				boxes[part] = b
			end
			b.Size = size
		else
			if saved[part] then part.Transparency = saved[part].tr; part.Material = saved[part].mat end
			local b = boxes[part]
			if b then boxes[part] = nil; pcall(function() b:Destroy() end) end
		end
	end
	local count = 0
	local function step()
		local on = Cfg.hitbox
		local hasT = targetsActive()
		local s = Cfg.hitboxSize
		local size = Vector3.new(s, s, s)
		local keep, n = {}, 0
		if on then
			for _, pl in ipairs(Players:GetPlayers()) do
				local ch = pl ~= LP and pl.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and not isWhitelisted(pl) and ((not hasT) or isTargeted(pl)) then
					for _, part in ipairs(wanted(ch)) do
						keep[part] = true
						apply(part, size)
						n = n + 1
					end
				end
			end
		end
		for part in pairs(saved) do   -- anything that isn't wanted any more (off, switched part, left, died) goes back to normal
			if not keep[part] then restore(part) end
		end
		count = n
	end
	function Move.hitboxNow()
		local before = count
		pcall(step)
		if Cfg.hitbox then toast("hitbox: " .. count .. " player part(s) expanded", 2) end
	end
	local errShown, acc = false, 0
	m.track(RunService.Heartbeat:Connect(function(dt)
		if not (Cfg.hitbox or next(saved)) then return end   -- nothing to do and nothing to put back: skip entirely
		acc = acc + dt
		if acc < 0.1 then return end   -- ~10 times a second is plenty, no need to re-scan every single frame
		acc = 0
		local ok, err = pcall(step)
		if not ok and not errShown then errShown = true; warn("[DARKEYE] hitbox: " .. tostring(err)) end
	end))
	m.onStop = function() for part in pairs(saved) do restore(part) end end
	return m
end

local function buildSilentAim()
	local m = newModule("silentaim")
	local env = (getgenv and getgenv()) or _G
	local ourHooks = env.__SilentAimHooks or setmetatable({}, { __mode = "k" })   -- shared across re-executions so a new copy recognises the old one's hook
	env.__SilentAimHooks = ourHooks
	local SPEC = {
		ModuleNameCandidates = { "GunHandler", "gunhandler", "GH", "gh", "GunModule", "gunmodule", "WeaponHandler", "weaponhandler", "GunHandlerModule", "Gun", "Weapon" },
		FunctionNameCandidates = { "GetAim", "getaim", "GetAimDirection", "getaimdirection", "GetDirection", "getdirection", "Aim", "aim", "GetAimVector", "getaimvector", "AimDirection", "aimdirection" },   -- aim functions only, Trace / Shoot are shot functions
		SearchRoots = { "Modules", "Shared", "Common", "" },
		MaxDepth = 4,
	}
	local WS = workspace
	local function has(h, n) return string.find(string.lower(h), string.lower(n), 1, true) ~= nil end
	local function center()
		local cam = WS.CurrentCamera
		if isPC() and Cfg.fovFollowMouse then return UIS:GetMouseLocation() end   -- otherwise the middle of the screen
		return Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	end
	local function valid(pl)
		if pl == LP or isWhitelisted(pl) then return false end
		local c = pl.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not (hum ~= nil and hum.Health > 0) then return false end
		if Cfg.silentKO and knockedP(pl) then return false end   -- ko check: knocked players are skipped
		return true
	end
	local function partOf(pl)
		local c = pl.Character
		local part = c and c:FindFirstChild(Cfg.silentPart)
		if part and part:IsA("BasePart") then return part end
		return nil
	end
	local function visible(origin, part, ch)
		if not Cfg.silentWall then return true end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { LP.Character }
		local hit = WS:Raycast(origin, part.Position - origin, rp)
		return hit == nil or hit.Instance:IsDescendantOf(ch)
	end
	local function resolveTarget(origin)
		local cam = WS.CurrentCamera
		if not cam then return nil end
		if SilentAim.target then   -- locked to one player: nobody else is ever aimed at
			local pl = SilentAim.target
			if valid(pl) then
				local part = partOf(pl)
				if part then return part end
			end
			return nil
		end
		local c0 = center()
		local best, bd = nil, Cfg.silentFov
		for _, pl in ipairs(Players:GetPlayers()) do
			if valid(pl) then
				local part = partOf(pl)
				if part then
					local sp, on = cam:WorldToViewportPoint(part.Position)
					if on and sp.Z > 0 and (part.Position - origin).Magnitude <= Cfg.silentDist then
						local d = (Vector2.new(sp.X, sp.Y) - c0).Magnitude
						if d <= bd and visible(origin, part, pl.Character) then best, bd = part, d end
					end
				end
			end
		end
		return best
	end
	function SilentAim.pick()   -- the SILENT button: whoever is nearest the middle of the screen (inside the fov first, anyone on screen if nobody is)
		local cam = WS.CurrentCamera
		if not cam then return nil end
		local c0 = center()
		local best, bd, any, ad = nil, Cfg.silentFov, nil, 1e9
		for _, pl in ipairs(Players:GetPlayers()) do
			if valid(pl) then
				local part = partOf(pl) or (pl.Character and pl.Character:FindFirstChild("HumanoidRootPart"))
				if part then
					local sp = cam:WorldToViewportPoint(part.Position)
					if sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - c0).Magnitude
						if d <= bd then best, bd = pl, d end
						if d < ad then any, ad = pl, d end
					end
				end
			end
		end
		return best or any
	end
	function SilentAim.setTarget(pl) SilentAim.target = pl end
	SilentAim.picked = nil   -- set by the TARGET button: silent aim (and the ragebot) stay on this player

	-- scanner: a module that has one of the aim functions and really returns a Vector3 when called
	local function probe(fn)
		local ok, res = pcall(fn, Vector3.new(0, 0, 0))
		return ok and typeof(res) == "Vector3"
	end
	local function candidates()
		local found = {}
		local function scan(root, depth)
			if depth > SPEC.MaxDepth then return end
			for _, ch in ipairs(root:GetChildren()) do
				if ch:IsA("ModuleScript") then
					for _, nm in ipairs(SPEC.ModuleNameCandidates) do
						if has(ch.Name, nm) then found[#found + 1] = ch; break end
					end
				elseif ch:IsA("Folder") or ch:IsA("Configuration") then
					scan(ch, depth + 1)
				end
			end
		end
		for _, rn in ipairs(SPEC.SearchRoots) do
			local root = (rn == "") and RS or RS:FindFirstChild(rn)
			if root then scan(root, 1) end
		end
		return found
	end
	local function findAim()
		local lists = { candidates(), ScanUtil.hintedModules({ "gun", "weapon", "shoot", "aim", "firearm", "ballistic" }) }
		for _, mods in ipairs(lists) do
			local tabs = {}
			for _, ms in ipairs(mods) do
				local ok, t = pcall(require, ms)
				if ok and type(t) == "table" then tabs[#tabs + 1] = { ms, t } end
			end
			for _, e in ipairs(tabs) do   -- 1) the known aim names, any letter case
				local ms, t = e[1], e[2]
				for _, key in ipairs(ScanUtil.fieldsByName(t, SPEC.FunctionNameCandidates)) do
					local field = rawget(t, key)
					if type(field) == "function" and probe(field) then return t, key, field, ms end
				end
			end
			for _, e in ipairs(tabs) do   -- 2) fallback: probe every function in the module for one that returns an aim direction, so a renamed function is still found
				local ms, t = e[1], e[2]
				local okI = pcall(function()
					for key, field in pairs(t) do
						if type(key) == "string" and type(field) == "function" and ScanUtil.probeAim(field, key) then
							SilentAim.probeFound = key
							error({ t = t, key = key, field = field, ms = ms })
						end
					end
				end)
				if not okI and SilentAim.probeFound then
					local key = SilentAim.probeFound; SilentAim.probeFound = nil
					return t, key, rawget(t, key), ms
				end
			end
		end
		return nil
	end
	local wrapped
	local function install()
		local t, name, field, ms = findAim()
		if not t then return false end
		SilentAim.GunHandler, SilentAim.aimFnName, SilentAim.origAim, SilentAim.foundModule = t, name, field, ms
		wrapped = function(origin, ...)
			if m.alive and Cfg.silentAim and typeof(origin) == "Vector3" then
				local ok, part = pcall(resolveTarget, origin)
				if ok and part then
					local off = part.Position - origin
					if off.Magnitude > 1e-4 then return off.Unit end
				end
			end
			return SilentAim.origAim(origin, ...)
		end
		ourHooks[wrapped] = true
		local ok = pcall(function() t[name] = wrapped end)
		if not ok then SilentAim.GunHandler = nil; return false end
		toast("silent aim hooked " .. ms.Name .. "." .. name, 2.5, Color3.fromRGB(110, 255, 150))
		return true
	end

	-- the fov circle (own gui, built the same way as your standalone one)
	if not (Cfg.silentPart == "Head" or Cfg.silentPart == "HumanoidRootPart" or Cfg.silentPart == "UpperTorso") then Cfg.silentPart = "Head" end
	local fg = m.gui("DarkeyeSilentFov", 900)   -- built the exact same way the camlock's own fov circle is
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5); circle.BackgroundTransparency = 1; circle.BorderSizePixel = 0
	circle.Visible = false; circle.Parent = fg
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0.5, 0); cc.Parent = circle
	local cStroke = stroke(circle, Color3.new(1, 1, 1), 1.5, 0)
	m.track(RunService.RenderStepped:Connect(function()
		local cam = WS.CurrentCamera
		if Cfg.silentFovShow and cam then
			local c0 = center()
			circle.Visible = true
			circle.Position = UDim2.fromOffset(c0.X, c0.Y)
			circle.Size = UDim2.fromOffset(Cfg.silentFov * 2, Cfg.silentFov * 2)
		else
			circle.Visible = false
		end
	end))

	-- start: switched on while the hook goes in, then back to what it was
	local wasOn = Cfg.silentAim
	Cfg.silentAim = true
	install()
	Cfg.silentAim = wasOn

	-- keeper: puts the hook back if another script / a module reset removes it, and keeps trying until the gun module shows up
	local foreignWarned, lastRefind = false, 0
	m.launch(function()
		while m.alive do
			task.wait(0.5)
			if not m.alive then break end
			if not SilentAim.GunHandler then
				if os.clock() - lastRefind > 2 then lastRefind = os.clock(); pcall(install) end
			else
				local ms = SilentAim.foundModule
				if ms and ms.Parent == nil then   -- module destroyed: find it again
					SilentAim.GunHandler = nil
				else
					local cur = rawget(SilentAim.GunHandler, SilentAim.aimFnName)
					if cur ~= wrapped then
						if ourHooks[cur] then
							m.alive = false   -- a newer copy took over
							break
						elseif cur == SilentAim.origAim then
							pcall(function() SilentAim.GunHandler[SilentAim.aimFnName] = wrapped end)   -- our wrapper was removed, put it back
						elseif not foreignWarned then
							foreignWarned = true
							warn("[DARKEYE] silent aim: " .. SilentAim.aimFnName .. " is wrapped by another script, leaving its chain alone")
						end
					end
				end
			end
		end
	end)
	m.onStop = function()
		if SilentAim.GunHandler and rawget(SilentAim.GunHandler, SilentAim.aimFnName) == wrapped then
			pcall(function() SilentAim.GunHandler[SilentAim.aimFnName] = SilentAim.origAim end)
		end
	end
	return m
end

------------------------------------------------------------------ stomp effects (your old script's effects, only when YOU stomp someone)
local Stomp = {}
local function buildStomp()
	local m = newModule("stomp")
	local TS = game:GetService("TweenService")
	local AS = game:GetService("AssetService")
	local fx = Instance.new("Folder"); fx.Name = "DarkeyeStomp"; fx.Parent = workspace
	local A = {}   -- the effect assets from your old script
	local ASSET_IDS = { RoadRoller = 85904556439762, SonicRings = 107016840921635, BlackHole = 107558636253769, Spirit = 89731535148122, Charm = 139067309930404, Thanos = 129891025243944 }
	local function loadAssets()
		for name, id in pairs(ASSET_IDS) do
			if not A[name] then
				local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
				if ok and objs and objs[1] then A[name] = objs[1] end
			end
		end
		if not A.Aura then
			local ok, mesh = pcall(function() return AS:CreateMeshPartAsync("http://www.roblox.com/asset/?id=1323306") end)
			if ok and mesh then
				mesh.Color = Color3.fromRGB(4, 175, 236); mesh.Anchored = true; mesh.CanCollide = false; mesh.CastShadow = false
				A.Aura = mesh
			end
		end
	end
	task.spawn(loadAssets)

	local function sfx(id)   -- plays a sound once, wherever you are
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. id; s.Volume = 1; s.PlayOnRemove = true; s.Parent = workspace
		s:Destroy()
	end
	local function shake(mag, dur)
		local hum = myHum()
		if not hum then return end
		task.spawn(function()
			local t0 = tick()
			while tick() - t0 < dur do
				hum.CameraOffset = Vector3.new((math.random() - 0.5) * mag / 6, (math.random() - 0.5) * mag / 6, 0)
				RunService.RenderStepped:Wait()
			end
			hum.CameraOffset = Vector3.zero
		end)
	end
	local function torsoPos(char, pos)
		local u = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart"))
		return u and u.Position or pos
	end
	local function fade(char, t, style)
		if not char then return end
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") then
				pcall(function() TS:Create(d, TweenInfo.new(t, style or Enum.EasingStyle.Quad), { Transparency = 1 }):Play() end)
			end
		end
	end
	local function setEmitters(root, on)
		for _, e in ipairs(root:GetDescendants()) do
			if e:IsA("ParticleEmitter") or e:IsA("Beam") then e.Enabled = on end
		end
	end

	local EX = {}
	EX.RoadRoller = function(pos, char)
		local rr = A.RoadRoller
		if not rr then return false end
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local base = hrp and hrp.CFrame or CFrame.new(pos)
		rr.Parent = workspace
		local target = base * CFrame.new(0, 3, 0) * CFrame.Angles(math.rad(200), -math.rad(200), math.rad(90))
		if rr:IsA("BasePart") then
			rr.Anchored = true; rr.CFrame = base * CFrame.new(0, 40, 0)
			TS:Create(rr, TweenInfo.new(0.2), { CFrame = target }):Play()
		else
			pcall(function() rr:PivotTo(target) end)
		end
		sfx(4877348549)
		shake(7, 0.5)
		task.wait(2)
		rr.Parent = nil
		return true
	end
	EX.Rings = function(pos, char)
		local rings = A.SonicRings
		if not rings then return false end
		sfx(7456436580)
		local head = char and char:FindFirstChild("Head")
		local fake = Instance.new("Part")
		fake.Transparency = 1; fake.Position = head and head.Position or pos; fake.Anchored = true; fake.CanCollide = false; fake.Parent = workspace
		rings.Parent = fake
		task.wait(0.5)
		rings.Parent = workspace
		fake:Destroy()
		task.wait(2)
		rings.Parent = nil
		return true
	end
	EX.BlackHole = function(pos, char)
		local bh = A.BlackHole
		if not bh then return false end
		local tp = torsoPos(char, pos) + Vector3.new(0, 1, 0)
		bh.Parent = workspace
		if bh:IsA("BasePart") then bh.Position = tp else pcall(function() bh:PivotTo(CFrame.new(tp)) end) end
		pcall(function() bh.open:Play() end)
		shake(7, 0.5)
		setEmitters(bh, true)
		task.wait(1.5)
		task.spawn(function()
			pcall(function() bh.wind:Play(); bh.bring:Play() end)
			local ev = bh:FindFirstChild("Event", true)
			if char and ev and ev:IsA("Attachment") then
				for _, part in ipairs(char:GetChildren()) do
					if part:IsA("BasePart") then pcall(function() TS:Create(part, TweenInfo.new(1.4), { Position = ev.WorldPosition }):Play() end) end
				end
			end
			task.wait(1.5)
			fade(char, 0.2)
		end)
		task.wait(3)
		pcall(function() TS:Create(bh.wind, TweenInfo.new(0.5), { Volume = 0 }):Play() end)
		setEmitters(bh, false)
		task.wait(2)
		bh.Parent = nil
		return true
	end
	EX.Spirit = function(pos, char)
		local aura = A.Aura
		if not aura then return false end
		pcall(function() A.Spirit.Stomp:Play() end)
		local tp = torsoPos(char, pos)
		aura.Parent = workspace; aura.Transparency = 0; aura.Position = tp
		shake(7, 0.5)
		TS:Create(aura, TweenInfo.new(2), { Position = tp + Vector3.new(0, 50, 0), Size = Vector3.new(120, 90, 120), Transparency = 1 }):Play()
		sfx(6290067239)
		task.wait(2.1)
		aura.Parent = nil
		return true
	end
	EX.Charm = function(pos, char)
		local ch = A.Charm
		if not ch then return false end
		local fxf = ch:FindFirstChild("FX")
		local st = fxf and fxf:FindFirstChild("Stomp")
		if not st or not st:FindFirstChild("PartOne") or not st:FindFirstChild("Part") then return false end
		local tp = torsoPos(char, pos)
		local one, two = st.PartOne:Clone(), st.Part:Clone()
		ch.Parent = workspace
		for _, pt in ipairs({ one, two }) do pt.Position = tp; pt.Anchored = true; pt.Parent = workspace end
		for _, root in ipairs({ one, two }) do
			for _, e in ipairs(root:GetDescendants()) do if e:IsA("ParticleEmitter") then e.Enabled = true end end
		end
		local Lt = game:GetService("Lighting")
		local oldFog = Lt.FogColor
		pcall(function() ch.SFX["Explosive Hit 5"]:Play() end)
		fade(char, 0.5)
		TS:Create(Lt, TweenInfo.new(0.5), { FogColor = Color3.fromRGB(255, 42, 191) }):Play()
		task.wait(0.8)
		one:Destroy(); two:Destroy()
		TS:Create(Lt, TweenInfo.new(0.5), { FogColor = oldFog }):Play()
		ch.Parent = nil
		return true
	end
	EX.Thanos = function(pos, char)
		local th = A.Thanos
		if not th or not th:IsA("ParticleEmitter") then return false end
		local s = Instance.new("Sound"); s.SoundId = "rbxassetid://3050376525"; s.Parent = workspace; s:Play()
		if char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					local e = th:Clone()
					e.Parent = part
					e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, part.Color), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(65, 33, 18)), ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)) })
					TS:Create(part, TweenInfo.new(0.5), { Transparency = 1 }):Play()
					task.delay(0.5, function() e.Enabled = false end)
					task.wait(0.1)
				end
			end
		end
		task.delay(4, function() s:Destroy() end)
		return true
	end
	-- simple built-in versions (used when an asset can't be loaded, and as extra styles)
	local function part(cf, size, col, shape)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.Material = Enum.Material.Neon; p.Color = col; p.Size = size; p.CFrame = cf; if shape then p.Shape = shape end
		p.Parent = fx
		return p
	end
	local function life(i, t) task.delay(t, function() pcall(function() i:Destroy() end) end) end
	local function burst(pos, col, n, speed, size)
		local a = part(CFrame.new(pos), Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1))
		a.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(col); e.Size = NumberSequence.new(size, 0); e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Speed = NumberRange.new(speed * 0.6, speed); e.SpreadAngle = Vector2.new(360, 360); e.Rate = 0; e.LightEmission = 1; e.Drag = 2
		e.Transparency = NumberSequence.new(0, 1); e.Parent = a
		e:Emit(n)
		life(a, 1.5)
	end
	function Stomp.simple(style, pos) end   -- the old built-in shockwave / lightning / explosion / confetti are gone

	function Stomp.play(pos, char)
		local style = Cfg.stompStyle
		if not EX[style] then style = "Spirit" end   -- an old saved style that no longer exists
		local fn = EX[style]
		if fn then
			task.spawn(function()
				if not A.RoadRoller then loadAssets() end
				local ok, handled = pcall(fn, pos, char)
				if not (ok and handled) then Stomp.simple(style, pos) end
			end)
		else
			Stomp.simple(style, pos)
		end
		if false then
			local id = sid(Cfg.stompSound)
			if id then
				local s = Instance.new("Sound"); s.SoundId = id; s.Volume = Cfg.stompVol; s.Parent = SoundService
				pcall(function() s:Play() end); life(s, 6)
			end
		end
	end

	-- your stomp animation: the known id, the id you taught it, or any animation named "stomp"
	local function isStompTrack(tr)
		local an = tr.Animation
		local id = an and tostring(an.AnimationId) or ""
		local nm = an and an.Name:lower() or ""
		if id:find("2816431506", 1, true) or nm:find("stomp", 1, true) then return true end
		return Cfg.stompAnimId ~= "" and id:find(Cfg.stompAnimId, 1, true) ~= nil
	end
	local function downedNearby(myR)   -- the knocked / stomped player right next to you
		local best, bd = nil, 7
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p ~= LP and p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			if r then
				local be = c:FindFirstChild("BodyEffects")
				local sd = be and be:FindFirstChild("SDeath")
				local d = (r.Position - myR.Position).Magnitude
				if d < bd and ((sd and sd.Value) or knockedP(p)) then bd, best = d, c end
			end
		end
		return best
	end
	function Stomp.learn()   -- press, then stomp once: the animation it plays is remembered
		local hum = myHum()
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator then toast("can't learn right now", 2); return end
		toast("now stomp someone (10s)...", 4)
		local conn
		conn = animator.AnimationPlayed:Connect(function(tr)
			local an = tr.Animation
			local num = (an and tostring(an.AnimationId) or ""):match("%d+")
			local pr = tr.Priority
			if num and (pr == Enum.AnimationPriority.Action or pr == Enum.AnimationPriority.Action2 or pr == Enum.AnimationPriority.Action3 or pr == Enum.AnimationPriority.Action4) then
				Cfg.stompAnimId = num; saveCfg()
				toast("learned stomp animation " .. num, 4, Color3.fromRGB(110, 255, 150))
				conn:Disconnect()
			end
		end)
		task.delay(10, function() if conn.Connected then conn:Disconnect(); toast("didn't catch a stomp animation", 3) end end)
	end
	local lastFxT, hooked = 0, nil
	local function onTrack(tr)   -- fires the moment one of your animations starts
		if not Cfg.stompFx then return end
		local myR = myRoot()
		if not myR then return end
		local now = tick()
		if now - lastFxT < 2 then return end
		local victim = downedNearby(myR)
		if not victim then return end
		if not isStompTrack(tr) then
			-- no stomp animation known yet: the first action animation you play next to a downed player (hands empty) is taken as your stomp
			local pr = tr.Priority
			local action = pr == Enum.AnimationPriority.Action or pr == Enum.AnimationPriority.Action2 or pr == Enum.AnimationPriority.Action3 or pr == Enum.AnimationPriority.Action4
			local holding = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
			local num = tostring(tr.Animation and tr.Animation.AnimationId or ""):match("%d+")
			if Cfg.stompAnimId == "" and action and not tr.Looped and not holding and num then
				Cfg.stompAnimId = num; saveCfg()
				toast("learned your stomp animation (" .. num .. ")", 3, Color3.fromRGB(110, 255, 150))
			else
				return
			end
		end
		lastFxT = now
		Stomp.play(victim.HumanoidRootPart.Position, victim)
	end
	local function hookAnimator()
		local hum = myHum()
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if not animator or hooked == animator then return end
		hooked = animator
		m.track(animator.AnimationPlayed:Connect(onTrack))
	end
	m.launch(function() while m.alive do pcall(hookAnimator); task.wait(1.5) end end)
	m.onStop = function() pcall(function() fx:Destroy() end) end
	return m
end

------------------------------------------------------------------ player list + dossier (target / whitelist / view)
local playersGui = nil
local viewing = nil
local function stopViewing()
	viewing = nil
	local hum, cam = myHum(), CAM()
	if cam and hum then cam.CameraSubject = hum end
end
local thumb
do
	local thumbCache = {}
	thumb = function(userId, kind, size)
		local key = tostring(userId) .. tostring(kind)
		if thumbCache[key] then return thumbCache[key] end
		local ok, img = pcall(function() return Players:GetUserThumbnailAsync(userId, kind, size) end)
		if ok and img then thumbCache[key] = img; return img end
		return ""
	end
end
local function hpColor(r) return Color3.fromHSV(math.clamp(r, 0, 1) * 0.33, 0.85, 0.95) end
local function hpOf(p)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h then return 0, 100 end
	local mh = h.MaxHealth
	if mh ~= mh or mh <= 0 then mh = 100 end
	local hp = h.Health
	if hp ~= hp then hp = 0 end
	return hp, mh
end

local playersState = { selected = nil, search = "" }
local function closePlayers()
	if playersGui then playersGui.Enabled = false end
end

local function openPlayers()
	if playersGui and playersGui.Parent then
		playersGui.Enabled = not playersGui.Enabled   -- it keeps your selection and search while hidden
		return
	end
	local g = core.gui("DarkeyePlayers", 860)
	playersGui = g
	local LW, DW, WH = 158, 166, 328
	local WW = LW + DW + 24

	local win = Instance.new("Frame")
	win.Size = UDim2.fromOffset(WW, WH); win.Position = UDim2.new(0.5, -WW / 2, 0.5, -WH / 2)
	win.BorderSizePixel = 0; win.Active = true; win.Parent = g
	paint(win, "BackgroundColor3", "bg"); stroke(win, T.ring, 1.2, 0)
	local _pc = Instance.new("UICorner"); _pc.CornerRadius = UDim.new(0, math.max(Cfg.uiRound - 2, 0)); _pc.Parent = win
	local sc = Instance.new("UIScale"); sc.Parent = win
	local vp = CAM() and CAM().ViewportSize or Vector2.new(800, 400)
	sc.Scale = math.clamp(math.min((vp.Y - 12) / WH, (vp.X - 12) / WW), 0.55, 1)

	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(1, 0, 0, 24); hdr.BackgroundTransparency = 1; hdr.Active = true; hdr.Parent = win
	local countL = label(hdr, { Text = "PLAYERS", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -36, 1, 0) })
	local x = Instance.new("TextButton")
	x.Size = UDim2.fromOffset(22, 20); x.Position = UDim2.new(1, -24, 0, 2); x.BackgroundTransparency = 1
	x.Text = "x"; x.TextSize = 12; x.Font = Enum.Font.GothamBold; x.TextColor3 = T.dim; x.Parent = win
	x.Activated:Connect(closePlayers)
	makeDraggable(core, win, hdr, "players", nil)
	local hl = Instance.new("Frame")
	hl.Position = UDim2.new(0, 0, 0, 24); hl.Size = UDim2.new(1, 0, 0, 1); hl.BorderSizePixel = 0; hl.BackgroundColor3 = Color3.fromRGB(46, 46, 58); hl.Parent = win

	local search = Instance.new("TextBox")
	search.Position = UDim2.new(0, 6, 0, 30); search.Size = UDim2.fromOffset(LW, 20)
	search.BackgroundColor3 = T.off; search.BorderSizePixel = 0; search.ClearTextOnFocus = false
	search.PlaceholderText = "search name or user..."; search.PlaceholderColor3 = T.dim; search.Text = playersState.search
	search.TextSize = 9; search.Font = Enum.Font.Gotham; search.TextColor3 = T.text; search.Parent = win

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.new(0, 6, 0, 54); list.Size = UDim2.fromOffset(LW, WH - 60)
	list.BackgroundTransparency = 1; list.BorderSizePixel = 0; list.ScrollBarThickness = 2
	list.CanvasSize = UDim2.new(0, 0, 0, 0); list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = win
	local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 2); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = list

	local dos = Instance.new("Frame")
	dos.Position = UDim2.new(0, LW + 12, 0, 30); dos.Size = UDim2.fromOffset(DW, WH - 36)
	dos.BackgroundColor3 = Color3.fromRGB(16, 16, 20); dos.BorderSizePixel = 0; dos.Parent = win
	stroke(dos, Color3.fromRGB(46, 46, 58), 1, 0)
	local avatar = Instance.new("ImageLabel")
	avatar.Position = UDim2.new(0.5, -30, 0, 6); avatar.Size = UDim2.fromOffset(60, 60)
	avatar.BackgroundColor3 = Color3.fromRGB(22, 22, 26); avatar.BorderSizePixel = 0; avatar.Parent = dos
	local dName = label(dos, { Text = "pick a player", TextSize = 11, Position = UDim2.new(0, 4, 0, 70), Size = UDim2.new(1, -8, 0, 14) })
	local dUser = label(dos, { Text = "", TextSize = 9, TextColor3 = T.dim, Font = Enum.Font.Gotham, Position = UDim2.new(0, 4, 0, 84), Size = UDim2.new(1, -8, 0, 12) })
	local hpBg = Instance.new("Frame")
	hpBg.Position = UDim2.new(0, 10, 0, 102); hpBg.Size = UDim2.new(1, -20, 0, 5); hpBg.BackgroundColor3 = T.off; hpBg.BorderSizePixel = 0; hpBg.Parent = dos
	local hpFill = Instance.new("Frame"); hpFill.Size = UDim2.fromScale(1, 1); hpFill.BorderSizePixel = 0; hpFill.Parent = hpBg
	local dHp = label(dos, { Text = "", TextSize = 9, Position = UDim2.new(0, 10, 0, 109), Size = UDim2.new(1, -20, 0, 12), TextXAlignment = Enum.TextXAlignment.Left })
	local dProx = label(dos, { Text = "", TextSize = 9, TextColor3 = T.dim, Position = UDim2.new(0, 10, 0, 121), Size = UDim2.new(1, -20, 0, 12), TextXAlignment = Enum.TextXAlignment.Left })

	local btns = {}
	local function mkBtn(i, text, fn)
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local w = (DW - 18) / 2
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(6 + col * (w + 6), 140 + row * 24); b.Size = UDim2.fromOffset(w, 20)
		b.BackgroundColor3 = T.off; b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = text; b.TextSize = 8; b.Font = Enum.Font.GothamBold; b.TextColor3 = T.text; b.Parent = dos
		core.track(b.Activated:Connect(fn))
		btns[i] = b
		return b
	end

	local selected = nil
	local rows = {}
	local function refreshDos()
		if not selected or not selected.Parent then
			dName.Text = "pick a player"; dUser.Text = ""; dHp.Text = ""; dProx.Text = ""; hpFill.Size = UDim2.fromScale(0, 1)
			avatar.Image = ""
			return
		end
		local uid = tostring(selected.UserId)
		dName.Text = selected.DisplayName; dUser.Text = "@" .. selected.Name
		local hp, mh = hpOf(selected)
		local r = hp / mh
		hpFill.Size = UDim2.new(math.clamp(r, 0, 1), 0, 1, 0); hpFill.BackgroundColor3 = hpColor(r)
		dHp.Text = math.floor(hp + 0.5) .. " hp"; dHp.TextColor3 = hpColor(r)
		local root, theirs = myRoot(), selected.Character and selected.Character:FindFirstChild("HumanoidRootPart")
		dProx.Text = (root and theirs) and ("proximity  " .. math.floor((root.Position - theirs.Position).Magnitude) .. " studs") or "proximity  --"
		btns[1].Text = Cfg.targets[uid] and "TARGETED (remove)" or "Target"
		btns[1].TextColor3 = Cfg.targets[uid] and RED_TARGET or T.text
		btns[2].Text = Cfg.whitelist[uid] and "WHITELISTED (remove)" or "Whitelist"
		btns[2].TextColor3 = Cfg.whitelist[uid] and Color3.fromRGB(110, 255, 150) or T.text
		btns[3].Text = (viewing == selected) and "Stop viewing" or "View"
		btns[5].Text = (Cfg.stickUserId == uid) and "STICKING (tap to stop)" or "Stick to them"
		btns[5].TextColor3 = (Cfg.stickUserId == uid) and RED_TARGET or T.text
		btns[6].Text = (Cfg.orbitUserId == uid) and "ORBITING (tap to stop)" or "Orbit them"
		btns[6].TextColor3 = (Cfg.orbitUserId == uid) and RED_TARGET or T.text
		btns[11].Text = (SilentAim.target == selected) and "SILENT TARGET (tap to stop)" or "Silent aim them"
		btns[11].TextColor3 = (SilentAim.target == selected) and RED_TARGET or T.text
	end
	local function select(p)
		selected = p; playersState.selected = p
		avatar.Image = ""
		if p then
			task.spawn(function()
				local img = thumb(p.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size150x150)
				if selected == p and avatar.Parent then avatar.Image = img end
			end)
		end
		refreshDos()
	end

	mkBtn(1, "Target", function()
		if not selected then return end
		local uid = tostring(selected.UserId)
		if Cfg.targets[uid] then Cfg.targets[uid] = nil else Cfg.targets[uid] = true; Cfg.whitelist[uid] = nil end
		refreshDos()
	end)
	mkBtn(2, "Whitelist", function()
		if not selected then return end
		local uid = tostring(selected.UserId)
		if Cfg.whitelist[uid] then Cfg.whitelist[uid] = nil else Cfg.whitelist[uid] = true; Cfg.targets[uid] = nil end
		refreshDos()
	end)
	mkBtn(3, "View", function()
		if not selected then return end
		if viewing == selected then
			stopViewing()
		else
			local hum = selected.Character and selected.Character:FindFirstChildOfClass("Humanoid")
			local cam = CAM()
			if hum and cam then viewing = selected; cam.CameraSubject = hum else toast("can't view that player right now", 2) end
		end
		refreshDos()
	end)
	mkBtn(4, "Teleport", function()
		if not selected then return end
		local r, theirs = myRoot(), selected.Character and selected.Character:FindFirstChild("HumanoidRootPart")
		if r and theirs then r.CFrame = theirs.CFrame * CFrame.new(0, 0, 4) else toast("can't teleport to that player right now", 2) end
	end)
	mkBtn(5, "Stick", function()
		if selected then
			local uid = tostring(selected.UserId)
			if Cfg.stickUserId == uid then Cfg.stickUserId = nil else Cfg.stickUserId = uid end
			refreshDos()
		end
	end)
	mkBtn(6, "Orbit", function()
		if selected then
			local uid = tostring(selected.UserId)
			if Cfg.orbitUserId == uid then Cfg.orbitUserId = nil else Cfg.orbitUserId = uid end
			if Cfg.orbitUserId and not Cfg.orbit then Cfg.orbit = true end
			refreshDos()
		end
	end)
	mkBtn(7, "Copy @user", function()
		if selected then
			if setclipboard then pcall(setclipboard, selected.Name); toast("copied @" .. selected.Name, 1.5) else toast("your executor can't copy", 2) end
		end
	end)
	mkBtn(8, "Copy user id", function()
		if selected then
			if setclipboard then pcall(setclipboard, tostring(selected.UserId)); toast("copied id " .. selected.UserId, 1.5) else toast("your executor can't copy", 2) end
		end
	end)
	mkBtn(9, "Clear targets", function() Cfg.targets = {}; toast("targets cleared", 1.5); refreshDos() end)
	mkBtn(10, "Clear whitelist", function() Cfg.whitelist = {}; toast("whitelist cleared", 1.5); refreshDos() end)
	mkBtn(11, "Silent aim them", function()
		if not selected then return end
		if SilentAim.target == selected then
			SilentAim.setTarget(nil)
			toast("silent aim unlocked", 1.6)
		else
			SilentAim.setTarget(selected); Cfg.silentAim = true
			toast("silent aim locked onto " .. selected.DisplayName, 1.6)
		end
		refreshDos()
	end)

	local function rebuild()
		local q = search.Text:lower()
		playersState.search = search.Text
		local seen, n = {}, 0
		for _, p in ipairs(Players:GetPlayers()) do
			n = n + 1
			local match = (q == "") or p.DisplayName:lower():find(q, 1, true) or p.Name:lower():find(q, 1, true)
			local row = rows[p]
			if not row then
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -4, 0, 28); b.BorderSizePixel = 0; b.AutoButtonColor = false; b.Text = ""; b.Parent = list
				do local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 7); rc.Parent = b end
				paint(b, "BackgroundColor3", "card")
				local av = Instance.new("ImageLabel")
				av.Position = UDim2.fromOffset(3, 3); av.Size = UDim2.fromOffset(22, 22); av.BackgroundColor3 = T.off; av.BorderSizePixel = 0; av.Parent = b
				local nm = label(b, { Text = p.DisplayName, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.fromOffset(30, 2), Size = UDim2.new(1, -82, 0, 13) })
				label(b, { Text = "@" .. p.Name, TextSize = 8, Font = Enum.Font.Gotham, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(30, 14), Size = UDim2.new(1, -82, 0, 11) })
				local hpL = label(b, { Text = "", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -50, 0, 0), Size = UDim2.fromOffset(46, 28) })
				task.spawn(function()
					local img = thumb(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
					if av.Parent then av.Image = img end
				end)
				core.track(b.Activated:Connect(function() select(p) end))
				row = { b = b, nm = nm, hp = hpL }
				rows[p] = row
			end
			seen[p] = true
			row.b.Visible = match and true or false
			local hp, mh = hpOf(p)
			row.hp.Text = math.floor(hp + 0.5) .. " hp"; row.hp.TextColor3 = hpColor(hp / mh)
			row.nm.TextColor3 = isTargeted(p) and RED_TARGET or (isWhitelisted(p) and Color3.fromRGB(110, 255, 150) or T.text)
			row.b.BackgroundColor3 = (selected == p) and T.off or T.card
		end
		for p, row in pairs(rows) do
			if not seen[p] then row.b:Destroy(); rows[p] = nil end
		end
		countL.Text = "PLAYERS  " .. n
	end
	core.track(search:GetPropertyChangedSignal("Text"):Connect(rebuild))
	rebuild()
	if playersState.selected and playersState.selected.Parent then select(playersState.selected) end
	soften(win, 7)
	core.launch(function()
		while hub.alive and g.Parent do
			if g.Enabled then rebuild(); refreshDos() end
			task.wait(0.6)
		end
	end)
end


local function rescanGame()
	task.spawn(function()
		toast("scanning the game...", 2)
		local lines = { "game " .. tostring(game.GameId) .. "  place " .. tostring(game.PlaceId), "" }
		local remotes, shops, n = 0, 0, 0
		local roots = { RS, workspace, PG }
		for _, root in ipairs(roots) do
			for _, d in ipairs(root:GetDescendants()) do
				n = n + 1
				if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
					remotes = remotes + 1
					lines[#lines + 1] = d.ClassName .. "  " .. d:GetFullName()
				elseif d:IsA("ClickDetector") then
					local nm = string.lower(d.Parent and d.Parent.Name or "")
					if nm:find("armor", 1, true) or nm:find("stim", 1, true) then
						shops = shops + 1
						lines[#lines + 1] = "SHOP  " .. d:GetFullName()
					end
				end
				if n % 800 == 0 then task.wait() end
			end
		end
		pcall(function() if writefile then writefile("DarkeyeScan.txt", table.concat(lines, "\n")) end end)
		toast("scan done: " .. remotes .. " remotes, " .. shops .. " armor/stim shops (saved DarkeyeScan.txt)", 5, Color3.fromRGB(110, 255, 150))
	end)
end

------------------------------------------------------------------ unload
unloadAll = function(showMsg)
	if not hub.alive then return end
	hub.alive = false
	closePreview(); PreviewHost = nil; closePlayers(); stopViewing()
	core.stop()
	for name, m in pairs(modules) do
		if name ~= "core" then m.stop() end
	end
	env.__DarkeyeKept = nil
	env.__DarkeyeHub = nil
	if showMsg then flash("DARKEYE UNLOADED SUCCESSFULLY", "re-execute to load again", 1.5, Color3.fromRGB(230, 230, 238)) end
end

------------------------------------------------------------------ saved configs (name them, save, load, delete) + keybind list
local Configs = {}
do
local CONFIG_FILE = "DarkeyeConfigs.json"
local CFG_NOAUTO = { lockEnable = true, triggerbot = true, autoAir = true, autoLockTargets = true, fly = true, antiFling = true, spin = true }
local CFG_SKIP = { pos = true, targets = true, whitelist = true, keys = true, tosAccepted = true, voidHide = true, desync = true }
local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = deepCopy(v) end
	return c
end
local function readConfigs()
	local ok, data = pcall(function()
		if isfile and readfile and isfile(CONFIG_FILE) then return HttpService:JSONDecode(readfile(CONFIG_FILE)) end
	end)
	return (ok and type(data) == "table") and data or {}
end
local function writeConfigs(all)
	if not writefile then return false end
	local ok = pcall(function() writefile(CONFIG_FILE, HttpService:JSONEncode(all)) end)
	return ok
end
function Configs.names()
	local out = {}
	for n in pairs(readConfigs()) do out[#out + 1] = n end
	table.sort(out)
	return out
end
function Configs.save(name)
	name = (tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", ""))
	if name == "" then toast("type a name for the config first", 2, Color3.fromRGB(255, 160, 120)); return false end
	local snap = {}
	for k, v in pairs(Cfg) do if not CFG_SKIP[k] then snap[k] = deepCopy(v) end end
	local all = readConfigs()
	all[name] = snap
	if writeConfigs(all) then toast("saved config '" .. name .. "'", 2.5, Color3.fromRGB(110, 255, 150)); return true end
	toast("couldn't save, your executor has no writefile", 3, Color3.fromRGB(255, 120, 120))
	return false
end
function Configs.load(name)
	local snap = readConfigs()[name]
	if not snap then toast("that config is gone", 2); return false end
	for k, v in pairs(snap) do
		if not CFG_SKIP[k] and not CFG_NOAUTO[k] and Cfg[k] ~= nil and type(Cfg[k]) == type(v) then Cfg[k] = deepCopy(v) end
	end
	Cfg.voidHide = false; Cfg.desync = false
	saveCfg(); applyTheme(); placeNotifs()
	pcall(function() Lock.refresh() end); pcall(function() Gear.refresh() end); pcall(function() Opt.sync() end)
	pcall(function() World.sky(Cfg.skyPreset) end)
	for _, fn in ipairs(renderers) do pcall(fn) end
	toast("loaded config '" .. name .. "'", 2.5, Color3.fromRGB(110, 255, 150))
	return true
end
local function httpReq(opts)
	local req = (syn and syn.request) or http_request or request or (http and http.request)
	if not req then return nil end
	local ok, res = pcall(req, opts)
	return ok and res or nil
end
function Configs.share(name)   -- uploads the config and copies a code others can load
	local snap = readConfigs()[name]
	if not snap then toast("save the config first", 2); return end
	local body = HttpService:JSONEncode({ type = "PASTE", title = "darkeye-config-" .. name, content = HttpService:JSONEncode(snap), visibility = "UNLISTED" })
	local res = httpReq({ Url = "https://pastefy.app/api/v2/paste", Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body })
	local code
	if res and res.Body then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, res.Body)
		if ok and type(data) == "table" and data.paste and data.paste.id then code = data.paste.id end
	end
	if not code then toast("couldn't upload that config (no web requests, or the site's down)", 4, Color3.fromRGB(255, 120, 120)); return end
	pcall(function() if setclipboard then setclipboard(code) end end)
	toast("config code copied: " .. code .. "  (send it to anyone)", 9, Color3.fromRGB(110, 255, 150))
end
function Configs.loadCode(code)
	code = (tostring(code or ""):gsub("%s+", ""))
	if code == "" then toast("paste a config code first", 2); return false end
	local body = httpGet("https://pastefy.app/" .. code .. "/raw")
	if not body then toast("couldn't download that config", 3, Color3.fromRGB(255, 120, 120)); return false end
	local ok, snap = pcall(HttpService.JSONDecode, HttpService, body)
	if not ok or type(snap) ~= "table" then toast("that code isn't a darkeye config", 3, Color3.fromRGB(255, 120, 120)); return false end
	local all = readConfigs()
	local nm = "shared-" .. code:sub(1, 6)
	all[nm] = snap
	writeConfigs(all)
	return Configs.load(nm)
end
function Configs.delete(name)
	local all = readConfigs()
	all[name] = nil
	writeConfigs(all)
end

end

local KEYBIND_LIST = {
	{ "Open / close menu", "menu" }, { "Close menu", "closeMenu" }, { "Lock / switch", "lock" }, { "Unlock", "unlock" }, { "Toggle ESP", "esp" }, { "Toggle optimizer", "opt" },
	{ "Buy armor", "armor" }, { "Buy stim", "stim" }, { "Buy both", "both" }, { "Equip gun", "equip" }, { "Auto macro", "macro" },
	{ "Fly", "fly" }, { "Walk speed", "speed" }, { "Jump boost", "jump" }, { "Pick target", "target" }, { "Triggerbot", "trigger" }, { "Gun cycle on/off", "gunCycle" }, { "Equip mask", "mask" }, { "Unload", "unload" },
}

------------------------------------------------------------------ the hub window
local RegT = { reg = {}, order = {}, tab = nil, pageTab = setmetatable({}, { __mode = "k" }) }   -- every option, remembered so it can be pinned to the PINNED tab and the quick panel
function RegT.tabOf(page)
	while page do
		if RegT.pageTab[page] then return RegT.pageTab[page] end
		page = page.Parent
	end
	return nil
end
function RegT.add(key, rec, page)
	if key and not RegT.reg[key] then rec.tab = RegT.tabOf(page) or RegT.tab; RegT.reg[key] = rec; RegT.order[#RegT.order + 1] = key end
end
RegT.toggle, RegT.slider, RegT.drop, RegT.color = addToggle, addSlider, addDrop, addColor
addToggle = function(page, text, key, help, onChange, subFn)
	RegT.add(key, { kind = "toggle", text = text, help = help, onChange = onChange }, page)
	return RegT.toggle(page, text, key, help, onChange, subFn)
end
addSlider = function(page, text, key, mn, mx, step, help, onChange, defer)
	RegT.add(key, { kind = "slider", text = text, mn = mn, mx = mx, step = step, help = help, onChange = onChange, defer = defer }, page)
	return RegT.slider(page, text, key, mn, mx, step, help, onChange, defer)
end
addDrop = function(page, text, key, options, help, onChange, asIndex)
	RegT.add(key, { kind = "drop", text = text, options = options, help = help, onChange = onChange, asIndex = asIndex }, page)
	return RegT.drop(page, text, key, options, help, onChange, asIndex)
end
addColor = function(page, text, key, help, onChange)
	RegT.add(key, { kind = "color", text = text, help = help, onChange = onChange }, page)
	return RegT.color(page, text, key, help, onChange)
end

local function buildHub()
	if not hub.alive then return end
	Cfg.fovRadius = math.min(Cfg.fovRadius, 200)
	Cfg.targets = {}; Cfg.whitelist = {}; Cfg.stickUserId = nil; Cfg.orbitUserId = nil   -- a fresh start every time
	pcall(Move.buildVelDesync)
	Move.buildWrench(); Move.buildOneTap(); Move.buildRage(); Move.buildFeeds()
	pcall(Move.buildNoTurn); pcall(Move.buildNJC)
	buildBar(); buildEsp(); buildLock(); buildGunCycle(); buildGear(); buildDefense(); buildJumpFx(); buildHits(); buildSfx(); buildOpt()
	buildShop(); buildAnim(); buildWorld(); buildShots(); buildMove(); buildAnon()
	buildSafety(); buildRadar(); buildTrigger(); buildAutoAir(); buildSpin(); buildTrails(); buildChams2(); buildWeather(); buildStomp(); buildAutoStomp(); buildRapid(); buildStick(); buildChat()
	Opt.sync()
	if Cfg.fpsCap > 0 then Opt.setCap(Cfg.fpsCap) end

	local hubGui = core.gui("DarkeyeHub", 900)
	local WIN_W, WIN_H, SIDE, TOP, TABS = 560, 330, 0, 30, 22

	local win = Instance.new("Frame")
	win.Size = UDim2.fromOffset(WIN_W, WIN_H); win.BorderSizePixel = 0; win.Active = true; win.Parent = hubGui
	win.BackgroundTransparency = Cfg.winAlpha
	paint(win, "BackgroundColor3", "bg")
	applyPos(win, "win", UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2))
	stroke(win, Color3.fromRGB(52, 52, 62), 1, 0)

	local ui = Instance.new("UIScale"); ui.Parent = win
	local function fit()
		local cam = CAM()
		if not cam then return 1 end
		local vp = cam.ViewportSize
		return math.clamp(math.min((vp.Y - 16) / WIN_H, (vp.X - 12) / WIN_W), 0.45, 1) * Cfg.menuScale
	end
	ui.Scale = fit()
	local isOpen = true
	if CAM() then
		core.track(CAM():GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if isOpen then ui.Scale = fit() end
		end))
	end
	local tip   -- hold-help tooltip, defined below
	local savedScroll = {}
	-- everything behind the menu goes black while it is open (does not block clicks)
	local blkGui = core.gui("DarkeyeBlack", 880)
	local blk = Instance.new("Frame")
	blk.Size = UDim2.fromScale(1, 1); blk.BackgroundColor3 = Color3.new(0, 0, 0); blk.BorderSizePixel = 0; blk.Active = false; blk.Visible = Cfg.blackout; blk.Parent = blkGui
	local menuBlur = Instance.new("BlurEffect")   -- blurs the game behind the menu (the menu itself stays sharp)
	menuBlur.Name = "DarkeyeMenuBlur"; menuBlur.Size = 0; menuBlur.Enabled = false; menuBlur.Parent = Lighting
	core.guis[#core.guis + 1] = menuBlur
	local function applyBlackout()
		blk.Visible = isOpen and Cfg.blackout
		pcall(function()
			menuBlur.Size = Cfg.menuBlurAmt
			menuBlur.Enabled = isOpen and Cfg.menuBlur
		end)
	end
	local function setOpen(v)
		isOpen = v
		applyBlackout()
		if tip then tip.Visible = false end
		if v then
			if Cfg.centerMenu then win.Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2) end
			win.Visible = true
			if not Cfg.hintSeen then   -- shown once, then never again
				Cfg.hintSeen = true; saveCfg()
				task.delay(0.7, function() toast(isPC() and "hover your mouse over a toggle button for 1 sec to see what it does" or "hold down a toggle button on a feature to see what it does", 6) end)
			end
			ui.Scale = fit() * 0.84
			win.BackgroundTransparency = 1
			tw(ui, 0.34, { Scale = fit() }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			tw(win, 0.25, { BackgroundTransparency = Cfg.winAlpha }, Enum.EasingStyle.Quint)
			task.defer(function()
				for ch, pos in pairs(savedScroll) do pcall(function() ch.CanvasPosition = pos end) end   -- scroll positions stay where you left them
			end)
		else
			for _, ch in ipairs(win:GetChildren()) do
				if ch:IsA("ScrollingFrame") then savedScroll[ch] = ch.CanvasPosition end
			end
			tw(win, 0.16, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			local t = tw(ui, 0.2, { Scale = fit() * 0.86 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			t.Completed:Connect(function() if not isOpen then win.Visible = false; ui.Scale = fit(); win.BackgroundTransparency = Cfg.winAlpha end end)
		end
	end
	local winCorner = Instance.new("UICorner"); winCorner.Parent = win
	local roundTargets = { winCorner }
	local function Hub_applyRound() for _, c in ipairs(roundTargets) do c.CornerRadius = UDim.new(0, Cfg.uiRound) end end
	local function Hub_applyScale() if isOpen then ui.Scale = fit() end end
	Hub_applyRound()
	-- background image: one picture behind the menu, dimmed so the options stay readable
	local bgImg = Instance.new("ImageLabel")
	bgImg.Size = UDim2.fromScale(1, 1); bgImg.BackgroundTransparency = 1; bgImg.ScaleType = Enum.ScaleType.Crop; bgImg.ImageTransparency = 1; bgImg.ZIndex = 0; bgImg.Parent = win
	do local bic = Instance.new("UICorner"); bic.Parent = bgImg; roundTargets[#roundTargets + 1] = bic end
	Hub_applyRound()
	task.spawn(function()
		local asset = urlAsset("https://files.catbox.moe/5p2wry.jpg", "DarkeyeBg.jpg")
		if asset and bgImg.Parent then bgImg.Image = asset end
	end)
	local function applyBgImg()
		bgImg.ImageTransparency = Cfg.bgImgOn and (1 - Cfg.bgImgDim) or 1
	end
	applyBgImg()
	-- header: breadcrumb + search
	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(1, 0, 0, TOP); hdr.BorderSizePixel = 0; hdr.Active = true; hdr.Parent = win
	paint(hdr, "BackgroundColor3", "card")
	local titleL = label(hdr, { Text = "DARKEYE", RichText = true, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.new(0, 62, 0, 0), Size = UDim2.new(1, -372, 1, 0) })
	local ver = label(hdr, { Text = "v" .. VERSION, Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim,
		TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -40, 0, 0), Size = UDim2.new(0, 34, 1, 0) })
	local search = Instance.new("TextBox")
	search.Position = UDim2.new(1, -178, 0.5, -9); search.Size = UDim2.fromOffset(134, 18)
	search.BackgroundColor3 = T.off; search.BorderSizePixel = 0; search.ClearTextOnFocus = false
	search.PlaceholderText = "search options..."; search.PlaceholderColor3 = T.dim; search.Text = ""
	search.TextSize = 9; search.Font = Enum.Font.Gotham; search.TextColor3 = T.text; search.TextXAlignment = Enum.TextXAlignment.Left; search.TextTruncate = Enum.TextTruncate.AtEnd; search.ClipsDescendants = true; search.Parent = hdr
	do local sp0 = Instance.new("UIPadding"); sp0.PaddingLeft = UDim.new(0, 6); sp0.PaddingRight = UDim.new(0, 4); sp0.Parent = search end
	local hl = Instance.new("Frame")
	hl.Position = UDim2.new(0, 0, 1, -1); hl.Size = UDim2.new(1, 0, 0, 1); hl.BorderSizePixel = 0
	hl.BackgroundColor3 = T.ring; hl.BackgroundTransparency = 0.55; hl.Parent = hdr
	local dcBtn = Instance.new("TextButton")
	dcBtn.Position = UDim2.new(1, -234, 0.5, -9); dcBtn.Size = UDim2.fromOffset(52, 18); dcBtn.BackgroundColor3 = T.off; dcBtn.BorderSizePixel = 0
	dcBtn.AutoButtonColor = false; dcBtn.Text = "discord"; dcBtn.Font = Enum.Font.Gotham; dcBtn.TextSize = 8; dcBtn.TextColor3 = T.text; dcBtn.Parent = hdr
	stroke(dcBtn, Color3.fromRGB(52, 52, 62), 1, 0)
	core.track(dcBtn.Activated:Connect(function() Discord.open(true) end))
	makeDraggable(core, win, hdr, "win", nil)
	local hubLogo = Logo.new(hdr, 50, 28, "crown")
	hubLogo.frame.Position = UDim2.new(0, 34, 0.5, 0)
	local lgAngle = 0
	core.track(RunService.RenderStepped:Connect(function(dt)
		if isOpen and win.Visible then lgAngle = lgAngle + dt * 2.4; hubLogo.step(lgAngle) end
	end))

	-- top tab strip (flat, scrolls sideways)
	local side = Instance.new("ScrollingFrame")
	side.Position = UDim2.new(0, 0, 0, TOP + 1); side.Size = UDim2.new(1, 0, 0, TABS)
	side.BackgroundTransparency = 1; side.BorderSizePixel = 0; side.ScrollBarThickness = 0
	side.CanvasSize = UDim2.new(0, 0, 0, 0); side.AutomaticCanvasSize = Enum.AutomaticSize.X; side.ScrollingDirection = Enum.ScrollingDirection.X; side.Parent = win
	local sl = Instance.new("UIListLayout"); sl.Padding = UDim.new(0, 0); sl.FillDirection = Enum.FillDirection.Horizontal; sl.SortOrder = Enum.SortOrder.LayoutOrder; sl.Parent = side
	local sp = Instance.new("UIPadding"); sp.PaddingLeft = UDim.new(0, 4); sp.PaddingRight = UDim.new(0, 4); sp.Parent = side
	local sdiv = Instance.new("Frame")
	sdiv.Position = UDim2.new(0, 0, 0, TOP + TABS + 1); sdiv.Size = UDim2.new(1, 0, 0, 1); sdiv.BorderSizePixel = 0
	sdiv.BackgroundColor3 = Color3.fromRGB(42, 42, 52); sdiv.Parent = win

	local pages, tabBtns, currentTab = {}, {}, nil
	local function applySearch(q)
		q = (q or ""):lower()
		local page = pages[currentTab]
		if not page then return end
		for _, d in ipairs(page:GetDescendants()) do
			local n = d:GetAttribute("n")
			if n then d.Visible = (q == "") or (n:find(q, 1, true) ~= nil) end
		end
		for _, d in ipairs(page:GetDescendants()) do
			if d:GetAttribute("box") then
				local any = false
				for _, c in ipairs(d:GetChildren()) do
					if c:GetAttribute("n") and c.Visible then any = true; break end
				end
				d.Visible = (q == "") or any
			end
		end
	end
	local TABH = 30
	local function pagePos() return UDim2.new(0, 6, 0, TOP + TABS + 6) end
	local function pageSize() return UDim2.new(1, -12, 1, -(TOP + TABS + 10)) end
	local function showTab(name)
		currentTab = name
		if tip then tip.Visible = false end
		for n, p in pairs(pages) do p.Visible = (n == name) end
		for n, b in pairs(tabBtns) do
			local on = (n == name)
			b.TextColor3 = on and Color3.fromRGB(196, 170, 255) or T.dim
			b.Bar.Visible = on
		end
		titleL.Text = "<b>DARKEYE</b>  <font color=\"#787882\">/  " .. name .. "</font>" .. ""
		if search.Text ~= "" then search.Text = "" end
		applySearch("")
		if name == "ESP" or name == "CHAMS" then openPreview(true) end
	end
	-- search: suggestions while you type; picking one jumps to its tab, opens its group if needed and flashes the option
	local sugg = Instance.new("Frame")
	sugg.Visible = false; sugg.BackgroundColor3 = Color3.fromRGB(16, 16, 22); sugg.BorderSizePixel = 0; sugg.ZIndex = 40
	sugg.AutomaticSize = Enum.AutomaticSize.Y; sugg.Size = UDim2.fromOffset(250, 0); sugg.Parent = win
	do
		local sc2 = Instance.new("UICorner"); sc2.CornerRadius = UDim.new(0, 8); sc2.Parent = sugg
		local sl = Instance.new("UIListLayout"); sl.Padding = UDim.new(0, 1); sl.SortOrder = Enum.SortOrder.LayoutOrder; sl.Parent = sugg
		local sp2 = Instance.new("UIPadding"); sp2.PaddingTop = UDim.new(0, 3); sp2.PaddingBottom = UDim.new(0, 3); sp2.PaddingLeft = UDim.new(0, 3); sp2.PaddingRight = UDim.new(0, 3); sp2.Parent = sugg
	end
	stroke(sugg, T.ring, 1, 0.65)
	local function flashRow(row)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = T.acc; f.BackgroundTransparency = 0.5; f.BorderSizePixel = 0; f.ZIndex = row.ZIndex + 6; f.Parent = row
		do local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 6); fc.Parent = f end
		tw(f, 1.1, { BackgroundTransparency = 1 })
		task.delay(1.2, function() pcall(function() f:Destroy() end) end)
	end
	local function jumpTo(entry)
		sugg.Visible = false
		if entry.tabOnly then showTab(entry.tab); return end
		local r = entry.key and RegT.reg[entry.key] or (entry.rowOnly and { tab = entry.tab, text = entry.text }) or nil
		if not r then return end
		local tab = r.tab
		if tab and pages[tab] then showTab(tab) end
		task.delay(0.4, function()
			local page = pages[tab]
			if not page then return end
			local want = r.text:lower()
			for _, d in ipairs(page:GetDescendants()) do
				if d:IsA("Frame") and d:GetAttribute("n") == want then
					local anc = d.Parent
					while anc and anc ~= page do   -- the option can sit inside a closed group: open it
						if anc:GetAttribute("sub") and (anc:GetAttribute("open") == false or not anc.Visible) then
							local par = anc.Parent
							for _, sib in ipairs(par:GetChildren()) do
								if sib:IsA("Frame") and sib.LayoutOrder == anc.LayoutOrder - 1 then
									for _, bt in ipairs(sib:GetChildren()) do
										if bt:IsA("TextButton") and (bt.Text == "v" or bt.Text == "^") then
											if getconnections then
												for _, c in ipairs(getconnections(bt.Activated)) do pcall(c.Function) end
											end
										end
									end
								end
							end
							if not anc.Visible then anc.Visible = true end
						end
						anc = anc.Parent
					end
					task.wait(0.15)
					page.CanvasPosition = Vector2.new(0, math.max(0, d.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y - 50))
					flashRow(d)
					return
				end
			end
		end)
	end
	local firstEntry = nil
	local function refreshSugg(q)
		for _, c in ipairs(sugg:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		firstEntry = nil
		q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
		if #q < 1 then sugg.Visible = false; return end
		local tokens = {}
		for tkn in q:gmatch("%S+") do tokens[#tokens + 1] = tkn end
		local hits = {}
		for _, key in ipairs(RegT.order) do
			local r = RegT.reg[key]
			if r then
				local hay = (r.text .. " " .. tostring(r.tab or "")):lower()
				local ok = true
				for _, tkn in ipairs(tokens) do if not hay:find(tkn, 1, true) then ok = false; break end end
				if ok then
					local rank = (r.text:lower():sub(1, #q) == q) and 0 or ((r.text:lower():find(q, 1, true)) and 1 or 2)
					hits[#hits + 1] = { key = key, text = r.text, tab = r.tab, rank = rank }
				end
			end
		end
		local known = {}
		for _, h in ipairs(hits) do known[h.text:lower()] = true end
		for tabName, pg in pairs(pages) do   -- anything that isn't a registered option (buttons, inputs, keybinds, notes) is found by scanning the rows themselves
			for _, d in ipairs(pg:GetDescendants()) do
				local n = d:IsA("Frame") and d:GetAttribute("n")
				if n and not known[n] and n ~= "target preview" then
					local ok = true
					for _, tkn in ipairs(tokens) do if not (n .. " " .. tabName:lower()):find(tkn, 1, true) then ok = false; break end end
					if ok then
						known[n] = true
						local shown = n
						local tl = d:FindFirstChildWhichIsA("TextLabel") or d:FindFirstChildWhichIsA("TextButton")
						if tl and tl.Text ~= "" then shown = tl.Text end
						hits[#hits + 1] = { rowOnly = true, tab = tabName, text = shown, n = n, rank = (n:sub(1, #q) == q) and 0 or 2 }
					end
				end
			end
		end
		for tabName in pairs(pages) do
			if tabName:lower():find(q, 1, true) then hits[#hits + 1] = { tabOnly = true, tab = tabName, text = "Go to " .. tabName, rank = 1 } end
		end
		table.sort(hits, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.text < b.text end)
		if #hits == 0 then sugg.Visible = false; return end
		for i = 1, math.min(#hits, 7) do
			local h = hits[i]
			if i == 1 then firstEntry = h end
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, 0, 0, 20); b.BackgroundColor3 = T.off; b.BackgroundTransparency = 0.4; b.BorderSizePixel = 0; b.AutoButtonColor = false
			b.RichText = true; b.Text = h.text .. (h.tab and not h.tabOnly and ('   <font color="#787882">' .. string.lower(h.tab) .. '</font>') or ""); b.TextColor3 = T.text
			b.Font = Enum.Font.GothamMedium; b.TextSize = 9; b.TextXAlignment = Enum.TextXAlignment.Left; b.TextTruncate = Enum.TextTruncate.AtEnd; b.LayoutOrder = i; b.ZIndex = 41; b.Parent = sugg
			do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = b end
			do local bp = Instance.new("UIPadding"); bp.PaddingLeft = UDim.new(0, 7); bp.Parent = b end
			core.track(b.Activated:Connect(function() jumpTo(h) end))
		end
		local rel = search.AbsolutePosition - win.AbsolutePosition
		local sc3 = math.max(ui.Scale, 0.01)
		sugg.Position = UDim2.fromOffset(rel.X / sc3 + search.AbsoluteSize.X / sc3 - 250, rel.Y / sc3 + search.AbsoluteSize.Y / sc3 + 4)
		sugg.Visible = true
	end
	core.track(search:GetPropertyChangedSignal("Text"):Connect(function() refreshSugg(search.Text) end))
	core.track(search.FocusLost:Connect(function(enter)
		if enter and firstEntry then jumpTo(firstEntry) end
		task.delay(0.25, function() sugg.Visible = false end)
	end))
	local lastSection, order = nil, 0
	local function addTab(name, section)
		order = order + 1
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(0, TABS); b.AutomaticSize = Enum.AutomaticSize.X; b.BorderSizePixel = 0; b.AutoButtonColor = false; b.LayoutOrder = order
		b.Text = string.lower(name); b.TextSize = 9; b.Font = Enum.Font.Gotham; b.TextColor3 = T.dim; b.BackgroundTransparency = 1
		b.Parent = side
		local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8); pad.Parent = b
		local bar = Instance.new("Frame")
		bar.Name = "Bar"; bar.Size = UDim2.new(1, 16, 0, 1); bar.Position = UDim2.new(0, -8, 1, -1)
		bar.BorderSizePixel = 0; bar.BackgroundColor3 = Color3.fromRGB(196, 170, 255); bar.Visible = false; bar.Parent = b
		tabBtns[name] = b

		local page = Instance.new("ScrollingFrame")
		page.Position = pagePos(); page.Size = pageSize()
		page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.ScrollBarThickness = 2
		page.ScrollBarImageColor3 = T.ring; page.CanvasSize = UDim2.new(0, 0, 0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y; page.Visible = false; page.Parent = win
		initPage(page)
		pages[name] = page
		core.track(b.Activated:Connect(function() showTab(name) end))
		return page
	end

	-- players button (opens the player list)
	local prof = Instance.new("TextButton")
	prof.Position = UDim2.new(1, -292, 0.5, -9); prof.Size = UDim2.fromOffset(52, 18); prof.BackgroundColor3 = T.off
	prof.BorderSizePixel = 0; prof.AutoButtonColor = false; prof.Text = "players"; prof.Font = Enum.Font.Gotham; prof.TextSize = 8; prof.TextColor3 = T.text; prof.Parent = hdr
	stroke(prof, Color3.fromRGB(52, 52, 62), 1, 0)
	core.track(prof.Activated:Connect(function() openPlayers() end))

	------------------------------------------------------------ hold-help tooltip (tap it to dismiss)
	tip = Instance.new("TextButton")
	tip.Size = UDim2.fromOffset(220, 0); tip.AutomaticSize = Enum.AutomaticSize.Y
	tip.BorderSizePixel = 0; tip.AutoButtonColor = false; tip.Text = ""; tip.Visible = false; tip.ZIndex = 80; tip.Parent = win
	paint(tip, "BackgroundColor3", "bg")
	stroke(tip, T.ring, 1, 0)
	local tpad = Instance.new("UIPadding")
	tpad.PaddingTop = UDim.new(0, 5); tpad.PaddingBottom = UDim.new(0, 5); tpad.PaddingLeft = UDim.new(0, 7); tpad.PaddingRight = UDim.new(0, 7); tpad.Parent = tip
	local tipText = Instance.new("TextLabel")
	tipText.Size = UDim2.new(1, 0, 0, 0); tipText.AutomaticSize = Enum.AutomaticSize.Y; tipText.BackgroundTransparency = 1
	tipText.TextWrapped = true; tipText.TextXAlignment = Enum.TextXAlignment.Left; tipText.TextYAlignment = Enum.TextYAlignment.Top
	tipText.Font = Enum.Font.Gotham; tipText.TextSize = 9; tipText.TextColor3 = T.text; tipText.ZIndex = 81; tipText.Parent = tip
	local tipStamp = 0
	showInfo = function(text, row)
		tipText.Text = text
		local x, y = 8, WIN_H - 80
		if row and row.Parent then
			local sc = math.max(ui.Scale, 0.1)
			local rp, wp = row.AbsolutePosition, win.AbsolutePosition
			x = (rp.X - wp.X) / sc
			y = (rp.Y - wp.Y) / sc + row.AbsoluteSize.Y / sc + 3
			x = math.clamp(x, 6, WIN_W - 228)
			if y > WIN_H - 70 then y = (rp.Y - wp.Y) / sc - 58 end
			y = math.clamp(y, TOP + 2, WIN_H - 40)
		end
		tip.Position = UDim2.fromOffset(x, y)
		tip.Visible = true
		tipStamp = tipStamp + 1
		local my = tipStamp
		task.delay(14, function() if my == tipStamp then tip.Visible = false end end)
	end
	core.track(tip.Activated:Connect(function() tip.Visible = false end))

	------------------------------------------------------------ popups: color picker + searchable list
	local PALETTE = { "#FFFFFF", "#FF3C3C", "#FF8C3C", "#FFE650", "#78FF78", "#3CDC8C", "#3CE6FF", "#78B4FF",
		"#6E96FF", "#A078FF", "#FF78C8", "#FF4B8C", "#B040FF", "#9EDBFF", "#000000", "#808080" }
	local pop = Instance.new("Frame")
	pop.AnchorPoint = Vector2.new(0.5, 0.5); pop.Position = UDim2.fromScale(0.5, 0.5); pop.Size = UDim2.fromOffset(204, 124)
	pop.BorderSizePixel = 0; pop.Visible = false; pop.ZIndex = 50; pop.Active = true; pop.Parent = win
	paint(pop, "BackgroundColor3", "bg"); stroke(pop, T.ring, 1, 0)
	label(pop, { Text = "pick a color", TextSize = 8, TextColor3 = T.dim, Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -30, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 51 })
	local applyFn = nil
	local function choose(hex)
		if applyFn then applyFn(hex) end
		pop.Visible = false
	end
	for i, hex in ipairs(PALETTE) do
		local sw = Instance.new("TextButton")
		local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
		sw.Size = UDim2.fromOffset(20, 20); sw.Position = UDim2.new(0, 8 + col * 24, 0, 22 + row * 24)
		sw.BackgroundColor3 = C3(hex); sw.BorderSizePixel = 0; sw.AutoButtonColor = false; sw.Text = ""; sw.ZIndex = 51; sw.Parent = pop
		stroke(sw, Color3.new(1, 1, 1), 1, 0.6)
		core.track(sw.Activated:Connect(function() choose(hex) end))
	end
	local hexBox = Instance.new("TextBox")
	hexBox.Position = UDim2.new(0, 8, 0, 74); hexBox.Size = UDim2.new(1, -16, 0, 18)
	hexBox.BackgroundColor3 = T.off; hexBox.BorderSizePixel = 0; hexBox.ClearTextOnFocus = false
	hexBox.PlaceholderText = "#RRGGBB"; hexBox.Text = ""; hexBox.TextSize = 9; hexBox.Font = Enum.Font.Code
	hexBox.TextColor3 = T.text; hexBox.ZIndex = 51; hexBox.Parent = pop
	core.track(hexBox.FocusLost:Connect(function()
		local h = hexBox.Text
		if h:match("^#?%x%x%x%x%x%x$") then
			if h:sub(1, 1) ~= "#" then h = "#" .. h end
			choose(h:upper())
		end
	end))
	local cancel = Instance.new("TextButton")
	cancel.Position = UDim2.new(0, 8, 0, 98); cancel.Size = UDim2.new(1, -16, 0, 18)
	cancel.BackgroundColor3 = T.off; cancel.BorderSizePixel = 0; cancel.AutoButtonColor = false
	cancel.Text = "cancel"; cancel.TextSize = 9; cancel.Font = Enum.Font.GothamBold; cancel.TextColor3 = T.dim
	cancel.ZIndex = 51; cancel.Parent = pop
	core.track(cancel.Activated:Connect(function() pop.Visible = false end))
	openColor = function(current, fn)
		applyFn = fn; hexBox.Text = tostring(current or ""); pop.Visible = true
	end

	local lp = Instance.new("Frame")
	lp.AnchorPoint = Vector2.new(0.5, 0.5); lp.Position = UDim2.fromScale(0.5, 0.5); lp.Size = UDim2.fromOffset(204, 220)
	lp.BorderSizePixel = 0; lp.Visible = false; lp.ZIndex = 50; lp.Active = true; lp.Parent = win
	paint(lp, "BackgroundColor3", "bg"); stroke(lp, T.ring, 1, 0)
	local lpTitle = label(lp, { Text = "", TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 0, 4),
		Size = UDim2.new(1, -30, 0, 14), ZIndex = 51 })
	local lpClose = Instance.new("TextButton")
	lpClose.Position = UDim2.new(1, -24, 0, 2); lpClose.Size = UDim2.fromOffset(20, 18); lpClose.BackgroundTransparency = 1
	lpClose.Text = "x"; lpClose.TextSize = 12; lpClose.Font = Enum.Font.GothamBold; lpClose.TextColor3 = T.dim; lpClose.ZIndex = 51; lpClose.Parent = lp
	core.track(lpClose.Activated:Connect(function() lp.Visible = false end))
	local lpSearch = Instance.new("TextBox")
	lpSearch.Position = UDim2.new(0, 8, 0, 22); lpSearch.Size = UDim2.new(1, -16, 0, 18)
	lpSearch.BackgroundColor3 = T.off; lpSearch.BorderSizePixel = 0; lpSearch.ClearTextOnFocus = false
	lpSearch.PlaceholderText = "search..."; lpSearch.PlaceholderColor3 = T.dim; lpSearch.Text = ""; lpSearch.TextSize = 9
	lpSearch.Font = Enum.Font.Gotham; lpSearch.TextColor3 = T.text; lpSearch.ZIndex = 51; lpSearch.Parent = lp
	local lpList = Instance.new("ScrollingFrame")
	lpList.Position = UDim2.new(0, 8, 0, 44); lpList.Size = UDim2.new(1, -16, 1, -52)
	lpList.BackgroundTransparency = 1; lpList.BorderSizePixel = 0; lpList.ScrollBarThickness = 2
	lpList.CanvasSize = UDim2.new(0, 0, 0, 0); lpList.AutomaticCanvasSize = Enum.AutomaticSize.Y; lpList.ZIndex = 51; lpList.Parent = lp
	local lpl = Instance.new("UIListLayout"); lpl.Padding = UDim.new(0, 1); lpl.SortOrder = Enum.SortOrder.LayoutOrder; lpl.Parent = lpList
	local lpButtons = {}
	core.track(lpSearch:GetPropertyChangedSignal("Text"):Connect(function()
		local q = lpSearch.Text:lower()
		for name, b in pairs(lpButtons) do b.Visible = (q == "") or (name:lower():find(q, 1, true) ~= nil) end
	end))
	openList = function(title, options, onPick)
		for _, b in pairs(lpButtons) do b:Destroy() end
		lpButtons = {}
		lpTitle.Text = title; lpSearch.Text = ""
		lp.Size = UDim2.fromOffset(204, math.clamp(#options * 21 + 52, 96, 240))
		lpSearch.Visible = #options > 7
		lpList.Position = UDim2.new(0, 8, 0, #options > 7 and 44 or 24)
		lpList.Size = UDim2.new(1, -16, 1, #options > 7 and -52 or -32)
		for i, name in ipairs(options) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -4, 0, 20); b.BorderSizePixel = 0; b.AutoButtonColor = false; b.LayoutOrder = i
			b.BackgroundColor3 = T.card; b.Text = name; b.TextSize = 9; b.Font = Enum.Font.GothamBold
			b.TextColor3 = T.text; b.TextXAlignment = Enum.TextXAlignment.Left; b.ZIndex = 52; b.Parent = lpList
			local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 6); pad.Parent = b
			core.track(b.Activated:Connect(function() lp.Visible = false; onPick(name) end))
			lpButtons[name] = b
		end
		lp.Visible = true
	end

	------------------------------------------------------------ small helper rows
	local function addPick(page, text, getFn, setFn, options, help)
		local row = newRow(page)
		local lab = rowLabel(row, text, 86)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(78, 15); btn.Position = UDim2.new(1, -84, 0.5, -7)
		btn.BackgroundColor3 = T.off; btn.BorderSizePixel = 0; btn.AutoButtonColor = false
		btn.TextSize = 8; btn.Font = Enum.Font.GothamBold; btn.ZIndex = 2; btn.TextTruncate = Enum.TextTruncate.AtEnd; btn.Parent = row
		paint(btn, "TextColor3", "acc")
		btn.Text = tostring(getFn()) .. "  v"
		renderers[#renderers + 1] = function() btn.Text = tostring(getFn()) .. "  v" end
		attachHold(lab, help, row)
		core.track(btn.Activated:Connect(function()
			openList(text, options, function(choice) setFn(choice); btn.Text = tostring(choice) .. "  v" end)
		end))
		return row
	end
	local function addNum(page, text, get, set, help)
		local row = newRow(page)
		local lab = rowLabel(row, text, 66)
		local box = Instance.new("TextBox")
		box.Size = UDim2.fromOffset(54, 15); box.Position = UDim2.new(1, -60, 0.5, -7)
		box.BackgroundColor3 = T.off; box.BorderSizePixel = 0; box.ClearTextOnFocus = false
		box.Text = tostring(get()); box.TextSize = 9; box.Font = Enum.Font.GothamBold; box.ZIndex = 2; box.Parent = row
		paint(box, "TextColor3", "acc")
		attachHold(lab, help, row)
		core.track(box.FocusLost:Connect(function()
			local n = tonumber(box.Text)
			if n then set(math.max(n, 0)) end
			box.Text = tostring(get())
		end))
		return box
	end

	-- 3D display of where the lock aims, on your own character
	local figRefresh = function() end
	local GROUPS = {
		Head = { "Head" },
		Torso = { "UpperTorso", "LowerTorso", "Torso" },
		["Left Leg"] = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg" },
		["Right Leg"] = { "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" },
	}
	local function bodyDisplay(page)
		local row = newRow(page, 96)
		row:SetAttribute("n", "target preview")
		label(row, { Text = "target preview", TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.new(0, 8, 0, 6), Size = UDim2.new(0.5, 0, 0, 12) })
		local sel = label(row, { Text = Cfg.targetPart, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.new(0, 8, 0, 22), Size = UDim2.new(0.5, 0, 0, 16) })
		paint(sel, "TextColor3", "acc")
		local vf = Instance.new("ViewportFrame")
		vf.Size = UDim2.fromOffset(78, 88); vf.Position = UDim2.new(1, -84, 0, 4)
		vf.BackgroundColor3 = Color3.fromRGB(14, 14, 17); vf.BorderSizePixel = 0; vf.Parent = row
		local cl, origs = nil, {}
		local randIdx = 1
		local overlays = {}
		figRefresh = function()
			sel.Text = Cfg.targetPart
			if not cl then return end
			for _, o in ipairs(overlays) do pcall(function() o:Destroy() end) end
			overlays = {}
			local function hi(group)   -- a glowing copy of the part sits on top (works for every body part, clothes included)
				for _, n in ipairs(GROUPS[group] or {}) do
					local p = cl:FindFirstChild(n)
					if p and p:IsA("BasePart") then
						local o = p:Clone()
						for _, ch in ipairs(o:GetDescendants()) do pcall(function() ch:Destroy() end) end
						if o:IsA("MeshPart") then pcall(function() o.TextureID = "" end) end
						o.Anchored = true; o.CanCollide = false; o.Material = Enum.Material.Neon; o.Color = T.ring
						o.Transparency = 0.15; o.Size = p.Size * 1.06; o.CFrame = p.CFrame; o.Parent = vf
						overlays[#overlays + 1] = o
					end
				end
			end
			if Cfg.targetPart == "Closest" then
				for g2 in pairs(GROUPS) do hi(g2) end
			elseif Cfg.targetPart == "Random" then
				hi(({ "Head", "Torso", "Left Leg", "Right Leg" })[randIdx])
			else
				hi(Cfg.targetPart)
			end
		end
		core.launch(function()
			while hub.alive and vf.Parent and not cl do
				local char = LP.Character
				if char then
					local ok, c = pcall(function()
						local old = char.Archivable
						char.Archivable = true
						local x = char:Clone()
						char.Archivable = old
						return x
					end)
					if ok and c then
						for _, d in ipairs(c:GetDescendants()) do
							if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then pcall(function() d:Destroy() end) end
						end
						c.Parent = vf
						local r = c:FindFirstChild("HumanoidRootPart")
						if r then r.Anchored = true; r.Transparency = 1 end
						for _, d in ipairs(c:GetDescendants()) do
							if d:IsA("BasePart") and d ~= r then origs[d] = { d.Color, d.Material } end
						end
						local cam = Instance.new("Camera")
						cam.FieldOfView = 40; cam.CFrame = CFrame.lookAt(Vector3.new(0, 5.5, 11), Vector3.new(0, 5, 0)); cam.Parent = vf
						vf.CurrentCamera = cam
						cl = c
						pcall(function() cl:PivotTo(CFrame.new(0, 5, 0) * CFrame.Angles(0, math.pi, 0)) end)
						figRefresh()
					end
				end
				if not cl then task.wait(0.6) end
			end
			local n = 0
			while hub.alive and vf.Parent and cl do
				task.wait(0.5)
				n = n + 1
				if Cfg.targetPart == "Random" then randIdx = randIdx % 4 + 1; figRefresh() end
			end
		end)
	end

	------------------------------------------------------------ PINNED tab, quick panel
	local addTabOrig = addTab
	addTab = function(name, section)
		RegT.tab = name
		local pg = addTabOrig(name, section)
		RegT.pageTab[pg] = name
		return pg
	end

	-- the quick panel: anything you pin (toggles, sliders, dropdowns) plus your saved profiles, always on screen
	local Quick = {}
	local qGui = core.gui("DarkeyeQuick", 860)
	local qf = Instance.new("Frame")
	qf.AnchorPoint = Vector2.new(1, 0); qf.Position = UDim2.new(1, -10, 0.3, 0); qf.Size = UDim2.fromOffset(104, 0); qf.AutomaticSize = Enum.AutomaticSize.Y
	qf.BackgroundColor3 = Color3.fromRGB(14, 14, 21); qf.BackgroundTransparency = 0.1; qf.BorderSizePixel = 0; qf.Active = true; qf.Parent = qGui
	applyPos(qf, "quick", UDim2.new(1, -142, 0.3, 0))
	local qScale = Instance.new("UIScale"); qScale.Parent = qf
	local ql = Instance.new("UIListLayout")
	ql.Padding = UDim.new(0, 2); ql.SortOrder = Enum.SortOrder.LayoutOrder; ql.Parent = qf
	do
		local qc = Instance.new("UICorner"); qc.CornerRadius = UDim.new(0, 12); qc.Parent = qf
		local qp = Instance.new("UIPadding"); qp.PaddingTop = UDim.new(0, 4); qp.PaddingBottom = UDim.new(0, 4); qp.PaddingLeft = UDim.new(0, 4); qp.PaddingRight = UDim.new(0, 4); qp.Parent = qf
	end
	stroke(qf, T.ring, 1, 0.7)
	label(qf, { Text = "QUICK  (drag)", Font = Enum.Font.GothamBold, TextSize = 7, TextColor3 = T.dim, Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 0 })
	makeDraggable(core, qf, qf, "quick", nil)
	function Quick.style()
		qScale.Scale = Cfg.quickScale
		qf.BackgroundTransparency = Cfg.quickAlpha
		ql.FillDirection = Cfg.quickRow and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
		ql.Wraps = Cfg.quickRow and true or false
		qf.Size = Cfg.quickRow and UDim2.fromOffset(280, 0) or UDim2.fromOffset(104, 0)
	end
	local qItems = {}
	function Quick.rebuild()
		for _, it in ipairs(qItems) do pcall(function() it.b:Destroy() end) end
		qItems = {}
		Quick.style()
		local order = 0
		local function pill(update, onTap)
			order = order + 1
			local b = Instance.new("TextButton")
			b.Size = Cfg.quickRow and UDim2.fromOffset(84, 18) or UDim2.new(1, 0, 0, 18)
			b.BackgroundColor3 = T.off; b.BorderSizePixel = 0; b.AutoButtonColor = false
			b.Text = ""; b.Font = Enum.Font.GothamMedium; b.TextSize = 7.5; b.TextColor3 = T.dim; b.TextTruncate = Enum.TextTruncate.AtEnd; b.LayoutOrder = order; b.Parent = qf
			do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = b end
			local it = { b = b, update = update }
			qItems[#qItems + 1] = it
			core.track(b.InputBegan:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
					local right = (i.Position.X - b.AbsolutePosition.X) > b.AbsoluteSize.X / 2
					onTap(right)
					for _, f in ipairs(renderers) do pcall(f) end
				end
			end))
			update(b)
			return it
		end
		local shown = 0
		for _, key in ipairs(Cfg.pins) do
			local r = RegT.reg[key]
			if r and shown < 14 then
				if r.kind == "toggle" then
					shown = shown + 1
					pill(function(b)
						local on = Cfg[key]
						b.Text = r.text; b.BackgroundColor3 = on and T.acc or T.off; b.TextColor3 = on and T.bg or T.dim
					end, function()
						Cfg[key] = not Cfg[key]
						if r.onChange then pcall(r.onChange, Cfg[key]) end
						saveCfg()
					end)
				elseif r.kind == "slider" then   -- left half of the pill = lower, right half = higher
					shown = shown + 1
					local stepBy = math.max(r.step or 1, (r.mx - r.mn) / 12)
					pill(function(b)
						b.Text = "< " .. r.text .. ": " .. tostring(Cfg[key]) .. " >"; b.BackgroundColor3 = T.off; b.TextColor3 = T.text
					end, function(right)
						local v = Cfg[key] + (right and stepBy or -stepBy)
						v = math.clamp(math.floor(v / (r.step or 1) + 0.5) * (r.step or 1), r.mn, r.mx)
						Cfg[key] = v
						if r.onChange then pcall(r.onChange, v) end
						saveCfg()
					end)
				elseif r.kind == "drop" and type(r.options) == "table" and #r.options > 0 then   -- tap = next choice
					shown = shown + 1
					pill(function(b)
						local cur = r.asIndex and r.options[Cfg[key]] or Cfg[key]
						b.Text = r.text .. ": " .. tostring(cur); b.BackgroundColor3 = T.off; b.TextColor3 = T.text
					end, function()
						local idx = 1
						for i, o in ipairs(r.options) do if (r.asIndex and i == Cfg[key]) or (not r.asIndex and o == Cfg[key]) then idx = i end end
						idx = idx % #r.options + 1
						Cfg[key] = r.asIndex and idx or r.options[idx]
						if r.onChange then pcall(r.onChange, Cfg[key]) end
						saveCfg()
					end)
				end
			end
		end
		if Cfg.quickShowProfiles then
			for i, nm in ipairs(Configs.names()) do
				if i > 3 then break end
				pill(function(b) b.Text = "profile: " .. nm; b.BackgroundColor3 = T.off; b.TextColor3 = T.dim end, function() Configs.load(nm) end)
			end
		end
	end
	local function quickRefresh() for _, it in ipairs(qItems) do pcall(it.update, it.b) end end
	renderers[#renderers + 1] = quickRefresh
	ResetPos.quick = function() Cfg.pos.quick = nil; qf.Position = UDim2.new(1, -142, 0.3, 0) end
	core.launch(function() while hub.alive do qf.Visible = Cfg.quickPanel; task.wait(0.3) end end)

	local function centerPos(key, w, h) Cfg.pos[key] = { 0.5, -w / 2, 0.5, -h / 2 }; saveCfg() end
	local pickPins
	local pPin = addTab("HOME", "HOME")
	local SESSION0 = tick()
	local homeLive = {}
	local homeLogo, homeLogoAngle = nil, 0
	core.track(RunService.RenderStepped:Connect(function(dt)
		if homeLogo and homeLogo.frame.Parent and isOpen and win.Visible and currentTab == "HOME" then
			homeLogoAngle = homeLogoAngle + dt * 2.2; homeLogo.step(homeLogoAngle)
		end
	end))
	local function kv(page, k, vText)   -- "Label    value" line
		local row = newRow(page, 16)
		label(row, { Text = k, Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 7, 0, 0), Size = UDim2.new(0.4, 0, 1, 0) })
		return label(row, { Text = vText, Font = Enum.Font.GothamMedium, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0.4, 0, 0, 0), Size = UDim2.new(0.6, -6, 1, 0) })
	end
	local function rebuildPinned()
		for _, c in ipairs(pPin:GetChildren()) do c:Destroy() end
		initPage(pPin)
		homeLive = {}
		-- welcome + build, with the spinning logo
		addSection(pPin, "Home")
		local wrow = newRow(pPin, 78)
		label(wrow, { Text = "Welcome back", Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 7, 0, 2), Size = UDim2.new(1, -90, 0, 12) })
		label(wrow, { Text = Anon.name(), Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 7, 0, 14), Size = UDim2.new(1, -90, 0, 16) })
		label(wrow, { Text = "Current build", Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 7, 0, 36), Size = UDim2.new(1, -90, 0, 12) })
		label(wrow, { Text = "DARKEYE", Font = Enum.Font.Code, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 7, 0, 47), Size = UDim2.new(1, -90, 0, 20) })
		label(wrow, { Text = "v" .. VERSION, Font = Enum.Font.Gotham, TextSize = 8, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 7, 0, 65), Size = UDim2.new(1, -90, 0, 11) })
		homeLogo = Logo.new(wrow, 70, 56, "crown")
		homeLogo.frame.AnchorPoint = Vector2.new(1, 0.5); homeLogo.frame.Position = UDim2.new(1, -10, 0.5, 0); homeLogo.frame.Size = UDim2.fromOffset(70, 56)
		homeLogo.step(0)
		-- info
		addSection(pPin, "Info")
		local gname = "..."
		task.spawn(function() pcall(function() gname = MarketplaceService:GetProductInfo(game.PlaceId).Name end) end)
		local exe = "unknown"
		pcall(function() if identifyexecutor then exe = (identifyexecutor()) end end)
		local gL = kv(pPin, "Game", gname)
		kv(pPin, "Server", string.sub(tostring(game.JobId), 1, 8))
		kv(pPin, "Executor", tostring(exe))
		kv(pPin, "Place ID", tostring(game.PlaceId))
		homeLive.session = kv(pPin, "Session", "00:00:00")
		homeLive.game = gL
		homeLive.gnameFn = function() return gname end
		-- quick actions
		addSection(pPin, "Quick actions")
		addButton(pPin, "Rejoin server", function()
			local TS = game:GetService("TeleportService")
			pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
		end)
		addButton(pPin, "Copy job ID", function() pcall(function() if setclipboard then setclipboard(tostring(game.JobId)) end end); toast("job id copied", 2) end)
		addButton(pPin, "Copy place ID", function() pcall(function() if setclipboard then setclipboard(tostring(game.PlaceId)) end end); toast("place id copied", 2) end)
		addButton(pPin, "Reset character", function() local h = myHum and myHum(); if h then h.Health = 0 end end, Color3.fromRGB(255, 110, 110))
		-- performance
		addSection(pPin, "Performance")
		local prow = newRow(pPin, 70)
		local bars = {}
		for i = 1, 30 do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0, 1); f.Position = UDim2.new(0, 7 + (i - 1) * 6, 0, 54); f.Size = UDim2.fromOffset(4, 1)
			f.BackgroundColor3 = Color3.fromRGB(220, 220, 228); f.BorderSizePixel = 0; f.Parent = prow
			bars[i] = f
		end
		homeLive.bars = bars
		homeLive.minmax = label(prow, { Text = "MIN -  AVG -  MAX -", Font = Enum.Font.Gotham, TextSize = 7, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 7, 0, 56), Size = UDim2.new(1, -10, 0, 12) })
		homeLive.hist = {}
		-- live numbers
		local srow = newRow(pPin, 30)
		local function stat(i, k)
			label(srow, { Text = k, Font = Enum.Font.Gotham, TextSize = 7, TextColor3 = T.dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new((i - 1) / 3, 7, 0, 0), Size = UDim2.new(1 / 3, -6, 0, 10) })
			return label(srow, { Text = "-", Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new((i - 1) / 3, 7, 0, 10), Size = UDim2.new(1 / 3, -6, 0, 16) })
		end
		homeLive.fps = stat(1, "FPS"); homeLive.ping = stat(2, "Ping"); homeLive.plr = stat(3, "Players")
		-- community
		addSection(pPin, "Community")
		local crow = newRow(pPin, 22)
		label(crow, { Text = string.gsub(LINKS.discord, "https://", ""), Font = Enum.Font.Gotham, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 7, 0, 0), Size = UDim2.new(1, -64, 1, 0) })
		local jb = Instance.new("TextButton")
		jb.Position = UDim2.new(1, -52, 0.5, -8); jb.Size = UDim2.fromOffset(46, 16); jb.BackgroundColor3 = Color3.fromRGB(22, 22, 28); jb.BorderSizePixel = 0
		jb.AutoButtonColor = false; jb.Text = "Join"; jb.Font = Enum.Font.Gotham; jb.TextSize = 9; jb.TextColor3 = T.text; jb.Parent = crow
		stroke(jb, Color3.fromRGB(52, 52, 62), 1, 0)
		core.track(jb.Activated:Connect(function() Discord.open(true) end))
		-- pinned stuff
		addSection(pPin, "Pinned (also in the quick panel)")
		local n = 0
		for _, key in ipairs(Cfg.pins) do
			local r = RegT.reg[key]
			if r then
				n = n + 1
				if r.kind == "toggle" then RegT.toggle(pPin, r.text, key, r.help, r.onChange)
				elseif r.kind == "slider" then RegT.slider(pPin, r.text, key, r.mn, r.mx, r.step, r.help, r.onChange, r.defer)
				elseif r.kind == "drop" then RegT.drop(pPin, r.text, key, r.options, r.help, r.onChange, r.asIndex)
				else RegT.color(pPin, r.text, key, r.help, r.onChange) end
			end
		end
		if n == 0 then addNote(pPin, "Nothing is pinned yet. Tap the button below to choose.", 24) end
		addButton(pPin, "Choose what's pinned", function() pickPins() end)
		addSection(pPin, "Profiles (one tap loads a saved config)")
		local names = Configs.names()
		if #names == 0 then addNote(pPin, "No saved configs yet. Save one from the CONFIGS panel.", 24) end
		for _, nm in ipairs(names) do addButton(pPin, "Load: " .. nm, function() Configs.load(nm) end) end
		soften(pPin, 7)
	end
	core.launch(function()   -- live numbers on the home tab
		while hub.alive do
			task.wait(0.5)
			local h = homeLive
			if h.fps and h.fps.Parent and isOpen and currentTab == "HOME" then
				local fps = math.floor(1 / math.max(RunService.RenderStepped:Wait(), 0.001) + 0.5)
				local ping = 0
				pcall(function() ping = math.floor(LP:GetNetworkPing() * 1000 + 0.5) end)
				h.fps.Text = tostring(fps); h.ping.Text = ping .. " ms"; h.plr.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
				local t = math.floor(tick() - SESSION0)
				h.session.Text = string.format("%02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
				h.game.Text = h.gnameFn()
				table.insert(h.hist, fps); if #h.hist > 30 then table.remove(h.hist, 1) end
				local mn, mx, sum = 1e9, 0, 0
				for _, v in ipairs(h.hist) do mn = math.min(mn, v); mx = math.max(mx, v); sum = sum + v end
				for i, f in ipairs(h.bars) do
					local v = h.hist[i - (30 - #h.hist)]
					f.Size = UDim2.fromOffset(4, v and math.max(1, math.floor(math.min(v, 144) / 144 * 46)) or 1)
				end
				h.minmax.Text = "MIN " .. mn .. "   AVG " .. math.floor(sum / #h.hist) .. "   MAX " .. mx
			end
		end
	end)
	pickPins = function()
		local opts, map, pinned = {}, {}, {}
		for _, k in ipairs(Cfg.pins) do pinned[k] = true end
		for _, key in ipairs(RegT.order) do
			local r = RegT.reg[key]
			if r then
				local lb = (pinned[key] and "[x]  " or "[   ]  ") .. r.text .. "   (" .. tostring(r.tab or "?") .. ")"
				opts[#opts + 1] = lb; map[lb] = key
			end
		end
		openList("Tap to pin / unpin", opts, function(choice)
			local key = map[choice]
			if not key then return end
			local out, found = {}, false
			for _, k in ipairs(Cfg.pins) do if k == key then found = true else out[#out + 1] = k end end
			if not found then out[#out + 1] = key end
			Cfg.pins = out; saveCfg()
			rebuildPinned(); Quick.rebuild(); quickRefresh()
			pickPins()   -- stays open so several can be pinned in a row
		end)
	end

	------------------------------------------------------------ AIMBOT
	local pAim = addTab("AIMBOT", "COMBAT")
	local pHvh = addTab("HVH", "COMBAT")
	addNote(pHvh, "i tried my best, but these might not work on some games.", 20)
	addSection(pHvh, "Silent aim")
	addToggle(pHvh, "Silent aim  (might not work in every game)", "silentAim", "your gun aims at whoever's inside the fov circle (or the one the SILENT button locked) instead of where you point. it hooks the game's gun module so it might not work everywhere.", nil, function(sp)
		addSlider(sp, "FOV (pixels)", "silentFov", 20, 600, 5, "how close to your crosshair (cursor on pc) someone has to be to get aimed at.")
		addToggle(sp, "Show FOV circle", "silentFovShow", "draws the fov circle.")
		if isPC() then addToggle(sp, "FOV follows mouse", "fovFollowMouse", "PC only: the circle follows your mouse. Off: centered on your screen.") end
		addSlider(sp, "Max distance", "silentDist", 50, 2000, 25, "ignores anyone farther than this many studs.")
		addDrop(sp, "Hit part", "silentPart", { "Head", "HumanoidRootPart", "UpperTorso" }, "which part it aims for.")
		addToggle(sp, "Wall check", "silentWall", "skips people behind walls.")
		addToggle(sp, "KO check", "silentKO", "skips players who are knocked down (and skips your picked target while they're down).")
	end)
	addSection(pHvh, "Gun mods")
	addToggle(pHvh, "Rapid fire  (might not work in some games)", "rapidFire", "every tap dumps a burst of shots. might not work in some games.")
	addToggle(pHvh, "Infinite range", "infRange", "stretches your shot range through the game's gun module (same trick as silent aim). only the local check changes.", nil, function(sp)
		addSlider(sp, "Range (studs)", "infRangeDist", 200, 20000, 100, "How far your shots can reach.")
	end)
	addToggle(pHvh, "No spread", "noSpread", "sends your shot dead straight down your aim, no random spread.")
	addToggle(pHvh, "1tap  (kinda?? I tried my best)", "oneTap", "sends extra shot packets whenever your gun registers a hit, so one tap lands like several. it finds the gun module and remote on its own; if the game changed them it just won't hook.", function(v) if v then Move.oneTapCheck() end end, function(sp)
		addSlider(sp, "Extra shots", "oneTapExtra", 1, 6, 1, "How many extra packets per hit.")
	end)
	addSection(pHvh, "Wallbang")
	addToggle(pHvh, "Wallbang", "wallbang", "wallbang.", function(v)
		if getgenv().Wallbang then
	pcall(function() getgenv().Wallbang.setEnabled(v == true) end)
end
end)
	addSection(pHvh, "Follow")
	addToggle(pHvh, "Orbit", "orbit", "spins around whoever you picked in the player list (hit Orbit there). doesn't need a lock.", nil, function(sp)
		addSlider(sp, "Radius", "orbitRadius", 2, 40, 1, "Distance you orbit at, in studs.")
		addSlider(sp, "Speed", "orbitSpeed", 10, 720, 5, "Degrees per second.")
		addSlider(sp, "Height", "orbitHeight", -6, 12, 0.5, "How far above (or below) them you orbit.")
		addButton(sp, "Orbit target: pick a player", function(b)
			local names, map = {}, {}
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LP then local nm = pl.DisplayName .. " (@" .. pl.Name .. ")"; names[#names + 1] = nm; map[nm] = pl end
			end
			if #names == 0 then toast("nobody else is here", 2); return end
			openList("Orbit who?", names, function(choice)
				local pl = map[choice]
				if pl then Cfg.orbitUserId = tostring(pl.UserId); b.Text = "Orbit target: " .. pl.DisplayName; toast("orbiting " .. pl.DisplayName, 2) end
			end)
		end)
		addToggle(sp, "Orbit my camera lock target", "orbitUseLock", "off = orbits the guy you picked. on = orbits whoever you're locked onto with the eye.")
		addToggle(sp, "Pause if they're down", "orbitPause", "pauses while they're down, carries on when they get up.")
	end)
	addToggle(pHvh, "Pause sticking while they're down", "stickStop", "stick (player list -> stick) follows one player everywhere. with this on it waits while they're down and carries on when they get up.")
	addSlider(pHvh, "Stick distance", "stickDist", 1, 15, 0.5, "How many studs behind them you stay.")
	addSection(pHvh, "Ragebot  (very obvious, might get you banned)")
	addToggle(pHvh, "Ragebot", "rageOn", "one switch. it turns on silent aim, rapid fire, no spread and infinite range, teleports onto the closest player (or the one you picked with the TARGET button), shoots, teleports away, and repeats. it reloads for you while you hide in the void, and stomps when they go down.", nil, function(sp)
		addButton(sp, "Pick target player", function() Gear.pickTarget() end)
		addDrop(sp, "Target mode", "rageStance", { "Stand above", "Spin around", "Behind" }, "Where you are while you shoot. Stand above = hover over them. Spin around = circle them. Behind = right behind them.")
		addSlider(sp, "Hover height", "rageHover", 0, 20, 0.5, "Stand above: studs over their head. Spin around: how high your circle is.")
		addSlider(sp, "Spin speed", "rageSpinSpeed", 30, 1080, 10, "Spin around: degrees per second.")
		addSlider(sp, "Spin radius", "rageSpinRadius", 1, 25, 0.5, "Spin around: how far from them you circle.")
		addToggle(sp, "Auto reload", "rageReload", "when you're empty it hides you in the void, reloads, and brings you back once the ammo is full.")
		addSlider(sp, "Reload time", "rageReloadTime", 0.2, 3, 0.1, "Minimum time spent hiding while it reloads.")
		addToggle(sp, "Auto switch gun", "rageSwitch", "if no gun is out, equips the next one in your backpack.")
		addToggle(sp, "Auto stomp", "rageStompLink", "once your target is down it moves onto them and stomps.")
	end)
	addSection(pAim, "Lock")
	addToggle(pAim, "Darkeye lock", "lockEnable", "aim lock. tap the button (or the key) and it locks whoever's closest to your crosshair, tap again to jump to the next guy.", function() Lock.refresh() end, function(sp)
		addToggle(sp, "Floating button", "lockButton", "the floating darkeye button. off = just use the key.", function() Lock.refresh() end)
		addButton(sp, "Reset lock + unlock button position", function() centerPos("lock", 132, 76); Lock.refresh() end)
	end)
	addToggle(pAim, "Unlock target button", "unlockButton", "a separate unlock button under the eye.", function() Lock.refresh() end)
	addToggle(pAim, "Tap darkeye button to unlock", "tapUnlocks", "tap the eye while locked to unlock instead of switching targets.")
	addToggle(pAim, "Don't turn my body (shiftlock)", "lockNoBodyTurn", "keeps your character facing the way you're moving (or standing) instead of following the camera, so shiftlock doesn't make your body stare at your target while you're locked.")
	addDrop(pAim, "Preset", "preset", Lock.presetNames, "legit = slow and subtle, rage = instant. pick one then tweak below.", function(v) Lock.preset(v); figRefresh() end)
	addDrop(pAim, "Mode", "lockMode", { "Toggle", "Hold", "Always" }, "toggle = tap to lock/switch. hold = only aims while you hold it. always = picks the best target on its own.")
	addDrop(pAim, "Target mode", "targetMode", { "Crosshair", "Camera", "Mouse" }, "crosshair = closest to your crosshair, camera = whoever you're looking at, mouse = closest to your cursor (pc).")
	addDrop(pAim, "Aim method", "aimMethod", { "Camera", "Mouse" }, "camera = your view turns onto them. mouse = your cursor moves instead (pc only).")
	addDrop(pAim, "Target part", "targetPart", { "Head", "Torso", "Left Leg", "Right Leg", "Closest", "Random" }, "which part you aim at. closest = nearest your crosshair, random = swaps every half second.", function() figRefresh() end)
	bodyDisplay(pAim)
	addSection(pAim, "Aim feel")
	addSlider(pAim, "Smoothness", "smooth", 0, 0.95, 0.05, "0 = instant snap. higher = slower and looks more legit.")
	addToggle(pAim, "Dynamic smoothing", "dynSmooth", "speeds up when they're far from your crosshair, stays smooth when you're close.")
	addToggle(pAim, "Prediction", "predict", "leads your aim to where they're going, not where they are.", nil, function(sp)
		addSlider(sp, "Amount", "predictAmt", 0, 0.5, 0.01, "How far ahead to aim, in seconds of movement.")
	end)
	addToggle(pAim, "Ping compensation", "pingComp", "adds your ping to the prediction so shots land where they actually are.")
	addToggle(pAim, "Resolver", "resolver", "works out how they really move instead of trusting what the game says, so desync / anti-aim guys are easier.")
	addToggle(pAim, "Sticky aim", "sticky", "stick with your target even if someone else gets closer.")
	addToggle(pAim, "Auto switch", "autoSwitch", "if your target goes down or dies, hop to whoever's next to them.")
	addToggle(pAim, "Auto-lock targeted", "autoLockTargets", "auto-locks the people you targeted in the player list as soon as they're in your fov. off = lock by hand.")
	addSection(pAim, "FOV")
	addToggle(pAim, "Use FOV", "fovOn", "on = only people inside the circle can be locked. off = anyone.", nil, function(sp)
		addSlider(sp, "Radius", "fovRadius", 20, 200, 1, "Size of the circle in pixels.")
		addSlider(sp, "Thickness", "fovThick", 0.5, 4, 0.5, "Line thickness of the circle.")
		addColor(sp, "Color", "fovColor", "Color of the circle.")
		addToggle(sp, "Fill", "fovFill", "Fills the circle with a faint tint.")
		if isPC() then addToggle(sp, "FOV follows mouse", "fovFollowMouse", "On (PC only): the fov circle and targeting follow your mouse. Off: the circle stays centered on your screen.") end
	end)
	addToggle(pAim, "Show FOV", "fovShow", "show or hide the circle (it still limits who you can lock when hidden).")
	addSection(pAim, "Unlock and death")
	addToggle(pAim, "Hold to unlock", "holdUnlock", "hold the lock button to unlock. works with the unlock button too.", nil, function(sp)
		addSlider(sp, "Hold time (s)", "unlockHold", 0.2, 5, 0.1, "How long you hold the lock button to unlock.")
	end)
	addToggle(pAim, "Flashback", "flashback", "respawn where you died instead of the game's spawn.")
	addToggle(pAim, "Stay locked after I die", "deathLock", "after you die the camera stays free so you can run back to them, then locks on again once you're close.", nil, function(sp)
		addSlider(sp, "Re-lock distance", "deathStuds", 5, 500, 5, "how close (studs) you need to get to your old target before the camera locks on again.")
	end)
	addSection(pAim, "Checks")
	addToggle(pAim, "Knocked check", "chkKnocked", "Skips players that are knocked out or dead.")
	addToggle(pAim, "Ragdoll check", "chkRagdoll", "Skips ragdolled players.")
	addToggle(pAim, "Wall check", "chkWall", "Skips players behind something solid.")
	addToggle(pAim, "Lock distance", "chkDist", "only locks the closest player inside this many studs, not anyone on the map.", nil, function(sp)
		addSlider(sp, "Max distance", "maxDist", 15, 2000, 5, "Players farther than this many studs are never picked.")
	end)
	addToggle(pAim, "ForceField check", "chkFF", "Skips players protected by a spawn forcefield.")

	------------------------------------------------------------ TRIGGER
	local pTrig = addTab("TRIGGER", "COMBAT")
	addSection(pTrig, "Triggerbot")
	addToggle(pTrig, "Triggerbot", "triggerbot", "shoots on its own when your crosshair's on someone and you've got a gun out. uses the normal click so the game's cooldown still counts.", nil, function(sp)
		addSlider(sp, "Delay (ms)", "triggerDelay", 0, 500, 5, "how long your crosshair has to sit on them before it fires.")
		addSlider(sp, "Fire rate (ms)", "triggerInterval", 30, 1000, 5, "least time between shots (the game's cooldown can still make it slower).")
		addSlider(sp, "Aim size (px)", "triggerFov", 2, 80, 1, "How close to the crosshair a player must be, in pixels.")
		addDrop(sp, "Hit part", "triggerPart", { "Any", "Head", "Torso" }, "Which body part has to be under the crosshair.")
		addToggle(sp, "Wall check", "triggerWall", "Doesn't shoot at players behind walls.")
		addToggle(sp, "Only targets", "triggerOnlyTargets", "only shoots the people you targeted.")
		addToggle(sp, "Limit range", "triggerRangeOn", "Only shoots players closer than the range below.")
		addSlider(sp, "Range (studs)", "triggerRange", 5, 1000, 5, "max distance it'll fire at.")
	end)
	addToggle(pTrig, "Floating button", "triggerBtn", "floating button to turn the triggerbot on/off.", function() Gear.refresh() end)
	addButton(pTrig, "Reset triggerbot button position", function() centerPos("triggerBtn", 118, 40); Gear.refresh() end)
	addSection(pTrig, "Auto air")
	addToggle(pTrig, "Auto air", "autoAir", "shoots your locked target mid-jump. skips people hovering or flying.", nil, function(sp)
		addSlider(sp, "Fire rate (ms)", "autoAirInterval", 40, 1000, 5, "Minimum time between shots.")
		addSlider(sp, "Max air time (s)", "autoAirMax", 0.5, 3, 0.1, "anyone in the air longer than this counts as flying and gets skipped.")
		addDrop(sp, "Shoot at", "autoAirPart", { "Same as aimbot", "Head", "Torso", "Left Leg", "Right Leg", "Random" }, "which part it aims at on airborne targets.")
	end)
	addNote(pTrig, "needs the aim lock. lock someone and it fires when they jump.", 30)

	------------------------------------------------------------ HITS
	local pHit = addTab("HIT FX", "COMBAT")
	addSection(pHit, "Sounds")
	addDrop(pHit, "Hit sound", "hitSound", HIT_SOUND_NAMES, "off, or paste your own sound id below.")
	addInput(pHit, "Custom id", "hitCustomId", "asset id", "Roblox sound id played when you hit someone.", nil, false)
	addSlider(pHit, "Volume", "hitVol", 0, 2, 0.05, "Volume of the hit sound.")
	addToggle(pHit, "Shoot sound", "sfxOn", "plays your sound every shot, hit or miss.", nil, function(sp)
		addDrop(sp, "Sound", "sfxChoice", SFX_NAMES, "Which sound plays when you shoot.", nil, true)
		addInput(sp, "Custom id", "sfxCustomId", "asset id", "Sound id used when Sound is Custom ID.", nil, false)
		addSlider(sp, "Volume", "sfxVol", 0, 2, 0.05, "Volume of the shoot sound.")
		addButton(sp, "Preview sound", function() Sfx.preview() end)
	end)
	addToggle(pHit, "Mute my gun sounds", "sfxMute", "mutes the game's gun sound on your guns.")
	addToggle(pHit, "Mute everyone's", "sfxMuteAll", "mutes other people's guns too.")
	addSection(pHit, "Logs")
	addToggle(pHit, "Hit logs", "hitLogs", "little feed of your hits: damage, who, their hp. fast hits on the same guy stack (-54 x3).", nil, function(sp)
		addDrop(sp, "Position", "hitLogPos", NOTIF_POS, "Where the hit feed shows on your screen.")
	end)
	addToggle(pHit, "Hit popup", "hitNotif", "Short popup at the top of the screen on every hit.", nil, function(sp)
		addSlider(sp, "Popup time", "hitNotifTime", 0.5, 6, 0.5, "How long the popup stays.")
	end)
	addSection(pHit, "Effects")
	addToggle(pHit, "Hit ghost (stick figure stays where they were)", "hitGhost", "when you hit someone, a see-through copy of their body stays where they were standing, then fades.", nil, function(sp)
		addSlider(sp, "Stays for (s)", "hitGhostTime", 0.3, 8, 0.1, "How long the ghost stays.")
		addSlider(sp, "Opacity", "hitGhostAlpha", 0, 0.95, 0.05, "0 = solid, higher = more see-through.")
		addColor(sp, "Color", "hitGhostColor", "Color of the ghost.")
	end)
	addToggle(pHit, "Hit particles", "hitParticles", "Bursts of particles where the bullet hits.", nil, function(sp)
		addColor(sp, "Color", "hitPartColor", "Color of the particles.")
		addSlider(sp, "Count", "hitPartCount", 1, 60, 1, "How many particles per hit.")
		addSlider(sp, "Size", "hitPartSize", 0.3, 4, 0.1, "Size multiplier.")
		addSlider(sp, "Duration", "hitPartDur", 0.3, 4, 0.1, "How long they last.")
	end)
	addToggle(pHit, "Screen flash", "screenFlash", "Briefly tints your whole screen when you hit someone.", nil, function(sp)
		addColor(sp, "Color", "flashColor", "Color of the flash.")
	end)
	addToggle(pHit, "Damage numbers", "dmgNums", "Floating damage numbers at the hit position.", nil, function(sp)
		addColor(sp, "Top color", "dmgColHigh", "Top (or left) stop of the gradient.")
		addColor(sp, "Middle color", "dmgColMid", "Middle stop of the gradient.")
		addColor(sp, "Bottom color", "dmgColLow", "Bottom (or right) stop of the gradient.")
		addDrop(sp, "Gradient", "dmgFlow", { "Vertical", "Horizontal" }, "Direction of the gradient.")
		addSlider(sp, "Scale", "dmgScale", 0.5, 3, 0.05, "Size of the numbers.")
		addSlider(sp, "Duration", "dmgDur", 0.3, 3, 0.05, "How long a number stays.")
		addSlider(sp, "Float height", "dmgFloat", 0, 10, 0.1, "How far the number rises, in studs.")
		addSlider(sp, "Scatter", "dmgScatter", 0, 4, 0.05, "Random sideways offset so numbers don't stack.")
		addToggle(sp, "Outline", "dmgOutline", "Black outline around the numbers.")
	end)
	addToggle(pHit, "Hit tracers", "hitTracers", "Draws a line from your gun to the spot you hit.", nil, function(sp)
		addDrop(sp, "Style", "hitTracerStyle", { "Line", "Line+Cross" }, "Line+Cross also draws a small cross at the hit point.")
		addSlider(sp, "Duration", "hitTracerDur", 0.2, 5, 0.1, "How long the line stays.")
		addSlider(sp, "Thickness", "hitTracerThick", 0.5, 6, 0.5, "Line thickness.")
		addToggle(sp, "Rainbow", "hitTracerRainbow", "Cycles the tracer through rainbow colors.")
		addColor(sp, "Color", "hitTracerColor", "Color used when rainbow is off.")
	end)
	addToggle(pHit, "Hitmarker", "hitmarker", "Four small ticks pop around your crosshair on a hit.", nil, function(sp)
		addColor(sp, "Color", "hmColor", "Color of the ticks.")
		addSlider(sp, "Size", "hmSize", 6, 60, 1, "Size of the marker in pixels.")
	end)
	addToggle(pHit, "World effect", "worldFx", "Plays an effect in the world where you hit.", nil, function(sp)
		addDrop(sp, "Style", "wfxStyle", { "Black Hole", "Ring", "Burst" }, "which stomp effect plays.")
		addColor(sp, "Color", "wfxColor", "Color of the effect.")
		addSlider(sp, "Scale", "wfxScale", 0.3, 4, 0.1, "Size multiplier.")
		addSlider(sp, "Speed", "wfxSpeed", 0.3, 4, 0.1, "Speed multiplier.")
	end)

	------------------------------------------------------------ GEAR (shop + floating buttons)
	local pGear = addTab("ITEMS", "COMBAT")
	addSection(pGear, "Buy now")
	addButton(pGear, "Buy armor", function() Shop.buy({ "armor" }) end)
	addButton(pGear, "Buy stim", function() Shop.buy({ "stim" }) end)
	addButton(pGear, "Buy both", function() Shop.buy({ "armor", "stim" }) end)
	addSection(pGear, "Auto")
	addToggle(pGear, "Auto buy armor", "autoArmor", "auto buys armor when yours drops below this.", nil, function(sp)
		addSlider(sp, "Armor below", "armorBelow", 1, 200, 1, "Triggers when armor is under this number.")
	end)
	addToggle(pGear, "Auto buy stim", "autoStim", "auto buys a stim when your hp drops below this %.", nil, function(sp)
		addSlider(sp, "Health below %", "stimBelow", 5, 95, 1, "Triggers when health is under this percent.")
	end)
	addToggle(pGear, "Auto buy food", "autoFoodBuy", "buys food from the shop when you own none (once per life).", nil, function(sp)
		addInput(sp, "Food name", "foodName", "any food", "Part of the food's name, like 'burger'. Empty = burger, pizza, taco, chicken, donut, cookie, popcorn, sandwich, apple, or anything called food.", nil, false)
	end)
	addToggle(pGear, "Auto eat", "autoEat", "eats your food (equips it, uses it, gives your gun back) until the number you set is reached.", nil, function(sp)
		addDrop(sp, "Track", "eatStat", { "Health", "Armor" }, "Health = percent of max hp. Armor = your armor value.")
		addSlider(sp, "Start eating below", "eatBelow", 5, 99, 1, "Starts eating when the tracked number drops under this.")
		addSlider(sp, "Eat until", "eatTo", 10, 130, 1, "Keeps eating until the tracked number reaches this.")
	end)
	addToggle(pGear, "Auto use stim", "autoUseStim", "when hp drops below this it grabs a stim you own, uses it, then puts your gun back.", nil, function(sp)
		addSlider(sp, "Use below %", "useStimBelow", 5, 95, 1, "Health percent that triggers using a stim.")
	end)
	addButton(pGear, "Use a stim now", function()
		if not Shop.useStim() then toast("no stim in your inventory", 2, Color3.fromRGB(255, 120, 120)) end
	end)
	addSection(pGear, "Mask")
	addToggle(pGear, "Auto buy mask", "autoMaskBuy", "buys a mask from the shop when you don't own one (once per life). uses the same clear-shop check as armor.", nil, function(sp)
		addInput(sp, "Mask name", "maskName", "any mask", "Part of the mask's name, like 'surgeon'. Empty = any item with 'mask' in its name.", nil, false)
	end)
	addToggle(pGear, "Auto equip mask", "autoMaskEquip", "equips and uses your mask about a second after you spawn, then gives your gun back.")
	addButton(pGear, "Equip mask now", function()
		task.spawn(function() if not Shop.equipMask() then toast("no mask in your inventory", 2, Color3.fromRGB(255, 120, 120)) end end)
	end)
	addSection(pGear, "Gun cycle")
	addToggle(pGear, "Gun cycle", "cycleOn", "swaps between your guns nonstop until you turn it off. on pc press the key (set in settings), on mobile use the CYCLE button.", function(v) GunCycle.toggle(v) end, function(sp)
		addDrop(sp, "Mode", "cycleMode", { "Fast", "On empty" }, "Fast = keeps switching all of them really fast. On empty = stays on a gun until it runs out of ammo, then goes to the next.")
		addSlider(sp, "Speed (s per gun)", "cycleSpeed", 0.03, 1, 0.01, "Time between switches in Fast mode.")
		addToggle(sp, "Revolver", "cycleRevolver", "Include the revolver. Turn two of them off to cycle just one gun.")
		addToggle(sp, "Double barrel", "cycleDouble", "Include the double barrel.")
		addToggle(sp, "Tactical shotgun", "cycleTactical", "Include the tactical shotgun.")
		addToggle(sp, "Floating button", "cycleBtn", "The CYCLE button on mobile.", function() Gear.refresh() end)
	end)
	addSlider(pGear, "Shop stud check", "buyStuds", 10, 1000, 5, "only goes to a shop with nobody close to it. if every shop has someone near, it waits.")
	addToggle(pGear, "Ask before teleport", "buyAsk", "asks 'still want to go?' when a shop is clear, and 'go back?' after you buy.")
	addSection(pGear, "Floating buttons")
	if isPC() then addNote(pGear, "(floating buttons were designed for mobile players but u can try on pc)") end
	addToggle(pGear, "Target button", "targetBtn", "A floating button: tap it, pick a player, and silent aim (and the ragebot) lock onto them. pick nobody to go back to normal.", function() Gear.refresh() end, function(sp)
		addButton(sp, "Reset button position", function() centerPos("targetBtn", 118, 40); Gear.refresh() end)
	end)
	addToggle(pGear, "Equip button", "equipBtn", "A floating button that equips the gun you pick.", function() Gear.refresh() end, function(sp)
		addDrop(sp, "Gun", "equipGun", GUN_NAMES, "Which item the equip button equips.")
		addButton(sp, "Reset button position", function() centerPos("equipBtn", 118, 40); Gear.refresh() end)
	end)
	addToggle(pGear, "Macro button", "macroBtn", "floating button. does the emote, waits half a sec, then equips your tool.", function() Gear.refresh() end, function(sp)
		addDrop(sp, "Tool", "macroTool", GUN_NAMES, "The one tool the macro equips first. Default is Knife.")
		addDrop(sp, "Emote", "macroEmote", { "Default emote", "Yungblud Happier Jump" }, "default emote = the game's own greet if it has one, else roblox's wave, else a plain wave anim. yungblud happier jump is the custom one.")
		addToggle(sp, "Unequip after equipping", "macroUnequip", "on = emote, wait half a sec, equip, then unequip. off = just equips.")
		addButton(sp, "Scan the game for the emote", function() Gear.scanEmote(true) end)
		addButton(sp, "Reset button position", function() centerPos("macroBtn", 118, 40); Gear.refresh() end)
	end)

	------------------------------------------------------------ ESP
	local pEsp = addTab("ESP", "VISUALS")
	addSection(pEsp, "Boxes")
	addToggle(pEsp, "ESP boxes", "esp", "Draws a box around every player.", nil, function(sp)
		addDrop(sp, "Box type", "espBoxType", { "Full", "Corner", "Cube", "Filled" }, "full = outline, corner = just the corners, cube = real 3d box, filled = tinted with no outline.")
		addSlider(sp, "Thickness", "espThick", 1, 5, 0.5, "Line thickness.")
		addColor(sp, "Color", "espColor", "Color of the box.")
		addSlider(sp, "Brightness", "boxBright", 0.2, 2, 0.05, "Makes the box color darker or brighter.")
		addSlider(sp, "Opacity", "boxAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
		addSlider(sp, "Corner length %", "espCornerLen", 10, 60, 1, "Only for Corner boxes.")
		addSlider(sp, "Render distance", "espRenderDist", 100, 20000, 50, "Players farther than this many studs are hidden.")
	end)
	addToggle(pEsp, "Box fill", "espFill", "Tints the inside of the box.", nil, function(sp)
		addColor(sp, "Color", "espFillColor", "Color of the fill.")
		addSlider(sp, "Transparency", "espFillT", 0.3, 1, 0.05, "Higher = more see-through.")
	end)
	addSection(pEsp, "Text")
	addToggle(pEsp, "Names", "names", "Shows display names. Also used on the darkeye lock.", nil, function(sp)
		addColor(sp, "Name color", "nameColor", "Color of the display names.")
		addColor(sp, "User color", "userColor", "Color of the @usernames.")
		addSlider(sp, "Brightness", "nameBright", 0.2, 2, 0.05, "Makes the name color darker or brighter.")
		addSlider(sp, "Size", "espTextSize", 6, 28, 1, "Base size of the names (they shrink with distance).")
		addDrop(sp, "Font", "nameFont", FONT_NAMES, "Pick any font for the names.")
		addDrop(sp, "Text case", "nameCase", { "Normal", "UPPER", "lower" }, "Change how names are written.")
		addToggle(sp, "Outline", "nameOutline", "Dark outline around the text.")
		addSlider(sp, "Opacity", "nameAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
	end)
	addToggle(pEsp, "Usernames", "usernames", "shows @usernames. with names on too it's Name (@user).")
	addToggle(pEsp, "Distance", "espDist", "Shows how many studs away each player is.", nil, function(sp)
		addColor(sp, "Color", "infoColor", "Color of the distance and tool text.")
		addSlider(sp, "Size", "infoSize", 6, 20, 1, "Size of the distance and tool text.")
	end)
	addToggle(pEsp, "Tool", "espTool", "Shows the item each player is holding.")
	addSection(pEsp, "Bars and lines")
	addToggle(pEsp, "Health / armor bar", "health", "health and/or armor bar next to the box.", nil, function(sp)
		addDrop(sp, "Show", "barMode", { "Health", "Armor", "Both" }, "Health bar, armor bar, or both side by side.")
		addDrop(sp, "Style", "barStyle", { "Bars", "Text", "Both" }, "Bars = the coloured strips. Text = plain numbers like \"87hp 40ar\". Both shows them together.", function() end)
		addDrop(sp, "Position", "espHealthPos", { "Left", "Right", "Top", "Bottom" }, "Which side of the box the bar sits on.")
		addSlider(sp, "Thickness", "espHealthThick", 1, 8, 1, "Thickness of the bar.")
		addColor(sp, "Low color", "hpColLow", "Color when health is low.")
		addColor(sp, "High color", "hpColHigh", "Color when health is full.")
	end)
	addToggle(pEsp, "Tracers", "tracers", "Draws a line from the screen to each player.", nil, function(sp)
		addSlider(sp, "Thickness", "tracerThick", 1, 5, 0.5, "Line thickness.")
		addColor(sp, "Color", "tracerColor", "Color of the line.")
		addDrop(sp, "Origin", "tracerOrigin", { "Bottom", "Center", "Top" }, "Where the lines start on your screen.")
		addSlider(sp, "Opacity", "tracerAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
	end)
	addToggle(pEsp, "Skeleton", "skeleton", "Draws a bone outline on each player.", nil, function(sp)
		addColor(sp, "Color", "skelColor", "Color of the bones.")
	end)
	addToggle(pEsp, "Head dot", "headDot", "A marker on every player's head.", nil, function(sp)
		addDrop(sp, "Shape", "headDotShape", { "Dot", "Ring", "Square" }, "Shape of the marker.")
		addColor(sp, "Color", "headDotColor", "Color of the marker.")
		addSlider(sp, "Size", "headDotSize", 0.3, 4, 0.1, "Size multiplier.")
		addSlider(sp, "Ring thickness", "headDotThick", 1, 6, 0.5, "Thickness when the shape is Ring.")
	end)
	addToggle(pEsp, "Aim viewer", "lookLine", "line showing where each player is aiming, ends where it hits something.", nil, function(sp)
		addDrop(sp, "Source", "lookSource", { "Camera", "Gun" }, "camera = where their camera/mouse points. gun = same but only while they hold a gun.")
		addToggle(sp, "Flip direction", "lookFlip", "Turns the line around if it points backwards.")
		addColor(sp, "Color", "lookLineColor", "Color of the line.")
		addSlider(sp, "Thickness", "lookThick", 0.5, 6, 0.5, "Line thickness.")
		addSlider(sp, "Length (studs)", "lookLen", 2, 60, 1, "How far the line reaches.")
	end)
	addSection(pEsp, "Targets")
	addToggle(pEsp, "Hide others on target", "hideOthersOnTarget", "hides everyone but your targets from esp. off = everyone shows, targets in red.")
	addToggle(pEsp, "Hide whitelisted", "hideWhitelisted", "on = whitelisted players are hidden. off = they show with a green tag.")
	addSection(pEsp, "Radar")
	addToggle(pEsp, "2D radar", "radar", "little radar you can drag. green = you, white = players, red = targets.", nil, function(sp)
		addSlider(sp, "Size", "radarSize", 80, 400, 5, "Size of the radar.")
		addSlider(sp, "Range", "radarRange", 50, 5000, 10, "How far it sees, in studs.")
		addSlider(sp, "Dot size", "radarDot", 3, 16, 1, "Size of the dots.")
		addToggle(sp, "Rotate with camera", "radarRotate", "on = top of the radar is where you're facing. off = north's always up.")
		addColor(sp, "You", "radarSelf", "Color of your own dot.")
		addColor(sp, "Players", "radarColor", "Color of other players.")
		addColor(sp, "In the air", "radarAir", "Players in the air show as a ring in this color.")
		addColor(sp, "Background", "radarBg", "Background color of the radar.")
		addSlider(sp, "Background opacity", "radarAlpha", 0, 0.9, 0.05, "0 = solid.")
		addButton(sp, "Reset radar position", function() Cfg.pos.radar = nil; saveCfg(); ResetPos.radar() end)
	end)

	addToggle(pEsp, "3D radar", "radar3d", "3d radar: a mini version of the real map around you (floors, walls, houses) with players in it. works without the 2d one.", nil, function(sp)
		addToggle(sp, "Show the map in it", "radar3dMap", "copies the biggest nearby parts into the 3d radar. turn it off if it hurts fps.")
		addSlider(sp, "3D size", "radar3dSize", 100, 420, 5, "Size of the 3D radar.")
		addSlider(sp, "3D tilt", "radar3dTilt", 15, 85, 1, "Camera angle of the 3D radar.")
		addButton(sp, "Reset 3D radar position", function() Cfg.pos.radar3d = nil; saveCfg(); ResetPos.radar() end)
	end)

	------------------------------------------------------------ CHAMS
	local pCham = addTab("CHAMS", "VISUALS")
	addSection(pCham, "Body chams")
	addToggle(pCham, "Chams", "chams", "Highlights bodies through walls. Pick whose below.", nil, function(sp)
		addDrop(sp, "Show on", "chamsTarget", { "Others", "Self", "Both" }, "who gets chams: others, just you, or everyone.")
		addDrop(sp, "Depth", "chamsDepth", { "AlwaysOnTop", "Occluded" }, "always on top = see through walls. occluded = hides behind them.")
		addToggle(sp, "Fill", "meshFill", "Fills the body with color. Off = outline only.")
		addColor(sp, "Fill color", "chamsFill", "Inside color of the highlight.")
		addColor(sp, "Outline color", "chamsOutline", "Outline color of the highlight.")
		addSlider(sp, "Fill transparency", "chamsFillT", 0, 1, 0.05, "0 = solid, 1 = invisible fill.")
		addDrop(sp, "Shader", "chamsShader", { "Flat", "Pulse", "Rainbow", "Glow" }, "flat = solid, pulse = fades in/out, rainbow = cycles colors, glow = stronger fill.")
	end)
	addSection(pCham, "Trails")
	addToggle(pCham, "Trails", "trail", "A smooth trail behind players where they walk.", nil, function(sp)
		addDrop(sp, "Style", "trailStyle", { "Gradient", "Limbs", "Smooth", "Ribbon", "Neon", "Comet" }, "trail look. gradient = thin glowing line, limbs = every limb leaves its own trail, the rest are variations.")
		addToggle(sp, "On yourself", "trailSelf", "Show the trail behind your own character.")
		addToggle(sp, "On others", "trailOthers", "Show the trail behind other players.")
		addToggle(sp, "Rainbow", "trailRainbow", "Cycles the colors.")
		addColor(sp, "Color", "trailColor", "Start color of the trail.")
		addColor(sp, "End color", "trailColor2", "End color of the trail.")
		addToggle(sp, "Sparks", "trailSparks", "little sparks drifting off the trail while they move.")
		addSlider(sp, "Thickness", "trailThick", 0.1, 5, 0.1, "Width of the trail.")
		addSlider(sp, "Fade time", "trailFade", 0.2, 4, 0.1, "How long the trail lasts, in seconds.")
		addSlider(sp, "Opacity", "trailAlpha", 0, 0.9, 0.05, "0 = solid, higher = see-through.")
	end)
	addSection(pCham, "Out of view")
	addToggle(pCham, "OOV arrows", "oov", "arrows at the edge of your screen pointing to people you can't see.", nil, function(sp)
		addColor(sp, "Color", "oovColor", "Color of the arrows.")
		addSlider(sp, "Size", "oovSize", 8, 60, 1, "Size of the arrows.")
		addSlider(sp, "Offset", "oovOffset", 20, 300, 5, "How far from the screen edge the arrows sit.")
	end)
	addSection(pCham, "Client (only you see)")
	addToggle(pCham, "Client Korblox", "korblox", "Hides your right leg for a Korblox look.")
	addToggle(pCham, "Client Headless", "headless", "Hides your head.")
	addNote(pCham, "esp preview shows on the esp/chams tabs. drag it anywhere, x closes it.", 30)

	------------------------------------------------------------ WORLD (stomp, weather, hud, sky)
	local pStomp = addTab("STOMP", "COMBAT")
	addSection(pStomp, "Auto stomp")
	addToggle(pStomp, "Auto stomp", "autoStompOn", "stomps whoever's knocked down near you. pick one player below to only stomp them, pick nobody and it stomps anyone knocked nearby.", nil, function(sp)
		addButton(sp, "Pick who to stomp", function()
			local names, map = {}, {}
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LP then local nm = pl.DisplayName .. " (@" .. pl.Name .. ")"; names[#names + 1] = nm; map[nm] = pl end
			end
			names[#names + 1] = "Stop (pick nobody)"
			if #names == 1 then toast("nobody else is here", 2); return end
			openList("Auto stomp who?", names, function(choice)
				if choice == "Stop (pick nobody)" then Cfg.autoStompUserId = nil; toast("auto stomp target cleared", 2); return end
				local pl = map[choice]
				if pl then Cfg.autoStompUserId = tostring(pl.UserId); AutoCombat.stompTarget = Cfg.autoStompUserId; toast("auto stomping " .. pl.DisplayName, 2) end
			end)
		end)
		addToggle(sp, "Move onto them", "autoStompMove", "moves you onto the knocked player before stomping. it uses the ragebot's Target mode (hover above, or spin on them).")
		addSlider(sp, "Range (studs)", "autoStompRadius", 3, 20, 1, "How close they must be for it to fire.")
		addSlider(sp, "Cooldown (s)", "autoStompCd", 0.1, 2, 0.05, "Minimum time between attempts.")
	end)
	addSection(pStomp, "Auto carry")
	addToggle(pStomp, "Auto carry", "autoCarryOn", "carries whoever's knocked down near you. pick one player to only carry them, pick nobody for anyone nearby. waits till you actually drop them before trying again.", nil, function(sp)
		addButton(sp, "Pick who to carry", function()
			local names, map = {}, {}
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LP then local nm = pl.DisplayName .. " (@" .. pl.Name .. ")"; names[#names + 1] = nm; map[nm] = pl end
			end
			names[#names + 1] = "Stop (pick nobody)"
			if #names == 1 then toast("nobody else is here", 2); return end
			openList("Auto carry who?", names, function(choice)
				if choice == "Stop (pick nobody)" then Cfg.autoCarryUserId = nil; toast("auto carry target cleared", 2); return end
				local pl = map[choice]
				if pl then Cfg.autoCarryUserId = tostring(pl.UserId); AutoCombat.carryTarget = Cfg.autoCarryUserId; toast("auto carrying " .. pl.DisplayName, 2) end
			end)
		end)
		addSlider(sp, "Range (studs)", "autoCarryRadius", 3, 20, 1, "How close they must be for it to fire.")
		addSlider(sp, "Cooldown (s)", "autoCarryCd", 0.1, 2, 0.05, "Minimum time between attempts.")
	end)
	addSection(pStomp, "Stomp effects")
	addToggle(pStomp, "Stomp effects", "stompFx", "plays an effect when YOU finish someone off (watches who's closest + your stomp animation).", nil, function(sp)
		addDrop(sp, "Style", "stompStyle", { "Spirit", "RoadRoller", "Rings", "BlackHole", "Charm", "Thanos" }, "Which effect plays.")
		addButton(sp, "Learn my stomp animation (then stomp once)", function() Stomp.learn() end)
		addButton(sp, "Test effect", function()
			local r = myRoot()
			if r then Stomp.play(r.Position + r.CFrame.LookVector * 8 - Vector3.new(0, 2.5, 0)) end
		end)
	end)
	local pWorld = addTab("WORLD", "VISUALS")
	addSection(pWorld, "Weather")
	addDrop(pWorld, "Weather", "weather", { "Off", "Rain", "Snow" }, "rain or snow around you that lands on the ground (only you see it, nothing falls indoors).")
	addSlider(pWorld, "Amount", "weatherAmount", 50, 2500, 10, "How much falls.")
	addSlider(pWorld, "Fall speed", "weatherSpeed", 8, 150, 1, "How fast it falls.")
	addSlider(pWorld, "Wind", "weatherWind", -40, 40, 1, "Pushes it sideways.")
	addSlider(pWorld, "Size", "weatherSize", 0.3, 4, 0.1, "Size of each drop or flake.")
	addColor(pWorld, "Color", "weatherColor", "Color of the weather.")
	addSection(pWorld, "Sky")
	addDrop(pWorld, "Sky", "skyPreset", SKY_NAMES, "none = the game's sky. custom id = an image id on all six sides.", function(v) World.sky(v) end)
	addInput(pWorld, "Sky id", "skyCustom", "image id", "A skybox image id. Pick Custom ID above.", function()
		if Cfg.skyPreset == "Custom ID" then World.sky("Custom ID") end
	end, false)
	addInput(pWorld, "Save as", "skySaveName", "name", "Name to save the current sky id under.", nil, false)
	addButton(pWorld, "Save this sky", function()
		if Cfg.skySaveName == "" or Cfg.skyCustom == "" then toast("type a sky id and a name first", 2); return end
		Cfg.skyLib[Cfg.skySaveName] = Cfg.skyCustom; saveCfg(); toast("saved sky '" .. Cfg.skySaveName .. "'", 2)
	end)
	addPick(pWorld, "My skies", function() return "choose" end, function(name)
		if Cfg.skyLib[name] then Cfg.skyCustom = Cfg.skyLib[name]; Cfg.skyPreset = "Custom ID"; saveCfg(); World.sky("Custom ID"); for _, fn in ipairs(renderers) do pcall(fn) end end
	end, (function() local l = {}; for n in pairs(Cfg.skyLib) do l[#l + 1] = n end; table.sort(l); if #l == 0 then l[1] = "(none saved yet)" end; return l end)(), "Your saved skyboxes.")
	addButton(pWorld, "Reset sky and lighting", function()
		World.reset(); Cfg.clockTime = -1; Cfg.worldBright = -1; Cfg.skyPreset = "None"; saveCfg()
		for _, fn in ipairs(renderers) do pcall(fn) end
		toast("sky reset", 1.5)
	end)

	------------------------------------------------------------ MOVEMENT
	local pMov = addTab("MOVEMENT", "PLAYER")
	addSection(pMov, "Fly")
	addToggle(pMov, "Fly", "fly", "mobile gets a little fly/up/down panel and you can still walk. pc: space = up, shift = down.", nil, function(sp)
		addDrop(sp, "Mode", "flyMode", { "Toggle", "Always" }, "toggle = starts/stops with the fly button or key. always = flies the whole time fly is on.")
		addToggle(sp, "Mobile panel", "flyPanel", "Shows the FLY / UP / DOWN buttons on mobile.")
		addDrop(sp, "Method", "flyMethod", { "CFrame", "Velocity" }, "cframe moves you directly and snaps you back if the game moves you (best vs teleport-back). velocity uses physics.")
		addSlider(sp, "Speed", "flySpeed", 10, 2000, 5, "How fast you fly. Lower speeds get snapped back less.")
	end)
	addSection(pMov, "Speed and jump")
	addToggle(pMov, "Walk speed", "speedOn", "Changes how fast you move. Applied every frame.", nil, function(sp)
		addDrop(sp, "Method", "speedMethod", { "WalkSpeed", "Velocity", "CFrame" }, "walkspeed = the normal way, velocity = sets speed directly (for games that fight walkspeed), cframe = slides you forward every frame.")
		addSlider(sp, "Speed", "walkSpeed", 16, 1000, 1, "How fast you move.")
		addToggle(sp, "Floating button", "speedBtn", "A floating button that turns walk speed on and off.", function() Gear.refresh() end)
		addButton(sp, "Reset speed button position", function() centerPos("speedBtn", 118, 40); Gear.refresh() end)
	end)
	addToggle(pMov, "Jump", "jumpOn", "Changes how high you jump.", nil, function(sp)
		addDrop(sp, "Method", "jumpMethod", { "JumpPower", "Velocity" }, "jumppower = the normal way, velocity = launches you up directly (for games that fight jumppower).")
		addSlider(sp, "Power", "jumpPower", 50, 1000, 1, "How high you jump.")
		addToggle(sp, "Floating button", "jumpBtn", "A floating button that turns the jump boost on and off.", function() Gear.refresh() end)
		addButton(sp, "Reset jump button position", function() centerPos("jumpBtn", 118, 40); Gear.refresh() end)
	end)
	addSection(pMov, "World")
	addToggle(pMov, "Gravity", "gravityOn", "Changes gravity.", nil, function(sp)
		addSlider(sp, "Value", "gravity", 0, 1000, 1, "Lower = floatier. Default is 196.")
	end)
	addToggle(pMov, "Wall jump", "wallJump", "hold jump next to a wall to climb it. you hop over the top instead of sticking to roofs.", nil, function(sp)
		addSlider(sp, "Climb power", "wallPower", 10, 300, 1, "How fast you climb.")
	end)
	addToggle(pMov, "Noclip", "noclip", "Walk through walls.")
	addSection(pMov, "Hide")
	addToggle(pMov, "No jump cooldown", "noJumpCd", "hold jump and you jump again the moment you land, ignoring the game's jump cooldown.", nil, function(sp)
		addSlider(sp, "Gap on the ground (s)", "njcGap", 0.03, 0.5, 0.01, "Smallest time between two ground jumps.")
	end)
	addToggle(pMov, "Infinite jump", "infJump", "tap jump in the air to jump again, as many times as you like.")
	addToggle(pMov, "Auto jump", "autoJump", "jumps for you whenever you land, after the wait below.", nil, function(sp)
		addSlider(sp, "Wait between jumps (s)", "autoJumpCd", 0.1, 3, 0.05, "Cooldown until the next jump.")
	end)
	addToggle(pMov, "Anti void", "antiVoid", "the moment you fall into the void it teleports you back to the last place you stood. ignores void hide on purpose.", nil, function(sp)
		addSlider(sp, "Trigger depth", "avMargin", 50, 400, 10, "How far above the map's kill height counts as the void. Higher = it reacts earlier.")
	end)
	addToggle(pMov, "Anti fling", "antiFling", "stops other players flinging you. other features keep working: it only reacts to speeds none of your own features can make, and stands down while your own orbit / fly / spin / ragebot moves you.", nil, function(sp)
		addToggle(sp, "Others aren't solid", "afCollide", "other players' bodies stop colliding with you, so they can't bump you into a fling.")
		addToggle(sp, "Clamp speed + snap back", "afSnap", "if something throws you faster than the ceiling, it kills the speed and puts you back where you were.")
		addSlider(sp, "Speed ceiling", "afVel", 80, 600, 10, "Speeds above this count as a fling.")
	end)
	addToggle(pMov, "Void hide", "voidHide", "hides you under the map on a hidden floor. turn it off and you're back where you were.", function(v) Move.voidHide(v) end)
	addSection(pMov, "Spinbot")
	addToggle(pMov, "Spinbot", "spin", "spins your character so people can't aim at you (your camera doesn't spin).", nil, function(sp)
		addDrop(sp, "Mode", "spinMode", { "Spin", "Backwards", "Jitter", "Random" }, "spin = constant, backwards = other way, jitter = twitchy, random = random direction and speed.")
		addSlider(sp, "Speed", "spinSpeed", 50, 6000, 10, "Degrees per second.")
	end)
	addSection(pMov, "Desync")
	addToggle(pMov, "Velocity desync", "velDesync", "sends a fake velocity to the server every tick and puts your real one back before you see it, so other players see you in the wrong place.", nil, function(sp)
		addDrop(sp, "Mode", "velDesyncMode", { "Random", "Up", "Sideways" }, "random = any direction, up = straight up, sideways = along the ground.")
		addSlider(sp, "Power", "velDesyncPower", 100, 16000, 100, "how big the fake velocity is. bigger = they see you further off.")
	end)

	------------------------------------------------------------ MISC
	local pMisc = addTab("MISC", "OTHER")
	addSection(pMisc, "Bypass")
	addToggle(pMisc, "ZHD bypasser", "zhdBypass", "zhd bypasser.", function(v)
	getgenv().zhdBypassEnabled = v == true
	if v and getgenv().zhdBypassEnable then pcall(getgenv().zhdBypassEnable) end
end)
	local songBoxes = {}
	local previewHandle = nil
	local function refreshSongBoxes()
		local pos, len = songCut(Cfg.introSong)
		if songBoxes.pos then songBoxes.pos.Text = tostring(pos) end
		if songBoxes.len then songBoxes.len.Text = tostring(len) end
	end
	addSection(pMisc, "Performance")
	addToggle(pMisc, "Optimizer", "opt", "turns off shadows, effects and particles and drops graphics quality. light on the cpu and you can undo it.", function() Opt.sync() end)
	addToggle(pMisc, "Extreme optimizer", "optExtreme", "also flattens materials and hides decals/textures. good for weak pcs and phones.", function() Opt.sync() end)
	addToggle(pMisc, "Auto uncap FPS", "autoUncap", "uncaps your fps on load and after you respawn.")
	addInput(pMisc, "FPS cap", "fpsCap", "0 = leave", "set your own fps cap (needs executor support). 0 = leave it.", function(v)
		if v > 0 and not Opt.setCap(v) then toast("your executor can't set the fps cap", 2) end
	end, true, 60)
	addToggle(pMisc, "Status bar", "barOn", "The draggable fps / ping / opt / time bar.")
	addToggle(pMisc, "Watermark", "watermark", "Shows DARKEYE | rzbxq | r9qbx on your screen.", function() Safety.placeWm() end, function(sp)
		addDrop(sp, "Position", "watermarkPos", NOTIF_POS, "Where the watermark sits.", function() Safety.placeWm() end)
	end)
	addSection(pMisc, "Safety and privacy")
	addToggle(pMisc, "Anonymous mode", "anon", "hides your name, avatar and outfit on YOUR screen (menu, chat, leaderboard) and swaps anything that looks like your name for Anonymous. other people still see the real you.")
	addToggle(pMisc, "Anti AFK", "antiAfk", "stops the 20 minute idle kick.")
	addToggle(pMisc, "Lag notifier", "lagNotify", "warns you when ping's high, fps is low or the game freezes.", nil, function(sp)
		addSlider(sp, "Ping above (ms)", "lagPing", 80, 1000, 10, "Warns when ping goes over this.")
		addSlider(sp, "Fps below", "lagFps", 5, 60, 1, "Warns when fps drops under this.")
	end)
	addSection(pMisc, "Feeds")
	addToggle(pMisc, "Kill feed", "killFeed", "a small list on the left: who knocked or killed who. the killer is a best guess in games that don't tag it.")
	addToggle(pMisc, "Hit feed (who hit me)", "hitMeFeed", "shows who hit you and for how much. the shooter is the game's tag if it has one, otherwise the nearest armed player facing you.")
	addToggle(pMisc, "Auto rejoin", "autoRejoin", "if you get kicked or disconnected, it rejoins on its own. it does not reload darkeye, execute it again after.", nil, function(sp)
		addToggle(sp, "Same server", "rejoinSame", "tries the same server first, then any server if that one is gone.")
	end)
	addSection(pMisc, "Chat")
	addToggle(pMisc, "Chat visibility", "chatShow", "keeps chat visible even in games that hide it.")
	addToggle(pMisc, "Log chat", "chatLog", "logs every chat message you see (name + time) so you can copy them.")
	addButton(pMisc, "Copy chat log", function() Chat.copy() end)
	addSection(pMisc, "Notifications")
	addDrop(pMisc, "Log position", "notifPos", NOTIF_POS, "where the notification log (hits, buys, alerts) shows up.", function() placeNotifs() end)
	addButton(pMisc, "Send a test notification", function() toast("test notification, this is where your logs show up", 3) end)

	------------------------------------------------------------ ANIMS
	local pAnim = addTab("ANIMS", "OTHER")
	addSection(pAnim, "Per part")
	local animOptions = { "Default" }
	for _, n in ipairs(PACK_NAMES) do animOptions[#animOptions + 1] = n end
	for _, slot in ipairs(ANIM_SLOTS) do
		addPick(pAnim, slot, function() return Cfg.animSlots[slot] or "Default" end, function(choice)
			task.spawn(function()
				if not Anim.setSlot(slot, choice) then toast("couldn't change " .. slot .. " right now", 2) end
			end)
		end, animOptions, "Pick the animation pack used for " .. slot .. ". Default puts the game's own animation back.")
	end
	addNote(pAnim, "example: idle = adidas sports, run = zombie. anything left on default stays as the game has it.", 34)

	------------------------------------------------------------ SETTINGS (theme, world, keybinds)
	local pSet = addTab("SETTINGS", "OTHER")
	addSection(pSet, "Menu")
	local accIdx = 1
	for i, n in ipairs(ACCENT_ORDER) do if ACCENTS[n]:upper() == tostring(Cfg.accent):upper() then accIdx = i end end
	addButton(pSet, "Accent preset: " .. ACCENT_ORDER[accIdx], function(b)
		accIdx = accIdx % #ACCENT_ORDER + 1
		Cfg.accent = ACCENTS[ACCENT_ORDER[accIdx]]; saveCfg(); applyTheme(); figRefresh()
		b.Text = "Accent preset: " .. ACCENT_ORDER[accIdx]
	end)
	addColor(pSet, "Custom accent", "accent", "Any color for the toggles, sliders and numbers.", function() applyTheme(); figRefresh() end)
	addSection(pSet, "Community")
	addButton(pSet, "Join the Discord (tap to copy)", function()
		Discord.open(true)
	end)
	addDrop(pSet, "Background", "bgTone", BG_ORDER, "Color tone of the window.", function() applyTheme() end)
	addToggle(pSet, "Black out screen behind menu", "blackout", "While the menu is open, everything else on your screen goes black.", function() applyBlackout() end)
	addToggle(pSet, "Blur screen behind menu", "menuBlur", "While the menu is open, the game behind it is blurred. (use it instead of the blackout, or both.)", function() applyBlackout() end, function(sp)
		addSlider(sp, "Blur amount", "menuBlurAmt", 2, 56, 1, "How strong the blur is.", function() applyBlackout() end)
	end)
	addButton(pSet, "Switch to the OLD gui now", function()
		toast("loading the old gui...", 2)
		task.defer(function()
			saveCfg()
			unloadAll(false)
			pcall(function() getgenv().__DarkeyeLogoB64 = LINKS.logoB64 end)
	local f = loadstring(LINKS.oldGui)
			if f then f() end
		end)
	end)
	addToggle(pSet, "Start with everything off", "startClean", "on: every time you execute, all toggles reset to off. off: your toggles, sliders and colors are remembered between runs.")
	addToggle(pSet, "Always start in the old gui", "startOld", "next time you execute, the old gui opens instead of this one. the old gui has a small 'new gui' button bottom left to come back (then re-execute).")
	addSection(pSet, "Other")
	addButton(pSet, "Rescan game (remotes, shops)", function() rescanGame() end)
	addButton(pSet, "Unload darkeye", function() unloadAll(true) end)
	addButton(pSet, "Reset all settings", function()
		pcall(function() if delfile then delfile(CFG_FILE) end end)
		toast("settings wiped, re-execute to start fresh", 3)
	end)
	addNote(pSet, "Game " .. tostring(game.GameId) .. "   place " .. tostring(game.PlaceId), 12)

	rebuildPinned(); Quick.rebuild(); quickRefresh()
	if DeviceMode == "PC" then   -- pc mode: everything that only exists for touch screens (floating buttons, eye, taps) is removed from the menu
		for _, pg in pairs(pages) do
			for _, d in ipairs(pg:GetDescendants()) do
				local n = d:GetAttribute("n")
				if n and (n:find("button", 1, true) or n:find("floating", 1, true) or n:find("tap ", 1, true)) and not n:find("keybind", 1, true) then
					d.Visible = false; d:SetAttribute("n", nil)
				elseif d:GetAttribute("box") then
					local t = d:FindFirstChildWhichIsA("TextLabel")
					if t and t.LayoutOrder == 0 and string.find(string.lower(t.Text), "button", 1, true) then
						d.Visible = false; d:SetAttribute("box", nil)
					end
				end
			end
		end
		toast("pc mode: press " .. tostring(Cfg.keys.menu) .. " to open / close the menu", 4)
		task.spawn(function()   -- big flash in the middle of the screen so you can't miss it
			local hg = core.gui("DarkeyeHint", 995)
			local card = Instance.new("Frame")
			card.AnchorPoint = Vector2.new(0.5, 0.5); card.Position = UDim2.new(0.5, 0, 0.3, 0); card.Size = UDim2.fromOffset(420, 58)
			card.BackgroundColor3 = Color3.fromRGB(10, 10, 14); card.BorderSizePixel = 0; card.BackgroundTransparency = 1; card.Parent = hg
			local cs = stroke(card, Color3.fromRGB(196, 170, 255), 1, 1)
			local tl = label(card, { Text = "to open and close the gui press  [" .. tostring(Cfg.keys.menu) .. "]", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1,
				Size = UDim2.fromScale(1, 1) })
			tw(card, 0.35, { BackgroundTransparency = 0.05 }); tw(cs, 0.35, { Transparency = 0 }); tw(tl, 0.35, { TextTransparency = 0 })
			task.wait(5)
			tw(card, 0.6, { BackgroundTransparency = 1 }); tw(cs, 0.6, { Transparency = 1 }); tw(tl, 0.6, { TextTransparency = 1 })
			task.wait(0.7)
			pcall(function() hg:Destroy() end)
		end)
	end
	for i, nm in ipairs({ "HOME", "AIMBOT", "HVH", "TRIGGER", "STOMP", "HIT FX", "ITEMS", "ESP", "CHAMS", "MOVEMENT", "WORLD", "MISC", "ANIMS", "SETTINGS" }) do
		if tabBtns[nm] then tabBtns[nm].LayoutOrder = i end
	end
	showTab("HOME")
	soften(win, 7)

	-- targeted / whitelisted players who leave stay marked (they only leave your list when YOU leave); you get told when they go and when they return
	-- someone you targeted / whitelisted left: a small card asks what to do. It never blocks the game and it untargets by itself after 30 seconds.
	local askGui = core.gui("DarkeyeAsk", 880)
	local askList = Instance.new("Frame")
	askList.AnchorPoint = Vector2.new(1, 0); askList.Position = UDim2.new(1, -10, 0, 150); askList.Size = UDim2.fromOffset(236, 0)
	askList.AutomaticSize = Enum.AutomaticSize.Y; askList.BackgroundTransparency = 1; askList.Parent = askGui
	local askLayout = Instance.new("UIListLayout")
	askLayout.Padding = UDim.new(0, 4); askLayout.SortOrder = Enum.SortOrder.LayoutOrder; askLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right; askLayout.Parent = askList
	local asking = {}
	local function closeAsk(uid)
		local c = asking[uid]
		if c then asking[uid] = nil; pcall(function() c:Destroy() end) end
	end
	local function askUntarget(p)
		local uid = tostring(p.UserId)
		local kind = Cfg.targets[uid] and "target" or "whitelisted player"
		closeAsk(uid)
		local card = Instance.new("Frame")
		card.Size = UDim2.fromOffset(236, 62); card.BackgroundColor3 = Color3.fromRGB(14, 14, 21); card.BackgroundTransparency = 0.06; card.BorderSizePixel = 0; card.Parent = askList
		do local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 10); cc.Parent = card end
		stroke(card, Color3.fromRGB(255, 200, 70), 1, 0.5)
		label(card, { Text = p.DisplayName .. " left (" .. kind .. ")", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Color3.fromRGB(235, 235, 245),
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(170, 18) })
		local cd = label(card, { Text = "30s", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Color3.fromRGB(255, 200, 70),
			TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(176, 4), Size = UDim2.fromOffset(50, 18) })
		local function mk(txt, x, col)
			local b2 = Instance.new("TextButton")
			b2.Position = UDim2.fromOffset(x, 28); b2.Size = UDim2.fromOffset(105, 24); b2.BackgroundColor3 = T.off; b2.BorderSizePixel = 0; b2.AutoButtonColor = false
			b2.Text = txt; b2.TextSize = 10; b2.Font = Enum.Font.GothamBold; b2.TextColor3 = col; b2.Parent = card
			do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = b2 end
			return b2
		end
		local yes, no = mk("Untarget", 10, Color3.fromRGB(255, 120, 120)), mk("Keep", 121, Color3.fromRGB(110, 255, 150))
		asking[uid] = card
		local function remove()
			Cfg.targets[uid] = nil; Cfg.whitelist[uid] = nil
			if Cfg.stickUserId == uid then Cfg.stickUserId = nil end
			if Cfg.orbitUserId == uid then Cfg.orbitUserId = nil end
			toast(p.DisplayName .. " untargeted", 2.5, Color3.fromRGB(255, 200, 70))
			closeAsk(uid)
		end
		core.track(yes.Activated:Connect(remove))
		core.track(no.Activated:Connect(function() closeAsk(uid) end))
		task.spawn(function()
			for i = 30, 1, -1 do
				if asking[uid] ~= card then return end
				cd.Text = i .. "s"
				task.wait(1)
			end
			if asking[uid] == card then remove() end
		end)
	end
	core.track(Players.PlayerRemoving:Connect(function(p)
		if p == LP then Cfg.targets = {}; Cfg.whitelist = {}; Cfg.stickUserId = nil; Cfg.orbitUserId = nil; return end   -- you leave: everything is dropped
		local uid = tostring(p.UserId)
		if Cfg.targets[uid] or Cfg.whitelist[uid] then askUntarget(p) end
	end))
	core.track(Players.PlayerAdded:Connect(function(p)
		local uid = tostring(p.UserId)
		if asking[uid] then closeAsk(uid); toast(p.DisplayName .. " joined back", 3, Color3.fromRGB(110, 255, 150)) end
	end))

	-- targets / whitelist are remembered for this server only: re-execute while they are still here and you are asked whether to keep them
	local TFILE = "DarkeyeTargets.json"
	local function snapshot()
		local t, w = {}, {}
		for uid in pairs(Cfg.targets) do local pl = Players:GetPlayerByUserId(tonumber(uid) or 0); t[uid] = pl and pl.DisplayName or uid end
		for uid in pairs(Cfg.whitelist) do local pl = Players:GetPlayerByUserId(tonumber(uid) or 0); w[uid] = pl and pl.DisplayName or uid end
		return { job = game.JobId, targets = t, whitelist = w }
	end
	local restoreData = nil
	if isfile and readfile and writefile and isfile(TFILE) then
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(TFILE)) end)
		if ok and type(data) == "table" and data.job == game.JobId then restoreData = data end
	end
	core.launch(function()
		local last = ""
		while hub.alive do
			task.wait(3)
			local ok, js = pcall(function() return HttpService:JSONEncode(snapshot()) end)
			if ok and js ~= last and writefile then last = js; pcall(writefile, TFILE, js) end
		end
	end)
	if restoreData then
		task.spawn(function()
			task.wait(2)
			local tn, wn, tl, wl2 = {}, {}, {}, {}
			for uid, name in pairs(restoreData.targets or {}) do if Players:GetPlayerByUserId(tonumber(uid) or 0) then tn[uid] = true; tl[#tl + 1] = name end end
			for uid, name in pairs(restoreData.whitelist or {}) do if Players:GetPlayerByUserId(tonumber(uid) or 0) then wn[uid] = true; wl2[#wl2 + 1] = name end end
			if #tl == 0 and #wl2 == 0 then return end
			local card = Instance.new("Frame")
			card.Size = UDim2.fromOffset(236, 96); card.BackgroundColor3 = Color3.fromRGB(14, 14, 21); card.BackgroundTransparency = 0.06; card.BorderSizePixel = 0; card.LayoutOrder = -1; card.Parent = askList
			do local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 10); cc.Parent = card end
			stroke(card, Color3.fromRGB(235, 235, 245), 1, 0.6)
			label(card, { Text = "keep who you picked?", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.fromRGB(235, 235, 245), TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(150, 16) })
			local cd = label(card, { Text = "30s", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Color3.fromRGB(255, 200, 70), TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.fromOffset(176, 4), Size = UDim2.fromOffset(50, 16) })
			label(card, { Text = "Target: " .. (#tl > 0 and table.concat(tl, ", ") or "-"), Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = Color3.fromRGB(255, 120, 120),
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 22), Size = UDim2.fromOffset(216, 14) })
			label(card, { Text = "Whitelisted: " .. (#wl2 > 0 and table.concat(wl2, ", ") or "-"), Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = Color3.fromRGB(110, 255, 150),
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 37), Size = UDim2.fromOffset(216, 14) })
			local function mk(txt, x, col)
				local b2 = Instance.new("TextButton")
				b2.Position = UDim2.fromOffset(x, 62); b2.Size = UDim2.fromOffset(105, 24); b2.BackgroundColor3 = T.off; b2.BorderSizePixel = 0; b2.AutoButtonColor = false
				b2.Text = txt; b2.TextSize = 10; b2.Font = Enum.Font.GothamBold; b2.TextColor3 = col; b2.Parent = card
				do local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = b2 end
				return b2
			end
			local keep, clear = mk("Keep", 10, Color3.fromRGB(110, 255, 150)), mk("Clear", 121, Color3.fromRGB(255, 120, 120))
			local done = false
			local function finish(doKeep)
				if done then return end
				done = true
				if doKeep then
					for uid in pairs(tn) do Cfg.targets[uid] = true end
					for uid in pairs(wn) do Cfg.whitelist[uid] = true end
					toast("kept your targets and whitelist", 2.5, Color3.fromRGB(110, 255, 150))
				end
				pcall(function() card:Destroy() end)
			end
			core.track(keep.Activated:Connect(function() finish(true) end))
			core.track(clear.Activated:Connect(function() finish(false) end))
			for i = 30, 1, -1 do
				if done then return end
				cd.Text = i .. "s"
				task.wait(1)
			end
			finish(false)
		end)
	end

	------------------------------------------------------------ top dock + its panels (keys, configs)
	local function makeWindow(name, w, h, title, onClose)
		local gw = core.gui(name, 870)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(w, h); f.Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2); f.BorderSizePixel = 0; f.Active = true; f.Parent = gw
		paint(f, "BackgroundColor3", "bg"); stroke(f, T.ring, 1.2, 0)
		local _fc = Instance.new("UICorner"); _fc.CornerRadius = UDim.new(0, math.max(Cfg.uiRound - 2, 0)); _fc.Parent = f
		local sc = Instance.new("UIScale")
		sc.Scale = math.clamp(((CAM() and CAM().ViewportSize.Y or 400) - 20) / h, 0.5, 1); sc.Parent = f
		local hd = Instance.new("Frame")
		hd.Size = UDim2.new(1, 0, 0, 24); hd.BackgroundTransparency = 1; hd.Active = true; hd.Parent = f
		label(hd, { Text = title, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -30, 1, 0) })
		local x = Instance.new("TextButton")
		x.Size = UDim2.fromOffset(22, 20); x.Position = UDim2.new(1, -24, 0, 2); x.BackgroundTransparency = 1
		x.Text = "x"; x.TextSize = 12; x.Font = Enum.Font.GothamBold; x.TextColor3 = T.dim; x.Parent = f
		x.Activated:Connect(function()
			pcall(function() gw:Destroy() end)
			if onClose then onClose() end
		end)
		makeDraggable(core, f, hd, nil)
		return gw, f
	end

	local keysGui = nil
	local function openKeysPanel()
		if keysGui then pcall(function() keysGui:Destroy() end); keysGui = nil; return end
		local gw, f = makeWindow("DarkeyeKeys", 200, 34 + #KEYBIND_LIST * 15 + 20, "KEYBINDS", function() keysGui = nil end)
		keysGui = gw
		for i, kb in ipairs(KEYBIND_LIST) do
			label(f, { Text = kb[1], TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham,
				Position = UDim2.new(0, 10, 0, 26 + (i - 1) * 15), Size = UDim2.new(0.6, 0, 0, 14) })
			local k = label(f, { Text = tostring(Cfg.keys[kb[2]] or "None"), TextSize = 8, TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(0.55, 0, 0, 26 + (i - 1) * 15), Size = UDim2.new(0.45, -10, 0, 14) })
			paint(k, "TextColor3", "acc")
		end
		label(f, { Text = "change them in SETTINGS (PC only)", Font = Enum.Font.Gotham, TextSize = 7, TextColor3 = T.dim,
			Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 12) })
	end

	local cfgGui = nil
	local function openConfigsPanel()
		if cfgGui then pcall(function() cfgGui:Destroy() end); cfgGui = nil; return end
		local gw, f = makeWindow("DarkeyeConfigs", 250, 272, "CONFIGS", function() cfgGui = nil end)
		cfgGui = gw
		local nameBox = Instance.new("TextBox")
		nameBox.Position = UDim2.new(0, 8, 0, 30); nameBox.Size = UDim2.new(1, -78, 0, 20)
		nameBox.BackgroundColor3 = T.off; nameBox.BorderSizePixel = 0; nameBox.ClearTextOnFocus = false
		nameBox.PlaceholderText = "config name"; nameBox.PlaceholderColor3 = T.dim; nameBox.Text = ""
		nameBox.TextSize = 9; nameBox.Font = Enum.Font.Gotham; nameBox.TextColor3 = T.text; nameBox.Parent = f
		local saveB = Instance.new("TextButton")
		saveB.Position = UDim2.new(1, -66, 0, 30); saveB.Size = UDim2.fromOffset(58, 20)
		saveB.BackgroundColor3 = T.off; saveB.BorderSizePixel = 0; saveB.AutoButtonColor = false
		saveB.Text = "SAVE"; saveB.TextSize = 9; saveB.Font = Enum.Font.GothamBold; saveB.TextColor3 = T.text; saveB.Parent = f
		local list = Instance.new("ScrollingFrame")
		local codeBox = Instance.new("TextBox")
		codeBox.Position = UDim2.new(0, 8, 0, 54); codeBox.Size = UDim2.new(1, -78, 0, 20)
		codeBox.BackgroundColor3 = T.off; codeBox.BorderSizePixel = 0; codeBox.ClearTextOnFocus = false
		codeBox.PlaceholderText = "paste a share code"; codeBox.PlaceholderColor3 = T.dim; codeBox.Text = ""
		codeBox.TextSize = 9; codeBox.Font = Enum.Font.Gotham; codeBox.TextColor3 = T.text; codeBox.Parent = f
		local getB = Instance.new("TextButton")
		getB.Position = UDim2.new(1, -66, 0, 54); getB.Size = UDim2.fromOffset(58, 20)
		getB.BackgroundColor3 = T.off; getB.BorderSizePixel = 0; getB.AutoButtonColor = false
		getB.Text = "LOAD CODE"; getB.TextSize = 8; getB.Font = Enum.Font.GothamBold; getB.TextColor3 = T.text; getB.Parent = f
		getB.Activated:Connect(function() task.spawn(function() Configs.loadCode(codeBox.Text) end) end)
		list.Position = UDim2.new(0, 8, 0, 82); list.Size = UDim2.new(1, -16, 1, -90)
		list.BackgroundTransparency = 1; list.BorderSizePixel = 0; list.ScrollBarThickness = 2
		list.CanvasSize = UDim2.new(0, 0, 0, 0); list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = f
		local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 2); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = list
		local function rebuild()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("Frame") then c:Destroy() end
			end
			for i, n in ipairs(Configs.names()) do
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -4, 0, 24); row.BorderSizePixel = 0; row.LayoutOrder = i; row.Parent = list
				paint(row, "BackgroundColor3", "card")
				label(row, { Text = n, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.new(0, 7, 0, 0), Size = UDim2.new(1, -122, 1, 0) })
				local function rb(txt, x, w, fn)
					local b = Instance.new("TextButton")
					b.Position = UDim2.new(1, x, 0.5, -8); b.Size = UDim2.fromOffset(w, 16)
					b.BackgroundColor3 = T.off; b.BorderSizePixel = 0; b.AutoButtonColor = false
					b.Text = txt; b.TextSize = 8; b.Font = Enum.Font.GothamBold; b.TextColor3 = T.text; b.Parent = row
					b.Activated:Connect(fn)
				end
				rb("SHARE", -118, 38, function() task.spawn(function() Configs.share(n) end) end)
				rb("LOAD", -78, 36, function() Configs.load(n) end)
				rb("DEL", -38, 32, function()
					task.spawn(function()
						if popup("Delete config '" .. n .. "'?", "Delete", "Keep") then Configs.delete(n); rebuild() end
					end)
				end)
			end
		end
		saveB.Activated:Connect(function()
			if Configs.save(nameBox.Text) then nameBox.Text = ""; rebuild() end
		end)
		rebuild()
	end

	local dockGui = core.gui("DarkeyeDock", 880)
	local dock = Instance.new("Frame")
	dock.BorderSizePixel = 0; dock.Active = true; dock.Parent = dockGui
	paint(dock, "BackgroundColor3", "bg")
	stroke(dock, Color3.fromRGB(52, 52, 62), 1, 0)
	if Cfg.uiClassic then local dc0 = Instance.new("UICorner"); dc0.CornerRadius = UDim.new(0, 10); dc0.Parent = dock end
	local DOCK = {}
	DOCK[#DOCK + 1] = { "menu", function() setOpen(not isOpen) end }
	DOCK[#DOCK + 1] = { "players", function() openPlayers() end }
	DOCK[#DOCK + 1] = { "target", function() Gear.pickTarget() end }
	if DeviceMode == "PC" then DOCK[#DOCK + 1] = { "keys", openKeysPanel } end
	DOCK[#DOCK + 1] = { "configs", openConfigsPanel }
	local BW, BH = 60, 26
	local DW = #DOCK * BW + 2
	dock.Size = UDim2.fromOffset(DW, BH + 2)
	applyPos(dock, "dock", UDim2.new(0.5, -DW / 2, 0, 6))
	ResetPos.dock = function() dock.Position = UDim2.new(0.5, -DW / 2, 0, 6) end
	local menuBar
	for i, d in ipairs(DOCK) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(BW, BH); b.Position = UDim2.fromOffset(1 + (i - 1) * BW, 1)
		b.BackgroundTransparency = 1; b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = d[1]; b.TextSize = 9; b.Font = Enum.Font.Gotham; b.TextColor3 = T.dim; b.Parent = dock
		if i > 1 then
			local sep = Instance.new("Frame")
			sep.Size = UDim2.fromOffset(1, 12); sep.Position = UDim2.fromOffset(1 + (i - 1) * BW, 8); sep.BorderSizePixel = 0
			sep.BackgroundColor3 = Color3.fromRGB(46, 46, 58); sep.Parent = dock
		end
		if d[1] == "menu" then
			menuBar = Instance.new("Frame")
			menuBar.Size = UDim2.fromOffset(BW - 22, 1); menuBar.Position = UDim2.new(0, 11, 1, -4); menuBar.BorderSizePixel = 0; menuBar.Parent = b
			paint(menuBar, "BackgroundColor3", "acc")
		end
		core.track(b.MouseEnter:Connect(function() b.TextColor3 = T.text end))
		core.track(b.MouseLeave:Connect(function() b.TextColor3 = T.dim end))
		core.track(b.Activated:Connect(d[2]))
	end
	makeDraggable(core, dock, dock, "dock", nil)
	core.launch(function()
		while hub.alive do
			dock.Visible = Cfg.dockOn and (Cfg.dockAlways or isOpen)
			if menuBar then menuBar.Visible = isOpen end
			task.wait(0.4)
		end
	end)

	------------------------------------------------------------ eye button: drawn eye (almond lids, iris that looks around, blinks)
	local EYE = 44
	local eye = Instance.new("TextButton")
	eye.Size = UDim2.fromOffset(EYE, EYE); eye.BackgroundColor3 = Color3.fromRGB(8, 8, 10); eye.BorderSizePixel = 0
	eye.AutoButtonColor = false; eye.Text = ""; eye.Parent = hubGui
	round(eye, EYE / 2)
	local eyeStroke = stroke(eye, T.acc, 1.8, 0)
	applyPos(eye, "eye", UDim2.new(0, 12, 0.4, 0))
	local N = 12
	local lids = {}
	for i = 1, N * 2 do
		local l = Instance.new("Frame")
		l.AnchorPoint = Vector2.new(0.5, 0.5); l.BorderSizePixel = 0; l.BackgroundColor3 = Color3.fromRGB(235, 235, 245); l.ZIndex = 3; l.Parent = eye
		lids[i] = l
	end
	local iris = Instance.new("Frame")
	iris.AnchorPoint = Vector2.new(0.5, 0.5); iris.Size = UDim2.fromOffset(12, 12); iris.BorderSizePixel = 0
	iris.BackgroundColor3 = T.acc; iris.ZIndex = 2; iris.Parent = eye
	round(iris, 6)
	local pupil = Instance.new("Frame")
	pupil.AnchorPoint = Vector2.new(0.5, 0.5); pupil.Position = UDim2.fromScale(0.5, 0.5); pupil.Size = UDim2.fromOffset(5, 5)
	pupil.BorderSizePixel = 0; pupil.BackgroundColor3 = Color3.fromRGB(4, 4, 6); pupil.ZIndex = 3; pupil.Parent = iris
	round(pupil, 3)
	local shine = Instance.new("Frame")
	shine.Position = UDim2.fromOffset(2, 2); shine.Size = UDim2.fromOffset(2, 2); shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1); shine.ZIndex = 4; shine.Parent = iris
	round(shine, 1)
	local lookX, lookY = 0, 0
	local function drawEye(open)
		local cx, cy, hw, hh = EYE / 2, EYE / 2, 16, 9 * open
		for k = 1, N do
			local function pt(kk, sign)
				return cx - hw + (2 * hw) * kk / N, cy + sign * hh * math.sin(math.pi * kk / N)
			end
			local x1, y1 = pt(k - 1, -1); local x2, y2 = pt(k, -1)
			setLine(lids[k], x1, y1, x2, y2, 1.8)
			local x3, y3 = pt(k - 1, 1); local x4, y4 = pt(k, 1)
			setLine(lids[N + k], x3, y3, x4, y4, 1.8)
		end
		local ih = math.max(1, math.min(12, hh * 2 - 2))
		iris.Size = UDim2.fromOffset(12, ih)
		iris.Position = UDim2.fromOffset(cx + lookX, cy + lookY * open)
		iris.Visible = open > 0.15
	end
	drawEye(1)
	core.launch(function()   -- blink
		while hub.alive and eye.Parent do
			task.wait(math.random(25, 60) / 10)
			for i = 10, 0, -2 do drawEye(i / 10); task.wait(0.016) end
			for i = 0, 10, 2 do drawEye(i / 10); task.wait(0.016) end
		end
	end)
	core.launch(function()   -- look around
		while hub.alive and eye.Parent do
			task.wait(math.random(15, 35) / 10)
			lookX, lookY = math.random(-4, 4), math.random(-2, 2)
			drawEye(1)
		end
	end)
	core.launch(function()   -- the ring slowly breathes
		local t = 0
		while hub.alive and eye.Parent do
			t = t + 0.06
			eyeStroke.Transparency = 0.1 + 0.25 * (0.5 + 0.5 * math.sin(t))
			task.wait(0.05)
		end
	end)
	makeDraggable(core, eye, eye, "eye", { tap = function() setOpen(not isOpen) end })
	eye.Visible = (DeviceMode ~= "PC") or not Cfg.dockOn   -- pc has the dock and the menu key

	------------------------------------------------------------ keybinds (PC)
	core.track(UIS.InputBegan:Connect(function(input, gp)
		if listening and input.UserInputType == Enum.UserInputType.Keyboard then
			local f = listening
			listening = nil
			f(input.KeyCode)
			return
		end
		if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		local nm, K = input.KeyCode.Name, Cfg.keys
		if nm == K.menu then
			setOpen(not isOpen)
		elseif nm == K.closeMenu then
			setOpen(false)
		elseif nm == K.lock then
			Lock.tap(); Lock.down()
		elseif nm == K.unlock then
			Lock.unlock()
		elseif nm == K.esp then
			Cfg.esp = not Cfg.esp; saveCfg()
			for _, fn in ipairs(renderers) do pcall(fn) end
		elseif nm == K.opt then
			Cfg.opt = not Cfg.opt; saveCfg(); Opt.sync()
			for _, fn in ipairs(renderers) do pcall(fn) end
			toast("optimizer " .. (Cfg.opt and "on" or "off"), 1.2)
		elseif nm == K.armor then
			Shop.buy({ "armor" })
		elseif nm == K.stim then
			Shop.buy({ "stim" })
		elseif nm == K.both then
			Shop.buy({ "armor", "stim" })
		elseif nm == K.equip then
			Gear.equip(Cfg.equipGun)
		elseif nm == K.macro then
			Gear.macro()
		elseif nm == K.fly then
			Move.toggleFly()
			for _, fn in ipairs(renderers) do pcall(fn) end
		elseif nm == K.trigger then
			Cfg.triggerbot = not Cfg.triggerbot; saveCfg()
			for _, fn in ipairs(renderers) do pcall(fn) end
			toast("triggerbot " .. (Cfg.triggerbot and "on" or "off"), 1.2)
		elseif nm == K.gunCycle then
			GunCycle.toggle()
		elseif nm == K.mask then
			task.spawn(Shop.equipMask)
		elseif nm == K.speed then
			Cfg.speedOn = not Cfg.speedOn; saveCfg()
			for _, fn in ipairs(renderers) do pcall(fn) end
			toast("walk speed " .. (Cfg.speedOn and "on" or "off"), 1.2)
		elseif nm == K.jump then
			Cfg.jumpOn = not Cfg.jumpOn; saveCfg()
			for _, fn in ipairs(renderers) do pcall(fn) end
			toast("jump boost " .. (Cfg.jumpOn and "on" or "off"), 1.2)
		elseif nm == K.target then
			Gear.pickTarget()
		elseif nm == K.unload then
			unloadAll(true)
		else
			for bkey, bname in pairs(Cfg.binds) do   -- any toggle or button you bound to a key
				if bname == nm and bkey:sub(1, 4) == "btn:" then
					local f = LINKS.btnReg and LINKS.btnReg[bkey]
					if f then pcall(f) end
				elseif bname == nm then
					local r = RegT.reg[bkey]
					Cfg[bkey] = not Cfg[bkey]; saveCfg()
					if r and r.onChange then pcall(r.onChange, Cfg[bkey]) end
					for _, fn in ipairs(renderers) do pcall(fn) end
					toast((r and r.text or bkey) .. (Cfg[bkey] and " on" or " off"), 1.2)
				end
			end
		end
	end))
	core.track(UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == Cfg.keys.lock then Lock.up() end
	end))
end

------------------------------------------------------------------ boot: terms -> console + key -> intro -> spinner -> hub
local function askDevice(onDone)
	local gui = core.gui("DarkeyeDevice", 1000)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = Color3.new(0, 0, 0); bg.BackgroundTransparency = 0.35; bg.Parent = gui
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5); box.Position = UDim2.fromScale(0.5, 0.5); box.Size = UDim2.fromOffset(300, 150)
	box.BackgroundColor3 = Color3.fromRGB(13, 13, 13); box.Parent = gui
	do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = box end
	label(box, { Text = "are you on PC or mobile?", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.fromRGB(235, 235, 235),
		Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 20) })
	local function mk(txt, x)
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(x, 70); b.Size = UDim2.fromOffset(126, 46); b.BackgroundColor3 = Color3.fromRGB(32, 32, 32); b.BorderSizePixel = 0; b.AutoButtonColor = false
		b.Text = txt; b.TextSize = 13; b.Font = Enum.Font.GothamBold; b.TextColor3 = Color3.fromRGB(235, 235, 235); b.Parent = box
		do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = b end
		return b
	end
	local pcBtn, mobBtn = mk("PC", 24), mk("Mobile", 154)
	local function pick(mode)
		core.click()
		DeviceMode = mode
		local firstTime = not Cfg.deviceAsked
		Cfg.deviceAsked = true
		if mode == "PC" then
			Cfg.menuScale = 1.15; Cfg.quickScale = 1
		else
			Cfg.menuScale = 0.85; Cfg.quickScale = 0.7
			if firstTime then Cfg.perfMode = true; Cfg.bgFx = false end   -- phones: start light, you can turn these back on in settings if yours handles it fine
		end
		saveCfg()
		pcall(function() gui:Destroy() end)
		onDone()
	end
	pcBtn.Activated:Connect(function() pick("PC") end)
	mobBtn.Activated:Connect(function() pick("Mobile") end)
end

buildSilentAim()   -- first of everything, before any other feature or script touches the gun module
askDevice(function()
	runSpinner(function() buildHub() end)
end)
print("[DARKEYE] v" .. VERSION .. " ready")
