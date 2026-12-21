-- ArcadeBasketHub v10  (Luau). Menu + game logic for Arcade Basketball.
-- PC: RightShift toggles the menu. Mobile/PC: the round "AB" button toggles it (drag to move).
-- Flags: getgenv().ArcadeHub.Flags.<name>   Listen: getgenv().ArcadeHub:OnChange("<name>", fn)
-- Not run or compiled by the author of this file; see the notes delivered with it.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
local VERSION = "v10"

if env.ArcadeHub and env.ArcadeHub.Unload then
	pcall(env.ArcadeHub.Unload, env.ArcadeHub)
end

local Theme = {
	bg = Color3.fromRGB(11, 12, 20),
	side = Color3.fromRGB(15, 16, 27),
	panel = Color3.fromRGB(20, 22, 36),
	panel2 = Color3.fromRGB(30, 33, 54),
	rowHover = Color3.fromRGB(40, 44, 72),
	tabOn = Color3.fromRGB(34, 37, 62),
	text = Color3.fromRGB(238, 240, 252),
	dim = Color3.fromRGB(136, 141, 170),
	trackOff = Color3.fromRGB(44, 47, 72),
	accent = Color3.fromRGB(140, 100, 255), -- violet
	accent2 = Color3.fromRGB(255, 105, 180), -- pink
	accentText = Color3.fromRGB(176, 150, 255),
	knobOff = Color3.fromRGB(150, 155, 182),
	knobOn = Color3.fromRGB(255, 255, 255),
	stroke = Color3.fromRGB(44, 47, 74),
}

local Hub = {
	Version = VERSION,
	Flags = {},
	Open = true,
	_setters = {},
	_listeners = {},
	_conns = {},
	_tabs = {},
	_cats = {},
	_order = 0,
	_cleanups = {},
	_bounds = {},
	_options = {},
	Unloaded = false,
}

function Hub:OnUnload(fn)
	table.insert(self._cleanups, fn)
end

-- ---------------------------------------------------------------- helpers

local function new(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function pad(l, t, r, b)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, l),
		PaddingTop = UDim.new(0, t),
		PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b),
	})
end

local function accentGradient(parent, rotation)
	return new("UIGradient", {
		Color = ColorSequence.new(Theme.accent, Theme.accent2),
		Rotation = rotation or 0,
		Parent = parent,
	})
end

local function label(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.GothamMedium
	props.TextColor3 = props.TextColor3 or Theme.text
	props.TextSize = props.TextSize or 14
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props)
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

function Hub:Track(conn)
	table.insert(self._conns, conn)
	return conn
end

function Hub:OnChange(flag, fn)
	local list = self._listeners[flag]
	if not list then
		list = {}
		self._listeners[flag] = list
	end
	table.insert(list, fn)
	return fn
end

function Hub:Set(flag, value)
	if self.Flags[flag] == nil then
		return
	end
	self.Flags[flag] = value
	local setter = self._setters[flag]
	if setter then
		setter(value, false)
	end
	for _, fn in ipairs(self._listeners[flag] or {}) do
		task.spawn(fn, value)
	end
end

function Hub:_register(flag, default, setter)
	self.Flags[flag] = default
	self._setters[flag] = setter
	setter(default, true)
end

-- ---------------------------------------------------------------- root gui

local gui = new("ScreenGui", {
	Name = "ArcadeBasketHub",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})

do
	local mounted = false
	if gethui then
		mounted = pcall(function()
			gui.Parent = gethui()
		end)
	end
	if not mounted then
		mounted = pcall(function()
			gui.Parent = CoreGui
		end)
	end
	if not mounted then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

local main = new("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 700, 0, 400),
	BackgroundColor3 = Theme.bg,
	BorderSizePixel = 0,
	Parent = gui,
}, { corner(12), new("UIStroke", { Color = Theme.accent, Thickness = 1.5, Transparency = 0.45 }) })

local uiScale = new("UIScale", { Parent = main })
Hub.Flags.ui_scale = 1

local function updateScale()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local auto = math.clamp(math.min(vp.X / 760, vp.Y / 450), 0.5, 1.15)
	uiScale.Scale = auto * (Hub.Flags.ui_scale or 1)
end

local camConn
local function bindCamera()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	local cam = Workspace.CurrentCamera
	if cam then
		camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	updateScale()
end
Hub:Track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera))
bindCamera()

-- header ------------------------------------------------------------

local header = new("Frame", {
	Name = "Header",
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = Theme.side,
	BorderSizePixel = 0,
	Parent = main,
}, { corner(10) })
-- square off the header's bottom corners
new("Frame", {
	Position = UDim2.new(0, 0, 1, -10),
	Size = UDim2.new(1, 0, 0, 10),
	BackgroundColor3 = Theme.side,
	BorderSizePixel = 0,
	Parent = header,
})

local headerLine = new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Parent = header,
})
accentGradient(headerLine, 0)

local crumb = label({
	Position = UDim2.new(0, 18, 0, 0),
	Size = UDim2.new(1, -70, 1, 0),
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	RichText = true,
	Text = "ARCADE",
	Parent = header,
})

local closeBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.new(0, 30, 0, 30),
	BackgroundColor3 = Theme.tabOn,
	AutoButtonColor = true,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = Theme.text,
	Parent = header,
}, { corner(8) })

-- sidebar -----------------------------------------------------------

local sidebar = new("Frame", {
	Name = "Sidebar",
	Position = UDim2.new(0, 0, 0, 44),
	Size = UDim2.new(0, 150, 1, -44),
	BackgroundColor3 = Theme.side,
	BorderSizePixel = 0,
	Parent = main,
})
new("Frame", { -- hides the sidebar's rounded corner against the header, keeps bottom-left rounded by main
	Size = UDim2.new(1, 0, 0, 0),
	BackgroundTransparency = 1,
	Parent = sidebar,
})

local tabList = new("ScrollingFrame", {
	Size = UDim2.new(1, 0, 1, -52),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 0,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Parent = sidebar,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
	pad(8, 8, 8, 8),
})

local footer = new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundTransparency = 1,
	Parent = sidebar,
})
label({
	Position = UDim2.new(0, 14, 0, 8),
	Size = UDim2.new(1, -20, 0, 20),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	Text = LocalPlayer and LocalPlayer.Name or "player",
	TextTruncate = Enum.TextTruncate.AtEnd,
	Parent = footer,
})
label({
	Position = UDim2.new(0, 14, 0, 27),
	Size = UDim2.new(1, -20, 0, 16),
	TextSize = 11,
	TextColor3 = Theme.dim,
	Text = "arcade basketball  " .. VERSION,
	Parent = footer,
})

-- content area ------------------------------------------------------

local content = new("Frame", {
	Name = "Content",
	Position = UDim2.new(0, 150, 0, 44),
	Size = UDim2.new(1, -150, 1, -44),
	BackgroundTransparency = 1,
	Parent = main,
}, { pad(10, 10, 10, 10) })

-- ---------------------------------------------------------------- tabs / sections

local Section = {}
Section.__index = Section

local function nextOrder(self)
	self._n = self._n + 1
	return self._n
end

function Section:AddLabel(text)
	local l = label({
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 12,
		TextColor3 = Theme.dim,
		TextWrapped = true,
		Text = text,
		LayoutOrder = nextOrder(self),
		Parent = self._frame,
	})
	pad(8, 2, 4, 6).Parent = l
end

function Section:AddToggle(flag, text, default)
	default = default and true or false
	local row = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 38),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.rowHover,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = nextOrder(self),
		Parent = self._frame,
	}, { corner(8) })
	local name = label({
		Size = UDim2.new(1, -66, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		Text = text,
		Parent = row,
	})
	pad(8, 10, 0, 10).Parent = name
	local track = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 46, 0, 26),
		BackgroundColor3 = Theme.trackOff,
		BorderSizePixel = 0,
		Parent = row,
	}, { corner(13) })
	local grad = accentGradient(track, 0)
	grad.Enabled = false
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.new(0, 20, 0, 20),
		BackgroundColor3 = Theme.knobOff,
		BorderSizePixel = 0,
		Parent = track,
	}, { corner(10) })

	Hub:_register(flag, default, function(on, instant)
		local info = TweenInfo.new(instant and 0 or 0.14, Enum.EasingStyle.Quad)
		grad.Enabled = on
		TweenService:Create(track, info, { BackgroundColor3 = on and Color3.new(1, 1, 1) or Theme.trackOff }):Play()
		TweenService:Create(knob, info, {
			Position = on and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and Theme.knobOn or Theme.knobOff,
		}):Play()
	end)

	row.MouseEnter:Connect(function()
		row.BackgroundTransparency = 0.7
	end)
	row.MouseLeave:Connect(function()
		row.BackgroundTransparency = 1
	end)
	row.Activated:Connect(function()
		Hub:Set(flag, not Hub.Flags[flag])
	end)
end

function Section:AddSlider(flag, text, min, max, default, step, suffix)
	step = step or 1
	suffix = suffix or ""
	default = math.clamp(default or min, min, max)
	Hub._bounds[flag] = { min, max }
	local fmt = "%.3f%s"
	if step >= 1 then
		fmt = "%d%s"
	elseif step >= 0.01 then
		fmt = "%.2f%s"
	end

	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 56),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Parent = self._frame,
	}, { new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local top = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = row,
	})
	local name = label({
		Size = UDim2.new(1, -92, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		Text = text,
		Parent = top,
	})
	pad(8, 6, 0, 2).Parent = name
	local valueLabel = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 6),
		Size = UDim2.new(0, 82, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextColor3 = Theme.accentText,
		Parent = top,
	})
	valueLabel.BackgroundTransparency = 0
	valueLabel.BackgroundColor3 = Theme.panel2
	corner(7).Parent = valueLabel

	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = row,
	})
	local track = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.new(1, -16, 0, 8),
		BackgroundColor3 = Theme.trackOff,
		BorderSizePixel = 0,
		Parent = holder,
	}, { corner(4) })
	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	}, { corner(4) })
	accentGradient(fill, 0)
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(0, 18, 0, 18),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	}, { corner(9), new("UIStroke", { Color = Theme.accent, Thickness = 2 }) })
	local hit = new("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		Parent = holder,
	})

	Hub:_register(flag, default, function(v)
		local alpha = (v - min) / (max - min)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		valueLabel.Text = string.format(fmt, v, suffix)
	end)

	local function fromX(x)
		local w = track.AbsoluteSize.X
		if w <= 0 then
			return
		end
		local alpha = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
		local v = min + math.floor((max - min) * alpha / step + 0.5) * step
		Hub:Set(flag, math.clamp(v, min, max))
	end

	local column = self._column
	local dragging = false
	hit.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging = true
			column.ScrollingEnabled = false
			fromX(input.Position.X)
			local ender
			ender = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					column.ScrollingEnabled = true
					ender:Disconnect()
				end
			end)
		end
	end)
	Hub:Track(UserInputService.InputChanged:Connect(function(input)
		if dragging and isMove(input) then
			fromX(input.Position.X)
		end
	end))
end

function Section:AddCycle(flag, text, options, default)
	local index = table.find(options, default) or 1
	Hub._options[flag] = options
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Parent = self._frame,
	})
	local name = label({
		Size = UDim2.new(1, -140, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		Text = text,
		Parent = row,
	})
	pad(8, 11, 0, 11).Parent = name
	local btn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.new(0, 128, 0, 30),
		BackgroundColor3 = Theme.panel2,
		AutoButtonColor = true,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Theme.accentText,
		TextWrapped = true,
		Text = "",
		Parent = row,
	}, { corner(8), new("UIStroke", { Color = Theme.accent, Thickness = 1, Transparency = 0.6 }) })

	Hub:_register(flag, options[index], function(v)
		btn.Text = tostring(v)
	end)

	btn.Activated:Connect(function()
		index = index % #options + 1
		Hub:Set(flag, options[index])
	end)
end

function Section:AddButton(text, callback)
	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Theme.panel2,
		AutoButtonColor = true,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Theme.text,
		TextWrapped = true,
		Text = text,
		LayoutOrder = nextOrder(self),
		Parent = self._frame,
	}, { corner(8), new("UIStroke", { Color = Theme.accent, Thickness = 1, Transparency = 0.55 }) })
	btn.Activated:Connect(function()
		task.spawn(callback)
	end)
end

local Tab = {}
Tab.__index = Tab

function Tab:AddSection(title, side)
	local column = side == "right" and self._right or self._left
	self._secCount = self._secCount + 1
	local frame = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.panel,
		BorderSizePixel = 0,
		LayoutOrder = self._secCount,
		Parent = column,
	}, {
		corner(10),
		new("UIStroke", { Color = Theme.stroke, Thickness = 1 }),
		pad(8, 8, 8, 10),
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	label({
		Size = UDim2.new(1, 0, 0, 22),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Theme.accentText,
		Text = string.upper(title),
		LayoutOrder = 0,
		Parent = frame,
	})
	pad(8, 0, 0, 0).Parent = frame:FindFirstChildWhichIsA("TextLabel")
	return setmetatable({ _frame = frame, _column = column, _n = 0 }, Section)
end

local function makeColumn(parent, position, size)
	return new("ScrollingFrame", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Parent = parent,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

function Hub:_select(tab)
	for _, t in ipairs(self._tabs) do
		local on = t == tab
		t.page.Visible = on
		t.btn.BackgroundTransparency = on and 0 or 1
		t.bar.Visible = on
		t.btn.TextColor3 = on and Theme.text or Theme.dim
	end
	crumb.Text = string.format(
		'<font color="#B096FF">ARCADE</font>  <font color="#888DAA">/  %s</font>',
		string.upper(tab.name)
	)
end

function Hub:AddTab(name, category)
	if not self._cats[category] then
		self._cats[category] = true
		self._order = self._order + 1
		label({
			Size = UDim2.new(1, 0, 0, 24),
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = Theme.dim,
			Text = "  " .. string.upper(category),
			LayoutOrder = self._order,
			Parent = tabList,
		})
	end
	self._order = self._order + 1

	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Theme.tabOn,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Theme.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name,
		LayoutOrder = self._order,
		Parent = tabList,
	}, { corner(8), pad(18, 0, 0, 0) })
	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -12, 0.5, 0),
		Size = UDim2.new(0, 3, 0, 18),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Visible = false,
		Parent = btn,
	}, { corner(2) })
	accentGradient(bar, 90)

	local page = new("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = content,
	})
	local tab = setmetatable({
		name = name,
		btn = btn,
		bar = bar,
		page = page,
		_secCount = 0,
		_left = makeColumn(page, UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -5, 1, 0)),
		_right = makeColumn(page, UDim2.new(0.5, 5, 0, 0), UDim2.new(0.5, -5, 1, 0)),
	}, Tab)
	table.insert(self._tabs, tab)

	btn.Activated:Connect(function()
		self:_select(tab)
	end)
	if #self._tabs == 1 then
		self:_select(tab)
	end
	return tab
end

-- ---------------------------------------------------------------- open / close / drag

function Hub:SetOpen(open)
	self.Open = open and true or false
	main.Visible = self.Open
end

closeBtn.Activated:Connect(function()
	Hub:SetOpen(false)
end)

