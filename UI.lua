--[[
	Lumen UI

	local Lumen = loadstring(readfile("UI.lua"))()
	local Window = Lumen:Window()
	local Page = Window:Page({ Icon = 0 })
	local Sub = Page:SubPage({ Name = "General" })
	local Section = Sub:Section({ Name = "Section 1"; Side = "Left"; Height = nil })

	Section: Label, Paragraph, Toggle, Slider, RangeSlider, DualSlider, Dropdown, List, Input, Button
	Label:   Toggle, Keybind, Colorpicker, Gear (returns a popup that takes all Section methods), Tooltip
	Extra:   Lumen:Notify(text, seconds), Window:ConfigPage(page)
]]

cloneref = cloneref or function(Object) return Object end

local function Service(Name) return cloneref(game:GetService(Name)) end

local UserInputService = Service("UserInputService")
local RunService = Service("RunService")
local TweenService = Service("TweenService")
local HttpService = Service("HttpService")
local Players = Service("Players")

local K = (getgenv and getgenv().LumenScale) or 1.3
local UFS, V2, RGB = UDim2.fromScale, Vector2.new, Color3.fromRGB
local Px = UDim2.fromOffset --// raw pixels, for positions taken from AbsolutePosition
local function UFO(X, Y) return UDim2.fromOffset(X * K, Y * K) end
local function UD2(SX, OX, SY, OY) return UDim2.new(SX, OX * K, SY, OY * K) end
local function UD(Scale, Offset) return UDim.new(Scale, Offset * K) end
local CS, CSK = ColorSequence.new, ColorSequenceKeypoint.new

local FontFace = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold)

local Icons = {
	Search = 82536262318754,
	Chevron = 95865107607162,
	Pencil = 96386750273341,
	Gear = 132030186847627,
	Section = 107651426482528,
	Page = 89784578844770,
}

local Library = {
	Icons = Icons,
	Theme = {
		Accent = RGB(127, 142, 202),
		Background = RGB(9, 9, 9),
		Section = RGB(15, 15, 15),
		Other = RGB(21, 21, 22),
		LowContrast = RGB(16, 16, 16),
		Outline = RGB(30, 30, 31),
	},
	Config = {},
	Searchable = {},
	Sections = {},
	Popups = {},
	Painters = {},
	Draggables = {},
	Folder = "Lumen",
	LogoUrl = "https://raw.githubusercontent.com/Dosia124/randomistics/refs/heads/main/icons/logo_icon.png",
	EasingStyle = Enum.EasingStyle.Quint,
	NotificationSide = "Bottom Left",
}

local Theme = Library.Theme
local Elements, Sub = {}, {}

--// helpers
local function New(Class, Properties, Children)
	local Object = Instance.new(Class)
	if Object:IsA("GuiObject") then
		Object.BorderSizePixel = 0
	end
	if Object:IsA("GuiButton") then
		Object.AutoButtonColor = false
	end
	local Parent = Properties.Parent
	Properties.Parent = nil
	for Key, Value in Properties do
		Object[Key] = Value
	end
	for _, Child in Children or {} do
		Child.Parent = Object
	end
	Object.Parent = Parent
	return Object
end

local function Corner(Radius)
	return New("UICorner", { CornerRadius = UD(0, Radius or 4) })
end

local function Pad(X, Y)
	return New("UIPadding", { PaddingLeft = UD(0, X), PaddingRight = UD(0, X), PaddingTop = UD(0, Y), PaddingBottom = UD(0, Y) })
end

local function ListLayout(Padding, Horizontal)
	return New("UIListLayout", {
		Padding = UD(0, Padding),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = Horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		VerticalAlignment = Horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
	})
end

local function Tween(Object, Goal, Time)
	local Animation = TweenService:Create(Object, TweenInfo.new(Time or 0.22, Library.EasingStyle, Enum.EasingDirection.Out), Goal)
	Animation:Play()
	return Animation
end

--// a painter re-applies theme colors, so state dependent colors survive a theme change
local function Painter(Callback)
	table.insert(Library.Painters, Callback)
	Callback()
	return Callback
end

local function Paint(Object, Property, Key)
	Painter(function() Object[Property] = Theme[Key] end)
	return Object
end

function Library:SetTheme(Key, Color)
	Theme[Key] = Color
	for _, Callback in Library.Painters do
		Callback()
	end
end

local function MakeShadow(Parent, Blur, Spread, Transparency)
	local Ok, Shadow = pcall(Instance.new, "UIShadow")
	if not Ok then return nil end
	pcall(function()
		Shadow.BlurRadius = UD(0, Blur)
		Shadow.Spread = UFO(Spread, Spread)
		Shadow.Transparency = Transparency
	end)
	Shadow.Parent = Parent
	return Shadow
end

local function SetSafe(Object, Property, Value)
	if Object then pcall(function() Object[Property] = Value end) end
end

local GlowAlpha = 0.72

--// glow fades in and out instead of popping
local function GlowTo(Shadow, On)
	if Shadow then
		pcall(function()
			TweenService:Create(Shadow, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Transparency = On and GlowAlpha or 1 }):Play()
		end)
	end
end

local function Group(Properties, Children)
	Properties.BackgroundTransparency = 1
	return New("CanvasGroup", Properties, Children)
end

local function Frame(Properties, Children)
	Properties.BackgroundTransparency = Properties.BackgroundTransparency or (Properties.BackgroundColor3 and 0 or 1)
	return New("Frame", Properties, Children)
end

local function Text(Properties)
	Properties.BackgroundTransparency = 1
	Properties.FontFace = FontFace
	Properties.TextSize = math.round((Properties.TextSize or 12) * K)
	Properties.TextColor3 = Properties.TextColor3 or RGB(235, 235, 235)
	Properties.TextXAlignment = Properties.TextXAlignment or Enum.TextXAlignment.Left
	return New(Properties.Class or "TextLabel", (function() Properties.Class = nil return Properties end)())
end

local function Icon(Id, Size, Properties)
	Properties.BackgroundTransparency = 1
	Properties.Image = "rbxassetid://" .. tostring(Id)
	Properties.Size = UFO(Size, Size)
	return New(Properties.Class or "ImageLabel", (function() Properties.Class = nil return Properties end)())
end

--// accent gradient plus glow, shared by tabs, toggles, sliders and mode buttons
local function Accent(Object, Glow, Rotation)
	local Gradient = New("UIGradient", { Parent = Object, Rotation = Rotation or -90 })
	local Shadow = Glow and MakeShadow(Object, 8, 1, 1)
	Painter(function()
		Gradient.Color = CS(Theme.Accent:Lerp(RGB(0, 0, 0), 0.36), Theme.Accent)
		SetSafe(Shadow, "Color", Theme.Accent)
	end)
	return Gradient, Shadow
end

local function IsPress(Input)
	return Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch
end

local function Drag(Object, Callback)
	local Held = false
	Object.InputBegan:Connect(function(Input)
		if not IsPress(Input) then return end
		Held = true
		local First = true
		local function Update(Position)
			local Size = Object.AbsoluteSize
			Callback(
				math.clamp((Position.X - Object.AbsolutePosition.X) / math.max(Size.X, 1), 0, 1),
				math.clamp((Position.Y - Object.AbsolutePosition.Y) / math.max(Size.Y, 1), 0, 1),
				First
			)
			First = false
		end
		Update(Input.Position)
		local Moved, Ended
		Moved = UserInputService.InputChanged:Connect(function(Change)
			if Held and (Change.UserInputType == Enum.UserInputType.MouseMovement or Change.UserInputType == Enum.UserInputType.Touch) then
				Update(Change.Position)
			end
		end)
		Ended = UserInputService.InputEnded:Connect(function(Release)
			if IsPress(Release) then
				Held = false
				Moved:Disconnect()
				Ended:Disconnect()
			end
		end)
	end)
end

local function Movable(Object, Handle)
	table.insert(Library.Draggables, { Object = Object, Home = Object.Position })
	Handle.InputBegan:Connect(function(Input)
		if not IsPress(Input) then return end
		local Start, Origin = Input.Position, Object.Position
		local Moved, Ended
		Moved = UserInputService.InputChanged:Connect(function(Change)
			if Change.UserInputType == Enum.UserInputType.MouseMovement or Change.UserInputType == Enum.UserInputType.Touch then
				local Delta = Change.Position - Start
				Object.Position = Origin + Px(Delta.X, Delta.Y)
			end
		end)
		Ended = UserInputService.InputEnded:Connect(function(Release)
			if IsPress(Release) then
				Moved:Disconnect()
				Ended:Disconnect()
			end
		end)
	end)
end

--// remove any previous copy, including the old "Window" ScreenGui, so a stale menu can never sit over this one
local GuiParent = RunService:IsStudio() and Players.LocalPlayer.PlayerGui or (gethui and gethui() or Service("CoreGui"))
for _, Old in GuiParent:GetChildren() do
	if Old:IsA("ScreenGui") and (Old.Name == "Lumen" or (Old.Name == "Window" and Old:FindFirstChild("Canvas") and Old.Canvas:FindFirstChild("Sidebar"))) then
		Old:Destroy()
	end
end

Library.Version = "2.1 (scale " .. tostring(K) .. ")"
warn("[Lumen] loaded version " .. Library.Version)

Library.Mouse = Vector2.zero
UserInputService.InputChanged:Connect(function(Input)
	if Input.UserInputType == Enum.UserInputType.MouseMovement then
		Library.Mouse = Vector2.new(Input.Position.X, Input.Position.Y)
	end
end)