local function makeDraggable(handle, target, getDivisor, onClick)
	local dragging, moved = false, false
	local dragStart, startPos
	handle.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging, moved = true, false
			dragStart, startPos = input.Position, target.Position
			local ender
			ender = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					ender:Disconnect()
					if onClick and not moved then
						onClick()
					end
				end
			end)
		end
	end)
	Hub:Track(UserInputService.InputChanged:Connect(function(input)
		if dragging and isMove(input) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 6 then
				moved = true
			end
			if moved then
				local d = getDivisor()
				target.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X / d,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y / d
				)
			end
		end
	end))
end

makeDraggable(header, main, function()
	return uiScale.Scale
end, nil)

local floatBtn = new("TextButton", {
	Name = "ToggleButton",
	Position = UDim2.new(0, 16, 0.5, -23),
	Size = UDim2.new(0, 46, 0, 46),
	BackgroundColor3 = Theme.bg,
	AutoButtonColor = false,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextColor3 = Theme.text,
	Text = "AB",
	Parent = gui,
}, { corner(23), new("UIStroke", { Color = Theme.accent, Thickness = 2.5 }) })

makeDraggable(floatBtn, floatBtn, function()
	return 1
end, function()
	Hub:SetOpen(not Hub.Open)
end)

Hub:Track(UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then
		Hub:SetOpen(not Hub.Open)
	end
end))


-- ================================================================ toast + config

local toast = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.new(0, 380, 0, 36),
	BackgroundColor3 = Theme.panel,
	TextColor3 = Theme.text,
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	TextWrapped = true,
	Visible = false,
	ZIndex = 20,
	Parent = gui,
}, { corner(8), new("UIStroke", { Color = Theme.stroke, Thickness = 1 }), pad(10, 4, 10, 4) })

local toastToken = 0
local lastNotify = {}

function Hub:Notify(text, key)
	if key then
		local now = os.clock()
		if lastNotify[key] and now - lastNotify[key] < 10 then
			return
		end
		lastNotify[key] = now
	end
	toastToken = toastToken + 1
	local token = toastToken
	toast.Text = text
	toast.Visible = true
	task.delay(4, function()
		if token == toastToken then
			toast.Visible = false
		end
	end)
end

local HttpService = game:GetService("HttpService")
local CONFIG_FILE = "ArcadeBasketHub.json"

function Hub:SaveConfig()
	if typeof(writefile) ~= "function" then
		return false
	end
	local data = {}
	for k, v in pairs(self.Flags) do
		local t = type(v)
		if t == "boolean" or t == "number" or t == "string" then
			data[k] = v
		end
	end
	if self.PlaySnapshot then -- auto play is on: save your own values, not the preset
		for k, v in pairs(self.PlaySnapshot) do
			data[k] = v
		end
		data.auto_play = false
	end
	local ok = pcall(function()
		writefile(CONFIG_FILE, HttpService:JSONEncode(data))
	end)
	return ok
end

function Hub:LoadConfig()
	if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then
		return false
	end
	local exists = false
	pcall(function()
		exists = isfile(CONFIG_FILE)
	end)
	if not exists then
		return false
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(readfile(CONFIG_FILE))
	end)
	if not ok or type(data) ~= "table" then
		return false
	end
	for k, v in pairs(data) do
		local current = self.Flags[k]
		if k ~= "auto_play" and current ~= nil and type(current) == type(v) then
			if type(v) == "number" then
				local b = self._bounds[k]
				if b then
					v = math.clamp(v, b[1], b[2])
				end
				self:Set(k, v)
			elseif type(v) == "string" then
				local opts = self._options[k]
				if opts and table.find(opts, v) then
					self:Set(k, v)
				end
			else
				self:Set(k, v)
			end
		end
	end
	return true
end

-- ================================================================ tabs

local shootTab = Hub:AddTab("Shooting", "Offense")

local shootMain = shootTab:AddSection("Auto shoot", "left")
shootMain:AddToggle("auto_shoot", "Auto shoot", false)
shootMain:AddCycle("shoot_mode", "Release method", { "Input", "Remote" }, "Input")
shootMain:AddCycle("shoot_key", "PC shoot key", { "Unset", "MouseButton1", "E", "F", "R", "Q", "X", "C", "G", "Z" }, "Unset")
shootMain:AddSlider("shoot_range", "Max hoop distance", 5, 80, 30, 1, " studs") -- uncalibrated
shootMain:AddToggle("shoot_legal", "Legal shots only", true)
shootMain:AddToggle("shoot_clear", "No shot right after a rebound", true)
shootMain:AddCycle("shoot_clear_mode", "Back out until", { "Back away from spot", "Behind 3pt line" }, "Behind 3pt line")
shootMain:AddSlider("shoot_clear_dist", "Back away from rebound spot", 3, 30, 12, 0.5, " studs") -- uncalibrated
shootMain:AddToggle("auto_backout", "Auto back out after a rebound", true)
shootMain:AddToggle("backout_sprint", "Sprint while backing out", false)
shootMain:AddSlider("layup_dist", "Layup spot: hoop within", 2, 20, 9, 0.5, " studs") -- uncalibrated
shootMain:AddSlider("layup_defender", "Layup spot: no defender within", 2, 20, 5, 0.5, " studs") -- uncalibrated
shootMain:AddButton("Copy shot log", function()
	Hub.CopyShotLog()
end)
shootMain:AddSlider("shoot_oob_margin", "Stay inside court by", 0, 6, 1.5, 0.5, " studs") -- uncalibrated
shootMain:AddToggle("shoot_open_only", "Only when open", false)
shootMain:AddSlider("shoot_open_dist", "Open = no defender within", 2, 30, 8, 1, " studs") -- uncalibrated
shootMain:AddSlider("shoot_cooldown", "Cooldown", 0.3, 5, 1.5, 0.1, " s")

local shootTime = shootTab:AddSection("Release timing", "right")
shootTime:AddLabel("Meter runs 0 to 0.98. Slider is uncalibrated: take a few green shots yourself and the hub learns the value.")
shootTime:AddSlider("shoot_target", "Release meter", 0.5, 0.98, 0.95, 0.005, "") -- uncalibrated
shootTime:AddToggle("shoot_learn", "Learn from perfect releases", true)
shootTime:AddToggle("shoot_use_quick_green", "Use quick-shot green when present", true)
shootTime:AddSlider("shoot_jitter", "Random offset +/-", 0, 0.05, 0, 0.005, "")
shootTime:AddSlider("shoot_lead", "Release lead", -60, 60, 0, 1, " ms")

local confSec = shootTab:AddSection("Confuse defenders", "right")
confSec:AddToggle("auto_confuse", "Confuse until open", false)
confSec:AddLabel("While you hold the ball: random spin and jitter movement until nobody is within the distance below, then it shoots with the settings on the left.")
confSec:AddSlider("confuse_open_dist", "Open = no defender within", 2, 30, 8, 1, " studs") -- uncalibrated
confSec:AddToggle("confuse_shoot", "Shoot when open", true)
confSec:AddSlider("confuse_avoid", "Never get closer than", 2, 15, 5, 0.5, " studs") -- uncalibrated
confSec:AddSlider("confuse_spin", "Spin speed", 0, 40, 12, 1, " rad/s")
confSec:AddSlider("confuse_interval", "Direction change every", 0.05, 1, 0.18, 0.01, " s")
confSec:AddToggle("confuse_sprint", "Sprint while confusing", false)
confSec:AddToggle("confuse_rings", "Back out to 2pt / 3pt spots", true)
confSec:AddSlider("confuse_two_dist", "2pt spot hoop distance", 5, 40, 14, 0.5, " studs") -- uncalibrated
confSec:AddSlider("confuse_three_dist", "3pt spot hoop distance", 10, 60, 26, 0.5, " studs") -- uncalibrated
confSec:AddSlider("confuse_three_chance", "Chance to pick 3pt", 0, 100, 40, 5, " %")
confSec:AddSlider("confuse_ring_tol", "Shoot within +/- of spot", 1, 10, 4, 0.5, " studs")
confSec:AddSlider("confuse_ring_every", "Pick a new spot every", 2, 15, 6, 1, " s")
confSec:AddToggle("confuse_use_learned", "Use the learned 3pt line", true)
confSec:AddSlider("confuse_line_margin", "3pt spot: beyond the line by", 0, 8, 1.5, 0.5, " studs")
confSec:AddSlider("confuse_two_gap", "2pt spot: inside the line by", 2, 15, 4, 0.5, " studs")
confSec:AddSlider("confuse_layup_chance", "Chance to drive for a layup", 0, 100, 0, 5, " %")
confSec:AddButton("Show learned 3pt line", function()
	Hub.Line.show()
end)
confSec:AddButton("Reset learned line", function()
	Hub.Line.reset()
end)
confSec:AddSlider("confuse_edge", "Stay this far inside the lines", 1, 15, 6, 0.5, " studs")
confSec:AddSlider("confuse_leash", "Max hoop distance (no lines found)", 15, 80, 40, 1, " studs")
confSec:AddButton("Show my hoop distance", function()
	Hub.HoopDistance()
end)

local moveTab = Hub:AddTab("Movement", "Offense")

local sprintSec = moveTab:AddSection("Auto sprint", "left")
sprintSec:AddToggle("auto_sprint", "Auto sprint", false)
sprintSec:AddCycle("sprint_style", "Sprint remote style", { "Auto", "Bool", "Mobile" }, "Auto")
sprintSec:AddSlider("sprint_start", "Start above stamina", 0.05, 1, 0.3, 0.05, "") -- uncalibrated
sprintSec:AddToggle("sprint_moving", "Only while moving", true)

local dribbleSec = moveTab:AddSection("Auto dribble", "left")
dribbleSec:AddToggle("auto_dribble", "Auto dribble", false)
dribbleSec:AddCycle("dribble_mode", "Mode", { "React", "Constant", "Both" }, "React")
dribbleSec:AddCycle("dribble_combo", "Move", { "V" }, "V")
dribbleSec:AddSlider("dribble_react_range", "React when stealer within", 3, 30, 12, 1, " studs") -- uncalibrated
dribbleSec:AddSlider("dribble_react_cooldown", "React cooldown", 0, 1, 0.15, 0.05, " s")
dribbleSec:AddSlider("dribble_interval", "Constant interval", 0.2, 3, 0.6, 0.05, " s")
dribbleSec:AddSlider("dribble_min_stamina", "Min stamina", 0.11, 1, 0.11, 0.01, "")

local staminaSec = moveTab:AddSection("Stamina", "left")
staminaSec:AddToggle("inf_stamina", "Infinite stamina", false)
staminaSec:AddLabel("Your client script owns Values.Stamina, so this pins it to Values.MaxStamina.")

local speedSec = moveTab:AddSection("CFrame speed", "left")
speedSec:AddToggle("cframe_speed", "CFrame speed", false)
speedSec:AddSlider("cframe_boost", "Extra speed", 0, 60, 8, 1, " studs/s") -- uncalibrated
speedSec:AddToggle("cframe_only_sprint", "Only while sprinting", false)
speedSec:AddToggle("cframe_stay_in", "Never push me out of bounds", true)

local glideSec = moveTab:AddSection("Dribble glide", "left")
glideSec:AddToggle("dribble_glide", "Multiply the dribble glide", false)
glideSec:AddSlider("glide_mult", "Glide multiplier", 1, 4, 1.8, 0.1, "x") -- uncalibrated
glideSec:AddSlider("glide_window", "Glide window after a dribble", 0.1, 1.5, 0.5, 0.05, " s") -- uncalibrated
glideSec:AddSlider("glide_max_speed", "Max extra speed", 20, 200, 100, 5, " studs/s")
glideSec:AddLabel("Adds the extra on top of whatever the game moved you each frame while a dribble move is running.")

local playSec = moveTab:AddSection("Stay in play", "left")
playSec:AddLabel("Applies to every automatic move (guard, chase, back out, confuse): targets are pulled inside the court lines.")
playSec:AddToggle("bounds_use_floor", "Use the floor (TakeBack) as the lines", true)
playSec:AddSlider("motion_edge", "Stay inside the lines by", 0, 10, 3, 0.5, " studs") -- uncalibrated

local ballSec = moveTab:AddSection("Ball hitbox (test)", "left")
ballSec:AddToggle("ball_expand", "Ball hitbox test", false)
ballSec:AddCycle("ball_expand_mode", "Mode", { "Hitbox only", "Resize the ball" }, "Hitbox only")
ballSec:AddToggle("ball_hitbox_outline", "Show the hitbox outline", true)
ballSec:AddSlider("ball_expand_size", "Hitbox size", 1.5, 20, 6, 0.5, " studs")
ballSec:AddLabel("Client-side only. The server handles touches, so expect pickups to stay the same. Hitbox only leaves the ball looking normal.")

local reboundSec = moveTab:AddSection("Auto rebound", "right")
reboundSec:AddToggle("auto_rebound", "Auto rebound", false)
reboundSec:AddSlider("rebound_range", "Ball within", 3, 30, 10, 0.5, " studs") -- uncalibrated
reboundSec:AddSlider("rebound_cooldown", "Cooldown", 0.1, 2, 0.4, 0.05, " s")
reboundSec:AddToggle("rebound_need_flag", "Respect the ball's Reboundable flag", true)
reboundSec:AddToggle("rebound_chase", "Run to loose balls", true)
reboundSec:AddSlider("rebound_chase_range", "Run when ball within", 5, 80, 35, 1, " studs") -- uncalibrated
reboundSec:AddToggle("rebound_sprint", "Sprint while chasing", true)

local tpSec = moveTab:AddSection("Teleport to ball", "right")
tpSec:AddToggle("auto_tp_ball", "Auto teleport to loose ball", false)
tpSec:AddLabel("Moves your character onto the loose ball. The server may snap you back; check it in game.")
tpSec:AddSlider("tp_range", "Only when ball within", 5, 150, 60, 1, " studs") -- uncalibrated
tpSec:AddSlider("tp_min_dist", "Skip when closer than", 1, 15, 4, 0.5, " studs")
tpSec:AddSlider("tp_cooldown", "Cooldown", 0.1, 3, 0.5, 0.05, " s")

local defTab = Hub:AddTab("Defense", "Defense")

local guardSec = defTab:AddSection("Auto guard", "left")
guardSec:AddToggle("auto_guard", "Auto guard", false)
guardSec:AddToggle("guard_follow", "Stick to the ball handler", true)
guardSec:AddToggle("guard_goal_side", "Stay goal side", true)
guardSec:AddToggle("guard_face", "Face the handler", true)
guardSec:AddToggle("guard_sprint", "Sprint to catch up", true)
guardSec:AddSlider("guard_range", "Lock on when handler within", 3, 40, 30, 0.5, " studs")
guardSec:AddSlider("guard_stick_range", "Drop target beyond", 10, 80, 45, 1, " studs")
guardSec:AddToggle("guard_front", "Move to their front when they turn away", true)
guardSec:AddToggle("guard_back_off", "Step back during their dribble moves", true)
guardSec:AddSlider("guard_back_off_dist", "Step back to", 4, 15, 8, 0.5, " studs") -- uncalibrated
guardSec:AddSlider("guard_lead", "Anticipate their movement", 0, 400, 150, 10, " ms")
guardSec:AddSlider("guard_follow_dist", "Follow distance", 1.5, 10, 4, 0.5, " studs") -- uncalibrated

local stealSec = defTab:AddSection("Auto steal", "right")
stealSec:AddToggle("auto_steal", "Auto steal", false)
stealSec:AddToggle("steal_need_dribble", "Only when they dribble", true)
stealSec:AddToggle("steal_face_target", "Face them first", true)
stealSec:AddToggle("steal_respect_cansteal", "Respect my CanSteal flag", true)
stealSec:AddSlider("steal_range", "Ball handler within", 2, 30, 8, 0.5, " studs") -- uncalibrated
stealSec:AddSlider("steal_cooldown", "Cooldown", 0.2, 3, 1, 0.05, " s")
stealSec:AddSlider("steal_delay", "Wait after they start dribbling", 0, 3000, 300, 10, " ms")
stealSec:AddCycle("steal_wait_mode", "Then", { "Fire", "Wait until move ends" }, "Wait until move ends")
stealSec:AddSlider("steal_move_margin", "Extra wait after move ends", 0, 600, 80, 10, " ms")
stealSec:AddButton("Show steal log", function()
	Hub:Notify(Hub.Steal.summary())
end)

local blockSec = defTab:AddSection("Auto block", "left")
blockSec:AddToggle("auto_block", "Auto block", false)
blockSec:AddToggle("block_face_target", "Face the shooter", true)
blockSec:AddToggle("block_dunks", "Also block dunks", true)
blockSec:AddToggle("block_chase", "Chase the ball after a block", true)
blockSec:AddSlider("block_chase_time", "Chase for", 0.5, 5, 2.5, 0.5, " s")
blockSec:AddSlider("block_closeout_range", "Run at the shooter when within", 5, 60, 28, 1, " studs") -- uncalibrated
blockSec:AddSlider("block_range", "Fire Block when within", 3, 30, 12, 0.5, " studs") -- uncalibrated
blockSec:AddSlider("block_window", "Keep trying for", 0.3, 2, 0.9, 0.05, " s")
blockSec:AddSlider("block_burst", "Block presses per shot", 1, 4, 2, 1, "")
blockSec:AddSlider("block_burst_gap", "Gap between presses", 40, 400, 120, 10, " ms")
blockSec:AddToggle("block_on_contest", "Also fire when BlockCanContest turns on", true)
blockSec:AddButton("Copy block log", function()
	Hub.Block.copyLog()
end)
blockSec:AddSlider("block_delay", "Reaction delay", 0, 500, 0, 5, " ms")
blockSec:AddSlider("block_cooldown", "Cooldown", 0.2, 3, 0.8, 0.05, " s")

local reachSec = defTab:AddSection("Reach", "right")
reachSec:AddLabel("Found each player's hitbox: Workspace.<name>_HB, 2.3 x 3.5 x 2.05, welded to the root part. Resizing it on your side is not seen by the server, so reach stays off until the steal log shows the real distance limit.")

local autoTab = Hub:AddTab("Auto", "Utility")

local playSec2 = autoTab:AddSection("Auto play", "left")
playSec2:AddToggle("auto_play", "Auto play (full bot)", false)
playSec2:AddLabel("Turns on shoot, confuse movement, guard, steal, block, rebound, back out, sprint and dribble. Switch it off and your own toggles come back.")
playSec2:AddToggle("play_stamina", "Infinite stamina while playing", true)

local afkSec = autoTab:AddSection("Anti AFK", "left")
afkSec:AddToggle("anti_afk", "Anti AFK", true)

local optSec = autoTab:AddSection("Optimizer", "right")
optSec:AddToggle("optimizer", "Optimizer", false)
optSec:AddCycle("opt_level", "Level", { "Light", "Medium", "Heavy" }, "Heavy")
optSec:AddSlider("opt_fps_cap", "FPS cap (0 = leave)", 0, 240, 0, 10, "")
optSec:AddSlider("opt_fps_restore", "Restore FPS cap to", 30, 240, 60, 10, "")

local visuals = Hub:AddTab("ESP", "Visuals")

local espMain = visuals:AddSection("Players", "left")
espMain:AddToggle("esp_enabled", "Player ESP", false)
espMain:AddToggle("esp_chams", "Highlight", true)
espMain:AddToggle("esp_box", "Box", true)
espMain:AddToggle("esp_names", "Names", true)
espMain:AddToggle("esp_distance", "Distance", true)
espMain:AddToggle("esp_carrier", "Ball carrier tag", true)
espMain:AddToggle("esp_teammates", "Show teammates", false)
espMain:AddToggle("esp_court_only", "Only my court", true)

local espWorld = visuals:AddSection("World", "right")
espWorld:AddToggle("esp_ball", "Ball ESP", false)
espWorld:AddToggle("esp_hoops", "Hoop ESP", false)
espWorld:AddSlider("esp_fill", "Highlight opacity", 0, 1, 0.55, 0.05, "")
espWorld:AddSlider("esp_text_size", "Text size", 12, 30, 18, 1, "")
espWorld:AddSlider("esp_max_distance", "Max distance", 50, 1000, 500, 10, " studs")

local settings = Hub:AddTab("Settings", "Menu")

local menu = settings:AddSection("Menu", "left")
menu:AddLabel("PC: RightShift opens / closes. Mobile: tap the round AB button (drag it to move).")
menu:AddToggle("ui_button", "Show floating button", true)
menu:AddSlider("ui_scale", "Menu scale", 0.6, 1.4, 1, 0.05, "x")
menu:AddButton("Save config", function()
	Hub:Notify(Hub:SaveConfig() and "Config saved." or "Could not save (no writefile).")
end)
menu:AddButton("Load config", function()
	Hub:Notify(Hub:LoadConfig() and "Config loaded." or "No saved config found.")
end)
menu:AddButton("Unload menu", function()
	Hub:Unload()
end)

local tools = settings:AddSection("Tools", "right")
tools:AddToggle("debug_reasons", "Show why actions wait", false)
tools:AddLabel("Copies a report to your clipboard (and prints it): ball, hitbox, hoop and player data. Paste it to me.")
tools:AddButton("Dump ball/hitbox info", function()
	Hub.Dump()
end)

Hub:OnChange("ui_button", function(v)
	floatBtn.Visible = v
end)
Hub:OnChange("ui_scale", updateScale)

-- ================================================================ logic: game access

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local F = Hub.Flags

local Game = {}
Game.Events = ReplicatedStorage:WaitForChild("Events", 10)
if not Game.Events then
	Hub:Notify("ReplicatedStorage.Events not found. Game features are disabled.")
end

function Game.fire(name, ...)
	local ev = Game.Events and Game.Events:FindFirstChild(name)
	if not ev then
		return false
	end
	return (pcall(ev.FireServer, ev, ...))
end

function Game.fireLocal(name, ...)
	local ev = Game.Events and Game.Events:FindFirstChild(name)
	if not ev then
		return false
	end
	return (pcall(ev.Fire, ev, ...))
end

function Game.value(plr, name)
	local folder = plr and plr:FindFirstChild("Values")
	local obj = folder and folder:FindFirstChild(name)
	if obj then
		return obj.Value
	end
	return nil
end

function Game.root(plr)
	local ch = plr and plr.Character
	if not ch then
		return nil
	end
	return ch:FindFirstChild("HumanoidRootPart")
end

function Game.isTeammate(plr)
	if plr == LocalPlayer then
		return true
	end
	return plr == Game.value(LocalPlayer, "Teammate1") or plr == Game.value(LocalPlayer, "Teammate2")
end

-- court = Goal.Parent.Parent, same relation the game's own client uses (Practice_Court check)
function Game.court(plr)
	local goal = Game.value(plr, "Goal")
	if typeof(goal) ~= "Instance" then
		return nil
	end
	local p = goal.Parent
	if not p then
		return nil
	end
	return p.Parent
end

function Game.isOpponent(plr)
	if plr == LocalPlayer or Game.isTeammate(plr) then
		return false
	end
	local myCourt = Game.court(LocalPlayer)
	return myCourt ~= nil and Game.court(plr) == myCourt and Game.root(plr) ~= nil
end

local oppCache, oppCacheAt = {}, 0
function Game.opponents()
	local now = os.clock()
	if now - oppCacheAt < 0.2 then
		return oppCache
	end
	oppCacheAt = now
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if Game.isOpponent(plr) then
			table.insert(list, plr)
		end
	end
	oppCache = list
	return list
end

local gate
local gateTried = false
function Game.isBlocked()
	if not gateTried then
		gateTried = true
		local ok, mod = pcall(function()
			return require(ReplicatedStorage.Utils.GameplayActionGate)
		end)
		if ok and type(mod) == "table" and type(mod.IsBlocked) == "function" then
			gate = mod
		end
	end
	if gate then
		local ok, res = pcall(gate.IsBlocked, LocalPlayer)
		if ok and res then
			return true
		end
	end
	return Game.value(LocalPlayer, "InIntro") == true
end

function Game.inGame()
	return Game.value(LocalPlayer, "Goal") ~= nil
end

function Game.hasBall()
	return Game.value(LocalPlayer, "Basketball") ~= nil
end

function Game.busy()
	return Game.value(LocalPlayer, "Shooting") == true
		or Game.value(LocalPlayer, "Dunking") == true
		or Game.value(LocalPlayer, "WaitingDribble") == true
end

function Game.hoopPosition()
	local goal = Game.value(LocalPlayer, "Goal")
	if typeof(goal) ~= "Instance" then
		return nil
	end
	if goal:IsA("BasePart") then
		return goal.Position
	end
	if goal:IsA("Model") then
		return goal:GetPivot().Position
	end
	local part = goal:FindFirstChildWhichIsA("BasePart", true)
	if part then
		return part.Position
	end
	return nil
end