local Gui = New("ScreenGui", {
	Name = "Lumen",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = GuiParent,
})

--// popups form a stack so a dropdown inside a gear popup doesn't close its parent
local function CloseAbove(Index)
	for i = #Library.Popups, Index + 1, -1 do
		local Popup = table.remove(Library.Popups, i)
		Popup.Hide()
		if Popup.OnClose then Popup.OnClose() end
	end
end

local function Popup(Anchor, Width, Place, OnClose)
	local Object = { Anchor = Anchor, OnClose = OnClose, Serial = 0 }
	Object.Frame = Group({ Parent = Gui, Visible = false, GroupTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UFO(Width or 0, 0) })
	--// a button is the only thing that reliably swallows clicks meant for what is underneath
	New("TextButton", { Parent = Object.Frame, Text = "", BackgroundTransparency = 1, Size = UFS(1, 1) })

	--// the frame grows downward from its top edge, revealing content that is already laid out
	function Object.Show(Target)
		Object.Serial += 1
		local Mine = Object.Serial
		local Frame_ = Object.Frame
		Frame_.AutomaticSize = Enum.AutomaticSize.Y
		Frame_.GroupTransparency = 1
		Frame_.Position = Target
		Frame_.Visible = true
		task.spawn(function()
			RunService.Heartbeat:Wait()
			RunService.Heartbeat:Wait()
			if Object.Serial ~= Mine then return end
			local W, H = Frame_.AbsoluteSize.X, Frame_.AbsoluteSize.Y
			Frame_.AutomaticSize = Enum.AutomaticSize.None
			Frame_.Size = Px(W, 0)
			Tween(Frame_, { Size = Px(W, H), GroupTransparency = 0 }, 0.32).Completed:Once(function()
				if Object.Serial == Mine then Frame_.AutomaticSize = Enum.AutomaticSize.Y end
			end)
		end)
	end

	function Object.Hide()
		Object.Serial += 1
		local Mine = Object.Serial
		local Frame_ = Object.Frame
		if not Frame_.Visible then return end
		local W, H = Frame_.AbsoluteSize.X, Frame_.AbsoluteSize.Y
		Frame_.AutomaticSize = Enum.AutomaticSize.None
		Frame_.Size = Px(W, H)
		Tween(Frame_, { Size = Px(W, 0), GroupTransparency = 1 }, 0.22).Completed:Once(function()
			if Object.Serial == Mine then Frame_.Visible = false end
		end)
	end

	function Object.IsOpen()
		return table.find(Library.Popups, Object) ~= nil
	end

	function Object.Close()
		local Index = table.find(Library.Popups, Object)
		if Index then CloseAbove(Index - 1) end
	end

	function Object.Toggle()
		if Object.IsOpen() then
			return Object.Close()
		end
		local Keep = 0
		for i, Other in Library.Popups do
			if Anchor:IsDescendantOf(Other.Frame) then Keep = i end
		end
		CloseAbove(Keep)
		table.insert(Library.Popups, Object)
		if not Width then
			Object.Frame.Size = Px(Anchor.AbsoluteSize.X, 0)
		end
		Object.Frame.ZIndex = 20 + #Library.Popups
		Object.Show(Place(Anchor, Object.Frame))
		return true
	end

	return Object
end

local function Below(Anchor)
	return Px(Anchor.AbsolutePosition.X, Anchor.AbsolutePosition.Y + Anchor.AbsoluteSize.Y + 4 * K)
end

local function Inside(Object, Point)
	local P, S = Object.AbsolutePosition, Object.AbsoluteSize
	return Point.X >= P.X and Point.X <= P.X + S.X and Point.Y >= P.Y and Point.Y <= P.Y + S.Y
end

UserInputService.InputBegan:Connect(function(Input)
	if not IsPress(Input) then return end
	local Keep = 0
	for i, Object in Library.Popups do
		if Inside(Object.Frame, Input.Position) or Inside(Object.Anchor, Input.Position) then Keep = i end
	end
	CloseAbove(Keep)
end)

local function FocusRing(Holder, Box)
	local Ring = New("UIStroke", { Parent = Holder, Thickness = 1, Transparency = 1 })
	Painter(function() Ring.Color = Theme.Accent end)
	Box.Focused:Connect(function() Tween(Ring, { Transparency = 0.15 }, 0.2) end)
	Box.FocusLost:Connect(function() Tween(Ring, { Transparency = 1 }, 0.2) end)
end

local function Lift(Color)
	return Color:Lerp(RGB(255, 255, 255), 0.07)
end

--// subtle hover for any filled control; Base is read live so theme changes still apply
local function Hover(Object, Base)
	Object.MouseEnter:Connect(function() Tween(Object, { BackgroundColor3 = Lift(Base()) }, 0.12) end)
	Object.MouseLeave:Connect(function() Tween(Object, { BackgroundColor3 = Base() }, 0.12) end)
end