-- Roblox: Y up, studs. Horizontal distance ignores height (hoop is elevated).
function Game.flatDistance(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Game.facing(rootPart, pos, minDot)
	local d = pos - rootPart.Position
	local flat = Vector3.new(d.X, 0, d.Z)
	if flat.Magnitude < 0.05 then
		return true
	end
	local look = rootPart.CFrame.LookVector
	local lookFlat = Vector3.new(look.X, 0, look.Z)
	if lookFlat.Magnitude < 0.05 then
		return true
	end
	return lookFlat.Unit:Dot(flat.Unit) >= minDot
end

function Game.defenderWithin(dist)
	local me = Game.root(LocalPlayer)
	if not me then
		return false
	end
	for _, opp in ipairs(Game.opponents()) do
		local r = Game.root(opp)
		if r and (r.Position - me.Position).Magnitude <= dist then
			return true
		end
	end
	return false
end


function Game.why(reason)
	if F.debug_reasons then
		Hub:Notify("Waiting: " .. reason, "why_" .. reason)
	end
end

-- Values flags that mean the player is mid-action (names from the Values folder; meaning assumed)
Game.BUSY_STATES = {
	"Passing", "Pumpfaking", "Rebounding", "Screening", "PickingUp",
	"ReceivingLob", "EuroStepping", "Hopping", "PushingBack", "Stealing", "Blocking",
}

function Game.ballHolder(ball)
	for _, plr in ipairs(Players:GetPlayers()) do
		if Game.value(plr, "Basketball") == ball then
			return plr
		end
	end
	return nil
end

-- ball of my court (Workspace.Courts.<court>.Basketball), else Workspace.Basketballs, else any held ball
function Game.findBall()
	local court = Game.court(LocalPlayer)
	if court then
		local b = court:FindFirstChild("Basketball")
		if b then
			return b
		end
	end
	local folder = Workspace:FindFirstChild("Basketballs")
	if folder then
		local b = folder:FindFirstChild("Basketball")
		if b then
			return b
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		local held = Game.value(plr, "Basketball")
		if typeof(held) == "Instance" and held.Parent then
			return held
		end
	end
	return nil
end

-- Court bounds from the border parts (collision groups seen in the dump). Returns nil when none found.
local boundsCache = setmetatable({}, { __mode = "k" })
local BORDER_GROUPS = { CourtBorders = true, PracticeCourtBorders = true, TradeHub1v1Borders = true }

function Game.courtBounds(court)
	local entry = boundsCache[court]
	if entry and entry.floor == F.bounds_use_floor and (entry.value or os.clock() - entry.at < 15) then
		return entry.value or nil
	end
	local minX, maxX, minZ, maxZ
	for _, d in ipairs(court:GetDescendants()) do
		if d:IsA("BasePart") and BORDER_GROUPS[d.CollisionGroup] then
			local p = d.Position
			if not minX then
				minX, maxX, minZ, maxZ = p.X, p.X, p.Z, p.Z
			else
				minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
				minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
			end
		end
	end
	local value = false
	if minX and maxX - minX > 10 and maxZ - minZ > 10 then
		value = { minX = minX, maxX = maxX, minZ = minZ, maxZ = maxZ }
	end
	if value and F.bounds_use_floor then
		-- the court's TakeBack part is the floor (dump: 85 x 59.6, inside the border walls); use its footprint as the lines
		local tb = court:FindFirstChild("TakeBack")
		if tb and tb:IsA("BasePart") then
			local cf, s = tb.CFrame, tb.Size
			local hx = (math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z) / 2
			local hz = (math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z) / 2
			local f = { minX = cf.X - hx, maxX = cf.X + hx, minZ = cf.Z - hz, maxZ = cf.Z + hz, floor = true }
			if f.minX >= value.minX - 1 and f.maxX <= value.maxX + 1 and f.minZ >= value.minZ - 1 and f.maxZ <= value.maxZ + 1 then
				value = f
			end
		end
	end
	boundsCache[court] = { value = value, at = os.clock(), floor = F.bounds_use_floor }
	return value or nil
end

function Game.clampToCourt(pos, margin)
	local court = Game.court(LocalPlayer)
	local b = court and Game.courtBounds(court)
	if not b then
		return pos
	end
	return Vector3.new(
		math.clamp(pos.X, b.minX + margin, b.maxX - margin),
		pos.Y,
		math.clamp(pos.Z, b.minZ + margin, b.maxZ - margin)
	)
end

function Game.inBounds(margin)
	local court = Game.court(LocalPlayer)
	local me = Game.root(LocalPlayer)
	if not court or not me then
		return true
	end
	local b = Game.courtBounds(court)
	if not b then
		return true
	end
	local p = me.Position
	return p.X >= b.minX + margin and p.X <= b.maxX - margin and p.Z >= b.minZ + margin and p.Z <= b.maxZ - margin
end

-- ================================================================ scheduler

local Sched = { jobs = {} }

function Sched.add(name, interval, fn)
	Sched.jobs[name] = { interval = interval, acc = 0, fn = fn, lastWarn = 0 }
end

Hub:Track(RunService.Heartbeat:Connect(function(dt)
	for name, job in pairs(Sched.jobs) do
		job.acc = job.acc + dt
		if job.acc >= job.interval then
			job.acc = 0
			local ok, err = pcall(job.fn)
			if not ok and os.clock() - job.lastWarn > 5 then
				job.lastWarn = os.clock()
				warn("[ArcadeBasketHub] job '" .. name .. "' error: " .. tostring(err))
			end
		end
	end
end))

-- ================================================================ remote observer (shot release learning)

local Learn = { lastRelease = nil, lastReleaseAt = 0, hooked = false }
Hub.Learn = Learn

do
	local ShootRemote = Game.Events and Game.Events:FindFirstChild("Shoot")
	if ShootRemote and typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
		local old
		local function handler(self, ...)
			if not Hub.Unloaded and getnamecallmethod() == "FireServer" and rawequal(self, ShootRemote) then
				local a1, a2 = ...
				if a1 == false and type(a2) == "number" then
					Learn.lastRelease = a2 * -1
					Learn.lastReleaseAt = os.clock()
				end
			end
			return old(self, ...)
		end
		local wrapped = handler
		if typeof(newcclosure) == "function" then
			wrapped = newcclosure(handler)
		end
		local ok = pcall(function()
			old = hookmetamethod(game, "__namecall", wrapped)
		end)
		Learn.hooked = ok and old ~= nil
	end
end

-- ================================================================ sprint

local Sprint = { last = 0 }

local function sprintStyle()
	if F.sprint_style == "Bool" then
		return "bool"
	end
	if F.sprint_style == "Mobile" then
		return "mobile"
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "mobile"
	end
	return "bool"
end

function Sprint.start()
	local now = os.clock()
	if now - Sprint.last < 0.6 then
		return
	end
	Sprint.last = now
	if sprintStyle() == "mobile" then
		Game.fire("Sprint", "Mobile")
	else
		Game.fire("Sprint", true)
	end
end

Sched.add("sprint", 0.15, function()
	if not F.auto_sprint then
		return
	end
	if not Game.inGame() or Game.isBlocked() or Game.value(LocalPlayer, "Sprinting") == true then
		return
	end
	local stamina = Game.value(LocalPlayer, "Stamina")
	if type(stamina) ~= "number" or stamina < F.sprint_start then
		return
	end
	if F.sprint_moving then
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not hum or hum.MoveDirection.Magnitude < 0.1 then
			return
		end
	end
	Sprint.start()
end)

-- ================================================================ motion (follow / chase / wander / face)

-- Design constants (not game values):
local FOLLOW_SPRINT_GAP = 9 -- studs behind the wanted spot before we start sprinting
local FOLLOW_SPRINT_MIN_STAMINA = 0.2
local CHASE_LEAD_SECONDS = 0.25 -- aim this far ahead of a moving ball

local Motion = {
	follow = nil, -- Player to stick to
	chase = nil, -- BasePart to run to
	goPos = nil, -- Vector3 to walk to (back out)
	closePos = nil, -- Vector3 to run to now (block close-out), beats follow
	frontMode = false, -- guard: stand in front of a handler who turned away from the hoop
	followLead = 0, -- seconds of target velocity to aim ahead
	wander = nil, -- { interval, spin, steer, sprint } random movement + spin (confuse mode)
	wanderState = { nextAt = 0, dir = Vector3.new(1, 0, 0), spinDir = 1, last = nil },
	followDist = 4,
	goalSide = true,
	faceFollow = true,
	sprintGap = true,
	faceTarget = nil,
	faceUntil = 0,
	savedAutoRotate = nil,
}
local MOTION_BIND = "ABH_Motion"

local function targetPosition(target)
	if typeof(target) ~= "Instance" then
		return nil
	end
	if target:IsA("Player") then
		local r = Game.root(target)
		return r and r.Position or nil
	end
	if target:IsA("BasePart") then
		return target.Position
	end
	return nil
end

function Motion.faceNow(target, seconds)
	local me = Game.root(LocalPlayer)
	local pos = targetPosition(target)
	if not me or not pos then
		return
	end
	local look = Vector3.new(pos.X, me.Position.Y, pos.Z)
	if (look - me.Position).Magnitude > 0.1 then
		me.CFrame = CFrame.lookAt(me.Position, look)
	end
	Motion.faceTarget = target
	Motion.faceUntil = os.clock() + seconds
end

function Motion.release()
	if Motion.savedAutoRotate == nil then
		return
	end
	local ch = LocalPlayer.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.AutoRotate = Motion.savedAutoRotate
	end
	Motion.savedAutoRotate = nil
end

local function sprintIfAble()
	if Game.value(LocalPlayer, "Sprinting") ~= true then
		local stamina = Game.value(LocalPlayer, "Stamina")
		if type(stamina) == "number" and stamina >= FOLLOW_SPRINT_MIN_STAMINA then
			Sprint.start()
		end
	end
end

function Motion.step()
	local faceActive = Motion.faceTarget ~= nil and os.clock() < Motion.faceUntil
	if not faceActive then
		Motion.faceTarget = nil
	end
	if Motion.follow == nil and Motion.closePos == nil and Motion.chase == nil and Motion.goPos == nil and Motion.wander == nil and not faceActive then
		Motion.release()
		return
	end
	local ch = LocalPlayer.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local me = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hum or not me or hum.Health <= 0 then
		Motion.release()
		return
	end

	-- wander: random direction changes + continuous spin (confuse mode)
	local w = Motion.wander
	if w then
		local st = Motion.wanderState
		local now = os.clock()
		if now >= st.nextAt then
			st.nextAt = now + w.interval * (0.5 + math.random())
			local a = math.random() * math.pi * 2
			st.dir = Vector3.new(math.cos(a), 0, math.sin(a))
			st.spinDir = math.random() < 0.5 and -1 or 1
		end
		local dir = st.dir
		if w.steer then
			local sd = Vector3.new(w.steer.X - me.Position.X, 0, w.steer.Z - me.Position.Z)
			if sd.Magnitude > 0.5 then
				if w.strong then
					dir = sd.Unit
				else
					dir = (sd.Unit * 0.7 + st.dir * 0.5).Unit
				end
			end
		end
		if not Game.inBounds(F.motion_edge) then
			local court = Game.court(LocalPlayer)
			local b = court and Game.courtBounds(court)
			if b then
				local ed = Vector3.new((b.minX + b.maxX) / 2 - me.Position.X, 0, (b.minZ + b.maxZ) / 2 - me.Position.Z)
				if ed.Magnitude > 0.5 then
					dir = ed.Unit
				end
			end
		end
		hum:Move(dir, false)
		if w.sprint then
			sprintIfAble()
		end
		if Motion.savedAutoRotate == nil then
			Motion.savedAutoRotate = hum.AutoRotate
		end
		hum.AutoRotate = false
		local dt = st.last and math.min(now - st.last, 0.1) or 0
		st.last = now
		if w.spin > 0 and dt > 0 then
			me.CFrame = me.CFrame * CFrame.Angles(0, st.spinDir * w.spin * dt, 0)
		end
		return
	end
	Motion.wanderState.last = nil

	local moveTo, stopAt, faceTo = nil, 0.6, nil
	local followPos = nil
	local fr = nil
	if Motion.closePos == nil and Motion.follow then
		fr = Game.root(Motion.follow)
	end
	if fr then
		local v = fr.AssemblyLinearVelocity
		followPos = fr.Position + Vector3.new(v.X, 0, v.Z) * Motion.followLead
	end
	if Motion.closePos then
		moveTo = Motion.closePos
		stopAt = 0.8
	elseif followPos then
		local desired = followPos
		local hoop = Game.hoopPosition()
		local away
		if Motion.goalSide and hoop then
			away = Vector3.new(hoop.X - followPos.X, 0, hoop.Z - followPos.Z)
		else
			away = Vector3.new(me.Position.X - followPos.X, 0, me.Position.Z - followPos.Z)
		end
		if Motion.frontMode and hoop then
			local lk = fr.CFrame.LookVector
			local flat = Vector3.new(lk.X, 0, lk.Z)
			local toHoop = Vector3.new(hoop.X - fr.Position.X, 0, hoop.Z - fr.Position.Z)
			if flat.Magnitude > 0.1 and toHoop.Magnitude > 0.1 and flat.Unit:Dot(toHoop.Unit) < 0.3 then
				away = flat
			end
		end
		if away.Magnitude > 0.5 then
			desired = followPos + away.Unit * Motion.followDist
		end
		moveTo = desired
		if Motion.faceFollow then
			faceTo = fr.Position
		end
	elseif Motion.chase and Motion.chase.Parent then
		local v = Motion.chase.AssemblyLinearVelocity
		moveTo = Motion.chase.Position + Vector3.new(v.X, 0, v.Z) * CHASE_LEAD_SECONDS
		stopAt = 1.5
	elseif Motion.goPos then
		moveTo = Motion.goPos
		stopAt = 1
	end

	if moveTo then
		moveTo = Game.clampToCourt(moveTo, F.motion_edge)
		local delta = Vector3.new(moveTo.X - me.Position.X, 0, moveTo.Z - me.Position.Z)
		local gap = delta.Magnitude
		if gap > stopAt then
			hum:Move(delta.Unit * math.clamp(gap / 3, 0.35, 1), false)
		else
			hum:Move(Vector3.zero, false)
		end
		if Motion.sprintGap and gap > FOLLOW_SPRINT_GAP then
			sprintIfAble()
		end
	end

	if faceActive then
		faceTo = targetPosition(Motion.faceTarget) or faceTo
	end
	if faceTo then
		if Motion.savedAutoRotate == nil then
			Motion.savedAutoRotate = hum.AutoRotate
		end
		hum.AutoRotate = false
		local look = Vector3.new(faceTo.X, me.Position.Y, faceTo.Z)
		if (look - me.Position).Magnitude > 0.1 then
			me.CFrame = CFrame.lookAt(me.Position, look)
		end
	else
		Motion.release()
	end
end

do
	local lastWarn = 0
	RunService:BindToRenderStep(MOTION_BIND, Enum.RenderPriority.Character.Value + 1, function()
		local ok, err = pcall(Motion.step)
		if not ok and os.clock() - lastWarn > 5 then
			lastWarn = os.clock()
			warn("[ArcadeBasketHub] motion error: " .. tostring(err))
		end
	end)
end

Hub:OnUnload(function()
	pcall(function()
		RunService:UnbindFromRenderStep(MOTION_BIND)
	end)
	Motion.follow = nil
	Motion.chase = nil
	Motion.goPos = nil
	Motion.closePos = nil
	Motion.wander = nil
	Motion.release()
end)

-- ================================================================ shoot

local METER_MAX = 0.98 -- client meter tween goal
local METER_BASE_SECONDS = 0.35 -- client meter rise time at speed 1
local METER_HOLD_SECONDS = 0.45 -- client holds the top this long, then the meter falls

local Shoot = { busy = false, lastEnd = 0, learned = {}, predicted = nil }
Hub.Shoot = Shoot

local function meterAt(t, T)
	local a = math.clamp(t / T, 0, 1)
	return METER_MAX * a * a -- Quad, In
end

local function timeFor(v, T)
	return T * math.sqrt(math.clamp(v / METER_MAX, 0, 1))
end

function Shoot.meterParams()
	local speed, green = 1, nil
	if LocalPlayer:GetAttribute("QuickShotLane") ~= nil then
		speed = math.clamp(tonumber(LocalPlayer:GetAttribute("QuickShotSpeed")) or 1, 1, 3)
		green = tonumber(LocalPlayer:GetAttribute("QuickShotGreen"))
	end
	return METER_BASE_SECONDS / speed, green
end

function Shoot.chooseTarget(green)
	local target
	if green and F.shoot_use_quick_green then
		target = green
	elseif F.shoot_learn and #Shoot.learned > 0 then
		local sum = 0
		for _, v in ipairs(Shoot.learned) do
			sum = sum + v
		end
		target = sum / #Shoot.learned
	else
		target = F.shoot_target
	end
	if F.shoot_jitter > 0 then
		target = target + (math.random() * 2 - 1) * F.shoot_jitter
	end
	return math.clamp(target, 0.02, METER_MAX)
end

-- input paths ----------------------------------------------------

local VIM
pcall(function()
	VIM = game:GetService("VirtualInputManager")
end)

local Input = {}

function Input.fireSignal(sig)
	if typeof(firesignal) == "function" then
		if pcall(firesignal, sig) then
			return true
		end
	end
	if typeof(getconnections) == "function" then
		local ok, conns = pcall(getconnections, sig)
		if ok and conns then
			local n = 0
			for _, c in ipairs(conns) do
				if pcall(function()
					c:Fire()
				end) then
					n = n + 1
				end
			end
			return n > 0
		end
	end
	return false
end

function Input.mobileShootButton()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	local mob = pg and pg:FindFirstChild("Mobile")
	local off = mob and mob:FindFirstChild("Offense")
	local btn = off and off:FindFirstChild("Shoot")
	if not btn then
		return nil
	end
	if typeof(getconnections) == "function" then
		local ok, conns = pcall(getconnections, btn.MouseButton1Down)
		if ok and conns and #conns == 0 then
			return nil
		end
	end
	return btn
end

-- returns "mobile", "key" or nil
function Input.path()
	if Input.mobileShootButton() then
		return "mobile"
	end
	if F.shoot_key ~= "Unset" and VIM then
		return "key"
	end
	return nil
end

function Input.press(path, down)
	if path == "mobile" then
		local btn = Input.mobileShootButton()
		if not btn then
			return false
		end
		return Input.fireSignal(down and btn.MouseButton1Down or btn.MouseButton1Up)
	end
	if path == "key" and VIM then
		if F.shoot_key == "MouseButton1" then
			local pos = UserInputService:GetMouseLocation()
			return (pcall(function()
				VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, down, game, 0)
			end))
		end
		local code = Enum.KeyCode[F.shoot_key]
		if not code then
			return false
		end
		return (pcall(function()
			VIM:SendKeyEvent(down, code, false, game)
		end))
	end
	return false
end

-- "Legal shots only": my reading of "avoid illegal shots". Skips shots while another action is running
-- and while standing outside the court borders. Names come from the Values folder; meanings are assumed.
-- Rebound rule: after you grab a rebound you must walk away from that spot before a shot is allowed.
-- Possession counts as a rebound when Values.Rebounding turned on, or auto rebound fired, in the 2 s before you got the ball.
Shoot.clearFrom = nil
Shoot.lastShotAt = -100
Shoot.clearAt = 0
local flagAt = { Rebounding = -100, PickingUp = -100, Stealing = -100 }

task.spawn(function()
	local values = LocalPlayer:WaitForChild("Values", 20)
	if not values or Hub.Unloaded then
		return
	end
	for name in pairs(flagAt) do
		local obj = values:WaitForChild(name, 10)
		if obj then
			Hub:Track(obj:GetPropertyChangedSignal("Value"):Connect(function()
				if obj.Value == true then
					flagAt[name] = os.clock()
				end
			end))
		end
	end
	local shooting = values:WaitForChild("Shooting", 10)
	if shooting then
		Hub:Track(shooting:GetPropertyChangedSignal("Value"):Connect(function()
			if shooting.Value == true then
				Shoot.lastShotAt = os.clock()
			end
		end))
	end
	local ball = values:WaitForChild("Basketball", 10)
	if ball then
		Hub:Track(ball:GetPropertyChangedSignal("Value"):Connect(function()
			if ball.Value == nil then
				Shoot.clearFrom = nil
				return
			end
			local held, now = ball.Value, os.clock()
			local own = now - Shoot.lastShotAt < 8
			local passed, reboundable = false, false
			if typeof(held) == "Instance" then
				if held:GetAttribute("ShooterName") == LocalPlayer.Name then
					own = true
				end
				local bp = held:FindFirstChild("BeingPassed")
				passed = bp ~= nil and bp:IsA("BoolValue") and bp.Value == true
				local rb = held:FindFirstChild("Reboundable")
				reboundable = rb ~= nil and rb:IsA("BoolValue") and rb.Value == true
			end
			local auto = Hub.BallBot and Hub.BallBot.lastRebound or 0
			local recent = now - math.max(flagAt.Rebounding, flagAt.PickingUp, auto) < 2.5
			local stole = now - flagAt.Stealing < 1.5
			if own then
				Game.why("own rebound: no back out needed")
			elseif stole or passed then
				Game.why("steal or pass: no back out needed")
			elseif recent or reboundable then
				local me = Game.root(LocalPlayer)
				Shoot.clearFrom = me and me.Position or nil
				Shoot.clearAt = now
				Game.why("rebound: back out before shooting")
			end
		end))
	end
end)

-- near the hoop with nobody on me: a layup, so no back-out needed
function Shoot.layupSpot()
	local me, hoop = Game.root(LocalPlayer), Game.hoopPosition()
	if not me or not hoop then
		return false
	end
	if Game.flatDistance(me.Position, hoop) > F.layup_dist then
		return false
	end
	return not Game.defenderWithin(F.layup_defender)
end

local CLEAR_TIMEOUT = 10 -- design cap: the back-out requirement lapses after this many seconds

-- true once I am far enough back after a rebound
function Shoot.cleared(me)
	if not me or not Shoot.clearFrom or os.clock() - Shoot.clearAt > CLEAR_TIMEOUT then
		return true
	end
	if F.shoot_clear_mode == "Behind 3pt line" then
		local line = Hub.Line and Hub.Line.estimate()
		local hoop = Game.hoopPosition()
		if line and hoop then
			return Game.flatDistance(me.Position, hoop) >= line + 0.5
		end
	end
	return Game.flatDistance(me.Position, Shoot.clearFrom) >= F.shoot_clear_dist
end

function Shoot.legal()
	if F.shoot_clear and Shoot.clearFrom and not Shoot.layupSpot() then
		local me = Game.root(LocalPlayer)
		if not Shoot.cleared(me) then
			Game.why("shot blocked: back out before shooting")
			return false
		end
		Shoot.clearFrom = nil
	end
	if not F.shoot_legal then
		return true
	end
	for _, name in ipairs(Game.BUSY_STATES) do
		if Game.value(LocalPlayer, name) == true then
			Game.why("shot blocked: " .. name)
			return false
		end
	end
	if not Game.inBounds(F.shoot_oob_margin) then
		Game.why("shot blocked: out of bounds")
		return false
	end
	return true
end

function Shoot.canStart()
	if not F.auto_shoot or Shoot.busy then
		return false
	end
	if os.clock() - Shoot.lastEnd < F.shoot_cooldown then
		return false
	end
	if not Game.inGame() or not Game.hasBall() or Game.busy() or Game.isBlocked() then
		return false
	end
	if Game.value(LocalPlayer, "CanShoot") == false then
		return false
	end
	local me = Game.root(LocalPlayer)
	local hoop = Game.hoopPosition()
	if not me or not hoop then
		return false
	end
	if Game.flatDistance(me.Position, hoop) > F.shoot_range then
		return false
	end
	if not Shoot.legal() then
		return false
	end
	if F.shoot_open_only and Game.defenderWithin(F.shoot_open_dist) then
		return false
	end
	return true
end

Shoot.log = {}

function Shoot.logStart()
	local me, hoop = Game.root(LocalPlayer), Game.hoopPosition()
	local line = Hub.Line and Hub.Line.estimate()
	local flags = {}
	for _, name in ipairs(Game.BUSY_STATES) do
		if Game.value(LocalPlayer, name) == true then
			table.insert(flags, name)
		end
	end
	local nearest = math.huge
	if me then
		for _, opp in ipairs(Game.opponents()) do
			local r = Game.root(opp)
			if r then
				nearest = math.min(nearest, (r.Position - me.Position).Magnitude)
			end
		end
	end
	table.insert(Shoot.log, string.format(
		"t=%.1f hoopDist=%s line=%s inBounds(0)=%s inBounds(margin)=%s needBackOut=%s secSinceRebound=%.1f busy=[%s] CanShoot=%s nearestDefender=%s",
		os.clock(),
		(me and hoop) and string.format("%.1f", Game.flatDistance(me.Position, hoop)) or "n/a",
		line and string.format("%.1f", line) or "n/a",
		tostring(Game.inBounds(0)),
		tostring(Game.inBounds(F.shoot_oob_margin)),
		tostring(Shoot.clearFrom ~= nil),
		os.clock() - Shoot.clearAt,
		table.concat(flags, ","),
		tostring(Game.value(LocalPlayer, "CanShoot")),
		nearest < math.huge and string.format("%.1f", nearest) or "n/a"
	))
	while #Shoot.log > 30 do
		table.remove(Shoot.log, 1)
	end
end