local function Panel(Parent, Padding, Gap)
	local Object = Frame({ Parent = Parent, BackgroundColor3 = Theme.Background, Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, {
		Corner(5), Pad(Padding, Padding), ListLayout(Gap),
	})
	Paint(Object, "BackgroundColor3", "Background")
	Paint(New("UIStroke", { Parent = Object }), "Color", "Outline")
	MakeShadow(Object, 14, 1, 0.7)
	return Object
end

--// config registry
local function Register(Section, Name, Flag, Get, Set)
	Library.Config[Flag or (Section.Path .. "/" .. Name)] = { Get = Get, Set = Set }
end

local function Searchable(Section, Object, Name)
	if Section.Hidden then return end
	table.insert(Library.Searchable, { Frame = Object, Text = Name, Section = Section })
end

local function Block(Section, Height)
	return Frame({ Parent = Section.Content, Size = UD2(1, 0, 0, Height or 0), AutomaticSize = Height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y })
end

local function Field(Parent, Y, Height)
	local Object = Frame({ Parent = Parent, BackgroundColor3 = Theme.Other, Position = UFO(0, Y), Size = UD2(1, 0, 0, Height or 22) }, { Corner(4) })
	Paint(Object, "BackgroundColor3", "Other")
	return Object
end

local function NewSection(Path, Content, Parent)
	return setmetatable({ Path = Path, Content = Content, Frame = Parent }, { __index = Elements })
end

--// label row and attachments
function Elements:Label(Properties)
	local Row = Block(self, 14)
	local Left = Frame({ Parent = Row, Size = UFS(1, 1) }, { ListLayout(9, true) })
	local Right = Frame({ Parent = Row, Size = UFS(1, 1) }, { ListLayout(5, true) })
	Right.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local Title = Text({ Parent = Left, LayoutOrder = 2, Text = Properties.Text or "", AutomaticSize = Enum.AutomaticSize.X, Size = UFS(0, 1) })
	Searchable(self, Row, Title.Text)
	return setmetatable({ Section = self, Row = Row, Left = Left, Right = Right, Title = Title, Text = Title.Text }, { __index = Sub })
end

function Elements:Paragraph(Properties)
	local Object = Text({ Parent = self.Content, Text = Properties.Text or "", TextWrapped = true, Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Searchable(self, Object, Object.Text)
	return { Set = function(Value) Object.Text = Value end }
end

function Elements:Toggle(Properties)
	local Label = self:Label({ Text = Properties.Name or Properties.Text })
	local Toggle = Label:Toggle(Properties)
	return setmetatable(Toggle, { __index = Label })
end

function Sub:Toggle(Properties)
	local Toggle = { State = Properties.State == true }
	local Button = New("TextButton", { Parent = self.Left, LayoutOrder = 1, Text = "", Size = UFO(24, 13), BackgroundColor3 = Theme.Other }, { Corner(7) })
	local Fill = Frame({ Parent = Button, BackgroundColor3 = RGB(255, 255, 255), Size = UFS(1, 1) }, { Corner(7) })
	local _, Glow = Accent(Fill, true)
	local Knob = Frame({ Parent = Button, BackgroundColor3 = RGB(90, 90, 92), AnchorPoint = V2(0, 0.5), Size = UFO(9, 9), ZIndex = 2 }, { Corner(9) })

	local Render = Painter(function()
		local On = Toggle.State
		Button.BackgroundColor3 = Theme.Other
		GlowTo(Glow, On)
		Tween(Fill, { BackgroundTransparency = On and 0 or 1 }, 0.25)
		Tween(Knob, { Position = UD2(0, On and 13 or 2, 0.5, 0), BackgroundColor3 = On and RGB(8, 8, 9) or RGB(90, 90, 92) }, 0.25)
	end)

	function Toggle.Set(State)
		if State == nil then State = not Toggle.State end
		Toggle.State = State
		Render()
		if Properties.Callback then Properties.Callback(State) end
	end

	Button.Activated:Connect(function() Toggle.Set() end)
	Button.MouseButton1Down:Connect(function() Tween(Knob, { Size = UFO(11, 9) }, 0.1) end)
	for _, Signal in { Button.MouseButton1Up, Button.MouseLeave } do
		Signal:Connect(function() Tween(Knob, { Size = UFO(9, 9) }, 0.15) end)
	end
	self.Title.Active = true
	self.Title.InputBegan:Connect(function(Input)
		if IsPress(Input) then Toggle.Set() end
	end)
	self.Title.MouseEnter:Connect(function() Tween(self.Title, { TextTransparency = 0 }, 0.1) end)
	self.Title.MouseLeave:Connect(function() Tween(self.Title, { TextTransparency = 0.12 }, 0.1) end)
	self.Title.TextTransparency = 0.12
	Register(self.Section, self.Text, Properties.Flag, function() return Toggle.State end, Toggle.Set)
	if Toggle.State then Toggle.Set(true) end
	return Toggle
end

function Sub:Tooltip(Message)
	local Tip = Text({ Parent = Gui, Text = Message, Visible = false, ZIndex = 100, AutomaticSize = Enum.AutomaticSize.XY })
	Tip.BackgroundTransparency = 1
	Tip.TextTransparency = 1
	Corner(4).Parent = Tip
	Pad(8, 5).Parent = Tip
	local Ring = New("UIStroke", { Parent = Tip, Transparency = 1 })
	Paint(Tip, "BackgroundColor3", "Other")
	Paint(Ring, "Color", "Outline")
	local Follow
	local function Place()
		Tip.Position = Px(Library.Mouse.X + 14 * K, Library.Mouse.Y + 16 * K)
	end
	self.Row.MouseEnter:Connect(function()
		Place()
		Tip.Visible = true
		Tween(Tip, { BackgroundTransparency = 0, TextTransparency = 0 }, 0.15)
		Tween(Ring, { Transparency = 0 }, 0.15)
		if Follow then Follow:Disconnect() end
		Follow = RunService.RenderStepped:Connect(Place)
	end)
	self.Row.MouseLeave:Connect(function()
		if Follow then Follow:Disconnect() Follow = nil end
		Tween(Tip, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.12)
		Tween(Ring, { Transparency = 1 }, 0.12).Completed:Once(function()
			if not Follow then Tip.Visible = false end
		end)
	end)
	return self
end

local KeyNames = { MouseButton1 = "Mouse Left", MouseButton2 = "Mouse Right", MouseButton3 = "Mouse Middle" }

function Sub:Keybind(Properties)
	local Keybind = { Key = Properties.Key, Type = Properties.Type or "Toggle", State = false }
	local Button = Text({ Class = "TextButton", Parent = self.Right, Text = "", TextTransparency = 0.45, AutomaticSize = Enum.AutomaticSize.X, Size = UFS(0, 1) })
	local Listening = false

	local function Fire(State)
		Keybind.State = State
		if Properties.Callback then Properties.Callback(State) end
	end

	function Keybind.Set(Key)
		Keybind.Key = Key
		Button.Text = "[" .. (Key and (KeyNames[Key.Name] or Key.Name) or "None") .. "]"
	end

	local Menu = Popup(Button, 62, function(Anchor)
		return Px(Anchor.AbsolutePosition.X + Anchor.AbsoluteSize.X - 62 * K, Anchor.AbsolutePosition.Y + Anchor.AbsoluteSize.Y + 4 * K)
	end)
	local Holder = Panel(Menu.Frame, 5, 0)
	local Stack = Frame({ Parent = Holder, Size = UD2(1, 0, 0, 72) })
	local Slide = Frame({ Parent = Stack, BackgroundColor3 = RGB(255, 255, 255), Size = UD2(1, 0, 0, 22) }, { Corner(5) })
	local _, SlideGlow = Accent(Slide, true)
	GlowTo(SlideGlow, true)
	local Modes = {}

	local function Render()
		for Name, Mode in Modes do
			local Active = Keybind.Type == Name
			if Active then Tween(Slide, { Position = UD2(0, 0, 0, Mode.Y) }, 0.28) end
			Tween(Mode.Button, { TextTransparency = Active and 0 or 0.5, TextColor3 = Active and RGB(8, 8, 9) or RGB(255, 255, 255) }, 0.2)
		end
	end

	function Keybind.SetType(Type)
		Keybind.Type = Type
		Render()
		if Type == "Always" then
			Fire(true)
		elseif Keybind.State then
			Fire(false)
		end
	end

	for Order, Name in { "Hold", "Toggle", "Always" } do
		local Y = (Order - 1) * 25
		local Mode = Text({ Class = "TextButton", Parent = Stack, Text = Name, TextXAlignment = Enum.TextXAlignment.Center, Position = UD2(0, 0, 0, Y), Size = UD2(1, 0, 0, 22), ZIndex = 2 })
		Modes[Name] = { Button = Mode, Y = Y }
		Mode.MouseEnter:Connect(function()
			if Keybind.Type ~= Name then Tween(Mode, { TextTransparency = 0.1 }) end
		end)
		Mode.MouseLeave:Connect(function()
			if Keybind.Type ~= Name then Tween(Mode, { TextTransparency = 0.5 }) end
		end)
		Mode.Activated:Connect(function() Keybind.SetType(Name) end)
	end
	Painter(Render)

	Button.Activated:Connect(function()
		task.defer(function()
			Listening = true
			Button.Text = "[...]"
		end)
	end)
	Button.MouseButton2Click:Connect(Menu.Toggle)
	Button.MouseEnter:Connect(function() if not Listening then Tween(Button, { TextTransparency = 0.1 }) end end)
	Button.MouseLeave:Connect(function() Tween(Button, { TextTransparency = 0.45 }) end)

	UserInputService.InputBegan:Connect(function(Input, Processed)
		local Code = Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode or Input.UserInputType
		if Listening then
			if Code == Enum.UserInputType.MouseMovement then return end
			Listening = false
			if Code == Enum.KeyCode.Escape or Code == Enum.KeyCode.Backspace then
				Keybind.Set(nil)
			elseif Input.UserInputType == Enum.UserInputType.Keyboard or KeyNames[Code.Name] then
				Keybind.Set(Code)
			else
				Keybind.Set(Keybind.Key)
			end
			return
		end
		if Processed or Code ~= Keybind.Key or Keybind.Type == "Always" then return end
		Fire(Keybind.Type == "Hold" or not Keybind.State)
	end)
	UserInputService.InputEnded:Connect(function(Input)
		if Keybind.Type == "Hold" and Keybind.State and (Input.KeyCode == Keybind.Key or Input.UserInputType == Keybind.Key) then
			Fire(false)
		end
	end)

	Keybind.Set(Keybind.Key)
	Register(self.Section, self.Text .. " key", Properties.Flag, function()
		return { Key = Keybind.Key, Type = Keybind.Type }
	end, function(Value)
		Keybind.Set(Value.Key)
		Keybind.SetType(Value.Type)
	end)
	if Keybind.Type == "Always" then Fire(true) end
	return Keybind
end

--// dropdown body, shared by Dropdown, List and the colorpicker mode selector
local function OptionList(Parent, Order, Height, Search, Selected, Choose)
	local Object = { Options = {}, Buttons = {} }
	local Box
	if Search then
		local Holder = Field(Parent, 0, 22)
		Holder.LayoutOrder = Order
		Icon(Icons.Search, 12, { Parent = Holder, Position = UFO(7, 5), ImageTransparency = 0.3 })
		Box = Text({ Class = "TextBox", Parent = Holder, Text = "", PlaceholderText = "Search...", ClearTextOnFocus = false, Position = UFO(26, 0), Size = UD2(1, -30, 1, 0) })
		FocusRing(Holder, Box)
	end
	local Scroll = New("ScrollingFrame", {
		Parent = Parent, LayoutOrder = Order + 1, Size = UD2(1, 0, 0, Height), CanvasSize = UFO(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 2,
	}, { Corner(4), Pad(9, 4), ListLayout(0) })
	Painter(function()
		Scroll.BackgroundColor3 = Theme.Other
		Scroll.ScrollBarImageColor3 = Theme.Accent
	end)

	function Object.Render()
		for Option, Button in Object.Buttons do
			local Active = Selected(Option)
			Tween(Button, { TextColor3 = Active and Theme.Accent or RGB(235, 235, 235), TextTransparency = Active and 0 or 0.4 }, 0.15)
			Button.Visible = not Box or string.find(string.lower(Option), string.lower(Box.Text), 1, true) ~= nil
		end
	end

	function Object.Update(Options)
		for _, Button in Object.Buttons do Button:Destroy() end
		Object.Buttons = {}
		for Order2, Option in Options do
			local Button = Text({ Class = "TextButton", Parent = Scroll, LayoutOrder = Order2, Text = Option, Size = UD2(1, 0, 0, 18) })
			Button.Activated:Connect(function() Choose(Option) end)
			Button.MouseEnter:Connect(function() if not Selected(Option) then Tween(Button, { TextTransparency = 0.1 }, 0.1) end end)
			Button.MouseLeave:Connect(function() if not Selected(Option) then Tween(Button, { TextTransparency = 0.4 }, 0.1) end end)
			Object.Buttons[Option] = Button
		end
		Object.Options = Options
		Object.Render()
	end

	if Box then Box:GetPropertyChangedSignal("Text"):Connect(Object.Render) end
	Painter(Object.Render)
	return Object
end

local function Selector(Section, Properties, Inline)
	local Dropdown = { Multi = Properties.Multi == true }
	Dropdown.Value = Properties.Value or (Dropdown.Multi and {} or (Properties.Options or {})[1] or "")
	local Root = Block(Section)
	local Title = Text({ Parent = Root, Text = Properties.Name or "", Size = UD2(1, 0, 0, 12) })
	local List, Display

	local function Selected(Option)
		if Dropdown.Multi then return table.find(Dropdown.Value, Option) ~= nil end
		return Dropdown.Value == Option
	end

	local Menu
	function Dropdown.Set(Value)
		Dropdown.Value = Value
		if Display then
			Display.Text = Dropdown.Multi and (#Value > 0 and table.concat(Value, ", ") or "None") or tostring(Value)
		end
		if List then List.Render() end
		if Properties.Callback then Properties.Callback(Value) end
	end

	local function Choose(Option)
		if not Dropdown.Multi then
			Dropdown.Set(Option)
			if Menu then Menu.Close() end
			return
		end
		local Copy = table.clone(Dropdown.Value)
		local Index = table.find(Copy, Option)
		if Index then table.remove(Copy, Index) else table.insert(Copy, Option) end
		Dropdown.Set(Copy)
	end

	local Count = #(Properties.Options or {})
	if Inline then
		local Holder = Frame({ Parent = Root, Position = UFO(0, 19), Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, { ListLayout(4) })
		List = OptionList(Holder, 1, Properties.Height or 100, Properties.Search ~= false, Selected, Choose)
	else
		local Button = Field(Root, 18, 22)
		Hover(Button, function() return Theme.Other end)
		Display = Text({ Parent = Button, Position = UFO(9, 0), Size = UD2(1, -32, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
		local Arrow = Icon(Icons.Chevron, 11, { Parent = Button, AnchorPoint = V2(0.5, 0.5), Position = UD2(1, -13, 0.5, 0) })
		Menu = Popup(Button, nil, Below, function() Tween(Arrow, { Rotation = 0 }) end)
		local Holder = Panel(Menu.Frame, 5, 4)
		List = OptionList(Holder, 1, math.clamp(Count, 1, 5) * 18 + 8, Properties.Search, Selected, Choose)
		New("TextButton", { Parent = Button, Text = "", BackgroundTransparency = 1, Size = UFS(1, 1) }).Activated:Connect(function()
			if Menu.Toggle() then Tween(Arrow, { Rotation = 180 }) end
		end)
	end

	function Dropdown.UpdateOptions(Options)
		List.Update(Options)
		if Dropdown.Multi then
			local Kept = {}
			for _, Option in Dropdown.Value do
				if table.find(Options, Option) then table.insert(Kept, Option) end
			end
			Dropdown.Set(Kept)
		elseif not table.find(Options, Dropdown.Value) then
			Dropdown.Set(Options[1] or "")
		end
	end

	List.Update(Properties.Options or {})
	Dropdown.Set(Dropdown.Value)
	Searchable(Section, Root, Title.Text)
	if not Properties.NoSave then
		Register(Section, Title.Text, Properties.Flag, function() return Dropdown.Value end, Dropdown.Set)
	end
	return Dropdown
end

function Elements:Dropdown(Properties) return Selector(self, Properties, false) end
function Elements:List(Properties) return Selector(self, Properties, true) end

--// colorpicker
function Sub:Colorpicker(Properties)
	local Picker = { Color = Properties.Color or Theme.Accent, Transparency = Properties.Transparency or 0, Mode = "None" }
	local H, S, V = Picker.Color:ToHSV()
	local Swatch = New("TextButton", { Parent = self.Right, Text = "", Size = UFO(12, 12) }, { Corner(6) })

	local Menu = Popup(Swatch, 198, function(Anchor)
		return Px(Anchor.AbsolutePosition.X + Anchor.AbsoluteSize.X - 198 * K, Anchor.AbsolutePosition.Y + Anchor.AbsoluteSize.Y + 6 * K)
	end)
	local Body = Panel(Menu.Frame, 10, 10)

	local Top = Frame({ Parent = Body, LayoutOrder = 1, Size = UD2(1, 0, 0, 126) })
	local Square = Frame({ Parent = Top, BackgroundColor3 = RGB(255, 0, 0), Size = UFO(155, 126) })
	local function Layer(Color, Rotation)
		Frame({ Parent = Square, BackgroundColor3 = Color, Size = UFS(1, 1) }, {
			New("UIGradient", { Rotation = Rotation, Transparency = NumberSequence.new(0, 1) }),
		})
	end
	Layer(RGB(255, 255, 255), 0)
	Layer(RGB(0, 0, 0), -90)
	local Cursor = Frame({ Parent = Square, AnchorPoint = V2(0.5, 0.5), Size = UFO(6, 6), ZIndex = 3 }, { Corner(6), New("UIStroke", { Color = RGB(0, 0, 0), Thickness = 1.5 }) })

	local HueKeys = {}
	for i = 0, 6 do
		table.insert(HueKeys, CSK(i / 6, Color3.fromHSV((i % 6) / 6, 1, 1)))
	end
	local Hue = Frame({ Parent = Top, BackgroundColor3 = RGB(255, 255, 255), Position = UFO(164, 0), Size = UFO(14, 126) }, {
		Corner(3), New("UIGradient", { Rotation = 90, Color = CS(HueKeys) }),
	})
	local HueLine = Frame({ Parent = Hue, BackgroundColor3 = RGB(0, 0, 0), AnchorPoint = V2(0, 0.5), Size = UD2(1, 0, 0, 2) })

	local Alpha = Frame({ Parent = Body, LayoutOrder = 2, BackgroundColor3 = RGB(255, 255, 255), Size = UD2(1, 0, 0, 13) }, { Corner(4) })
	local AlphaFade = New("UIGradient", { Parent = Alpha })
	local AlphaLine = Frame({ Parent = Alpha, BackgroundColor3 = RGB(0, 0, 0), AnchorPoint = V2(0.5, 0), Size = UD2(0, 2, 1, 0) })

	local Entry = Field(Body, 0, 24)
	Entry.LayoutOrder = 3
	local Box = Text({ Class = "TextBox", Parent = Entry, Text = "", ClearTextOnFocus = false, Position = UFO(9, 0), Size = UD2(1, -32, 1, 0) })
	FocusRing(Entry, Box)
	Icon(Icons.Pencil, 11, { Parent = Entry, Position = UD2(1, -20, 0, 7), ImageTransparency = 0.4 })

	local function Update()
		Picker.Color = Color3.fromHSV(H, S, V)
		Square.BackgroundColor3 = Color3.fromHSV(H, 1, 1)
		Cursor.Position = UFS(S, 1 - V)
		HueLine.Position = UFS(0, H)
		AlphaFade.Color = CS(Theme.Background, Picker.Color)
		AlphaLine.Position = UFS(1 - Picker.Transparency, 0)
		Swatch.BackgroundColor3 = Picker.Color
		Swatch.BackgroundTransparency = Picker.Transparency
		if not Box:IsFocused() then
			local C = Picker.Color
			Box.Text = string.format("%d, %d, %d, %s", math.round(C.R * 255), math.round(C.G * 255), math.round(C.B * 255), tostring(math.round((1 - Picker.Transparency) * 100) / 100))
		end
		if Properties.Callback then Properties.Callback(Picker.Color, Picker.Transparency) end
	end

	function Picker.Set(Color, Transparency)
		if Color then H, S, V = Color:ToHSV() end
		Picker.Transparency = math.clamp(Transparency or Picker.Transparency, 0, 1)
		Update()
	end

	Box.FocusLost:Connect(function()
		local R, G, B, A = string.match(Box.Text, "(%d+)%D+(%d+)%D+(%d+)[,%s]*([%d%.]*)")
		if R then
			Picker.Set(RGB(math.min(tonumber(R), 255), math.min(tonumber(G), 255), math.min(tonumber(B), 255)), 1 - (tonumber(A) or 1))
		else
			Update()
		end
	end)
	Drag(Square, function(X, Y) S, V = X, 1 - Y Update() end)
	Drag(Hue, function(_, Y) H = math.min(Y, 0.999) Update() end)
	Drag(Alpha, function(X) Picker.Transparency = 1 - X Update() end)

	local Connection
	local ModeSection = NewSection("Picker", Frame({ Parent = Body, LayoutOrder = 4, Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y }), Body)
	ModeSection.Hidden = true
	Selector(ModeSection, { Name = "", Multi = true, Options = { "Rainbow", "Fading" }, Value = {}, NoSave = true, Callback = function(List)
		Picker.Modes = List
		if Connection then Connection:Disconnect() Connection = nil end
		if #List == 0 then return end
		local Rainbow, Fading = table.find(List, "Rainbow"), table.find(List, "Fading")
		Connection = RunService.Heartbeat:Connect(function(Delta)
			if Rainbow then H = (H + Delta * 0.2) % 1 end
			if Fading then Picker.Transparency = (math.sin(os.clock() * 2) + 1) / 2 * 0.9 end
			Update()
		end)
	end })
	--// the mode selector has no caption, so pull it up over the empty title row
	local Root = ModeSection.Content:FindFirstChildOfClass("Frame")
	Root.Position = UFO(0, -18)
	ModeSection.Content.AutomaticSize = Enum.AutomaticSize.None
	ModeSection.Content.Size = UD2(1, 0, 0, 22)

	Swatch.Activated:Connect(Menu.Toggle)
	Update()
	Register(self.Section, self.Text .. " color " .. #self.Right:GetChildren(), Properties.Flag, function()
		return { Color = Picker.Color, Transparency = Picker.Transparency }
	end, function(Value) Picker.Set(Value.Color, Value.Transparency) end)
	return Picker
end

function Sub:Gear()
	local Button = Icon(Icons.Gear, 12, { Class = "ImageButton", Parent = self.Right, AnchorPoint = V2(0.5, 0.5), ImageTransparency = 0.4 })
	local Open = false
	local Menu = Popup(Button, 180, function(Anchor)
		--// opens beside the window, level with the row
		local Window = Library.Canvas
		return Px(Window.AbsolutePosition.X + Window.AbsoluteSize.X - 20 * K, Anchor.AbsolutePosition.Y + 14 * K)
	end, function()
		Open = false
		Tween(Button, { Rotation = 0, ImageTransparency = 0.4, ImageColor3 = RGB(255, 255, 255) }, 0.3)
	end)
	local Body = Panel(Menu.Frame, 9, 9)
	Button.Activated:Connect(function()
		if Menu.Toggle() then
			Open = true
			Tween(Button, { Rotation = 90, ImageTransparency = 0, ImageColor3 = Theme.Accent }, 0.35)
		end
	end)
	Button.MouseEnter:Connect(function() if not Open then Tween(Button, { ImageTransparency = 0.05, Rotation = 25 }, 0.25) end end)
	Button.MouseLeave:Connect(function() if not Open then Tween(Button, { ImageTransparency = 0.4, Rotation = 0 }, 0.25) end end)
	local Inner = NewSection(self.Section.Path .. "/" .. self.Text, Body, Body)
	Inner.Hidden = true
	return Inner
end

--// sliders
local function Bar(Parent, Y)
	local Track = Field(Parent, Y, 10)
	Track.UICorner.CornerRadius = UD(1, 0)
	local Fill = Frame({ Parent = Track, BackgroundColor3 = RGB(255, 255, 255), Size = UFO(10, 10) }, { Corner(10) })
	local _, FillGlow = Accent(Fill, true)
	GlowTo(FillGlow, true)
	local function Knob()
		local Dot = Frame({ Parent = Track, BackgroundColor3 = Theme.Background, AnchorPoint = V2(0.5, 0.5), Size = UFO(6, 6), ZIndex = 3 }, { Corner(6) })
		Track.MouseEnter:Connect(function() Tween(Dot, { Size = UFO(8, 8) }, 0.15) end)
		Track.MouseLeave:Connect(function() Tween(Dot, { Size = UFO(6, 6) }, 0.15) end)
		local Ring = New("UIStroke", { Parent = Dot, Thickness = 2 })
		Painter(function()
			Dot.BackgroundColor3 = Theme.Background
			Ring.Color = Theme.Accent
		end)
		return Dot
	end
	return Track, Fill, Knob
end

--// knobs travel between the two rounded ends, so they stay visible at 0
local function At(Alpha)
	return UD2(Alpha, 5 - 10 * Alpha, 0.5, 0)
end

local function Numeric(Properties)
	local Min, Max, Step = Properties.Min or 0, Properties.Max or 100, Properties.Increment or 1
	local function Snap(Value)
		return math.clamp(math.round(Value / Step) * Step, Min, Max)
	end
	local function Show(Value)
		if Properties.Format then return Properties.Format(Value) end
		return tostring(math.round(Value * 1000) / 1000) .. (Properties.Suffix or "")
	end
	local function Alpha(Value)
		return Max > Min and (Value - Min) / (Max - Min) or 0
	end
	return Snap, Show, Alpha, function(A) return Min + (Max - Min) * A end
end

local function SliderInto(Section, Root, Properties)
	local Snap, Show, Alpha, From = Numeric(Properties)
	local Slider = {}
	Text({ Parent = Root, Text = Properties.Name or "", Size = UD2(1, 0, 0, 12) })
	local Amount = Text({ Parent = Root, Size = UD2(1, 0, 0, 12), TextXAlignment = Enum.TextXAlignment.Right })
	local Track, Fill, Knob = Bar(Root, 19)
	local Dot = Knob()

	function Slider.Set(Value)
		Slider.Value = Snap(Value)
		local A = Alpha(Slider.Value)
		Tween(Fill, { Size = UD2(A, 10 - 10 * A, 1, 0) }, 0.08)
		Tween(Dot, { Position = At(A) }, 0.08)
		Amount.Text = Show(Slider.Value)
		if Properties.Callback then Properties.Callback(Slider.Value) end
	end

	Drag(Track, function(X) Slider.Set(From(X)) end)
	Slider.Set(Properties.Value or Properties.Min or 0)
	Register(Section, Properties.Name, Properties.Flag, function() return Slider.Value end, Slider.Set)
	return Slider
end

function Elements:Slider(Properties)
	local Root = Block(self, 29)
	Searchable(self, Root, Properties.Name or "")
	return SliderInto(self, Root, Properties)
end

function Elements:DualSlider(First, Second)
	local Root = Block(self, 29)
	Searchable(self, Root, (First.Name or "") .. " " .. (Second.Name or ""))
	local A = Frame({ Parent = Root, Size = UD2(0.5, -5, 1, 0) })
	local B = Frame({ Parent = Root, Position = UD2(0.5, 5, 0, 0), Size = UD2(0.5, -5, 1, 0) })
	return SliderInto(self, A, First), SliderInto(self, B, Second)
end

function Elements:RangeSlider(Properties)
	local Snap, Show, Alpha, From = Numeric(Properties)
	local Range = {}
	local Root = Block(self, 29)
	Text({ Parent = Root, Text = Properties.Name or "", Size = UD2(1, 0, 0, 12) })
	local Amount = Text({ Parent = Root, Size = UD2(1, 0, 0, 12), TextXAlignment = Enum.TextXAlignment.Right })
	local Track, Fill, Knob = Bar(Root, 19)
	local Low, High = Knob(), Knob()

	function Range.Set(A, B)
		A, B = Snap(A), Snap(B)
		if A > B then A, B = B, A end
		Range.Low, Range.High = A, B
		local X, Y = Alpha(A), Alpha(B)
		Tween(Fill, { Position = UD2(X, -10 * X, 0, 0), Size = UD2(Y - X, 10 - 10 * (Y - X), 1, 0) }, 0.08)
		Tween(Low, { Position = At(X) }, 0.08)
		Tween(High, { Position = At(Y) }, 0.08)
		Amount.Text = Show(A) .. " - " .. Show(B)
		if Properties.Callback then Properties.Callback(A, B) end
	end

	local Active = 1
	Drag(Track, function(X, _, First)
		if First then
			local Low_, High_ = Alpha(Range.Low), Alpha(Range.High)
			if Low_ == High_ then
				Active = X > High_ and 2 or 1
			else
				Active = math.abs(X - Low_) <= math.abs(X - High_) and 1 or 2
			end
		end
		local Value = From(X)
		if Active == 1 then
			Range.Set(math.min(Value, Range.High), Range.High)
		else
			Range.Set(Range.Low, math.max(Value, Range.Low))
		end
	end)

	Range.Set(Properties.Low or Properties.Min or 0, Properties.High or Properties.Max or 100)
	Searchable(self, Root, Properties.Name or "")
	Register(self, Properties.Name, Properties.Flag, function() return { Range.Low, Range.High } end, function(V) Range.Set(V[1], V[2]) end)
	return Range
end

function Elements:Input(Properties)
	local Input = { Value = Properties.Value or "" }
	local Titled = Properties.Name and Properties.Name ~= ""
	local Root = Block(self, Titled and 40 or 22)
	if Titled then Text({ Parent = Root, Text = Properties.Name, Size = UD2(1, 0, 0, 12) }) end
	local Holder = Field(Root, Titled and 18 or 0, 22)
	local Box = Text({ Class = "TextBox", Parent = Holder, Text = Input.Value, PlaceholderText = Properties.Placeholder or "Type here...", ClearTextOnFocus = false, ClipsDescendants = true, Position = UFO(9, 0), Size = UD2(1, -32, 1, 0) })
	FocusRing(Holder, Box)
	Icon(Icons.Pencil, 11, { Parent = Holder, Position = UD2(1, -20, 0, 6), ImageTransparency = 0.4 })

	function Input.Set(Value)
		Input.Value = Value
		Box.Text = Value
		if Properties.Callback then Properties.Callback(Value) end
	end

	Box.FocusLost:Connect(function() Input.Set(Box.Text) end)
	Searchable(self, Root, Properties.Name or "")
	if not Properties.NoSave then
		Register(self, Properties.Name, Properties.Flag, function() return Input.Value end, Input.Set)
	end
	return Input
end

--// Button({ Name, Callback }) or Button(first, second) for a split row
function Elements:Button(...)
	local Buttons = { ... }
	local Root = Block(self, 22)
	for i, Properties in Buttons do
		local Count = #Buttons
		local Button = Text({ Class = "TextButton", Parent = Root, Text = Properties.Name, TextXAlignment = Enum.TextXAlignment.Center,
			Position = UD2((i - 1) / Count, i > 1 and 5 or 0, 0, 0), Size = UD2(1 / Count, Count > 1 and -5 or 0, 1, 0) })
		Button.BackgroundTransparency = 0
		Corner(4).Parent = Button
		Paint(Button, "BackgroundColor3", "Other")
		Hover(Button, function() return Theme.Other end)
		local Press = New("UIScale", { Parent = Button })
		Button.MouseButton1Down:Connect(function() Tween(Press, { Scale = 0.96 }, 0.08) end)
		for _, Signal in { Button.MouseButton1Up, Button.MouseLeave } do
			Signal:Connect(function() Tween(Press, { Scale = 1 }, 0.18) end)
		end
		Button.ClipsDescendants = true
		Button.MouseButton1Down:Connect(function()
			Tween(Button, { TextColor3 = Theme.Accent }, 0.1)
			local Width = Button.AbsoluteSize.X * 1.15
			local Ripple = Frame({ Parent = Button, BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.65, AnchorPoint = V2(0.5, 0.5), Position = UFS(0.5, 0.5), Size = Px(0, 0) },
				{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
			Tween(Ripple, { Size = Px(Width, Width), BackgroundTransparency = 1 }, 0.55)
			task.delay(0.6, function() Ripple:Destroy() end)
		end)
		for _, Signal in { Button.MouseButton1Up, Button.MouseLeave } do
			Signal:Connect(function() Tween(Button, { TextColor3 = RGB(235, 235, 235) }, 0.4) end)
		end
		Button.Activated:Connect(function()
			if Properties.Callback then Properties.Callback() end
		end)
	end
	Searchable(self, Root, Buttons[1].Name)
	return Root
end

--// notifications: Notify("text") or Notify({ Title = "Success!", Text = "...", Duration = 3 })
local Toasts, ToastCount = nil, 0
local BoldFace = Font.new("rbxassetid://12187365364", Enum.FontWeight.Bold)

function Library:Notify(Arg, Duration)
	local Title, Message
	if type(Arg) == "table" then
		Title, Message, Duration = Arg.Title, Arg.Text or Arg.Message or "", Arg.Duration or Duration
	else
		Message = tostring(Arg)
	end
	Duration = Duration or 3

	if not Toasts then
		Toasts = Frame({ Parent = Gui, Size = UD2(0, 190, 1, -24), ZIndex = 90 }, { ListLayout(7) })
	end
	local Side = Library.NotificationSide
	local Right, Bottom = string.find(Side, "Right") ~= nil, string.find(Side, "Bottom") ~= nil
	Toasts.AnchorPoint = V2(Right and 1 or 0, 0)
	Toasts.Position = UD2(Right and 1 or 0, Right and -12 or 12, 0, 12)
	Toasts.UIListLayout.VerticalAlignment = Bottom and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
	Toasts.UIListLayout.HorizontalAlignment = Right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left

	--// the whole box travels in from beyond the screen edge, nothing is clipped on the way
	local Travel = (12 + 190 + 20) * K * (Right and 1 or -1)
	ToastCount += 1
	local Holder = Frame({ Parent = Toasts, LayoutOrder = ToastCount, Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local Box = Frame({ Parent = Holder, BackgroundColor3 = Theme.Other, Position = Px(Travel, 0), Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y },
		{ Corner(6), Pad(10, 9), ListLayout(2) })
	Paint(Box, "BackgroundColor3", "Other")
	if Title then
		local Head = Text({ Parent = Box, LayoutOrder = 1, Text = Title, Size = UD2(1, 0, 0, 14) })
		Head.FontFace = BoldFace
	end
	Text({ Parent = Box, LayoutOrder = 2, Text = Message, TextWrapped = true, TextTransparency = 0.1, Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y })

	TweenService:Create(Box, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UD2(0, 0, 0, 0) }):Play()
	task.delay(Duration, function()
		TweenService:Create(Box, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Position = Px(Travel, 0) }):Play()
		task.wait(0.45)
		--// then the gap closes smoothly instead of the stack jumping
		local Size = Holder.AbsoluteSize
		Holder.AutomaticSize = Enum.AutomaticSize.None
		Holder.Size = Px(Size.X, Size.Y)
		Tween(Holder, { Size = Px(Size.X, 0) }, 0.3).Completed:Wait()
		Holder:Destroy()
	end)
end

--// window
function Library:Window()
	local Window = { Pages = {} }
	local Canvas = Frame({ Parent = Gui, BackgroundColor3 = Theme.Background, AnchorPoint = V2(0.5, 0.5), Position = UFS(0.5, 0.5), Size = UFO(590, 420) }, {
		Corner(8),
	})
	MakeShadow(Canvas, 20, 2, 0.6)
	Library.Canvas = Canvas

	--// a cover frame fades the whole window in and out, and a scale gives it a soft pop
	local Zoom = New("UIScale", { Parent = Canvas })
	local Cover = Frame({ Parent = Canvas, BackgroundColor3 = Theme.Background, Size = UFS(1, 1), ZIndex = 200, Visible = false }, { Corner(8) })
	Paint(Cover, "BackgroundColor3", "Background")
	Window.Shown = true
	local Version = 0

	function Window.SetVisible(State)
		Window.Shown = State
		Version += 1
		local Mine = Version
		CloseAbove(0)
		Cover.Visible = true
		if State then
			Canvas.Visible = true
			Zoom.Scale = 0.92
			Cover.BackgroundTransparency = 0
			Tween(Zoom, { Scale = 1 }, 0.4)
			Tween(Cover, { BackgroundTransparency = 1 }, 0.3).Completed:Once(function()
				if Version == Mine then Cover.Visible = false end
			end)
		else
			Tween(Zoom, { Scale = 0.94 }, 0.25)
			Tween(Cover, { BackgroundTransparency = 0 }, 0.22).Completed:Once(function()
				if Version == Mine then
					Canvas.Visible = false
					Cover.Visible = false
				end
			end)
		end
	end
	Paint(Canvas, "BackgroundColor3", "Background")
	Paint(New("UIStroke", { Parent = Canvas }), "Color", "Outline")

	local Sidebar = Frame({ Parent = Canvas, BackgroundColor3 = Theme.LowContrast, Size = UD2(0, 112, 1, 0) }, { Corner(6) })
	Paint(Sidebar, "BackgroundColor3", "LowContrast")
	local PageButtons = Frame({ Parent = Sidebar, Position = UFO(0, 41), Size = UD2(1, 0, 1, -41) }, { ListLayout(7) })
	PageButtons.UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	PageButtons.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	--// logo bar: same height as the header, closed off by a thin line like the rest of the menu
	local LogoBar = Frame({ Parent = Sidebar, Size = UD2(1, 0, 0, 40) })
	Paint(Frame({ Parent = Sidebar, BackgroundColor3 = Theme.Outline, Position = UD2(0, 0, 0, 40), Size = UD2(1, 0, 0, 1), ZIndex = 2 }), "BackgroundColor3", "Outline")

	--// logo: a sparkle icon on both sides of the name, the right one turned 180 degrees
	local LogoRow = Frame({ Parent = LogoBar, AnchorPoint = V2(0, 0.5), Position = UD2(0, 12, 0.5, 0), Size = UD2(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X }, { ListLayout(7, true) })
	local function Sparkle(Order, Rotation)
		return New("ImageLabel", { Parent = LogoRow, LayoutOrder = Order, BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, Rotation = Rotation, Size = UFO(15, 20) })
	end
	local SparkleLeft, SparkleRight = Sparkle(1, 0), Sparkle(3, 180)
	local LogoText = Text({ Parent = LogoRow, LayoutOrder = 2, Text = "Vanadite", TextSize = 13, Size = UD2(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X })
	--// the icon is downloaded once into the Lumen folder, then loaded from disk
	task.spawn(function()
		local Asset = getcustomasset or getsynasset
		if not (Asset and writefile and isfile and isfolder and makefolder) then return end
		pcall(function()
			if not isfolder(Library.Folder) then makefolder(Library.Folder) end
			local Path = Library.Folder .. "/logo_icon.png"
			if not isfile(Path) then writefile(Path, game:HttpGet(Library.LogoUrl)) end
			local Id = Asset(Path)
			SparkleLeft.Image = Id
			SparkleRight.Image = Id
		end)
	end)
	LogoText.FontFace = BoldFace
	local LogoGradient = New("UIGradient", { Parent = LogoText })
	Painter(function()
		LogoGradient.Color = CS({ CSK(0, RGB(255, 255, 255)), CSK(0.5, Theme.Accent), CSK(1, RGB(255, 255, 255)) })
	end)
	local Shimmer
	Shimmer = RunService.Heartbeat:Connect(function()
		if not LogoText.Parent then Shimmer:Disconnect() return end
		LogoGradient.Offset = V2(math.sin(os.clock() * 1.1), 0)
	end)

	local Header = Frame({ Parent = Canvas, BackgroundColor3 = Theme.Other, Position = UFO(112, 0), Size = UD2(1, -112, 0, 40) })
	Paint(Header, "BackgroundColor3", "Other")
	local Tabs = Frame({ Parent = Header, Position = UFO(8, 9), Size = UD2(1, -170, 0, 22) }, { ListLayout(8, true) })

	local Search = Frame({ Parent = Header, BackgroundColor3 = Theme.Background, AnchorPoint = V2(1, 0), Position = UD2(1, -10, 0, 9), Size = UFO(150, 22) }, { Corner(4) })
	Paint(Search, "BackgroundColor3", "Background")
	Icon(Icons.Search, 12, { Parent = Search, Position = UFO(7, 5), ImageTransparency = 0.3 })
	local Query = Text({ Class = "TextBox", Parent = Search, Text = "", PlaceholderText = "Search for a feature", ClearTextOnFocus = false, ClipsDescendants = true, Position = UFO(25, 0), Size = UD2(1, -29, 1, 0) })
	FocusRing(Search, Query)

	local Pages = Frame({ Parent = Canvas, Position = UFO(120, 48), Size = UD2(1, -129, 1, -56), ClipsDescendants = true })
	Movable(Canvas, Header)

	--// sidebar width follows the longest page name, so every name always fits
	function Window.Layout()
		local Widest = 0
		for _, Page in Window.Pages do
			Widest = math.max(Widest, Page.NameLabel.TextBounds.X)
		end
		local Width = math.max(math.ceil(Widest) + 56 * K + 4, math.ceil(LogoText.TextBounds.X) + 68 * K, 60 * K)
		Sidebar.Size = UDim2.new(0, Width, 1, 0)
		Header.Position = Px(Width, 0)
		Header.Size = UDim2.new(1, -Width, 0, 40 * K)
		Pages.Position = Px(Width + 8 * K, 48 * K)
		Pages.Size = UDim2.new(1, -(Width + 17 * K), 1, -56 * K)
		Canvas.Size = Px(Width + 480 * K, 420 * K)
	end
	LogoText:GetPropertyChangedSignal("TextBounds"):Connect(Window.Layout)

	--// search: a results popup listing "Page > Tab > Section > Feature"; picking one jumps there
	local Results = Popup(Search, 300, function(Anchor)
		return Px(Anchor.AbsolutePosition.X + Anchor.AbsoluteSize.X - 300 * K, Anchor.AbsolutePosition.Y + Anchor.AbsoluteSize.Y + 5 * K)
	end)
	local ResultsBody = Panel(Results.Frame, 4, 0)
	local ResultsScroll = New("ScrollingFrame", {
		Parent = ResultsBody, BackgroundTransparency = 1, Size = UD2(1, 0, 0, 22), CanvasSize = UFO(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 2, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, { ListLayout(0) })
	Painter(function() ResultsScroll.ScrollBarImageColor3 = Theme.Accent end)

	local Rows, Selected = {}, 1

	local function Highlight()
		for Index, Row in Rows do
			local On = Index == Selected
			Row.Button.FontFace = On and BoldFace or FontFace
			Tween(Row.Button, { TextTransparency = On and 0 or 0.45 }, 0.12)
		end
	end

	--// scrolls every scrolling parent so the feature is on screen, then pulses it
	local function Reveal(Object)
		local Ancestor = Object.Parent
		while Ancestor and Ancestor ~= Gui do
			if Ancestor:IsA("ScrollingFrame") then
				local Target = Object.AbsolutePosition.Y - Ancestor.AbsolutePosition.Y + Ancestor.CanvasPosition.Y - 30 * K
				local Limit = math.max(Ancestor.AbsoluteCanvasSize.Y - Ancestor.AbsoluteWindowSize.Y, 0)
				Tween(Ancestor, { CanvasPosition = Vector2.new(0, math.clamp(Target, 0, Limit)) }, 0.45)
			end
			Ancestor = Ancestor.Parent
		end
		local Flash = Frame({ Parent = Object, BackgroundColor3 = Theme.Accent, BackgroundTransparency = 1, Size = UFS(1, 1), ZIndex = 10 }, { Corner(4) })
		Tween(Flash, { BackgroundTransparency = 0.6 }, 0.25).Completed:Once(function()
			Tween(Flash, { BackgroundTransparency = 1 }, 0.8).Completed:Once(function() Flash:Destroy() end)
		end)
	end

	local function Go(Entry)
		local View = Entry.Section.View
		Results.Close()
		Query:ReleaseFocus()
		if not View then return end
		View.Page.Open()
		if View.IsSub then View.Open() end
		task.delay(0.5, function() Reveal(Entry.Frame) end)
	end

	local function Rebuild()
		for _, Row in Rows do Row.Button:Destroy() end
		table.clear(Rows)

		local Needle = string.lower(Query.Text)
		if Needle == "" then
			Results.Close()
			return
		end

		local Found = {}
		for _, Entry in Library.Searchable do
			if Entry.Text ~= "" and string.find(string.lower(Entry.Text), Needle, 1, true) then
				table.insert(Found, Entry)
				if #Found >= 40 then break end
			end
		end

		for Index, Entry in Found do
			local View, Parts = Entry.Section.View, {}
			if View then
				table.insert(Parts, View.PageName)
				if View.IsSub then table.insert(Parts, View.Name) end
			end
			if Entry.Section.Name ~= "" then table.insert(Parts, Entry.Section.Name) end
			table.insert(Parts, Entry.Text)

			local Button = Text({ Class = "TextButton", Parent = ResultsScroll, LayoutOrder = Index, Text = table.concat(Parts, " > "),
				TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = 0.45, Size = UD2(1, -2, 0, 22) })
			Pad(8, 0).Parent = Button
			Rows[Index] = { Button = Button, Entry = Entry }
			Button.MouseEnter:Connect(function() Selected = Index Highlight() end)
			Button.Activated:Connect(function() Go(Entry) end)
		end

		if #Found == 0 then
			local Empty = Text({ Parent = ResultsScroll, Text = "No results", TextTransparency = 0.5, Size = UD2(1, -2, 0, 22) })
			Pad(8, 0).Parent = Empty
			Rows[1] = { Button = Empty }
		end

		ResultsScroll.Size = UD2(1, 0, 0, math.min(math.max(#Found, 1), 9) * 22)
		Selected = 1
		Highlight()
		if not Results.IsOpen() then Results.Toggle() end
	end

	Query:GetPropertyChangedSignal("Text"):Connect(Rebuild)
	Query.Focused:Connect(Rebuild)
	Query.FocusLost:Connect(function(Enter)
		local Row = Rows[Selected]
		if Enter and Row and Row.Entry then Go(Row.Entry) end
	end)
	UserInputService.InputBegan:Connect(function(Input)
		if not Query:IsFocused() or #Rows == 0 then return end
		if Input.KeyCode == Enum.KeyCode.Down then
			Selected = math.min(Selected + 1, #Rows)
		elseif Input.KeyCode == Enum.KeyCode.Up then
			Selected = math.max(Selected - 1, 1)
		else
			return
		end
		Highlight()
		ResultsScroll.CanvasPosition = Vector2.new(0, math.max((Selected - 5) * 22 * K, 0))
	end)
	--// a content view: two scrolling columns
	local function Content(Path, Name, PageName)
		local View = { Path = Path, Name = Name, PageName = PageName }
		View.Frame = Group({ Parent = Pages, Size = UFS(1, 1), Visible = false })
		local Columns = {}
		for Index, Side in { "Left", "Right" } do
			Columns[Side] = New("ScrollingFrame", {
				Parent = View.Frame, BackgroundTransparency = 1, Position = UD2((Index - 1) * 0.5, (Index - 1) * 4, 0, 0), Size = UD2(0.5, -4, 1, 0),
				CanvasSize = UFO(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 0,
			}, { Pad(1, 1), ListLayout(10) })
		end

		function View:Section(Properties)
			local Height = Properties.Height
			local Root = Frame({ Parent = Columns[Properties.Side or "Left"], BackgroundColor3 = Theme.Section, Size = UD2(1, 0, 0, Height or 0),
				AutomaticSize = Height and Enum.AutomaticSize.None or Enum.AutomaticSize.Y }, { Corner(6) })
			Paint(Root, "BackgroundColor3", "Section")
			Paint(New("UIStroke", { Parent = Root }), "Color", "Outline")
			local Top = Frame({ Parent = Root, BackgroundColor3 = Theme.Other, Size = UD2(1, 0, 0, 34) }, { Corner(6) })
			Paint(Top, "BackgroundColor3", "Other")
			Paint(Frame({ Parent = Top, BackgroundColor3 = Theme.Other, Position = UD2(0, 0, 1, -8), Size = UD2(1, 0, 0, 8) }), "BackgroundColor3", "Other")
			Paint(Frame({ Parent = Top, BackgroundColor3 = Theme.Outline, Position = UD2(0, 0, 1, -1), Size = UD2(1, 0, 0, 1), ZIndex = 2 }), "BackgroundColor3", "Outline")
			Icon(Properties.Icon or Icons.Section, 13, { Parent = Top, Position = UFO(11, 10) })
			Text({ Parent = Top, Text = Properties.Name or "", Position = UFO(31, 0), Size = UD2(1, -33, 1, 0) })

			local Body
			if Height then
				Body = New("ScrollingFrame", { Parent = Root, BackgroundTransparency = 1, Position = UFO(0, 34), Size = UD2(1, -3, 1, -38),
					CanvasSize = UFO(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 2 })
				Painter(function() Body.ScrollBarImageColor3 = Theme.Accent end)
			else
				Body = Frame({ Parent = Root, Position = UFO(0, 34), Size = UFS(1, 0), AutomaticSize = Enum.AutomaticSize.Y })
			end
			Pad(11, 11).Parent = Body
			ListLayout(11).Parent = Body

			local Section = NewSection(View.Path .. "/" .. (Properties.Name or ""), Body, Root)
			Section.Name = Properties.Name or ""
			Section.View = View
			table.insert(Library.Sections, Section)
			return Section
		end

		return View
	end

	function Window:Page(Properties)
		local PageName = Properties.Name or ("Page " .. (#Window.Pages + 1))
		local Page = Content("Page" .. (#Window.Pages + 1), nil, PageName)
		Page.Page = Page
		Page.Label = PageName
		Page.SubPages = {}
		local Row = New("TextButton", { Parent = PageButtons, Text = "", BackgroundTransparency = 1, Size = UD2(1, -12, 0, 32) })
		--// darker panel that grows out of the circle
		local Back = Frame({ Parent = Row, BackgroundColor3 = Theme.Background, BackgroundTransparency = 1, Size = UFO(32, 32) }, { Corner(16) })
		Paint(Back, "BackgroundColor3", "Background")
		--// the circle stays as the base
		local Button = Frame({ Parent = Row, BackgroundColor3 = RGB(255, 255, 255), BackgroundTransparency = 1, Size = UFO(32, 32), ZIndex = 2 }, { Corner(16) })
		local _, Glow = Accent(Button, true)
		local Image = Icon(Properties.Icon or Icons.Page, 18, { Parent = Button, AnchorPoint = V2(0.5, 0.5), Position = UFS(0.5, 0.5), ZIndex = 3 })
		local Name = Text({ Parent = Row, Text = PageName, TextSize = 11, Position = UFO(38, 0), Size = UD2(1, -44, 1, 0), TextTransparency = 0.4, ZIndex = 3 })

		local Pop = New("UIScale", { Parent = Button })
		local function Style(Open)
			GlowTo(Glow, Open)
			Tween(Button, { BackgroundTransparency = Open and 0 or 1 }, 0.3)
			Tween(Back, { BackgroundTransparency = Open and 0 or 1, Size = Open and UD2(1, 0, 0, 32) or UFO(32, 32) }, 0.35)
			Tween(Image, { ImageTransparency = Open and 0 or 0.55 }, 0.3)
			Tween(Name, { TextTransparency = Open and 0 or 0.4 }, 0.3)
			if Open then
				Pop.Scale = 0.85
				Tween(Pop, { Scale = 1 }, 0.45)
			end
		end

		local function Show(View)
			View.Token = (View.Token or 0) + 1
			View.Frame.Position = UFO(0, 14)
			View.Frame.GroupTransparency = 1
			View.Frame.Visible = true
			Tween(View.Frame, { Position = UFO(0, 0), GroupTransparency = 0 }, 0.4)
		end

		local function Hide(View)
			View.Token = (View.Token or 0) + 1
			local Mine = View.Token
			if not View.Frame.Visible then return end
			Tween(View.Frame, { GroupTransparency = 1 }, 0.14).Completed:Once(function()
				if View.Token == Mine then View.Frame.Visible = false end
			end)
		end

		function Page.Close()
			Style(false)
			Hide(Page)
			for _, Child in Page.SubPages do
				Hide(Child)
				Child.Button.Visible = false
			end
		end

		function Page.Open()
			if Window.Current == Page then return end
			CloseAbove(0)
			for _, Other in Window.Pages do
				if Other ~= Page then Other.Close() end
			end
			Window.Current = Page
			Style(true)
			for _, Child in Page.SubPages do Child.Button.Visible = true end
			if Page.Active then Page.Active.Open() else Show(Page) end
		end

		function Page:SubPage(Options)
			local Child = Content(Page.Path .. "/" .. Options.Name, Options.Name, Page.Label)
			Child.Page = Page
			Child.IsSub = true
			local Tab = Frame({ Parent = Tabs, BackgroundColor3 = Theme.Background, Size = UFO(76, 22), Visible = Window.Current == Page }, { Corner(5) })
			local _, Shadow = Accent(Tab, true, -70)
			local Label = Text({ Class = "TextButton", Parent = Tab, Text = Options.Name, TextXAlignment = Enum.TextXAlignment.Center, Size = UFS(1, 1) })
			Child.Button = Tab

			function Child.Style(Active)
				GlowTo(Shadow, Active)
				Tween(Tab, { BackgroundColor3 = Active and RGB(255, 255, 255) or Theme.Background }, 0.3)
				Tween(Label, { TextTransparency = Active and 0 or 0.4, TextColor3 = Active and RGB(8, 8, 9) or RGB(255, 255, 255) }, 0.3)
			end
			Painter(function() Child.Style(Page.Active == Child) end)

			function Child.Open()
				if Page.Active == Child and Child.Frame.Visible and Window.Current == Page then return end
				CloseAbove(0)
				Page.Active = Child
				Hide(Page)
				for _, Other in Page.SubPages do
					if Other ~= Child then Hide(Other) end
					Other.Style(Other == Child)
				end
				if Window.Current == Page then Show(Child) end
			end

			Label.MouseEnter:Connect(function() if Page.Active ~= Child then Tween(Label, { TextTransparency = 0.1 }) end end)
			Label.MouseLeave:Connect(function() if Page.Active ~= Child then Tween(Label, { TextTransparency = 0.4 }) end end)
			Label.Activated:Connect(Child.Open)
			table.insert(Page.SubPages, Child)
			if not Page.Active then Child.Open() end
			return Child
		end

		Row.MouseEnter:Connect(function()
			if Window.Current ~= Page then
				Tween(Image, { ImageTransparency = 0.15 })
				Tween(Name, { TextTransparency = 0.1 })
			end
		end)
		Row.MouseLeave:Connect(function()
			if Window.Current ~= Page then
				Tween(Image, { ImageTransparency = 0.55 })
				Tween(Name, { TextTransparency = 0.4 })
			end
		end)
		Row.Activated:Connect(Page.Open)
		Page.NameLabel = Name
		Name:GetPropertyChangedSignal("TextBounds"):Connect(Window.Layout)
		table.insert(Window.Pages, Page)
		Window.Layout()
		if #Window.Pages == 1 then Page.Open() else Page.Close() end
		return Page
	end

	--// settings page: configs, menu options, theming
	function Window:ConfigPage(Page)
		local View = Page:SubPage({ Name = "Config" })
		local Configs = View:Section({ Name = "Configs", Side = "Left" })
		local Menu = View:Section({ Name = "Menu", Side = "Right", Height = 150 })
		local Theming = View:Section({ Name = "Theming", Side = "Right", Height = 175 })

		local CanFile = writefile and readfile and isfile and isfolder and makefolder and listfiles
		local Folder = Library.Folder
		if CanFile and not isfolder(Folder) then makefolder(Folder) end

		local List = Configs:List({ Name = "Configs", Options = {}, Search = false, Height = 150, NoSave = true })
		local Name = Configs:Input({ Name = "Config Name", Placeholder = "Name...", NoSave = true })

		local function Refresh()
			if not CanFile then return end
			local Names = {}
			for _, Path in listfiles(Folder) do
				local File = string.match(Path, "([^/\\]+)%.json$")
				if File then table.insert(Names, File) end
			end
			List.UpdateOptions(Names)
		end

		local function Target()
			local Value = Name.Value ~= "" and Name.Value or List.Value
			Value = string.gsub(Value, "[^%w%-_ ]", "")
			return Value ~= "" and Folder .. "/" .. Value .. ".json" or nil
		end

		local function Encode(Value)
			if typeof(Value) == "Color3" then return { __c = Value:ToHex() } end
			if typeof(Value) == "EnumItem" then return { __e = { tostring(Value.EnumType), Value.Name } } end
			if type(Value) ~= "table" then return Value end
			local Copy = {}
			for K, V in Value do Copy[K] = Encode(V) end
			return Copy
		end

		local function Decode(Value)
			if type(Value) ~= "table" then return Value end
			if Value.__c then return Color3.fromHex(Value.__c) end
			if Value.__e then return Enum[Value.__e[1]][Value.__e[2]] end
			local Copy = {}
			for K, V in Value do Copy[K] = Decode(V) end
			return Copy
		end

		local function Save()
			local Path = Target()
			if not (CanFile and Path) then return Library:Notify({ Title = "Error", Text = "Enter a config name first" }) end
			local Data = {}
			for Flag, Entry in Library.Config do Data[Flag] = Encode(Entry.Get()) end
			writefile(Path, HttpService:JSONEncode(Data))
			Refresh()
			Library:Notify({ Title = "Success!", Text = "Saved config successfully" })
		end

		local function Load(Path)
			Path = Path or Target()
			if not (CanFile and Path and isfile(Path)) then return Library:Notify({ Title = "Error", Text = "Config not found" }) end
			local Success, Data = pcall(function() return HttpService:JSONDecode(readfile(Path)) end)
			if not Success then return Library:Notify({ Title = "Error", Text = "Config file is damaged" }) end
			for Flag, Value in Data do
				local Entry = Library.Config[Flag]
				if Entry then pcall(Entry.Set, Decode(Value)) end
			end
			Library:Notify({ Title = "Success!", Text = "Loaded config successfully" })
		end

		Configs:Button({ Name = "Save", Callback = Save }, { Name = "Load", Callback = function() Load() end })
		Configs:Button({ Name = "Delete", Callback = function()
			local Path = Target()
			if CanFile and delfile and Path and isfile(Path) then delfile(Path) Refresh() end
		end }, { Name = "Refresh", Callback = Refresh })

		local Marker = Folder .. "/autoload.txt"
		local Auto = Configs:Toggle({ Name = "Auto Load Config", Flag = "__auto", Callback = function(State)
			if not CanFile then return end
			local Path = Target()
			if State and Path then
				writefile(Marker, Path)
			elseif not State and delfile and isfile(Marker) then
				delfile(Marker)
			end
		end })
		Library.Config.__auto = nil

		local Visibility = Menu:Label({ Text = "Menu Bind" }):Keybind({ Key = Enum.KeyCode.Z, Callback = function()
			Window.SetVisible(not Window.Shown)
		end })
		Menu:Dropdown({ Name = "Notification Position", Options = { "Top Left", "Top Right", "Bottom Left", "Bottom Right" }, Value = "Bottom Left",
			Callback = function(Value) Library.NotificationSide = Value end })
		Menu:Button({ Name = "Reset Positions", Callback = function()
			for _, Entry in Library.Draggables do Entry.Object.Position = Entry.Home end
		end })
		Menu:Dropdown({ Name = "Easing Style", Options = { "Quint", "Exponential", "Quad", "Sine", "Linear" }, Value = "Quint",
			Callback = function(Value) Library.EasingStyle = Enum.EasingStyle[Value] end })

		for _, Item in { { "Accent", "Accent" }, { "Background", "Background" }, { "Section Background", "Section" },
			{ "Other Backgrounds", "Other" }, { "Low Contrast", "LowContrast" }, { "Outline", "Outline" } } do
			Theming:Label({ Text = Item[1] }):Colorpicker({ Color = Theme[Item[2]], Flag = "Theme" .. Item[2],
				Callback = function(Color) Library:SetTheme(Item[2], Color) end })
		end

		Refresh()
		--// call after every other element exists, so auto load can reach all of them
		function Window:AutoLoad()
			if CanFile and isfile(Marker) then
				local Path = readfile(Marker)
				Load(Path)
				Auto.State = false
				Auto.Set(true)
			end
		end
		return View, Visibility
	end

	return Window
end

return Library