function Hub.CopyShotLog()
	local text = #Shoot.log > 0 and table.concat(Shoot.log, "\n") or "(no shots yet)"
	if typeof(setclipboard) == "function" then
		pcall(setclipboard, text)
	end
	print("[ArcadeBasketHub] shot log:\n" .. text)
	Hub:Notify("Shot log copied (" .. #Shoot.log .. " shots).")
end

function Shoot.run()
	Shoot.busy = true
	pcall(Shoot.logStart)
	local T, green = Shoot.meterParams()
	local target = Shoot.chooseTarget(green)
	local releaseAt = math.max(timeFor(target, T) + F.shoot_lead / 1000, 0)

	local path = nil
	if F.shoot_mode == "Input" then
		path = Input.path()
		if not path then
			Hub:Notify("Auto shoot: no shoot button or key found, using Remote mode. Set PC shoot key to use Input.", "shoot_noinput")
		end
	end
	local useInput = path ~= nil

	local started
	if useInput then
		started = Input.press(path, true)
	else
		started = Game.fire("Shoot", true, 100, nil, false, nil, nil)
	end

	if started then
		local t0 = os.clock()
		local elapsed = 0
		while not Hub.Unloaded do
			local dt = RunService.Heartbeat:Wait()
			elapsed = os.clock() - t0
			if elapsed + dt * 0.5 >= releaseAt or elapsed > METER_HOLD_SECONDS then
				break
			end
		end
		local value = useInput and meterAt(math.min(elapsed, T), T) or target
		Shoot.predicted = value
		if useInput then
			Input.press(path, false)
		else
			Game.fire("Shoot", false, -math.clamp(value, 0, 1), true)
		end
		if not Learn.hooked then
			Learn.lastRelease = value
			Learn.lastReleaseAt = os.clock()
		end
	end
	Shoot.lastEnd = os.clock()
	Shoot.busy = false
end

Sched.add("shoot", 0.03, function()
	if Shoot.canStart() then
		task.spawn(Shoot.run)
	end
end)

do
	local perfect = Game.Events and Game.Events:FindFirstChild("PerfectMeter")
	if perfect then
		Hub:Track(perfect.OnClientEvent:Connect(function()
			if Learn.lastRelease and os.clock() - Learn.lastReleaseAt < 2 then
				table.insert(Shoot.learned, Learn.lastRelease)
				while #Shoot.learned > 10 do
					table.remove(Shoot.learned, 1)
				end
				Hub:Notify(string.format("Perfect release saved: meter %.3f (%d stored)", Learn.lastRelease, #Shoot.learned))
				Learn.lastRelease = nil
			end
		end))
	end
end

-- ================================================================ confuse (random spin / jitter, stays in play, backs out to 2pt / 3pt spots)

-- ================================================================ learned 3pt line (from the game's own ShotType ball attribute)

local Line = { min3 = nil, max2 = nil }
Hub.Line = Line

-- distance of the 3pt line: halfway between the nearest 3Point shot and the farthest 2Point shot seen
function Line.estimate()
	if Line.min3 and Line.max2 then
		return (Line.min3 + Line.max2) / 2
	end
	if Line.min3 then
		return Line.min3 - 1
	end
	if Line.max2 then
		return Line.max2 + 1
	end
	return nil
end

function Line.show()
	local est = Line.estimate()
	if est then
		Hub:Notify(string.format(
			"3pt line about %.1f studs (nearest 3Point %s, farthest 2Point %s)",
			est,
			Line.min3 and string.format("%.1f", Line.min3) or "n/a",
			Line.max2 and string.format("%.1f", Line.max2) or "n/a"
		))
	else
		Hub:Notify("No shots seen yet. Shots on your court teach the line.")
	end
end

function Line.reset()
	Line.min3, Line.max2 = nil, nil
	Hub:Notify("Learned 3pt line cleared.")
end

local function recordShot(ball)
	local st = ball:GetAttribute("ShotType")
	local who = ball:GetAttribute("ShooterName")
	if type(st) ~= "string" or type(who) ~= "string" then
		return
	end
	local shooter = Players:FindFirstChild(who)
	local hoop = Game.hoopPosition()
	local r = shooter and Game.root(shooter)
	if not r or not hoop or Game.court(shooter) ~= Game.court(LocalPlayer) then
		return
	end
	local d = Game.flatDistance(r.Position, hoop)
	local before = Line.estimate()
	if st == "3Point" then
		Line.min3 = math.min(Line.min3 or d, d)
	elseif st == "2Point" then
		Line.max2 = math.max(Line.max2 or d, d)
	else
		return
	end
	local after = Line.estimate()
	if after and (not before or math.abs(after - before) >= 0.5) then
		Hub:Notify(string.format("3pt line estimate: %.1f studs", after), "line_est")
	end
end

do
	local conn, watched
	Sched.add("lineWatch", 0.5, function()
		local ball = Game.findBall()
		if ball == watched then
			return
		end
		if conn then
			conn:Disconnect()
			conn = nil
		end
		watched = ball
		if ball then
			conn = ball:GetAttributeChangedSignal("ShotType"):Connect(function()
				pcall(recordShot, ball)
			end)
		end
	end)
	Hub:OnUnload(function()
		if conn then
			conn:Disconnect()
		end
	end)
end

local Confuse = { active = false, ringR = nil, ringUntil = 0 }

function Hub.HoopDistance()
	local me, hoop = Game.root(LocalPlayer), Game.hoopPosition()
	if me and hoop then
		Hub:Notify(string.format("Hoop distance: %.1f studs", Game.flatDistance(me.Position, hoop)))
	else
		Hub:Notify("No hoop found (join a court first).")
	end
end
Hub.Confuse = Confuse

function Confuse.set(on, steer, strong, flee)
	if on then
		Motion.wander = {
			interval = F.confuse_interval,
			spin = F.confuse_spin,
			steer = steer,
			strong = strong,
			sprint = F.confuse_sprint or flee == true,
		}
	else
		Motion.wander = nil
	end
	Confuse.active = on
end

-- pick the distance of the next shooting spot: sometimes a 2pt spot, sometimes a 3pt spot
function Confuse.pickRing()
	local now = os.clock()
	if Confuse.ringR and now < Confuse.ringUntil then
		return Confuse.ringR
	end
	local line = F.confuse_use_learned and Hub.Line.estimate() or nil
	local three = line and (line + F.confuse_line_margin) or F.confuse_three_dist
	local two = line and math.max(line - F.confuse_two_gap, F.layup_dist + 2) or F.confuse_two_dist
	if math.random() * 100 < F.confuse_layup_chance then
		Confuse.ringR = math.max(F.layup_dist * 0.6, 2)
	elseif math.random() * 100 < F.confuse_three_chance then
		Confuse.ringR = three
	else
		Confuse.ringR = two
	end
	Confuse.ringUntil = now + F.confuse_ring_every
	return Confuse.ringR
end

-- spot-up search: best place on the chosen ring = far from every defender, with a clear path to it ----------

local function pointSegDist(p, a, b)
	local abx, abz = b.X - a.X, b.Z - a.Z
	local len2 = abx * abx + abz * abz
	if len2 < 1e-6 then
		return Game.flatDistance(p, a)
	end
	local t = math.clamp(((p.X - a.X) * abx + (p.Z - a.Z) * abz) / len2, 0, 1)
	return Game.flatDistance(p, Vector3.new(a.X + abx * t, 0, a.Z + abz * t))
end

local function defenderRoots()
	local out = {}
	for _, opp in ipairs(Game.opponents()) do
		local r = Game.root(opp)
		if r then
			table.insert(out, r)
		end
	end
	return out
end

function Confuse.findSpot(me, hoop, ring, defs)
	local best, bestScore = nil, -math.huge
	for i = 0, 23 do
		local a = i * (math.pi * 2 / 24)
		local p = Vector3.new(hoop.X + math.cos(a) * ring, me.Position.Y, hoop.Z + math.sin(a) * ring)
		p = Game.clampToCourt(p, F.confuse_edge)
		local ringErr = math.abs(Game.flatDistance(p, hoop) - ring)
		local openness, pathClear = 99, 99
		for _, r in ipairs(defs) do
			openness = math.min(openness, Game.flatDistance(p, r.Position))
			pathClear = math.min(pathClear, pointSegDist(r.Position, me.Position, p))
		end
		local score = math.min(openness, 30) + 0.6 * math.min(pathClear, 15) - 0.12 * Game.flatDistance(me.Position, p) - 1.5 * ringErr
		if score > bestScore then
			best, bestScore = p, score
		end
	end
	return best
end

Sched.add("confuse", 0.05, function()
	local want = F.auto_confuse and Game.inGame() and Game.hasBall() and not Game.busy() and not Game.isBlocked() and not Shoot.busy
	if not want then
		if Confuse.active then
			Confuse.set(false)
		end
		return
	end
	local me, hoop = Game.root(LocalPlayer), Game.hoopPosition()
	if not me or not hoop then
		Confuse.set(false)
		return
	end
	local d = Game.flatDistance(me.Position, hoop)
	local ring = F.confuse_rings and Confuse.pickRing() or nil
	-- the shooting range has to reach the chosen spot, otherwise the 3pt spot is never allowed
	local maxRange = math.max(F.shoot_range, ring and (ring + F.confuse_ring_tol) or 0)
	local inRange = d <= maxRange
	local open = not Game.defenderWithin(F.confuse_open_dist)
	local atRing = ring == nil or math.abs(d - ring) <= F.confuse_ring_tol

	if open and inRange and F.confuse_shoot and (atRing or Shoot.layupSpot()) and Shoot.legal() then
		Confuse.set(false)
		if os.clock() - Shoot.lastEnd >= F.shoot_cooldown and Game.value(LocalPlayer, "CanShoot") ~= false then
			task.spawn(Shoot.run)
			Confuse.ringUntil = 0 -- next shot picks a new spot
		end
		return
	end

	local defs = defenderRoots()
	local nearest, nearestD = nil, math.huge
	for _, r in ipairs(defs) do
		local dd = Game.flatDistance(me.Position, r.Position)
		if dd < nearestD then
			nearest, nearestD = r, dd
		end
	end
	local flee = nearest ~= nil and nearestD < F.confuse_avoid

	-- find the most open spot on the ring and head there (behind them, in front of them, wherever is open)
	local now = os.clock()
	if now >= (Confuse.spotAt or 0) then
		Confuse.spot = Confuse.findSpot(me, hoop, ring or math.clamp(d, 6, maxRange), defs)
		Confuse.spotAt = now + 0.35
	end

	-- steering, strongest reason first
	local steer, strong = nil, false
	local court = Game.court(LocalPlayer)
	local b = court and Game.courtBounds(court)
	if b and not Game.inBounds(F.confuse_edge) then
		steer, strong = Vector3.new((b.minX + b.maxX) / 2, me.Position.Y, (b.minZ + b.maxZ) / 2), true
	elseif not b and d > F.confuse_leash then
		steer, strong = hoop, true
	elseif flee then
		-- never run into a defender: push straight away from him
		local away = Vector3.new(me.Position.X - nearest.Position.X, 0, me.Position.Z - nearest.Position.Z)
		if away.Magnitude > 0.1 then
			steer, strong = me.Position + away.Unit * 12, true
		end
	elseif Shoot.clearFrom and F.shoot_clear then
		local away = Vector3.new(me.Position.X - hoop.X, 0, me.Position.Z - hoop.Z)
		if away.Magnitude > 0.5 then
			steer, strong = me.Position + away.Unit * 12, true
		end
	elseif Confuse.spot and Game.flatDistance(me.Position, Confuse.spot) > 2.5 then
		steer, strong = Confuse.spot, true
	end
	Confuse.set(true, steer, strong, flee)
end)

Hub:OnUnload(function()
	Confuse.set(false)
end)

-- auto back out: after a rebound, walk away from the spot until a shot is allowed again ----------

local Backout = { on = false }

Sched.add("backout", 0.05, function()
	local want = F.auto_backout and F.shoot_clear and Shoot.clearFrom ~= nil and Game.hasBall() and not Confuse.active
		and Game.inGame() and not Game.isBlocked() and not Game.busy()
	local me, hoop = Game.root(LocalPlayer), Game.hoopPosition()
	if want and me and hoop then
		if Shoot.cleared(me) then
			Shoot.clearFrom = nil
			want = false
		end
	else
		want = false
	end
	if not want then
		if Backout.on then
			Backout.on = false
			Motion.goPos = nil
		end
		return
	end
	local from = Shoot.clearFrom
	local line = F.shoot_clear_mode == "Behind 3pt line" and Hub.Line.estimate() or nil
	local target
	if line then
		local away = Vector3.new(me.Position.X - hoop.X, 0, me.Position.Z - hoop.Z)
		if away.Magnitude < 0.5 then
			away = Vector3.new(from.X - hoop.X, 0, from.Z - hoop.Z)
		end
		if away.Magnitude < 0.5 then
			away = Vector3.new(0, 0, 1)
		end
		target = hoop + away.Unit * (line + 2.5)
	else
		local away = Vector3.new(from.X - hoop.X, 0, from.Z - hoop.Z)
		if away.Magnitude < 0.5 then
			away = Vector3.new(me.Position.X - hoop.X, 0, me.Position.Z - hoop.Z)
		end
		if away.Magnitude < 0.5 then
			away = Vector3.new(0, 0, 1)
		end
		target = from + away.Unit * (F.shoot_clear_dist + 2)
	end
	target = Game.clampToCourt(target, F.confuse_edge)
	Motion.sprintGap = F.backout_sprint
	Motion.goPos = Vector3.new(target.X, me.Position.Y, target.Z)
	Backout.on = true
end)

Hub:OnUnload(function()
	Motion.goPos = nil
end)

-- ================================================================ defense / reactions

local function isDribbling(plr)
	if Game.value(plr, "Dribbling") == true then
		return true
	end
	local moving = Game.value(plr, "DribbleMoving")
	return type(moving) == "string" and moving ~= "" and moving ~= "None"
end

-- guard: stick to the ball handler ---------------------------------

local Guard = { on = false, target = nil }

local function pickGuardTarget(me)
	local current = Guard.target
	if current and Game.isOpponent(current) and Game.value(current, "Basketball") ~= nil then
		local r = Game.root(current)
		if r and (r.Position - me.Position).Magnitude <= F.guard_stick_range then
			return current
		end
	end
	local best, bestDist
	for _, opp in ipairs(Game.opponents()) do
		if Game.value(opp, "Basketball") ~= nil then
			local r = Game.root(opp)
			if r then
				local d = (r.Position - me.Position).Magnitude
				if d <= F.guard_range and (not bestDist or d < bestDist) then
					best, bestDist = opp, d
				end
			end
		end
	end
	return best
end

Sched.add("guard", 0.05, function()
	local target = nil
	if F.auto_guard and Game.inGame() and not Game.hasBall() and Game.value(LocalPlayer, "Shooting") ~= true and not Game.isBlocked() then
		local me = Game.root(LocalPlayer)
		if me then
			target = pickGuardTarget(me)
		end
	end
	Guard.target = target
	local want = target ~= nil
	if want ~= Guard.on then
		Guard.on = want
		Game.fire("Guard", want)
	end
	if want and F.guard_follow then
		local dist = F.guard_follow_dist
		if F.guard_back_off then
			local mv = Game.value(target, "DribbleMoving")
			if type(mv) == "string" and mv ~= "" and mv ~= "None" then
				dist = math.max(dist, F.guard_back_off_dist)
			end
		end
		Motion.followDist = dist
		Motion.followLead = F.guard_lead / 1000
		Motion.frontMode = F.guard_front
		Motion.goalSide = F.guard_goal_side
		Motion.faceFollow = F.guard_face
		Motion.sprintGap = F.guard_sprint
		Motion.follow = target
	else
		Motion.follow = nil
	end
end)

-- steal: waits steal_delay after the handler starts dribbling, then re-checks and fires ------

local STEAL_MOVE_TIMEOUT = 3 -- never wait longer than this for a dribble move to end (design cap)

local function dribbleMoving(plr)
	local m = Game.value(plr, "DribbleMoving")
	return type(m) == "string" and m ~= "" and m ~= "None"
end

local Steal = { last = 0, pending = false, log = {}, since = {} }
Hub.Steal = Steal

function Steal.summary()
	local n, wins, maxWin, minFail = #Steal.log, 0, nil, nil
	for _, e in ipairs(Steal.log) do
		if e.ok then
			wins = wins + 1
			if not maxWin or e.d > maxWin then
				maxWin = e.d
			end
		else
			if not minFail or e.d < minFail then
				minFail = e.d
			end
		end
	end
	return string.format(
		"Steal log: %d tries, %d wins, farthest win %s studs, closest fail %s studs",
		n,
		wins,
		maxWin and string.format("%.1f", maxWin) or "n/a",
		minFail and string.format("%.1f", minFail) or "n/a"
	)
end

-- returns the distance when stealing from opp is allowed right now, else nil
function Steal.gate(opp)
	if not F.auto_steal then
		return nil
	end
	if not Game.inGame() or Game.hasBall() or Game.busy() or Game.isBlocked() then
		return nil
	end
	if F.steal_respect_cansteal and Game.value(LocalPlayer, "CanSteal") == false then
		return nil
	end
	if Game.value(LocalPlayer, "Stealing") == true then
		return nil
	end
	if not Game.isOpponent(opp) or Game.value(opp, "Basketball") == nil then
		return nil
	end
	if F.steal_need_dribble and not isDribbling(opp) then
		return nil
	end
	local me, r = Game.root(LocalPlayer), Game.root(opp)
	if not me or not r then
		return nil
	end
	local d = (r.Position - me.Position).Magnitude
	if d > F.steal_range then
		return nil
	end
	return d
end

function Steal.fire(opp)
	local d = Steal.gate(opp)
	if not d then
		return
	end
	if F.steal_face_target then
		Motion.faceNow(opp, 0.4)
		RunService.Heartbeat:Wait()
		if Hub.Unloaded or not Steal.gate(opp) then
			return
		end
	end
	Steal.last = os.clock()
	Steal.since[opp] = os.clock() -- next attempt waits the delay again
	Game.fire("Steal")
	if F.debug_reasons then
		Hub:Notify(string.format("Steal fired at %.1f studs", d))
	end
	task.delay(0.6, function()
		table.insert(Steal.log, { d = d, ok = Game.hasBall() })
		while #Steal.log > 200 do
			table.remove(Steal.log, 1)
		end
	end)
end

-- called on every dribble start and by the poll; fires at since + delay
function Steal.schedule(opp)
	if Steal.pending or not F.auto_steal then
		return
	end
	local now = os.clock()
	if now - Steal.last < F.steal_cooldown then
		return
	end
	if not Steal.gate(opp) then
		return
	end
	local since = Steal.since[opp]
	if not since then
		since = now
		Steal.since[opp] = since
	end
	local wait = math.max(since + F.steal_delay / 1000 - now, 0)
	Steal.pending = true
	task.delay(wait, function()
		local ok, err = pcall(function()
			if F.steal_wait_mode == "Wait until move ends" then
				local t0 = os.clock()
				while not Hub.Unloaded and dribbleMoving(opp) and os.clock() - t0 < STEAL_MOVE_TIMEOUT do
					RunService.Heartbeat:Wait()
				end
				if F.steal_move_margin > 0 then
					task.wait(F.steal_move_margin / 1000)
				end
			end
			Steal.fire(opp)
		end)
		Steal.pending = false
		if not ok then
			warn("[ArcadeBasketHub] steal error: " .. tostring(err))
		end
	end)
end

-- dribble edge from the Watch listeners
function Steal.edge(opp, dribbling)
	if dribbling then
		if not Steal.since[opp] then
			Steal.since[opp] = os.clock()
		end
		Steal.schedule(opp)
	elseif not isDribbling(opp) then
		Steal.since[opp] = nil
	end
end

-- handler who was already dribbling when he came into range
Sched.add("steal", 0.05, function()
	if not F.auto_steal or Steal.pending or Game.hasBall() or not Game.inGame() then
		return
	end
	for _, opp in ipairs(Game.opponents()) do
		if Game.value(opp, "Basketball") ~= nil then
			if isDribbling(opp) or not F.steal_need_dribble then
				Steal.schedule(opp)
			else
				Steal.since[opp] = nil
			end
			if Steal.pending then
				return
			end
		end
	end
end)

-- block: closes out, faces the shooter, stands where his face points, and keeps trying inside the shot window ----

local Block = { last = 0, plan = nil, log = {} }
Hub.Block = Block

local function shooterActive(opp)
	return Game.value(opp, "Shooting") == true or (F.block_dunks and Game.value(opp, "Dunking") == true)
end

local function blockLog(opp, d, note)
	table.insert(Block.log, string.format(
		"t=%.1f %s dist=%s guard=%s BlockCanContest=%s  %s",
		os.clock(),
		opp and opp.Name or "?",
		d and string.format("%.1f", d) or "n/a",
		tostring(Guard.on),
		tostring(Game.value(LocalPlayer, "BlockCanContest")),
		note
	))
	while #Block.log > 40 do
		table.remove(Block.log, 1)
	end
end

function Block.copyLog()
	local text = #Block.log > 0 and table.concat(Block.log, "\n") or "(no block events yet)"
	if typeof(setclipboard) == "function" then
		pcall(setclipboard, text)
	end
	print("[ArcadeBasketHub] block log:\n" .. text)
	Hub:Notify("Block log copied. Last: " .. (Block.log[#Block.log] or "none"))
end

function Block.fire()
	Game.fire("Block")
	Block.last = os.clock()
	local bb = Hub.BallBot
	if F.block_chase and bb then
		bb.chaseUntil = Block.last + F.block_chase_time
	end
end

function Block.stop()
	Block.plan = nil
	Motion.closePos = nil
end

function Block.step()
	local p = Block.plan
	if not p then
		return
	end
	local now = os.clock()
	local opp = p.opp
	if
		not F.auto_block
		or now > p.untilT
		or not Game.isOpponent(opp)
		or Game.hasBall()
		or Game.value(LocalPlayer, "Shooting") == true
		or not shooterActive(opp)
	then
		blockLog(opp, p.lastD, "plan end, fired " .. p.fired)
		Block.stop()
		return
	end
	local me, r = Game.root(LocalPlayer), Game.root(opp)
	if not me or not r then
		Block.stop()
		return
	end
	local d = (r.Position - me.Position).Magnitude
	p.lastD = d
	if F.block_face_target then
		Motion.faceNow(opp, 0.15)
	end
	-- stand in front of where his body points (counters a turn-away or fadeaway)
	local look = r.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local spot = r.Position
	if flat.Magnitude > 0.1 then
		spot = r.Position + flat.Unit * 2.5
	end
	Motion.closePos = spot
	Motion.sprintGap = true
	if d <= F.block_range and p.fired < F.block_burst and now - p.start >= F.block_delay / 1000 and now >= p.nextAt then
		Block.fire()
		p.fired = p.fired + 1
		p.nextAt = now + F.block_burst_gap / 1000
		blockLog(opp, d, "Block fired #" .. p.fired)
	end
end

function Block.react(opp)
	if not F.auto_block then
		return
	end
	if os.clock() - Block.last < F.block_cooldown then
		blockLog(opp, nil, "skip: cooldown")
		return
	end
	if not Game.inGame() or Game.hasBall() or Game.isBlocked() or Game.value(LocalPlayer, "Shooting") == true then
		blockLog(opp, nil, "skip: my own state")
		return
	end
	if not Game.isOpponent(opp) then
		return
	end
	local me, r = Game.root(LocalPlayer), Game.root(opp)
	if not me or not r then
		return
	end
	local d = (r.Position - me.Position).Magnitude
	if d > F.block_closeout_range then
		blockLog(opp, d, "skip: farther than the close-out range")
		return
	end
	if Block.plan and Block.plan.opp == opp then
		return
	end
	local now = os.clock()
	Block.plan = { opp = opp, start = now, untilT = now + F.block_window, fired = 0, nextAt = 0, lastD = d }
	blockLog(opp, d, "plan start")
	Block.step()
end

Sched.add("block", 0.03, Block.step)

-- the server tells me when a contest is possible: fire right then
task.spawn(function()
	local values = LocalPlayer:WaitForChild("Values", 20)
	local flag = values and values:WaitForChild("BlockCanContest", 10)
	if not flag or Hub.Unloaded then
		return
	end
	Hub:Track(flag:GetPropertyChangedSignal("Value"):Connect(function()
		if flag.Value ~= true or not F.auto_block or not F.block_on_contest or os.clock() - Block.last < 0.25 then
			return
		end
		for _, opp in ipairs(Game.opponents()) do
			if shooterActive(opp) then
				Block.fire()
				blockLog(opp, nil, "fired on BlockCanContest")
				break
			end
		end
	end))
end)

Hub:OnUnload(Block.stop)

-- what an opponent's dribble move looked like and where I stood (for the defense log)
function Block.note(opp, move)
	local me, r = Game.root(LocalPlayer), Game.root(opp)
	if me and r and (r.Position - me.Position).Magnitude < 12 then
		blockLog(opp, (r.Position - me.Position).Magnitude, "opp move " .. tostring(move))
	end
end

-- my own ankles flag (the name is in your Values folder): log who and where when it flips
task.spawn(function()
	local values = LocalPlayer:WaitForChild("Values", 20)
	local flag = values and values:WaitForChild("Ankles", 10)
	if not flag or Hub.Unloaded then
		return
	end
	Hub:Track(flag:GetPropertyChangedSignal("Value"):Connect(function()
		local me, nearest, nd = Game.root(LocalPlayer), nil, math.huge
		for _, opp in ipairs(Game.opponents()) do
			local r = Game.root(opp)
			if r and me and (r.Position - me.Position).Magnitude < nd then
				nearest, nd = opp, (r.Position - me.Position).Magnitude
			end
		end
		blockLog(nearest, nd < math.huge and nd or nil, string.format(
			"Ankles=%s oppMove=%s oppDribbling=%s myGuarding=%s myStealing=%s",
			tostring(flag.Value),
			nearest and tostring(Game.value(nearest, "DribbleMoving")) or "n/a",
			nearest and tostring(Game.value(nearest, "Dribbling")) or "n/a",
			tostring(Game.value(LocalPlayer, "Guarding")),
			tostring(Game.value(LocalPlayer, "Stealing"))
		))
	end))
end)

-- dribble: reacts the moment an opponent starts a steal -------------

-- Only the V move was captured. Add more combos here once you capture them from Cobalt:
--   Name = { Enum.KeyCode.X, Enum.KeyCode.Y }
local DRIBBLE_COMBOS = {
	V = { Enum.KeyCode.V },
}

local Dribble = { last = 0 }

function Dribble.ready()
	if not Game.inGame() or not Game.hasBall() or Game.busy() or Game.isBlocked() then
		return false
	end
	local stamina = Game.value(LocalPlayer, "Stamina")
	return type(stamina) == "number" and stamina > F.dribble_min_stamina
end

function Dribble.fire()
	local combo = DRIBBLE_COMBOS[F.dribble_combo]
	if not combo then
		return false
	end
	Dribble.last = os.clock()
	local payload = { table.unpack(combo) }
	Game.fire("Dribble", payload)
	Game.fireLocal("DribbleClient", payload)
	return true
end

function Dribble.react(opp)
	if not F.auto_dribble or F.dribble_mode == "Constant" then
		return
	end
	if os.clock() - Dribble.last < F.dribble_react_cooldown then
		return
	end
	if not Game.isOpponent(opp) or not Dribble.ready() then
		return
	end
	local me, r = Game.root(LocalPlayer), Game.root(opp)
	if not me or not r or (r.Position - me.Position).Magnitude > F.dribble_react_range then
		return
	end
	Dribble.fire()
end

Sched.add("dribble", 0.05, function()
	if not F.auto_dribble or F.dribble_mode == "React" then
		return
	end
	if os.clock() - Dribble.last < F.dribble_interval or not Dribble.ready() then
		return
	end
	Dribble.fire()
end)

-- instant triggers: listen to each opponent's Values ----------------------

local Watch = { conns = {} }

local function unwatch(plr)
	local list = Watch.conns[plr]
	if list then
		for _, c in ipairs(list) do
			c:Disconnect()
		end
		Watch.conns[plr] = nil
	end
end

local function safely(fn, plr, value)
	local ok, err = pcall(fn, plr, value)
	if not ok then
		warn("[ArcadeBasketHub] reaction error: " .. tostring(err))
	end
end

local function watch(plr)
	if plr == LocalPlayer or Watch.conns[plr] then
		return
	end
	local list = {}
	Watch.conns[plr] = list
	task.spawn(function()
		local values = plr:WaitForChild("Values", 20)
		if not values or Hub.Unloaded or Watch.conns[plr] ~= list then
			return
		end
		local function hook(name, handler)
			local obj = values:FindFirstChild(name) or values:WaitForChild(name, 10)
			if obj and Watch.conns[plr] == list then
				table.insert(list, obj:GetPropertyChangedSignal("Value"):Connect(function()
					safely(handler, plr, obj.Value)
				end))
			end
		end
		hook("Shooting", function(p, v)
			if v == true then
				Block.react(p)
			end
		end)
		hook("Dunking", function(p, v)
			if v == true and F.block_dunks then
				Block.react(p)
			end
		end)
		hook("Stealing", function(p, v)
			if v == true then
				Dribble.react(p)
			end
		end)
		hook("Dribbling", function(p, v)
			Steal.edge(p, v == true)
		end)
		hook("DribbleMoving", function(p, v)
			Steal.edge(p, type(v) == "string" and v ~= "" and v ~= "None")
			if type(v) == "string" and v ~= "" and v ~= "None" and Hub.Block then
				Hub.Block.note(p, v)
			end
		end)
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do
	watch(plr)
end
Hub:Track(Players.PlayerAdded:Connect(watch))
Hub:Track(Players.PlayerRemoving:Connect(unwatch))
Hub:OnUnload(function()
	for plr in pairs(Watch.conns) do
		unwatch(plr)
	end
end)

-- ================================================================ ball: rebound, chase after block, teleport to ball, infinite stamina

local BallBot = { lastRebound = 0, lastTp = 0, chaseUntil = 0 }
Hub.BallBot = BallBot

-- the loose ball of my court, or nil when somebody holds it
local function looseBall()
	local ball = Game.findBall()
	if not ball or not ball.Parent or not ball:IsA("BasePart") then
		return nil
	end
	if Game.ballHolder(ball) then
		return nil
	end
	return ball
end

-- never run after a ball that is already out of play
local function ballInPlay(ball)
	local court = Game.court(LocalPlayer)
	local b = court and Game.courtBounds(court)
	if not b then
		return true
	end
	local p = ball.Position
	return p.X >= b.minX - 1 and p.X <= b.maxX + 1 and p.Z >= b.minZ - 1 and p.Z <= b.maxZ + 1
end

Sched.add("ballbot", 0.03, function()
	local now = os.clock()
	local blockChase = now < BallBot.chaseUntil
	local ball = nil
	if (F.auto_rebound or F.auto_tp_ball or blockChase) and Game.inGame() and not Game.isBlocked() and not Game.hasBall() then
		ball = looseBall()
	end
	local me = Game.root(LocalPlayer)
	if not ball or not me or not ballInPlay(ball) then
		Motion.chase = nil
		return
	end
	local d = (ball.Position - me.Position).Magnitude

	-- teleport: move my root to the ball (server may reject it; unverified)
	if F.auto_tp_ball and d > F.tp_min_dist and d <= F.tp_range and now - BallBot.lastTp >= F.tp_cooldown then
		BallBot.lastTp = now
		local rot = me.CFrame - me.CFrame.Position
		me.CFrame = CFrame.new(ball.Position.X, me.Position.Y, ball.Position.Z) * rot
		d = (ball.Position - me.Position).Magnitude
	end

	if not (F.auto_rebound or blockChase) then
		Motion.chase = nil
		return
	end

	-- run toward the ball when it is loose and not yet in rebound range
	local run = blockChase or F.rebound_chase
	if run and d > F.rebound_range and d <= F.rebound_chase_range then
		Motion.sprintGap = blockChase or F.rebound_sprint
		Motion.chase = ball
	else
		Motion.chase = nil
	end

	if d > F.rebound_range or now - BallBot.lastRebound < F.rebound_cooldown then
		return
	end
	if Game.value(LocalPlayer, "Rebounding") == true or Game.value(LocalPlayer, "Shooting") == true then
		return
	end
	if F.rebound_need_flag then
		local flag = ball:FindFirstChild("Reboundable")
		if flag and flag:IsA("BoolValue") and flag.Value == false then
			return
		end
	end
	BallBot.lastRebound = now
	Game.fire("Rebound", false)
	if F.debug_reasons then
		Hub:Notify(string.format("Rebound fired at %.1f studs", d))
	end
end)

-- stamina is computed by your own client script (Values.Stamina, clamped to Values.MaxStamina), so pin it there
Sched.add("stamina", 0.03, function()
	if not F.inf_stamina then
		return
	end
	local values = LocalPlayer:FindFirstChild("Values")
	local stamina = values and values:FindFirstChild("Stamina")
	local maxv = values and values:FindFirstChild("MaxStamina")
	if stamina and maxv and type(maxv.Value) == "number" and stamina.Value < maxv.Value then
		stamina.Value = maxv.Value
	end
end)

-- ================================================================ auto play (everything on, plus the extra movement)

local Play = { snapshot = nil }
Hub.Play = Play

-- values set while auto play is on; your own values are saved first and put back when it goes off
local PLAY_PRESET = {
	auto_shoot = true, shoot_legal = true, shoot_clear = true, auto_backout = true,
	auto_confuse = true, confuse_shoot = true, confuse_rings = true,
	auto_sprint = true, auto_dribble = true,
	auto_guard = true, guard_follow = true, guard_sprint = true, guard_range = 40,
	auto_steal = true, auto_block = true, block_dunks = true, block_chase = true, block_on_contest = true, guard_front = true,
	auto_rebound = true, rebound_chase = true, rebound_sprint = true,
	anti_afk = true,
}

function Play.enable()
	if Play.snapshot then
		return
	end
	local snap = {}
	local function put(k, v)
		if F[k] ~= nil then
			snap[k] = F[k]
			Hub:Set(k, v)
		end
	end
	for k, v in pairs(PLAY_PRESET) do
		put(k, v)
	end
	if F.play_stamina then
		put("inf_stamina", true)
	end
	Play.snapshot = snap
	Hub.PlaySnapshot = snap
	Hub:Notify("Auto play on.")
end

function Play.disable()
	local snap = Play.snapshot
	if not snap then
		return
	end
	Play.snapshot = nil
	Hub.PlaySnapshot = nil
	for k, v in pairs(snap) do
		Hub:Set(k, v)
	end
end

Hub:OnChange("auto_play", function(on)
	if on then
		Play.enable()
	else
		Play.disable()
		Hub:Notify("Auto play off. Your own settings are back.")
	end
end)

Hub:OnUnload(function()
	Play.disable()
end)

-- ================================================================ ball size / hitbox (client-side test)

local BallSize = { orig = setmetatable({}, { __mode = "k" }), cur = nil, hit = nil, box = nil, hitFor = nil }

local function restoreBall()
	local b = BallSize.cur
	if b and b.Parent and BallSize.orig[b] then
		pcall(function()
			b.Size = BallSize.orig[b]
		end)
	end
	BallSize.cur = nil
end

local function clearHit()
	if BallSize.hit then
		BallSize.hit:Destroy()
	end
	BallSize.hit, BallSize.box, BallSize.hitFor = nil, nil, nil
end

-- an invisible part the size you pick, welded around the ball (your screen only), with an optional outline
local function ensureHit(ball, size)
	if BallSize.hit and (BallSize.hitFor ~= ball or not BallSize.hit.Parent) then
		clearHit()
	end
	if not BallSize.hit then
		local part = Instance.new("Part")
		part.Name = "ABH_BallHitbox"
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = true
		part.Massless = true
		part.Size = Vector3.new(size, size, size)
		part.CFrame = ball.CFrame
		part.Parent = Workspace.CurrentCamera or Workspace
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = ball
		weld.Part1 = part
		weld.Parent = part
		BallSize.hit, BallSize.hitFor = part, ball
	end
	local part = BallSize.hit
	local want = Vector3.new(size, size, size)
	if part.Size ~= want then
		part.Size = want
	end
	if F.ball_hitbox_outline then
		if not BallSize.box then
			local box = Instance.new("SelectionBox")
			box.Adornee = part
			box.Color3 = Theme.accent
			box.LineThickness = 0.04
			box.SurfaceTransparency = 0.85
			box.SurfaceColor3 = Theme.accent
			box.Parent = part
			BallSize.box = box
		end
	elseif BallSize.box then
		BallSize.box:Destroy()
		BallSize.box = nil
	end
end

Sched.add("ballsize", 0.2, function()
	if not F.ball_expand then
		if BallSize.cur then
			restoreBall()
		end
		if BallSize.hit then
			clearHit()
		end
		return
	end
	local ball = Game.findBall()
	if not ball or not ball:IsA("BasePart") then
		return
	end
	local s = F.ball_expand_size
	if F.ball_expand_mode == "Hitbox only" then
		if BallSize.cur then
			restoreBall()
		end
		ensureHit(ball, s)
		return
	end
	if BallSize.hit then
		clearHit()
	end
	if BallSize.cur and BallSize.cur ~= ball then
		restoreBall()
	end
	if not BallSize.orig[ball] then
		BallSize.orig[ball] = ball.Size
	end
	local want = Vector3.new(s, s, s)
	if ball.Size ~= want then
		pcall(function()
			ball.Size = want
		end)
	end
	BallSize.cur = ball
end)

Hub:OnUnload(function()
	restoreBall()
	clearHit()
end)

-- ================================================================ cframe speed + dribble glide

local Glide = { untilT = 0, lastPos = nil }
Hub.Glide = Glide

-- every dribble key press fires this BindableEvent in your client script, and so does auto dribble
task.spawn(function()
	local events = game:GetService("ReplicatedStorage"):WaitForChild("Events", 20)
	local ev = events and events:WaitForChild("DribbleClient", 10)
	if ev and not Hub.Unloaded then
		Hub:Track(ev.Event:Connect(function()
			Glide.untilT = os.clock() + F.glide_window
		end))
	end
end)

local BOOST_BIND = "ABH_Boost"

local function glideActive()
	local m = Game.value(LocalPlayer, "DribbleMoving")
	if type(m) == "string" and m ~= "" and m ~= "None" then
		return true
	end
	return os.clock() < Glide.untilT
end

RunService:BindToRenderStep(BOOST_BIND, Enum.RenderPriority.Character.Value + 2, function(dt)
	local ch = LocalPlayer.Character
	local me = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not me or not hum or hum.Health <= 0 or not (F.cframe_speed or F.dribble_glide) then
		Glide.lastPos = nil
		return
	end
	local pos = me.Position
	local extra = Vector3.zero

	-- glide: add (mult - 1) times what the game just moved me this frame
	if F.dribble_glide and Glide.lastPos and glideActive() then
		local moved = Vector3.new(pos.X - Glide.lastPos.X, 0, pos.Z - Glide.lastPos.Z)
		if moved.Magnitude > 0.001 and moved.Magnitude < 8 then
			local add = moved * (F.glide_mult - 1)
			local cap = F.glide_max_speed * dt
			if add.Magnitude > cap then
				add = add.Unit * cap
			end
			extra = extra + add
		end
	end

	-- cframe speed: extra studs per second along the direction you are moving
	if F.cframe_speed and hum.MoveDirection.Magnitude > 0.1 and (not F.cframe_only_sprint or Game.value(LocalPlayer, "Sprinting") == true) then
		local dir = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z).Unit
		extra = extra + dir * F.cframe_boost * dt
	end

	if extra.Magnitude > 0 then
		local target = pos + extra
		if F.cframe_stay_in then
			target = Game.clampToCourt(target, F.motion_edge)
		end
		me.CFrame = me.CFrame + (target - pos)
	end
	Glide.lastPos = me.Position
end)

Hub:OnUnload(function()
	pcall(function()
		RunService:UnbindFromRenderStep(BOOST_BIND)
	end)
end)

-- ================================================================ anti afk

do
	local VirtualUser = game:GetService("VirtualUser")
	Hub:Track(LocalPlayer.Idled:Connect(function()
		if not F.anti_afk then
			return
		end
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new(0, 0))
		end)
	end))
end

-- ================================================================ optimizer

local Opt = {
	orig = setmetatable({}, { __mode = "k" }),
	conn = nil,
	token = 0,
	active = false,
	quality = nil,
	deco = nil,
	fpsChanged = false,
}

local LEVELS = { Light = 1, Medium = 2, Heavy = 3 }

local function setProp(inst, prop, value)
	local rec = Opt.orig[inst]
	if not rec then
		rec = {}
		Opt.orig[inst] = rec
	end
	if rec[prop] == nil then
		rec[prop] = inst[prop]
	end
	inst[prop] = value
end

local function applyInstance(inst, level)
	if inst:IsA("PostEffect") then
		setProp(inst, "Enabled", false)
		return
	end
	if level < 2 then
		return
	end
	if
		inst:IsA("ParticleEmitter")
		or inst:IsA("Trail")
		or inst:IsA("Beam")
		or inst:IsA("Smoke")
		or inst:IsA("Fire")
		or inst:IsA("Sparkles")
	then
		setProp(inst, "Enabled", false)
	elseif inst:IsA("Atmosphere") then
		setProp(inst, "Density", 0)
		setProp(inst, "Haze", 0)
	elseif level >= 3 then
		if inst:IsA("Decal") or inst:IsA("Texture") then
			setProp(inst, "Transparency", 1)
		elseif inst:IsA("BasePart") then
			setProp(inst, "Material", Enum.Material.SmoothPlastic)
			setProp(inst, "Reflectance", 0)
			setProp(inst, "CastShadow", false)
			if inst:IsA("MeshPart") then
				pcall(setProp, inst, "RenderFidelity", Enum.RenderFidelity.Performance)
			end
		end
	end
end

function Opt.enable()
	Opt.token = Opt.token + 1
	local token = Opt.token
	Opt.active = true
	local level = LEVELS[F.opt_level] or 3

	pcall(setProp, Lighting, "GlobalShadows", false)
	pcall(function()
		local rendering = settings().Rendering
		if Opt.quality == nil then
			Opt.quality = rendering.QualityLevel
		end
		rendering.QualityLevel = Enum.QualityLevel.Level01
	end)
	if level >= 3 then
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			pcall(setProp, terrain, "WaterWaveSize", 0)
			pcall(setProp, terrain, "WaterWaveSpeed", 0)
			pcall(setProp, terrain, "WaterReflectance", 0)
			pcall(function()
				if typeof(gethiddenproperty) == "function" and typeof(sethiddenproperty) == "function" then
					if Opt.deco == nil then
						Opt.deco = gethiddenproperty(terrain, "Decoration")
					end
					sethiddenproperty(terrain, "Decoration", false)
				end
			end)
		end
	end
	if F.opt_fps_cap > 0 and typeof(setfpscap) == "function" then
		pcall(setfpscap, F.opt_fps_cap)
		Opt.fpsChanged = true
	end

	task.spawn(function()
		local n = 0
		for _, root in ipairs({ Lighting, Workspace }) do
			for _, inst in ipairs(root:GetDescendants()) do
				if token ~= Opt.token or not Opt.active then
					return
				end
				pcall(applyInstance, inst, level)
				n = n + 1
				if n % 400 == 0 then
					task.wait()
				end
			end
		end
	end)

	Opt.conn = Workspace.DescendantAdded:Connect(function(inst)
		if Opt.active and token == Opt.token then
			task.defer(function()
				pcall(applyInstance, inst, level)
			end)
		end
	end)
end

function Opt.disable()
	Opt.active = false
	Opt.token = Opt.token + 1
	if Opt.conn then
		Opt.conn:Disconnect()
		Opt.conn = nil
	end
	for inst, props in pairs(Opt.orig) do
		for prop, value in pairs(props) do
			pcall(function()
				inst[prop] = value
			end)
		end
	end
	Opt.orig = setmetatable({}, { __mode = "k" })
	if Opt.quality ~= nil then
		pcall(function()
			settings().Rendering.QualityLevel = Opt.quality
		end)
		Opt.quality = nil
	end
	if Opt.deco ~= nil then
		pcall(function()
			local terrain = Workspace:FindFirstChildOfClass("Terrain")
			if terrain and typeof(sethiddenproperty) == "function" then
				sethiddenproperty(terrain, "Decoration", Opt.deco)
			end
		end)
		Opt.deco = nil
	end
	if Opt.fpsChanged and typeof(setfpscap) == "function" then
		pcall(setfpscap, F.opt_fps_restore)
		Opt.fpsChanged = false
	end
end

Hub:OnChange("optimizer", function(on)
	if on then
		Opt.enable()
	else
		Opt.disable()
	end
end)
Hub:OnChange("opt_level", function()
	if F.optimizer then
		Opt.disable()
		Opt.enable()
	end
end)
Hub:OnUnload(function()
	Opt.disable()
end)

-- ================================================================ esp

do
	local folder = Instance.new("Folder")
	folder.Name = "ABH_ESP"
	folder.Parent = gui.Parent
	Hub:OnUnload(function()
		folder:Destroy()
	end)

	local ENEMY = Color3.fromRGB(255, 70, 70)
	local FRIEND = Color3.fromRGB(70, 230, 200)
	local CARRIER = Color3.fromRGB(255, 200, 40)
	local perPlayer = {}

	local function newHighlight(fill)
		local hl = Instance.new("Highlight")
		hl.FillColor = fill
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.FillTransparency = 0.45
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Enabled = false
		hl.Parent = folder
		return hl
	end

	local function newBillboard()
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(240, 44)
		bb.StudsOffset = Vector3.new(0, 3.6, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Enabled = false
		bb.Parent = folder
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundTransparency = 1
		tl.Font = Enum.Font.GothamBold
		tl.TextSize = 18
		tl.TextColor3 = Color3.new(1, 1, 1)
		tl.Parent = bb
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Parent = tl
		return bb, tl
	end

	local function newEntry()
		local e = {}
		e.hl = newHighlight(ENEMY)
		e.box = Instance.new("SelectionBox")
		e.box.LineThickness = 0.06
		e.box.SurfaceTransparency = 1
		e.box.Parent = folder
		e.bb, e.tl = newBillboard()
		return e
	end

	local function destroyEntry(e)
		e.hl:Destroy()
		e.box:Destroy()
		e.bb:Destroy()
	end

	local ballHL = newHighlight(Color3.fromRGB(255, 150, 30))
	ballHL.FillTransparency = 0.15
	local ballBB, ballTL = newBillboard()
	ballBB.StudsOffset = Vector3.new(0, 2.2, 0)
	ballTL.Text = "BALL"
	ballTL.TextColor3 = Color3.fromRGB(255, 190, 60)

	local hoopHL = newHighlight(Color3.fromRGB(255, 255, 255))
	local hoopBB, hoopTL = newBillboard()
	hoopBB.StudsOffset = Vector3.new(0, 3, 0)
	hoopTL.Text = "HOOP"

	local findBall = Game.findBall

	Sched.add("esp", 0.1, function()
		local me = Game.root(LocalPlayer)
		local myCourt = Game.court(LocalPlayer)
		local seen = {}

		if F.esp_enabled and me then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer then
					local char = plr.Character
					local root = char and char:FindFirstChild("HumanoidRootPart")
					local head = char and char:FindFirstChild("Head")
					local team = Game.isTeammate(plr)
					local sameCourt = (not F.esp_court_only) or myCourt == nil or Game.court(plr) == myCourt
					if root and head and sameCourt and (F.esp_teammates or not team) then
						local dist = (root.Position - me.Position).Magnitude
						if dist <= F.esp_max_distance then
							seen[plr] = true
							local e = perPlayer[plr]
							if not e then
								e = newEntry()
								perPlayer[plr] = e
							end
							local carrier = Game.value(plr, "Basketball") ~= nil
							local color = ENEMY
							if carrier then
								color = CARRIER
							elseif team then
								color = FRIEND
							end

							e.hl.Adornee = char
							e.hl.FillColor = color
							e.hl.FillTransparency = 1 - F.esp_fill
							e.hl.OutlineColor = color
							e.hl.Enabled = F.esp_chams

							e.box.Adornee = F.esp_box and char or nil
							e.box.Color3 = color

							local text = ""
							if F.esp_names then
								text = plr.DisplayName
							end
							if F.esp_distance then
								text = text .. (text ~= "" and "  " or "") .. "[" .. math.floor(dist) .. "]"
							end
							if F.esp_carrier and carrier then
								text = "BALL  " .. text
							end
							e.tl.Text = text
							e.tl.TextSize = F.esp_text_size
							e.tl.TextColor3 = color
							e.bb.Adornee = head
							e.bb.Enabled = text ~= ""
						end
					end
				end
			end
		end

		for plr, e in pairs(perPlayer) do
			if not seen[plr] then
				destroyEntry(e)
				perPlayer[plr] = nil
			end
		end

		local ball = nil
		if F.esp_ball then
			ball = findBall()
		end
		ballHL.Adornee = ball
		ballHL.Enabled = ball ~= nil
		ballBB.Adornee = ball
		ballBB.Enabled = ball ~= nil
		ballTL.TextSize = F.esp_text_size

		local hoop = nil
		if F.esp_hoops then
			local g = Game.value(LocalPlayer, "Goal")
			if typeof(g) == "Instance" and g.Parent then
				hoop = g
			end
		end
		hoopHL.Adornee = hoop
		hoopHL.Enabled = hoop ~= nil
		hoopBB.Adornee = hoop
		hoopBB.Enabled = hoop ~= nil
		hoopTL.TextSize = F.esp_text_size
	end)
end

-- ================================================================ probe / dump

function Hub.Dump()
	local out = {}
	local function add(s)
		table.insert(out, s)
	end
	local function path(i)
		local ok, p = pcall(function()
			return i:GetFullName()
		end)
		if ok then
			return p
		end
		return tostring(i)
	end
	local function describe(part)
		add(string.format("%s  [%s]", path(part), part.ClassName))
		pcall(function()
			add(string.format(
				"  Size=%s Anchored=%s CanCollide=%s CanTouch=%s CanQuery=%s Massless=%s Group=%s",
				tostring(part.Size), tostring(part.Anchored), tostring(part.CanCollide),
				tostring(part.CanTouch), tostring(part.CanQuery), tostring(part.Massless), tostring(part.CollisionGroup)
			))
		end)
		pcall(function()
			for k, v in pairs(part:GetAttributes()) do
				add("  attr " .. tostring(k) .. " = " .. tostring(v))
			end
		end)
		for _, c in ipairs(part:GetChildren()) do
			add("  child " .. c.ClassName .. " '" .. c.Name .. "'")
		end
		pcall(function()
			if part:FindFirstChildOfClass("TouchInterest") then
				add("  has TouchInterest (server or client listens to Touched)")
			end
		end)
		pcall(function()
			for _, j in ipairs(part:GetJoints()) do
				local p0 = j.Part0 and j.Part0.Name or "nil"
				local p1 = j.Part1 and j.Part1.Name or "nil"
				add("  joint " .. j.ClassName .. " " .. p0 .. " <-> " .. p1)
			end
		end)
	end

	add("== LocalPlayer.Values")
	local vals = LocalPlayer:FindFirstChild("Values")
	if vals then
		for _, v in ipairs(vals:GetChildren()) do
			local okv, sv = pcall(function()
				return tostring(v.Value)
			end)
			add("  " .. v.Name .. " [" .. v.ClassName .. "] = " .. (okv and sv or "?"))
		end
	else
		add("  (no Values folder)")
	end

	add("== Court bounds (border parts, X/Z centers)")
	do
		local court = Game.court(LocalPlayer)
		local b = court and Game.courtBounds(court)
		if b then
			add(string.format("  X %.1f .. %.1f   Z %.1f .. %.1f  (court %s)", b.minX, b.maxX, b.minZ, b.maxZ, path(court)) .. (b.floor and " [TakeBack floor]" or " [border walls]"))
		else
			add("  none found (legal-shot bounds check is skipped)")
		end
	end

	add("== Court children and TakeBack")
	do
		local court = Game.court(LocalPlayer)
		if court then
			for _, c in ipairs(court:GetChildren()) do
				add("  " .. c.ClassName .. " '" .. c.Name .. "'")
			end
			local tb = court:FindFirstChild("TakeBack")
			if tb then
				describe(tb)
				pcall(function()
					add("  TakeBack CFrame = " .. tostring(tb.CFrame))
				end)
				local hoop = Game.hoopPosition()
				if hoop and tb:IsA("BasePart") then
					add(string.format("  TakeBack flat distance to hoop = %.1f", Game.flatDistance(tb.Position, hoop)))
				end
			else
				add("  no child named TakeBack on this court")
			end
		else
			add("  (not on a court)")
		end
	end

	add("== Players (court, goal, ball, team)")
	for _, plr in ipairs(Players:GetPlayers()) do
		local goal = Game.value(plr, "Goal")
		local court = Game.court(plr)
		local ball = Game.value(plr, "Basketball")
		add(string.format(
			"  %s team=%s inGame=%s goal=%s court=%s ball=%s",
			plr.Name, tostring(Game.isTeammate(plr)), tostring(Game.value(plr, "InGame")),
			typeof(goal) == "Instance" and path(goal) or "nil",
			court and path(court) or "nil",
			typeof(ball) == "Instance" and path(ball) or "nil"
		))
	end

	add("== Held balls")
	for _, plr in ipairs(Players:GetPlayers()) do
		local b = Game.value(plr, "Basketball")
		if typeof(b) == "Instance" then
			add(plr.Name .. " holds:")
			describe(b)
		end
	end

	add("== Workspace parts named like basketball (max 8)")
	local n = 0
	for _, inst in ipairs(Workspace:GetDescendants()) do
		if inst:IsA("BasePart") and string.find(string.lower(inst.Name), "basketball", 1, true) then
			n = n + 1
			if n > 8 then
				break
			end
			describe(inst)
		end
	end

	add("== Goal")
	local goal = Game.value(LocalPlayer, "Goal")
	if typeof(goal) == "Instance" then
		describe(goal)
		local parent = goal.Parent
		if parent then
			add("  goal parent children:")
			local k = 0
			for _, c in ipairs(parent:GetChildren()) do
				k = k + 1
				if k > 25 then
					break
				end
				add("    " .. c.ClassName .. " '" .. c.Name .. "'")
			end
		end
	else
		add("  (no goal: join a game first)")
	end

	add("== My character parts (max 60)")
	local ch = LocalPlayer.Character
	if ch then
		local k = 0
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") then
				k = k + 1
				if k > 60 then
					break
				end
				add(string.format("  %s Size=%s Group=%s", d.Name, tostring(d.Size), tostring(d.CollisionGroup)))
			end
		end
		for _, c in ipairs(ch:GetChildren()) do
			if not c:IsA("BasePart") and not c:IsA("Accessory") then
				add("  char child " .. c.ClassName .. " '" .. c.Name .. "'")
			end
		end
	end

	add("== Collision groups")
	pcall(function()
		local PhysicsService = game:GetService("PhysicsService")
		local groups = PhysicsService:GetRegisteredCollisionGroups()
		for _, g in ipairs(groups) do
			local line = "  " .. tostring(g.name)
			local ok, collides = pcall(function()
				return PhysicsService:CollisionGroupsAreCollidable("Basketballs", g.name)
			end)
			if ok then
				line = line .. "  collides with Basketballs: " .. tostring(collides)
			end
			add(line)
		end
	end)

	local text = table.concat(out, "\n")
	local copied = false
	if typeof(setclipboard) == "function" then
		copied = pcall(setclipboard, text)
	end
	print(text)
	Hub:Notify(copied and "Report copied. Paste it into chat." or "Report printed to the console (no clipboard access).")
end

-- ================================================================ unload

function Hub:Unload()
	self.Unloaded = true
	for _, fn in ipairs(self._cleanups) do
		pcall(fn)
	end
	for _, c in ipairs(self._conns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	if camConn then
		camConn:Disconnect()
	end
	table.clear(self._conns)
	gui:Destroy()
	if env.ArcadeHub == self then
		env.ArcadeHub = nil
	end
end

Hub:OnUnload(function()
	if Guard.on then
		Guard.on = false
		Game.fire("Guard", false)
	end
end)

Hub:LoadConfig()
env.ArcadeHub = Hub
Hub:Notify(VERSION .. (Learn.hooked and " loaded." or " loaded. No hookmetamethod: auto shoot cannot learn perfect releases."))
return Hub
