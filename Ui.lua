local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local userInput = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local contextActions = game:GetService("ContextActionService")
local Stats = game:GetService("Stats")

local genv = (getgenv and getgenv()) or _G
if genv.LunaUI and type(genv.LunaUI.unload) == "function" then
	pcall(genv.LunaUI.unload)
end

local color, render, input, file, json, client, events, globals, bit

local guard, guard_clock, Library, state, clamp, round, point_in_rect, lowercase, fade_line

local host = { conns = {}, unloaders = {} }

do
	local Color = {}
	Color.__index = Color

	local function ch(v)
		v = tonumber(v) or 0
		if v < 0 then
			return 0
		elseif v > 255 then
			return 255
		end
		return v
	end

	local function mk(r, g, b, a)
		return setmetatable({ r = ch(r), g = ch(g), b = ch(b), a = ch(a == nil and 255 or a) }, Color)
	end

	function Color:unpack()
		return self.r, self.g, self.b, self.a
	end
	function Color:alpha(a)
		return mk(self.r, self.g, self.b, a)
	end
	function Color:hex()
		return string.format(
			"#%02x%02x%02x%02x",
			math.floor(self.r + 0.5),
			math.floor(self.g + 0.5),
			math.floor(self.b + 0.5),
			math.floor(self.a + 0.5)
		)
	end

	color = function(a, g, b, al)
		if type(a) == "string" then
			local h = a:gsub("^#", "")
			local r = tonumber(h:sub(1, 2), 16) or 255
			local gg = tonumber(h:sub(3, 4), 16) or 255
			local bb = tonumber(h:sub(5, 6), 16) or 255
			local aa = (#h >= 8) and (tonumber(h:sub(7, 8), 16) or 255) or 255
			return mk(r, gg, bb, aa)
		end
		return mk(a, g, b, al)
	end
	host.Color = Color

	local function u32(n)
		return n % 4294967296
	end
	bit = {
		bxor = function(a, b)
			return bit32.bxor(u32(a), u32(b))
		end,
		band = function(a, b)
			return bit32.band(u32(a), u32(b))
		end,
		bor = function(...)
			local r = 0
			for i = 1, select("#", ...) do
				r = bit32.bor(r, u32((select(i, ...))))
			end
			return r
		end,
		lshift = function(a, n)
			return bit32.lshift(u32(a), n)
		end,
		rshift = function(a, n)
			return bit32.rshift(u32(a), n)
		end,
	}

	json = {
		encode = function(v)
			return HttpService:JSONEncode(v)
		end,
		decode = function(s)
			return HttpService:JSONDecode(s)
		end,
	}

	globals = { frametime = 0, realtime = os.clock }

	events = { _h = {} }
	function events.on(name, fn)
		local list = events._h[name]
		if not list then
			list = {}
			events._h[name] = list
		end
		local h = { fn = fn, name = name }
		list[#list + 1] = h
		return h
	end
	function events.off(h)
		local list = h and events._h[h.name]
		if not list then
			return
		end
		for i = #list, 1, -1 do
			if list[i] == h then
				table.remove(list, i)
			end
		end
	end
	function events.fire(name, ...)
		local list = events._h[name]
		if not list then
			return
		end
		for i = 1, #list do
			local h = list[i]
			if h then
				h.fn(...)
			end
		end
	end

	file = nil
	if type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" then
		local configFolder = "LunaUI"
		pcall(function()
			if type(makefolder) == "function" and not (type(isfolder) == "function" and isfolder(configFolder)) then
				makefolder(configFolder)
			end
		end)
		local function path(n)
			return configFolder .. "/" .. n
		end
		file = {
			read = function(name)
				local ok, d = pcall(function()
					if isfile(path(name)) then
						return readfile(path(name))
					end
					return nil
				end)
				if ok then
					return d
				end
				return nil
			end,
			write = function(name, data)
				return (pcall(writefile, path(name), data))
			end,
			exists = function(name)
				local ok, r = pcall(isfile, path(name))
				return ok and r == true
			end,
			remove = function(name)
				if type(delfile) ~= "function" then
					return false
				end
				return (pcall(delfile, path(name)))
			end,
			list = function()
				local out = {}
				if type(listfiles) ~= "function" then
					return out
				end
				local ok, items = pcall(listfiles, configFolder)
				if ok and type(items) == "table" then
					for _, p in ipairs(items) do
						out[#out + 1] = (tostring(p):gsub("^.*[\\/]", ""))
					end
				end
				return out
			end,
		}
	end

	client = {
		name = function()
			return "script"
		end,
		notify = function(msg, title)
			if Library and Library.notify then
				Library.notify(msg, title)
			end
		end,
	}

	local vkToKeyCode, keyCodeToVk = {}, {}
	local function reg(vk, kc)
		if kc then
			vkToKeyCode[vk] = kc
			keyCodeToVk[kc] = vk
		end
	end
	local function kc(name)
		local ok, v = pcall(function()
			return Enum.KeyCode[name]
		end)
		return ok and v or nil
	end
	for i = 0, 25 do
		reg(0x41 + i, kc(string.char(65 + i)))
	end
	local digitNames = { "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
	for i = 0, 9 do
		reg(0x30 + i, kc(digitNames[i + 1]))
		reg(0x60 + i, kc("Keypad" .. digitNames[i + 1]))
	end
	for i = 1, 12 do
		reg(0x6F + i, kc("F" .. i))
	end
	local specialKeys = {
		[0x08] = "Backspace",
		[0x09] = "Tab",
		[0x0D] = "Return",
		[0x14] = "CapsLock",
		[0x1B] = "Escape",
		[0x20] = "Space",
		[0x21] = "PageUp",
		[0x22] = "PageDown",
		[0x23] = "End",
		[0x24] = "Home",
		[0x25] = "Left",
		[0x26] = "Up",
		[0x27] = "Right",
		[0x28] = "Down",
		[0x2D] = "Insert",
		[0x2E] = "Delete",
		[0x6A] = "KeypadMultiply",
		[0x6B] = "KeypadPlus",
		[0x6D] = "KeypadMinus",
		[0x6E] = "KeypadPeriod",
		[0x6F] = "KeypadDivide",
		[0xA0] = "LeftShift",
		[0xA1] = "RightShift",
		[0xA2] = "LeftControl",
		[0xA3] = "RightControl",
		[0xA4] = "LeftAlt",
		[0xA5] = "RightAlt",
		[0xBA] = "Semicolon",
		[0xBB] = "Equals",
		[0xBC] = "Comma",
		[0xBD] = "Minus",
		[0xBE] = "Period",
		[0xBF] = "Slash",
		[0xC0] = "Backquote",
		[0xDB] = "LeftBracket",
		[0xDC] = "BackSlash",
		[0xDD] = "RightBracket",
		[0xDE] = "Quote",
	}
	for vk, name in pairs(specialKeys) do
		reg(vk, kc(name))
	end

	vkToKeyCode[0x10], vkToKeyCode[0x11], vkToKeyCode[0x12] = kc("LeftShift"), kc("LeftControl"), kc("LeftAlt")

	input = {}
	host.vkToKeyCode, host.keyCodeToVk = vkToKeyCode, keyCodeToVk

	function input.cursor()
		local p = userInput:GetMouseLocation()
		return p.X, p.Y
	end

	function input.key_down(vk)
		if vk == 0x01 then
			return userInput:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		end
		if vk == 0x02 then
			return userInput:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		end
		if vk == 0x04 then
			return userInput:IsMouseButtonPressed(Enum.UserInputType.MouseButton3)
		end
		local k = vkToKeyCode[vk]
		if k then
			return userInput:IsKeyDown(k)
		end
		return false
	end

	function input.key_name(vk)
		local k = vkToKeyCode[vk]
		return k and k.Name or ""
	end
end

render = {}
do
	local floor, max, min, sqrt, atan2, deg = math.floor, math.max, math.min, math.sqrt, math.atan2, math.deg
	local UDim2n, vec2 = UDim2.fromOffset, Vector2.new

	render.font = Enum.Font.Gotham

	render.shadow_asset = "rbxassetid://6014261993"
	render.shadow_slice = Rect.new(49, 49, 450, 450)

	local strokeInset = 1

	local gui = Instance.new("ScreenGui")
	gui.Name = "LunaUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	do
		local ok = false
		if type(gethui) == "function" then
			ok = pcall(function()
				gui.Parent = gethui()
			end)
		end
		if not ok then
			ok = pcall(function()
				gui.Parent = game:GetService("CoreGui")
			end)
		end
		if not ok then
			gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		end
	end
	render.gui = gui

	local pools = {}
	local cur, ox, oy = gui, 0, 0
	local clip_stack = {}
	local zc = 0

	local function newFrame()
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		f.Visible = false
		f.Parent = gui
		return f
	end

	local function pool(kind, make)
		pools[kind] = { items = {}, n = 0, shown = 0, make = make }
	end

	pool("rect", function()
		local f = newFrame()
		local cr = Instance.new("UICorner")
		cr.Parent = f
		return { i = f, c = {}, cr = cr }
	end)
	pool("stroke", function()
		local f = newFrame()
		local cr = Instance.new("UICorner")
		cr.Parent = f
		local st = Instance.new("UIStroke")
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Thickness = 1
		st.Parent = f
		return { i = f, c = {}, cr = cr, st = st }
	end)
	pool("grad", function()
		local f = newFrame()
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Parent = f
		return { i = f, c = {}, g = g, gk = {} }
	end)
	pool("line", function()
		return { i = newFrame(), c = {} }
	end)
	pool("clip", function()
		local f = newFrame()
		f.ClipsDescendants = true
		return { i = f, c = {} }
	end)
	pool("text", function()
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.BorderSizePixel = 0
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.TextWrapped = false
		t.RichText = false
		t.Visible = false
		t.Parent = gui
		return { i = t, c = {} }
	end)

	local hasUiShadow = pcall(function()
		Instance.new("UIShadow"):Destroy()
	end)
	render.native_shadow = hasUiShadow

	pool("shadowui", function()
		local f = newFrame()
		local cr = Instance.new("UICorner")
		cr.Parent = f
		local sh = Instance.new("UIShadow")
		sh.Parent = f
		return { i = f, c = {}, cr = cr, sh = sh }
	end)
	pool("shadow", function()
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.BorderSizePixel = 0
		im.ScaleType = Enum.ScaleType.Slice
		im.Visible = false
		im.Parent = gui
		return { i = im, c = {} }
	end)

	local function set(o, k, v)
		local c = o.c
		if c[k] ~= v then
			c[k] = v
			o.i[k] = v
		end
	end

	local function acquire(kind)
		local p = pools[kind]
		p.n = p.n + 1
		local o = p.items[p.n]
		if not o then
			o = p.make()
			p.items[p.n] = o
		end
		zc = zc + 1
		set(o, "Parent", cur)
		set(o, "ZIndex", zc)
		set(o, "Visible", true)
		return o
	end

	local function c3(col)
		return Color3.fromRGB(col.r, col.g, col.b)
	end
	local function tr(col)
		return 1 - col.a / 255
	end

	local function place(o, x, y, w, h, inset)
		local x0, y0 = floor(x + 0.5), floor(y + 0.5)
		local x1, y1 = floor(x + w + 0.5), floor(y + h + 0.5)
		inset = inset or 0
		set(o, "Position", UDim2n(x0 + inset - ox, y0 + inset - oy))
		set(o, "Size", UDim2n(max(x1 - x0 - inset * 2, 0), max(y1 - y0 - inset * 2, 0)))
	end

	local function corner(o, r, w, h)
		r = r or 0
		local lim = min(w, h) / 2
		if r > lim then
			r = lim
		end
		if r < 0 then
			r = 0
		end
		local c = o.c
		if c._cr ~= r then
			c._cr = r
			o.cr.CornerRadius = UDim.new(0, r)
		end
	end

	function render.begin_frame()
		for _, p in pairs(pools) do
			p.n = 0
		end
		zc = 0
		cur, ox, oy = gui, 0, 0
		clip_stack = {}
	end

	function render.end_frame()
		for _, p in pairs(pools) do
			for i = p.n + 1, p.shown do
				local o = p.items[i]
				if o then
					set(o, "Visible", false)
				end
			end
			p.shown = p.n
		end
		cur, ox, oy = gui, 0, 0
		clip_stack = {}
	end

	function render.rect_filled(x, y, w, h, col, r)
		if w <= 0 or h <= 0 then
			return
		end
		local o = acquire("rect")
		place(o, x, y, w, h)
		set(o, "BackgroundColor3", c3(col))
		set(o, "BackgroundTransparency", tr(col))
		corner(o, r, w, h)
	end

	function render.rect(x, y, w, h, col, r)
		if w < 2 or h < 2 then
			return
		end
		local o = acquire("stroke")
		place(o, x, y, w, h, strokeInset)
		corner(o, (r or 0) - strokeInset, w - 2, h - 2)
		local st = o.st
		local c = o.c
		local cc = c3(col)
		if c._sc ~= cc then
			c._sc = cc
			st.Color = cc
		end
		local t = tr(col)
		if c._st ~= t then
			c._st = t
			st.Transparency = t
		end
	end

	function render.circle_filled(x, y, r, col, segs)
		render.rect_filled(x - r, y - r, r * 2, r * 2, col, r)
	end

	function render.circle(x, y, r, col, segs)
		render.rect(x - r, y - r, r * 2, r * 2, col, r)
	end

	function render.gradient(x, y, w, h, c1, c2, horizontal)
		if w <= 0 or h <= 0 then
			return
		end
		local o = acquire("grad")
		place(o, x, y, w, h)
		set(o, "BackgroundTransparency", 0)
		local k = o.gk
		if
			k[1] ~= c1.r
			or k[2] ~= c1.g
			or k[3] ~= c1.b
			or k[4] ~= c1.a
			or k[5] ~= c2.r
			or k[6] ~= c2.g
			or k[7] ~= c2.b
			or k[8] ~= c2.a
		then
			k[1], k[2], k[3], k[4] = c1.r, c1.g, c1.b, c1.a
			k[5], k[6], k[7], k[8] = c2.r, c2.g, c2.b, c2.a
			o.g.Color = ColorSequence.new(c3(c1), c3(c2))
			o.g.Transparency = NumberSequence.new(tr(c1), tr(c2))
		end
		local rot = horizontal and 0 or 90
		if k[9] ~= rot then
			k[9] = rot
			o.g.Rotation = rot
		end
	end

	function render.line(x1, y1, x2, y2, col, thick)
		thick = thick or 1
		local o = acquire("line")
		set(o, "BackgroundColor3", c3(col))
		set(o, "BackgroundTransparency", tr(col))
		set(o, "AnchorPoint", vec2(0, 0))
		set(o, "Rotation", 0)
		if y1 == y2 then
			local lx = min(x1, x2)
			place(o, lx, y1 - thick / 2, math.abs(x2 - x1), thick)
		elseif x1 == x2 then
			local ly = min(y1, y2)
			place(o, x1 - thick / 2, ly, thick, math.abs(y2 - y1))
		else
			local dx, dy = x2 - x1, y2 - y1
			local len = sqrt(dx * dx + dy * dy)
			set(o, "AnchorPoint", vec2(0.5, 0.5))
			set(o, "Position", UDim2n(floor((x1 + x2) / 2 + 0.5) - ox, floor((y1 + y2) / 2 + 0.5) - oy))
			set(o, "Size", UDim2n(floor(len + 0.5), thick))
			set(o, "Rotation", deg(atan2(dy, dx)))
		end
	end

	function render.shadow(x, y, w, h, col, blur, rounding)
		blur = blur or 10
		if w <= 0 or h <= 0 then
			return
		end
		if render.native_shadow then
			local o = acquire("shadowui")
			place(o, x, y, w, h)
			corner(o, rounding or 0, w, h)
			local t = tr(col)
			set(o, "BackgroundColor3", c3(col))
			set(o, "BackgroundTransparency", t)
			local c, sh = o.c, o.sh
			if not c._so then
				c._so = true
				sh.Offset = UDim2.fromOffset(0, 6)
			end
			if c._sb ~= blur then
				c._sb = blur
				sh.BlurRadius = UDim.new(0, blur)
			end
			local cc = c3(col)
			if c._sc ~= cc then
				c._sc = cc
				sh.Color = cc
			end
			if c._st ~= t then
				c._st = t
				sh.Transparency = t
			end
			return
		end
		local o = acquire("shadow")
		place(o, x - blur, y - blur, w + blur * 2, h + blur * 2)
		set(o, "Image", render.shadow_asset)
		set(o, "SliceCenter", render.shadow_slice)
		set(o, "SliceScale", max(blur, 2) / 49)
		set(o, "ImageColor3", c3(col))
		set(o, "ImageTransparency", 1 - (col.a / 255))
	end

	function render.clip_push(x, y, w, h)
		local px, py, pw, ph = x, y, w, h
		local top = clip_stack[#clip_stack]
		if top then
			local nx, ny = max(x, top.x), max(y, top.y)
			local ex, ey = min(x + w, top.x + top.w), min(y + h, top.y + top.h)
			px, py, pw, ph = nx, ny, max(ex - nx, 0), max(ey - ny, 0)
		end
		local o = acquire("clip")
		place(o, px, py, pw, ph)
		clip_stack[#clip_stack + 1] = { o = o, x = px, y = py, w = pw, h = ph, pcur = cur, pox = ox, poy = oy }
		cur = o.i
		ox, oy = floor(px + 0.5), floor(py + 0.5)
	end

	function render.clip_pop()
		local top = table.remove(clip_stack)
		if not top then
			return
		end
		cur, ox, oy = top.pcur, top.pox, top.poy
	end

	local tcache, tcount = {}, 0
	function render.text_size(text, font, size)
		text = tostring(text)
		size = size or 12
		local key = size .. "|" .. text
		local v = tcache[key]
		if not v then
			local ok, vec =
				pcall(TextService.GetTextSize, TextService, text, size, render.font, Vector2.new(100000, 100000))
			if ok and vec then
				v = vec
				if v.Y <= 0 then
					v = Vector2.new(v.X, size)
				end
			else
				v = Vector2.new(#text * size * 0.55, size)
			end
			if tcount > 4000 then
				tcache, tcount = {}, 0
			end
			tcache[key] = v
			tcount = tcount + 1
		end
		return v.X, v.Y
	end

	function render.wrap_text(text, maxw, size)
		text = tostring(text)
		local lines = {}
		for para in (text .. "\n"):gmatch("(.-)\n") do
			local line = ""
			for word in para:gmatch("%S+") do
				local try = (line == "") and word or (line .. " " .. word)
				if line ~= "" and render.text_size(try, nil, size) > maxw then
					lines[#lines + 1] = line
					line = word
				else
					line = try
				end
			end
			lines[#lines + 1] = line
		end
		return lines
	end

	function render.text(x, y, col, text, flags, size)
		text = tostring(text)
		if text == "" then
			return
		end
		size = size or 12
		local w, h = render.text_size(text, nil, size)
		local o = acquire("text")
		local ax, al = 0, Enum.TextXAlignment.Left
		if flags == "c" then
			ax, al = 0.5, Enum.TextXAlignment.Center
		elseif flags == "r" then
			ax, al = 1, Enum.TextXAlignment.Right
		end
		set(o, "AnchorPoint", vec2(ax, 0))
		set(o, "Position", UDim2n(floor(x + 0.5) - ox, floor(y + 0.5) - oy))
		set(o, "Size", UDim2n(floor(w + 0.5) + 4, floor(h + 0.5)))
		set(o, "Font", render.font)
		set(o, "TextSize", size)
		set(o, "TextXAlignment", al)
		set(o, "Text", text)
		set(o, "TextColor3", c3(col))
		set(o, "TextTransparency", tr(col))
	end

	function render.screen_size()
		local s = gui.AbsoluteSize
		if s.X > 0 and s.Y > 0 then
			return s.X, s.Y
		end
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1920, 1080)
		return v.X, v.Y
	end

	local tb = Instance.new("TextBox")
	tb.Name = "LunaText"
	tb.BackgroundTransparency = 1
	tb.TextTransparency = 1
	tb.Size = UDim2.fromOffset(2, 2)
	tb.Position = UDim2.fromOffset(-10, -10)
	tb.ClearTextOnFocus = false
	tb.MultiLine = false
	tb.Text = ""
	tb.Parent = gui
	render.textbox = tb

	local sink = Instance.new("TextButton")
	sink.Name = "LunaSink"
	sink.BackgroundTransparency = 1
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.Modal = true
	sink.Active = true
	sink.Size = UDim2.fromScale(1, 1)
	sink.ZIndex = 0
	sink.Visible = false
	sink.Parent = gui
	render.sink = sink

	local kb_bound, wheel_bound = false, false
	local function sinkFn()
		return Enum.ContextActionResult.Sink
	end
	function render.sink_keyboard(on)
		if on == kb_bound then
			return
		end
		kb_bound = on
		pcall(function()
			if on then
				contextActions:BindActionAtPriority("LunaKeyboard", sinkFn, false, 3000, Enum.UserInputType.Keyboard)
			else
				contextActions:UnbindAction("LunaKeyboard")
			end
		end)
	end
	function render.sink_wheel(on)
		if on == wheel_bound then
			return
		end
		wheel_bound = on
		pcall(function()
			if on then
				contextActions:BindActionAtPriority("LunaWheel", sinkFn, false, 3000, Enum.UserInputType.MouseWheel)
			else
				contextActions:UnbindAction("LunaWheel")
			end
		end)
	end
	function render.set_menu_open(on, block_game)
		sink.Visible = on and block_game ~= false
		render.sink_wheel(on)
	end

	function render.destroy()
		render.sink_keyboard(false)
		render.sink_wheel(false)
		pcall(function()
			gui:Destroy()
		end)
	end
end

do
	guard = { dead = false, epoch = 0, hooks = {} }

	function guard_clock()
		local v = globals.realtime
		if type(v) == "function" then
			local ok, r = pcall(v)
			v = ok and r or 0
		end
		return tonumber(v) or 0
	end

	function guard.log(msg)
		pcall(print, "[luna] " .. tostring(msg))
	end

	function guard.on_shutdown(fn)
		guard.hooks[#guard.hooks + 1] = fn
	end

	function guard.shutdown(reason)
		if guard.dead then
			return
		end
		guard.dead = true
		guard.log("helper stopped: " .. tostring(reason))
		for _, fn in ipairs(guard.hooks) do
			pcall(fn)
		end
		pcall(function()
			client.notify("helper stopped after repeated errors — see the console", "luna")
		end)
	end

	function guard.reset()
		guard.dead = false
		guard.epoch = guard.epoch + 1
		guard.log("helper restarted")
	end

	function guard.on(name, fn, opts)
		opts = opts or {}
		local st = { fails = 0, first = 0, off = false, epoch = guard.epoch, msg = nil, msg_t = -1e9 }
		return events.on(name, function(...)
			if st.epoch ~= guard.epoch then
				st.epoch, st.fails, st.off = guard.epoch, 0, false
			end
			if st.off then
				return
			end
			if guard.dead and opts.critical and name ~= "unload" then
				return
			end

			local res = table.pack(pcall(fn, ...))
			if res[1] then
				st.fails = 0
				return table.unpack(res, 2, res.n)
			end

			local now = guard_clock()
			if st.fails == 0 then
				st.first = now
			end
			st.fails = st.fails + 1
			local msg = tostring(res[2])
			if msg ~= st.msg or now - st.msg_t > 5 then
				st.msg, st.msg_t = msg, now
				guard.log(string.format("%s handler error: %s", name, msg))
			end
			if opts.on_fail then
				pcall(opts.on_fail, ...)
			end

			if st.fails >= 30 and now - st.first >= 1.5 then
				st.off = true
				guard.log(name .. " handler switched off after repeated errors")
				if opts.critical then
					guard.shutdown(name .. ": " .. msg)
				end
			end
		end)
	end

	Library = {}

	Library.window_shadow = { alpha = 45, blur = 10 }

	Library.version = "1.2.0"

	function C(v)
		return type(v) == "string" and color(v) or v
	end

	local _theme = {

		bg = color(13, 13, 13),
		panel = color(13, 13, 13),
		panel_alt = color(16, 16, 16),
		window_border = color(27, 27, 29),
		border = color(32, 32, 33),
		border_dim = color(22, 22, 23),
		border_hi = color(44, 44, 48),
		shadow = color(0, 0, 0, 175),

		accent = color(180, 180, 207),
		accent_dim = color(106, 106, 130),
		check_edge = color(43, 43, 49),
		check_dis = color(72, 72, 81),

		text = color(195, 195, 195),
		text_hi = color(210, 210, 222),
		text_dim = color(158, 158, 159),
		text_hint = color(122, 122, 124),
		text_dis = color(76, 76, 76),
		text_dis_check = color(82, 82, 87),
		text_val = color(168, 168, 174),
		text_val_dis = color(58, 58, 60),
		title = color(192, 192, 211),
		logo = color(172, 172, 198),
		wordmark = color(148, 148, 171),
		tab = color(171, 171, 171),
		tab_hover = color(205, 205, 214),
		tab_active = color(199, 199, 218),
		line = color(91, 91, 102),

		box_top = color(20, 20, 20),
		box_bot = color(15, 15, 15),
		box_hi_top = color(29, 29, 30),
		box_hi_bot = color(21, 21, 22),
		box_dis_top = color(17, 17, 17),
		box_dis_bot = color(14, 14, 14),
		box_edge = color(7, 7, 7),
		hover = color(24, 24, 25),
		active = color(30, 30, 32),

		fill_top = color(67, 67, 74),
		fill_bot = color(50, 50, 55),
		fill_hi_top = color(82, 82, 92),
		fill_hi_bot = color(62, 62, 70),

		scrollbar = color(70, 70, 82),
		scrollbar_h = color(120, 120, 140),

		track = color(20, 20, 20),
		danger = color(220, 90, 90),
		success = color(80, 200, 120),
		warn = color(230, 170, 60),
	}
	Library.theme = setmetatable({}, { __index = _theme })

	function Library.set_theme(patch)
		for k, v in pairs(patch) do
			_theme[k] = C(v)
		end
		return Library
	end

	Library._all_windows = {}

	state = {

		mx = 0,
		my = 0,
		pmx = 0,
		pmy = 0,
		dx = 0,
		dy = 0,
		lmb_down = false,
		lmb_clicked = false,
		lmb_released = false,
		rmb_down = false,
		rmb_clicked = false,
		wheel = 0,
		dt = 0,
		time = 0,
		frame = 0,

		hovered_w = nil,
		active_id = nil,
		focus_id = nil,
		focus_next = nil,

		chars = {},
		keycap = nil,
		keycap_key = nil,

		tip = nil,

		popup = nil,
		popup_rect = nil,

		val = {},
		anim = {},

		win_data = {},

		begun = {},
		_frame_started = false,

		fname = nil,
		dirty = false,
		save_t = 0,
		loaded = false,
	}

	function clamp(v, a, b)
		return math.clamp(v, a, b)
	end
	local function lerp(a, b, t)
		return a + (b - a) * t
	end
	function round(v)
		return math.round(v)
	end

	function point_in_rect(x, y, rx, ry, rw, rh)
		return x >= rx and x <= rx + rw and y >= ry and y <= ry + rh
	end

	local function hsv_to_color(h, s, v, a)
		h = h % 360
		local c = v * s
		local x = c * (1 - math.abs((h / 60) % 2 - 1))
		local m = v - c
		local r, g, b
		if h < 60 then
			r, g, b = c, x, 0
		elseif h < 120 then
			r, g, b = x, c, 0
		elseif h < 180 then
			r, g, b = 0, c, x
		elseif h < 240 then
			r, g, b = 0, x, c
		elseif h < 300 then
			r, g, b = x, 0, c
		else
			r, g, b = c, 0, x
		end
		return color(round((r + m) * 255), round((g + m) * 255), round((b + m) * 255), round((a or 1) * 255))
	end

	local escapeChar = string.char(27)
	local modifierKeys = {
		[0x10] = true,
		[0x11] = true,
		[0x12] = true,
		[0xA0] = true,
		[0xA1] = true,
		[0xA2] = true,
		[0xA3] = true,
		[0xA4] = true,
		[0xA5] = true,
	}

	local mouseButtonNames = { [0x04] = "mouse3", [0x05] = "mouse4", [0x06] = "mouse5" }
	local function key_label(vk)
		if mouseButtonNames[vk] then
			return mouseButtonNames[vk]
		end
		local ok, n = pcall(input.key_name, vk)
		if ok and type(n) == "string" and n ~= "" then
			return n:lower()
		end
		return "key " .. tostring(vk)
	end

	host.conns[#host.conns + 1] = userInput.InputChanged:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseWheel then
			state.wheel = state.wheel + inp.Position.Z
		end
	end)

	host.conns[#host.conns + 1] = userInput.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.Keyboard then
			local vk = host.keyCodeToVk[inp.KeyCode]
			if state.keycap and vk and not modifierKeys[vk] then
				state.keycap_key = vk
			end
			if state.focus_id and inp.KeyCode == Enum.KeyCode.Escape then
				state.chars[#state.chars + 1] = escapeChar
				state.esc_t = os.clock()
			end
		elseif inp.UserInputType == Enum.UserInputType.MouseButton3 then
			if state.keycap then
				state.keycap_key = 0x04
			end
		end
	end)

	host.conns[#host.conns + 1] = render.textbox.FocusLost:Connect(function(enter)
		if enter then
			state.chars[#state.chars + 1] = "\r"
			state.tb_recapture = true
		elseif state.esc_t and os.clock() - state.esc_t < 0.25 then
			state.tb_recapture = true
		elseif state.focus_id then
			state.focus_id, state.focus_next = nil, nil
		end
	end)

	local codecTag = "LCF1:"
	local codecSeed = 0x9E3779B9
	local codecChars, codecReverse

	do
		local base = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
		local chars = {}
		for i = 1, #base do
			chars[i] = base:sub(i, i)
		end
		local s = codecSeed
		for i = #chars, 2, -1 do
			s = bit.bxor(s, bit.lshift(s, 13))
			s = bit.bxor(s, bit.rshift(s, 17))
			s = bit.bxor(s, bit.lshift(s, 5))
			local j = bit.band(s, 0x7FFFFFFF) % i + 1
			chars[i], chars[j] = chars[j], chars[i]
		end
		codecChars, codecReverse = {}, {}
		for i = 1, 64 do
			local c = chars[i]
			codecChars[i - 1] = c
			codecReverse[c:byte()] = i - 1
		end

		local seed = os.time() or 0
		local ok, clk = pcall(os.clock)
		if ok and type(clk) == "number" then
			seed = seed + math.floor(clk * 1000000)
		end
		pcall(math.randomseed, seed)
	end

	local function xs32(s)
		s = bit.bxor(s, bit.lshift(s, 13))
		s = bit.bxor(s, bit.rshift(s, 17))
		s = bit.bxor(s, bit.lshift(s, 5))
		return s
	end

	local function fnv1a(s)
		local h = 0x811C9DC5
		for i = 1, #s do
			h = bit.bxor(h, s:byte(i))
			h = bit.band(
				h + bit.lshift(h, 1) + bit.lshift(h, 4) + bit.lshift(h, 7) + bit.lshift(h, 8) + bit.lshift(h, 24),
				0xFFFFFFFF
			)
		end
		return h
	end

	local function b64_encode(s)
		local out, o = {}, 0
		local n, i = #s, 1
		while i + 2 <= n do
			local a, b, c = s:byte(i, i + 2)
			local v = a * 65536 + b * 256 + c
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 18), 63)]
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 12), 63)]
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 6), 63)]
			o = o + 1
			out[o] = codecChars[bit.band(v, 63)]
			i = i + 3
		end
		local rem = n - i + 1
		if rem == 1 then
			local v = s:byte(i) * 65536
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 18), 63)]
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 12), 63)]
		elseif rem == 2 then
			local a, b = s:byte(i, i + 1)
			local v = a * 65536 + b * 256
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 18), 63)]
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 12), 63)]
			o = o + 1
			out[o] = codecChars[bit.band(bit.rshift(v, 6), 63)]
		end
		return table.concat(out)
	end

	local function b64_decode(s)
		local out, o = {}, 0
		local n, i = #s, 1
		while i + 3 <= n do
			local a, b = codecReverse[s:byte(i)], codecReverse[s:byte(i + 1)]
			local c, d = codecReverse[s:byte(i + 2)], codecReverse[s:byte(i + 3)]
			if not (a and b and c and d) then
				return nil
			end
			local v = a * 262144 + b * 4096 + c * 64 + d
			o = o + 1
			out[o] = string.char(math.floor(v / 65536) % 256)
			o = o + 1
			out[o] = string.char(math.floor(v / 256) % 256)
			o = o + 1
			out[o] = string.char(v % 256)
			i = i + 4
		end
		local rem = n - i + 1
		if rem == 2 then
			local a, b = codecReverse[s:byte(i)], codecReverse[s:byte(i + 1)]
			if not (a and b) then
				return nil
			end
			o = o + 1
			out[o] = string.char(math.floor((a * 64 + b) / 16) % 256)
		elseif rem == 3 then
			local a, b, c = codecReverse[s:byte(i)], codecReverse[s:byte(i + 1)], codecReverse[s:byte(i + 2)]
			if not (a and b and c) then
				return nil
			end
			local v = a * 4096 + b * 64 + c
			o = o + 1
			out[o] = string.char(math.floor(v / 1024) % 256)
			o = o + 1
			out[o] = string.char(math.floor(v / 4) % 256)
		elseif rem == 1 then
			return nil
		end
		return table.concat(out)
	end

	local function seed_from(n1, n2, n3, n4)
		local s = bit.bor(bit.lshift(n1, 24), bit.lshift(n2, 16), bit.lshift(n3, 8), n4)
		s = bit.bxor(s, codecSeed)
		if s == 0 then
			s = 1
		end
		return s
	end

	local function xor_stream(s, seed, first)
		local out, o = {}, 0
		if first > 1 then
			o = o + 1
			out[o] = s:sub(1, first - 1)
		end
		local n, i, st = #s, first, seed
		while i + 3 <= n do
			st = xs32(st)
			local a, b, c, d = s:byte(i, i + 3)
			o = o + 1
			out[o] = string.char(
				bit.band(bit.bxor(a, st), 255),
				bit.band(bit.bxor(b, bit.rshift(st, 8)), 255),
				bit.band(bit.bxor(c, bit.rshift(st, 16)), 255),
				bit.band(bit.bxor(d, bit.rshift(st, 24)), 255)
			)
			i = i + 4
		end
		while i <= n do
			st = xs32(st)
			o = o + 1
			out[o] = string.char(bit.band(bit.bxor(s:byte(i), st), 255))
			i = i + 1
		end
		return table.concat(out)
	end

	local function encode_config(plain)
		local n1, n2, n3, n4 = math.random(0, 255), math.random(0, 255), math.random(0, 255), math.random(0, 255)
		local h = fnv1a(plain)
		local raw = string.char(
			n1,
			n2,
			n3,
			n4,
			bit.band(bit.rshift(h, 24), 255),
			bit.band(bit.rshift(h, 16), 255),
			bit.band(bit.rshift(h, 8), 255),
			bit.band(h, 255)
		) .. plain
		return codecTag .. b64_encode(xor_stream(raw, seed_from(n1, n2, n3, n4), 5))
	end

	local function decode_config(data)
		if type(data) ~= "string" or data == "" then
			return nil
		end
		if data:sub(1, #codecTag) ~= codecTag then
			local ok, parsed = pcall(json.decode, data)
			if ok and type(parsed) == "table" then
				return parsed
			end
			return nil
		end
		local body = b64_decode((data:sub(#codecTag + 1):gsub("%s+", "")))
		if not body or #body < 8 then
			return nil
		end
		local n1, n2, n3, n4 = body:byte(1, 4)
		local raw = xor_stream(body, seed_from(n1, n2, n3, n4), 5)
		local c1, c2, c3, c4 = raw:byte(5, 8)
		if not c4 then
			return nil
		end
		local want = bit.bor(bit.lshift(c1, 24), bit.lshift(c2, 16), bit.lshift(c3, 8), c4)
		local plain = raw:sub(9)
		if bit.bxor(fnv1a(plain), want) ~= 0 then
			return nil
		end
		local ok, parsed = pcall(json.decode, plain)
		if ok and type(parsed) == "table" then
			return parsed
		end
		return nil
	end

	local defaultConfig = "Default.Luna"
	local activeFile = "Luna.active"

	local function legacy_filename()
		local name = client.name() or "script"
		name = name:gsub("%.[^.]+$", "")
		return "ui_state_" .. name .. ".json"
	end

	local function marshal(v)
		local t = type(v)
		if t == "number" or t == "string" or t == "boolean" then
			return v
		end
		if t == "table" then
			local out = {}
			for k, val in pairs(v) do
				out[k] = marshal(val)
			end
			return out
		end
		return nil
	end

	local function unmarshal(v)
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, val in pairs(v) do
			out[k] = unmarshal(val)
		end
		return out
	end

	local function now_s()
		local v = globals.realtime
		if type(v) == "function" then
			local ok, r = pcall(v)
			v = ok and r or 0
		end
		return tonumber(v) or 0
	end

	local function sanitize_config(name)
		name = tostring(name or "")
		name = name:gsub('[\\/:*?"<>|]', ""):gsub("^%s+", ""):gsub("%s+$", "")
		if name == "" then
			name = defaultConfig
		end
		if not name:lower():match("%.luna$") then
			name = name .. ".Luna"
		end
		return name
	end

	local _cfg_cache, _cfg_cache_t = nil, -1
	local function list_configs()
		local t = state.time or 0
		if _cfg_cache and (t - _cfg_cache_t) < 0.5 then
			return _cfg_cache
		end
		local out = {}
		if file then
			local ok, items = pcall(file.list)
			if ok and type(items) == "table" then
				for _, name in ipairs(items) do
					if type(name) == "string" and name:lower():match("%.luna$") then
						out[#out + 1] = name
					end
				end
			end
		end
		table.sort(out, function(a, b)
			return a:lower() < b:lower()
		end)
		_cfg_cache, _cfg_cache_t = out, t
		return out
	end

	local function read_config(name)
		if not file then
			return nil
		end
		local data = file.read(name)
		if not data then
			return nil
		end
		return decode_config(data)
	end

	local function read_active()
		if not file then
			return nil
		end
		local data = file.read(activeFile)
		if not data then
			return nil
		end
		local parsed = decode_config(data)
		if type(parsed) == "table" and type(parsed.name) == "string" then
			return sanitize_config(parsed.name)
		end
		return nil
	end

	local function write_active(name)
		if not file or state.active_written == name then
			return
		end
		if file.write(activeFile, encode_config(json.encode({ name = name }))) then
			state.active_written = name
		end
	end

	local function apply_state(parsed)
		if type(parsed) ~= "table" then
			return false
		end
		if type(parsed.val) == "table" then
			for k in pairs(state.val) do
				state.val[k] = nil
			end
			for k, v in pairs(parsed.val) do
				state.val[k] = unmarshal(v)
			end
		end
		if type(parsed.wins) == "table" then
			state.win_data = parsed.wins
			for _, w in ipairs(Library._all_windows) do
				local g = state.win_data[w.name]
				if type(g) == "table" then
					w.x, w.y = g.x or w.x, g.y or w.y
					w.w, w.h = g.w or w.w, g.h or w.h
				end
			end
		end
		state.popup, state.active_id, state.focus_id = nil, nil, nil
		state.dirty = true
		return true
	end

	local function load_config(name)
		name = sanitize_config(name)
		local parsed = read_config(name)
		if not parsed then
			return false
		end
		state.config, state.fname = name, name
		if not apply_state(parsed) then
			return false
		end
		write_active(name)

		local w = Library._all_windows[1]
		if w and w.header_tabs then
			state.val[w.name .. "/__tab"] = #w.header_tabs
		end
		return true
	end

	local function delete_config(name)
		name = sanitize_config(name)
		if not file then
			return false
		end
		local ok, removed = pcall(file.remove, name)
		_cfg_cache = nil
		if state.config == name then
			state.config, state.fname = defaultConfig, defaultConfig
			state.active_written = nil
			write_active(defaultConfig)
			state.dirty = true
		end
		return ok and removed ~= false
	end

	local function save_state(force)
		if not file then
			return false
		end
		if not (state.dirty or force) then
			return false
		end
		local name = sanitize_config(state.config or defaultConfig)
		local out = { val = {}, wins = state.win_data, codec = "lcf1" }
		for k, v in pairs(state.val) do
			out.val[k] = marshal(v)
		end
		local ok = file.write(name, encode_config(json.encode(out)))
		if ok then
			state.config, state.fname = name, name
			state.dirty = false
			state.save_t = 0
			state.saved_at = now_s()
			_cfg_cache = nil
			write_active(name)
		end
		return ok
	end

	local function load_state()
		if state.loaded then
			return
		end
		state.loaded = true
		state.config, state.fname = defaultConfig, defaultConfig
		if not file then
			return
		end

		local active = read_active()
		if active and active ~= defaultConfig and file.exists(active) then
			state.config, state.fname = active, active
		end
		local parsed = read_config(state.config)
		if not parsed and state.config ~= defaultConfig then
			state.config, state.fname = defaultConfig, defaultConfig
			parsed = read_config(defaultConfig)
		end
		if parsed then
			apply_state(parsed)
			return
		end

		local legacy = read_config(legacy_filename())
		if legacy then
			apply_state(legacy)
			save_state(true)
			return
		end

		save_state(true)
	end

	guard.on("unload", function()
		save_state()
	end)

	Library.binds = {}

	function Library.bind(key, mode, start_on, vk_default)
		local b = Library.binds[key]
		if not b then
			b = { default = mode or "hold", on = (start_on == true), was = false, vk_default = vk_default or 0 }
			Library.binds[key] = b
		end
		return b
	end

	function Library.bind_mode(key)
		local m = state.val[key .. ":mode"]
		if m == nil then
			local b = Library.binds[key]
			m = b and b.default or "hold"
		end
		return m
	end

	function Library.bind_tick()
		for key, b in pairs(Library.binds) do
			local vk = state.val[key]
			if type(vk) ~= "number" then
				vk = b.vk_default
			end
			local mode = Library.bind_mode(key)
			local down = false
			if vk ~= 0 and state.keycap ~= key then
				local ok, d = pcall(input.key_down, vk)
				down = (ok and d) and true or false
			end
			if mode == "always" then
				b.on = true
			elseif mode == "hold" then
				b.on = down
			elseif down and not b.was then
				b.on = not b.on
			end
			b.was = down
		end
	end

	guard.on("paint", function()
		Library.bind_tick()
		if not state.dirty then
			state.dirty_t = nil
			return
		end
		local w = Library._all_windows[1]
		if w and w._skey then
			state.autosave_off = state.val[w:_skey("autosave")] == false
		end
		if state.autosave_off then
			return
		end
		local t = now_s()
		state.dirty_t = state.dirty_t or t
		if t - state.dirty_t >= 1.0 then
			state.dirty_t = nil
			save_state()
		end
	end)

	function Library._begin_frame()
		state.frame = state.frame + 1
		if state.keycap and state.keycap_key == nil then
			for _, vk in ipairs({ 0x04, 0x05, 0x06 }) do
				if input.key_down(vk) then
					state.keycap_key = vk
					break
				end
			end
		end
		state.tip = nil
		state.hovered_w = nil
		state._frame_started = true

		state.mx, state.my = input.cursor()
		state.dx = state.mx - state.pmx
		state.dy = state.my - state.pmy
		state.pmx, state.pmy = state.mx, state.my
		local lmb = input.key_down(0x01)
		state.lmb_clicked = lmb and not state.lmb_down
		state.lmb_released = (not lmb) and state.lmb_down
		state.lmb_down = lmb
		local rmb = input.key_down(0x02)
		state.rmb_clicked = rmb and not state.rmb_down
		state.rmb_down = rmb
		local function gv(v)
			if type(v) == "function" then
				local ok, r = pcall(v)
				v = ok and r or 0
			end
			return tonumber(v) or 0
		end
		state.dt = gv(globals.frametime)
		state.time = gv(globals.realtime)

		state.hovered_w = nil
		for i = #Library._all_windows, 1, -1 do
			local w = Library._all_windows[i]
			if point_in_rect(state.mx, state.my, w.x, w.y, w.w, w.h) then
				state.hovered_w = w
				break
			end
		end

		if state.focus_next ~= nil then
			state.focus_id = state.focus_next
			state.focus_next = nil
		end

		render.sink_keyboard(state.focus_id ~= nil or state.keycap ~= nil)

		local tb = render.textbox
		local want = state.focus_id
		local cur_v = want and state.val[want]
		if want and type(cur_v) == "string" then
			if not tb:IsFocused() then
				if state.tb_recapture or state.tb_for ~= want or state.tb_pending then
					tb.Text = cur_v
					state.tb_last, state.tb_for, state.tb_recapture, state.tb_pending = cur_v, want, nil, nil
					tb:CaptureFocus()
					tb.CursorPosition = #cur_v + 1
				else
					state.tb_pending = true
				end
			else
				local new, old = tb.Text, state.tb_last or ""
				local clean = new:gsub("[^\32-\126]", "")
				if clean ~= new then
					tb.Text = clean
					new = clean
				end
				if new ~= old then
					if #new >= #old and new:sub(1, #old) == old then
						for i = #old + 1, #new do
							state.chars[#state.chars + 1] = new:sub(i, i)
						end
					elseif #new < #old and old:sub(1, #new) == new then
						for _ = 1, #old - #new do
							state.chars[#state.chars + 1] = "\b"
						end
					else
						for _ = 1, #old do
							state.chars[#state.chars + 1] = "\b"
						end
						for i = 1, #new do
							state.chars[#state.chars + 1] = new:sub(i, i)
						end
					end
					state.tb_last = new
				end
			end
		elseif tb:IsFocused() then
			tb:ReleaseFocus()
		end
	end

	function Library._end_frame()
		if state.popup and state.popup.draw then
			state.popup.draw()
		end

		if state.lmb_released then
			state.active_id = nil
		end

		if state.tip and not state.tips_off then
			local pad = 6
			local lines = render.wrap_text(state.tip, 300, 12)
			if type(lines) ~= "table" or #lines == 0 then
				lines = { state.tip }
			end
			local tw, lh = 0, 0
			for _, l in ipairs(lines) do
				local lw, lhh = render.text_size(l, nil, 12)
				if lw > tw then
					tw = lw
				end
				lh = lhh
			end
			local th = lh * #lines + 2 * (#lines - 1)
			local x = state.mx + 14
			local y = state.my + 14
			local sw, sh = render.screen_size()
			if x + tw + pad * 2 > sw then
				x = sw - tw - pad * 2 - 4
			end
			if y + th + pad * 2 > sh then
				y = state.my - th - pad * 2 - 4
			end
			render.shadow(x - 2, y - 2, tw + pad * 2 + 4, th + pad * 2 + 4, Library.theme.shadow, 8, 4)
			render.rect_filled(x, y, tw + pad * 2, th + pad * 2, Library.theme.panel_alt, 4)
			render.rect(x, y, tw + pad * 2, th + pad * 2, Library.theme.border_hi, 4)
			for i, l in ipairs(lines) do
				render.text(x + pad, y + pad + (i - 1) * (lh + 2), Library.theme.text, l, nil, 12)
			end
		end

		if state.dirty and not state.autosave_off then
			state.save_t = state.save_t + state.dt
			if state.save_t > 0.5 then
				save_state()
			end
		end

		do
			local want = state.focus_id
			local v = want and state.val[want]
			if type(v) == "string" and v ~= state.tb_last then
				local tb = render.textbox
				tb.Text = v
				state.tb_last = v
				tb.CursorPosition = #v + 1
			end
		end

		state.chars = {}

		state.begun = {}
		state._frame_started = false
		state.wheel = 0
	end

	Library.begin_frame = Library._begin_frame
	Library.end_frame = Library._end_frame

	local Window = {}
	Window.__index = Window

	local itemGap = 5
	local fontSize = 12
	local contentTop = 10

	function lowercase(s, raw)
		if raw then
			return tostring(s)
		end
		return tostring(s):lower()
	end

	local function mix(a, b, t)
		local ar, ag, ab, aa = a:unpack()
		local br, bg, bb, ba = b:unpack()
		aa, ba = aa or 255, ba or 255
		return color(
			round(ar + (br - ar) * t),
			round(ag + (bg - ag) * t),
			round(ab + (bb - ab) * t),
			round(aa + (ba - aa) * t)
		)
	end

	local function anim(id, target, speed)
		if state.anim_off then
			state.anim[id] = target
			return target
		end
		local a = state.anim[id]
		if a == nil then
			a = target
		end
		a = a + (target - a) * clamp((state.dt or 0) * (speed or 16), 0, 1)
		if math.abs(a - target) < 0.003 then
			a = target
		end
		state.anim[id] = a
		return a
	end

	local function field(x, y, w, h, hov, dis, open)
		local t = Library.theme
		local top, bot
		if dis then
			top, bot = t.box_dis_top, t.box_dis_bot
		else
			top = mix(t.box_top, t.box_hi_top, hov)
			bot = mix(t.box_bot, t.box_hi_bot, hov)
		end
		render.rect_filled(x, y, w, h, bot, 2)
		render.gradient(x + 1, y + 1, w - 2, h - 2, top, bot, false)
		render.rect(x, y, w, h, open and t.accent_dim or mix(t.box_edge, t.border_hi, hov), 2)
	end

	function fade_line(x, y, w, h, col)
		local clear = col:alpha(0)
		render.gradient(x, y, w / 2, h, clear, col, true)
		render.gradient(x + w / 2, y, w / 2, h, col, clear, true)
	end

	function Library.window(opts)
		opts = opts or {}
		load_state()
		local w = {
			name = opts.name or "Window",
			raw_title = opts.raw_title,
			x = opts.x or 100,
			y = opts.y or 100,
			w = opts.w or 560,
			h = opts.h or 440,
			min_w = opts.min_w or 300,
			min_h = opts.min_h or 200,
			max_w = opts.max_w or 1600,
			max_h = opts.max_h or 1600,
			resizable = opts.resizable ~= false,
			draggable = opts.draggable ~= false,
			pad = opts.pad or 10,
			header_h = opts.header_h or 34,
			header_tabs = opts.tabs,
			scroll = 0,
			max_scroll = 0,
			_gh = {},
			_gstack = {},
			_cols = nil,
			_dis = false,
			_dis_stack = {},
			_cx = nil,
			_cy = 0,
			_row_h = nil,
			_in_row = false,
			_same = false,
			_lm = 0,
			_rm = 0,
			_last_hover = false,
			_clip = false,
		}

		w.user_tabs = {}
		for _, n in ipairs(opts.tabs or {}) do
			w.user_tabs[#w.user_tabs + 1] = n
		end
		if #w.user_tabs == 0 then
			w.user_tabs[1] = "main"
		end
		w.header_tabs = {}
		for i, n in ipairs(w.user_tabs) do
			w.header_tabs[i] = n
		end
		w.header_tabs[#w.header_tabs + 1] = "settings"
		w.def = { x = w.x, y = w.y, w = w.w, h = w.h }
		local p = state.win_data[w.name]
		if p then
			w.x, w.y = p.x or w.x, p.y or w.y
			w.w, w.h = p.w or w.w, p.h or w.h
		end
		setmetatable(w, Window)
		Library._all_windows[#Library._all_windows + 1] = w
		return w
	end

	function Window:_id(label, opts)
		local base = (opts and opts.id) or label or "widget"
		return self.name .. "/" .. tostring(base)
	end

	function Window:_hov(x, y, w, h)
		return state.hovered_w == self and not state.popup and point_in_rect(state.mx, state.my, x, y, w, h)
	end

	function Window:push_disabled(cond)
		self._dis_stack[#self._dis_stack + 1] = self._dis
		self._dis = self._dis or (cond and true or false)
		return self
	end

	function Window:pop_disabled()
		if #self._dis_stack > 0 then
			self._dis = table.remove(self._dis_stack)
		end
		return self
	end

	function Window:_flush()
		if self._in_row then
			self._cy = self._cy + (self._row_h or 0) + itemGap
			self._in_row = false
		end
		self._row_h = nil
	end

	function Window:_place(w, h)
		local x, y
		if self._same then
			x = self._cx or (self.content_x + self._lm)
			y = self._cy
			self._same = false
		else
			self:_flush()
			x = self.content_x + self._lm
			y = self._cy
		end
		if w == nil then
			w = self.content_w - self._lm - self._rm
		end
		self._cx = x + w + itemGap
		self._row_h = math.max(self._row_h or 0, h)
		self._in_row = true
		return x, y, w
	end

	function Window:tab()
		local v = state.val[self.name .. "/__tab"]
		if type(v) ~= "number" then
			v = 1
		end
		v = clamp(v, 1, #self.header_tabs)
		if v > #self.user_tabs then
			return nil
		end
		return v
	end

	function Window:begin()
		if not state._frame_started then
			Library._begin_frame()
		end
		table.insert(state.begun, self)
		self:_apply_settings()

		local t = Library.theme
		local drag_id = "win:" .. self.name
		local resize_id = "resize:" .. self.name

		if self.draggable and not state.locked and state.active_id == drag_id then
			self.x = self.x + state.dx
			self.y = self.y + state.dy
			self:_save_geom()
		end
		if self.resizable and not state.locked and state.active_id == resize_id then
			self.w = clamp(self.w + state.dx, self.min_w, self.max_w)
			self.h = clamp(self.h + state.dy, self.min_h, self.max_h)
			self:_save_geom()
		end

		local x, y, w, h = self.x, self.y, self.w, self.h
		local hh = self.header_h

		local ws = Library.window_shadow
		render.shadow(x, y, w, h, t.shadow:alpha(ws.alpha), ws.blur, 8)
		render.rect_filled(x, y, w, h, t.bg, 8)
		render.rect(x, y, w, h, t.window_border, 8)

		fade_line(x + 14, y + 1, w - 28, 1, color(255, 255, 255, 16))

		local lx, ly = x + 18, y + hh / 2
		render.circle_filled(lx, ly, 7, t.logo, 22)
		render.circle_filled(lx + 3.5, ly - 2.5, 6, t.bg, 22)
		local title = lowercase(self.name, self.raw_title)
		local _, tth = render.text_size(title, nil, 18)
		render.text(x + 32, y + (hh - tth) / 2, t.wordmark, title, nil, 18)

		do
			local peak = mix(t.bg, t.accent, 0.58)
			fade_line(x + 1, y + hh - 1, w - 2, 1, peak:alpha(150))
			fade_line(x + 1, y + hh, w - 2, 1, peak)
			fade_line(x + 40, y + hh + 1, w - 80, 1, peak:alpha(46))
		end

		local tab_hit = false
		if self.header_tabs and #self.header_tabs > 0 then
			local tid = self.name .. "/__tab"
			local active = state.val[tid]
			if type(active) ~= "number" then
				active = 1
				state.val[tid] = 1
				state.dirty = true
			end
			active = clamp(active, 1, #self.header_tabs)
			local fs, sp = 13, 14
			local ws, xs, total = {}, {}, 0
			for i, nm in ipairs(self.header_tabs) do
				ws[i] = render.text_size(lowercase(nm), nil, fs)
				total = total + ws[i] + (i > 1 and sp or 0)
			end
			local tx = x + w - 16 - total
			local th_ref = 0
			for i, nm in ipairs(self.header_tabs) do
				local txt = lowercase(nm)
				local _, th = render.text_size(txt, nil, fs)
				th_ref = th
				xs[i] = tx
				local hover = self:_hov(tx - 4, y, ws[i] + 8, hh)
				if hover then
					tab_hit = true
				end
				if hover and state.lmb_clicked and state.active_id == nil then
					active = i
					state.val[tid] = i
					state.dirty = true
				end
				local sel = (i == active)
				local a = anim(tid .. ":" .. i, sel and 1 or 0)
				local ha = anim(tid .. ":h" .. i, hover and 1 or 0)
				local col = mix(mix(t.tab, t.tab_hover, ha), t.tab_active, a)
				render.text(tx, y + (hh - th) / 2, col, txt, nil, fs)
				tx = tx + ws[i] + sp
			end
			local ux = x + anim(tid .. ":ux", xs[active] - x, 18)
			local uw = anim(tid .. ":uw", ws[active], 18)
			local uy = y + (hh - th_ref) / 2 + th_ref + 3
			render.rect_filled(ux, uy, uw, 2, t.accent)
		end

		if
			self.draggable
			and not state.locked
			and state.lmb_clicked
			and not state.popup
			and not tab_hit
			and state.hovered_w == self
			and point_in_rect(state.mx, state.my, x, y, w, hh)
			and state.active_id == nil
		then
			state.active_id = drag_id
		end

		local pad = self.pad
		local cx = x + pad
		local cy0 = y + hh + contentTop
		local cw = w - pad * 2
		local ch = h - hh - contentTop - pad

		local max_known = math.max(0, (self.content_h or ch) - ch)
		self.scroll = clamp(self.scroll, 0, max_known)
		self.content_x = cx
		self.content_y = cy0
		self.content_w = cw
		self.content_visible = ch
		self._cx = nil
		self._row_h = nil
		self._in_row = false
		self._same = false
		self._lm, self._rm = 0, 0
		self._gstack = {}
		self._cols = nil
		self._dis, self._dis_stack = false, {}

		local sid = "scroll:" .. self.name
		if state.active_id == sid then
			local sw = 2
			local sy, sh = cy0 + 6, ch - 12
			local thumb_h = math.max(24, sh * (ch / (self.content_h or ch)))
			if sh - thumb_h > 0 then
				local ny = clamp(state.my + (self._scroll_grab or 0), sy, sy + sh - thumb_h)
				self.scroll = (ny - sy) / (sh - thumb_h) * max_known
			end
			if not state.lmb_down then
				state.active_id = nil
			end
		end

		if
			state.hovered_w == self
			and state.wheel ~= 0
			and not state.popup
			and point_in_rect(state.mx, state.my, x, y + hh, w, h - hh)
		then
			self.scroll = clamp(self.scroll - state.wheel * 28, 0, max_known)
		end

		self._cy = cy0 - self.scroll

		render.clip_push(cx, cy0, cw, ch)
		self._clip = true
		return self
	end

	function Window:_save_geom()
		state.win_data[self.name] = state.win_data[self.name] or {}
		local g = state.win_data[self.name]
		g.x, g.y, g.w, g.h = self.x, self.y, self.w, self.h
		state.dirty = true
	end

	function Window:finish()
		if self:tab() == nil then
			self:_draw_settings()
		end
		if self._clip then
			render.clip_pop()
			self._clip = false
		end

		local t = Library.theme
		local x, y, w, h = self.x, self.y, self.w, self.h
		local hh, pad = self.header_h, self.pad
		local cy0 = y + hh + contentTop
		local ch = h - hh - contentTop - pad

		while #self._gstack > 0 do
			self:end_group()
		end
		if self._cols then
			self:end_columns()
		end
		self:_flush()

		local content_h = (self._cy + self.scroll) - cy0
		self.content_h = content_h
		local max_scroll = math.max(0, content_h - ch)
		self.scroll = clamp(self.scroll, 0, max_scroll)
		self.max_scroll = max_scroll

		if content_h > ch then
			local sw = 2
			local sx = x + w - sw - 3
			local sy, sh = cy0 + 6, ch - 12
			local thumb_h = math.max(24, sh * (ch / content_h))
			local thumb_y = sy + (sh - thumb_h) * (self.scroll / max_scroll)
			local sid = "scroll:" .. self.name
			local thumb_hover = point_in_rect(state.mx, state.my, sx - 5, thumb_y, sw + 10, thumb_h)
			local a = anim(sid, (thumb_hover or state.active_id == sid) and 1 or 0)
			render.rect_filled(sx, thumb_y, sw, thumb_h, mix(t.scrollbar, t.scrollbar_h, a), 1)
			if
				state.lmb_clicked
				and thumb_hover
				and state.hovered_w == self
				and not state.popup
				and state.active_id == nil
			then
				state.active_id = sid
				self._scroll_grab = thumb_y - state.my
			end
		end

		if self.resizable and not state.locked then
			local gw, gh = 14, 14
			local gx, gy = x + w - gw - 1, y + h - gh - 1
			render.line(gx + 4, gy + gh - 3, gx + gw - 3, gy + 4, t.border_hi, 1)
			render.line(gx + 9, gy + gh - 3, gx + gw - 3, gy + 9, t.border_hi, 1)
			if
				state.lmb_clicked
				and state.hovered_w == self
				and not state.popup
				and state.active_id == nil
				and point_in_rect(state.mx, state.my, gx, gy, gw, gh)
			then
				state.active_id = "resize:" .. self.name
			end
		end

		for i = #state.begun, 1, -1 do
			if state.begun[i] == self then
				table.remove(state.begun, i)
				break
			end
		end
		if #state.begun == 0 then
			Library._end_frame()
		end
	end

	function Window:same_line()
		self._same = true
		return self
	end

	function Window:spacing(n)
		self:_flush()
		self._cy = self._cy + (n or 8)
		self._cx = nil
		return self
	end

	function Window:tooltip(text)
		if self._last_hover then
			state.tip = text
		end
		return self
	end

	function Window:columns(n, gap)
		self:_flush()
		self._cx = nil
		gap = gap or 8
		local avail = self.content_w - self._lm - self._rm
		self._cols = {
			n = n,
			i = 1,
			gap = gap,
			lm0 = self._lm,
			rm0 = self._rm,
			cw = (avail - gap * (n - 1)) / n,
			y0 = self._cy,
			maxy = self._cy,
		}
		self:_set_col()
		return self
	end

	function Window:_set_col()
		local c = self._cols
		self._lm = c.lm0 + (c.i - 1) * (c.cw + c.gap)
		self._rm = self.content_w - self._lm - c.cw
	end

	function Window:next_column()
		local c = self._cols
		if not c then
			return self
		end
		self:_flush()
		self._cx = nil
		c.maxy = math.max(c.maxy, self._cy)
		c.i = math.min(c.i + 1, c.n)
		self._cy = c.y0
		self:_set_col()
		return self
	end

	function Window:end_columns()
		local c = self._cols
		if not c then
			return self
		end
		self:_flush()
		self._cx = nil
		self._cy = math.max(c.maxy, self._cy)
		self._lm, self._rm = c.lm0, c.rm0
		self._cols = nil
		return self
	end

	function Window:group(title, opts)
		opts = opts or {}
		self:_flush()
		self._cx = nil
		self._same = false
		local t = Library.theme
		local lm, rm = self._lm, self._rm
		local x = self.content_x + lm
		local w = self.content_w - lm - rm
		local y = self._cy
		local key = self.name .. "/grp/" .. tostring(opts.id or title)
		local h = self._gh[key] or 90
		local txt = lowercase(title, opts.raw)
		local _, th = render.text_size(txt, nil, 13)
		render.rect_filled(x, y, w, h, t.panel, 4)
		render.rect(x, y, w, h, t.border, 4)
		render.text(x + w / 2, y + (24 - th) / 2 + 1, t.title, txt, "c", 13)
		fade_line(x + 6, y + 24, w - 12, 2, t.line)
		self._gstack[#self._gstack + 1] = { key = key, y = y, lm = lm, rm = rm }
		self._lm, self._rm = lm + 8, rm + 8
		self._cy = y + 24 + 2 + 10
		return self
	end

	function Window:end_group()
		local g = table.remove(self._gstack)
		if not g then
			return self
		end
		self:_flush()
		self._cx = nil
		local h = (self._cy - g.y) + 3
		self._gh[g.key] = h
		self._lm, self._rm = g.lm, g.rm
		self._cy = g.y + h + 10
		return self
	end

	local function bind_text(key, vk, capturing)
		if capturing then
			return "..."
		end
		local mode = Library.bind_mode(key)
		if mode == "always" then
			return "always on"
		end
		if vk ~= 0 then
			return key_label(vk) .. " (" .. mode .. ")"
		end
		return "none"
	end

	function Window:_open_bind_popup(key, ax, ay, aw, ah)
		if state.popup and state.popup.id == key then
			state.popup = nil
			return
		end
		local anchor = { ax, ay, aw, ah }
		state.popup = {
			id = key,
			draw = function()
				self:_draw_bind_popup(key, ax + aw, ay + ah + 2, anchor)
			end,
		}
	end

	function Window:_draw_bind_popup(key, right, py, anchor)
		local t = Library.theme
		local items =
			{ { "hold", "hold" }, { "toggle", "toggle" }, { "always", "always on" }, { "clear", "clear key" } }
		local pw, item_h = 88, 18
		local ph = #items * item_h + 6
		local sw, sh = render.screen_size()
		local px = clamp(right - pw, 4, sw - pw - 4)
		if py + ph > sh then
			py = math.max(8, anchor[2] - ph - 2)
		end
		state.popup_rect = { px, py, pw, ph }
		if
			state.lmb_clicked
			and not point_in_rect(state.mx, state.my, px, py, pw, ph)
			and not point_in_rect(state.mx, state.my, anchor[1], anchor[2], anchor[3], anchor[4])
		then
			state.popup = nil
			return
		end
		render.shadow(px, py, pw, ph, t.shadow, 10, 3)
		render.rect_filled(px, py, pw, ph, t.panel_alt, 3)
		render.rect(px, py, pw, ph, t.border_hi, 3)
		local cur = Library.bind_mode(key)
		for i, it in ipairs(items) do
			local iy = py + 3 + (i - 1) * item_h
			local hover = point_in_rect(state.mx, state.my, px + 3, iy, pw - 6, item_h)
			if hover then
				render.rect_filled(px + 3, iy, pw - 6, item_h, t.hover, 2)
			end
			local _, th = render.text_size(it[2], nil, fontSize)
			local col = (it[1] == cur) and t.accent or (hover and t.text or t.text_dim)
			if it[1] == "clear" then
				col = hover and t.text or t.text_hint
			end
			render.text(px + 10, iy + (item_h - th) / 2, col, it[2], nil, fontSize)
			if hover and state.lmb_clicked then
				if it[1] == "clear" then
					state.val[key] = 0
				else
					state.val[key .. ":mode"] = it[1]
				end
				state.dirty = true
				state.popup = nil
			end
		end
	end

	function Window:button(label, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local txt = lowercase(label, opts.raw)
		local tw, th = render.text_size(txt, nil, fs)
		local h = opts.h or 20
		local w = opts.w or (self._same and (tw + 22) or nil)
		local x, y, w = self:_place(w, h)
		local disabled = opts.disabled or self._dis
		local hover = (not disabled) and self:_hov(x, y, w, h)
		local a = anim(id .. ":h", hover and 1 or 0)
		field(x, y, w, h, hover and state.lmb_down and 1 or a * 0.8, disabled, false)
		local col = disabled and t.text_dis
			or (opts.accent and mix(t.accent_dim, t.accent, a) or mix(t.text_dim, t.text, a))
		render.text(x + w / 2, y + (h - th) / 2, col, txt, "c", fs)
		self._last_hover = hover
		if opts.tip and hover then
			state.tip = opts.tip
		end
		return hover and state.lmb_clicked or false
	end

	function Window:checkbox(label, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local txt = lowercase(label, opts.raw)
		local tw, th = render.text_size(txt, nil, fs)
		local box = 12
		local h = math.max(box, th) + 3
		local w = opts.w or (self._same and (box + 9 + tw) or nil)
		local x, y, w = self:_place(w, h)
		local v = state.val[id]
		if v == nil then
			v = opts.default or false
			state.val[id] = v
			state.dirty = true
		end
		local disabled = opts.disabled or self._dis

		local info_row, bind_w, key_id = 0, 0, id .. ":key"
		if opts.bind then
			Library.bind(key_id, opts.mode, opts.start_on, opts.bind_default)
			info_row = state.val[key_id]
			if info_row == nil then
				info_row = opts.bind_default or 0
				state.val[key_id] = info_row
				state.dirty = true
			end
			local capturing = (state.keycap == key_id)
			local btxt = bind_text(key_id, info_row, capturing)
			local bw = render.text_size(btxt, nil, fs)
			bind_w = bw + 10
			local bhov = (not disabled) and self:_hov(x + w - bw - 4, y, bw + 8, h)
			if bhov and state.lmb_clicked and state.active_id == nil then
				state.keycap = key_id
				capturing = true
			end
			if bhov and state.rmb_clicked and state.active_id == nil then
				self:_open_bind_popup(key_id, x + w - bw - 4, y, bw + 8, h)
			end
			if capturing and state.keycap_key then
				info_row = state.keycap_key
				state.val[key_id] = info_row
				state.dirty = true
				state.keycap = nil
				state.keycap_key = nil
				capturing = false
			end
			btxt = bind_text(key_id, info_row, capturing)
			bw = render.text_size(btxt, nil, fs)
			local kc = disabled and t.text_dis or (capturing and t.accent or (bhov and t.text or t.text_hint))
			render.text(x + w - bw, y + (h - th) / 2, kc, btxt, nil, fs)
		end

		local hover = (not disabled) and self:_hov(x, y, w - bind_w, h)
		if hover and state.lmb_clicked and state.active_id == nil then
			v = not v
			state.val[id] = v
			state.dirty = true
		end

		local a = anim(id .. ":a", v and 1 or 0)
		local ha = anim(id .. ":h", hover and 1 or 0)
		local bx, by = x, y + (h - box) / 2

		render.rect_filled(bx, by, box, box, t.box_top, 2)
		render.gradient(bx + 1, by + 1, box - 2, box - 2, mix(t.box_top, t.box_hi_top, ha), t.box_top, false)

		local on_col = disabled and t.check_dis or t.accent
		if a > 0.01 then
			render.rect_filled(bx, by, box, box, on_col:alpha(round(255 * a)), 2)
		end
		if a > 0.01 and not disabled then
			render.rect_filled(bx + 1, by + 1, box - 2, 1, color(255, 255, 255, round(70 * a)))
		end
		render.rect(bx, by, box, box, mix(t.box_edge, t.check_edge, a), 2)
		local lcol
		if disabled then
			lcol = t.text_dis_check
		else
			lcol = mix(t.text, t.text_hi, a)
		end
		render.text(bx + box + 9, y + (h - th) / 2, lcol, txt, nil, fs)
		self._last_hover = hover
		if opts.tip and hover then
			state.tip = opts.tip
		end
		return v, info_row
	end

	local function slider(self, label, min, max, opts, is_float)
		opts = opts or {}
		local id = self:_id(label, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local txt = lowercase(label, opts.raw)
		local lw, lh = render.text_size(txt, nil, fs)
		local bar = 15
		local h = lh + 2 + bar
		local w = opts.w or (self._same and 140 or nil)
		local x, y, w = self:_place(w, h)
		local v = state.val[id]
		if v == nil then
			v = opts.default ~= nil and opts.default or min
			state.val[id] = v
			state.dirty = true
		end
		local disabled = opts.disabled or self._dis
		render.text(x, y, disabled and t.text_dis or t.text_dim, txt, nil, fs)

		local ty = y + lh + 2
		local hover = (not disabled) and self:_hov(x, ty - 2, w, bar + 4)
		local on = hover or state.active_id == id
		local ha = anim(id .. ":h", on and 1 or 0)
		local frac = (max > min) and clamp((v - min) / (max - min), 0, 1) or 0
		local fa = anim(id .. ":f", frac, 30)

		field(x, ty, w, bar, ha * 0.6, disabled, false)
		local fw = (w - 2) * fa
		if fw > 0.5 then
			local ftop = mix(t.fill_top, t.fill_hi_top, ha)
			local fbot = mix(t.fill_bot, t.fill_hi_bot, ha)
			if state.active_id == id then
				ftop = mix(ftop, t.accent, 0.22)
				fbot = mix(fbot, t.accent, 0.12)
			end
			render.gradient(x + 1, ty + 1, fw, bar - 2, ftop, fbot, false)
			render.rect_filled(x + 1, ty + 1, fw, 1, mix(ftop, color(255, 255, 255), 0.10))
		end

		local val_str
		if opts.format then
			val_str = string.format(opts.format, v)
		elseif is_float then
			val_str = string.format("%.1f", v)
		else
			val_str = tostring(math.floor(v))
		end
		local _, vth = render.text_size(val_str, nil, fs)
		render.text(x + w / 2, ty + (bar - vth) / 2, disabled and t.text_val_dis or t.text_val, val_str, "c", fs)

		if hover and state.lmb_clicked and state.active_id == nil then
			state.active_id = id
		end
		if state.active_id == id then
			local nf = (clamp(state.mx, x + 1, x + w - 1) - (x + 1)) / (w - 2)
			local nv = min + nf * (max - min)
			if opts.step and opts.step > 0 then
				nv = math.floor(nv / opts.step + 0.5) * opts.step
			end
			if not is_float then
				nv = math.floor(nv + 0.5)
			end
			nv = clamp(nv, min, max)
			if nv ~= v then
				v = nv
				state.val[id] = v
				state.dirty = true
			end
			if not state.lmb_down then
				state.active_id = nil
			end
		end
		self._last_hover = hover
		if opts.tip and hover then
			state.tip = opts.tip
		end
		return v
	end

	function Window:slider_int(label, min, max, opts)
		return slider(self, label, min, max, opts, false)
	end
	function Window:slider_float(label, min, max, opts)
		return slider(self, label, min, max, opts, true)
	end

	function Window:_dropdown(id, label, text, opts, items, multi, align)
		local t = Library.theme
		local fs = opts.size or fontSize
		local ltxt = lowercase(label, opts.raw)
		local lw, lh = render.text_size(ltxt, nil, fs)
		local bh = 15
		local h = lh + 2 + bh
		local w = opts.w or (self._same and 140 or nil)
		local x, y, w = self:_place(w, h)
		local disabled = opts.disabled or self._dis
		render.text(x, y, disabled and t.text_dis or t.text_dim, ltxt, nil, fs)
		local bx, by, bw = x, y + lh + 2, w
		local hover = (not disabled) and self:_hov(bx, by, bw, bh)
		local open = state.popup and state.popup.id == id
		if hover and state.lmb_clicked and state.active_id == nil then
			if open then
				state.popup = nil
			else
				local anchor = { bx, by, bw, bh }
				local vis = math.min(#items, 10)
				local list_h = vis * 18 + 6
				local st = { scroll = 0 }
				local cur = state.val[id]
				if type(cur) == "number" and cur > vis then
					st.scroll = math.min(cur - 1, #items - vis)
				end
				state.popup = {
					id = id,
					draw = function()
						self:_draw_list_popup(id, items, opts, bx, by + bh + 2, bw, list_h, anchor, multi, st)
					end,
				}
			end
		end
		local a = anim(id .. ":h", (hover or open) and 1 or 0)
		field(bx, by, bw, bh, a, disabled, open)
		local tw = render.text_size(text, nil, fs)
		while tw > bw - 14 and #text > 3 do
			text = text:sub(1, #text - 3) .. ".."
			tw = render.text_size(text, nil, fs)
		end
		local _, th = render.text_size(text, nil, fs)
		local col = disabled and t.text_dis or t.text
		if align == "left" then
			render.text(bx + 7, by + (bh - th) / 2, col, text, nil, fs)
		else
			render.text(bx + bw / 2, by + (bh - th) / 2, col, text, "c", fs)
		end
		self._last_hover = hover
		if opts.tip and hover then
			state.tip = opts.tip
		end
	end

	function Window:combo(label, items, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local v = state.val[id]
		if v == nil then
			v = opts.default or 1
			state.val[id] = v
			state.dirty = true
		end
		local cur = (type(v) == "number") and (items[v] or items[1] or "") or v
		self:_dropdown(id, label, lowercase(cur, opts.raw), opts, items, false, opts.align or "center")
		return state.val[id]
	end

	function Window:multi_combo(label, items, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local sel = state.val[id]
		if not sel then
			sel = {}
			if opts.defaults then
				for i = 1, #items do
					sel[i] = opts.defaults[i] or false
				end
			end
			state.val[id] = sel
			state.dirty = true
		end
		local names = {}
		for i = 1, #items do
			if sel[i] then
				names[#names + 1] = lowercase(items[i], opts.raw)
			end
		end
		local cur = #names == 0 and "none" or table.concat(names, ", ")
		self:_dropdown(id, label, cur, opts, items, true, opts.align or "left")
		return sel
	end

	function Window:_draw_list_popup(id, items, opts, px, py, pw, ph, anchor, multi, st)
		local t = Library.theme
		local fs = (opts and opts.size) or fontSize
		local _, sh = render.screen_size()
		if py + ph > sh then
			py = math.max(8, anchor[2] - ph - 2)
		end
		state.popup_rect = { px, py, pw, ph }
		if
			state.lmb_clicked
			and not point_in_rect(state.mx, state.my, px, py, pw, ph)
			and not point_in_rect(state.mx, state.my, anchor[1], anchor[2], anchor[3], anchor[4])
		then
			state.popup = nil
			return
		end
		render.shadow(px, py, pw, ph, t.shadow, 10, 3)
		render.rect_filled(px, py, pw, ph, t.panel_alt, 3)
		render.rect(px, py, pw, ph, t.border_hi, 3)
		local v = state.val[id]
		local item_h = 18
		local vis = math.min(#items, 10)
		st = st or { scroll = 0 }
		if state.wheel ~= 0 and point_in_rect(state.mx, state.my, px, py, pw, ph) then
			st.scroll = clamp(st.scroll - (state.wheel > 0 and 1 or -1), 0, math.max(0, #items - vis))
		end
		if #items > vis then
			local th = (ph - 6) * vis / #items
			local ty = py + 3 + (ph - 6 - th) * st.scroll / (#items - vis)
			render.rect_filled(px + pw - 4, ty, 2, th, t.scrollbar_h, 1)
		end
		for n = 1, vis do
			local i = n + st.scroll
			local name = items[i]
			local iy = py + 3 + (n - 1) * item_h
			local hover = point_in_rect(state.mx, state.my, px + 3, iy, pw - 6, item_h)
			if hover then
				render.rect_filled(px + 3, iy, pw - 6, item_h, t.hover, 2)
			end
			local txt = lowercase(name, opts and opts.raw)
			local _, th = render.text_size(txt, nil, fs)
			if multi then
				local box = 10
				local bx, by = px + 9, iy + (item_h - box) / 2
				render.rect_filled(bx, by, box, box, v[i] and t.accent or t.box_top, 2)
				render.rect(bx, by, box, box, v[i] and t.check_edge or t.box_edge, 2)
				render.text(bx + box + 8, iy + (item_h - th) / 2, v[i] and t.text_hi or t.text_dim, txt, nil, fs)
				if hover and state.lmb_clicked then
					v[i] = not v[i]
					state.dirty = true
				end
			else
				local sel = (v == i) or (v == name)
				render.text(
					px + 10,
					iy + (item_h - th) / 2,
					sel and t.accent or (hover and t.text or t.text_dim),
					txt,
					nil,
					fs
				)
				if hover and state.lmb_clicked then
					state.val[id] = (opts and opts.return_string) and name or i
					state.dirty = true
					state.popup = nil
				end
			end
		end
	end

	function Window:color(label, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local txt = lowercase(label, opts.raw)
		local lw, lh = render.text_size(txt, nil, fs)
		local h = 17
		local w = opts.w or (self._same and 140 or nil)
		local x, y, w = self:_place(w, h)
		local stored = state.val[id]
		if stored == nil then
			local d = opts.default or color(255, 255, 255)
			stored = (type(d) == "string") and d or d:hex()
			state.val[id] = stored
			state.dirty = true
		end
		local col = (type(stored) == "string") and color(stored) or stored
		local disabled = opts.disabled or self._dis
		render.text(x, y + (h - lh) / 2, disabled and t.text_dis or t.text_dim, txt, nil, fs)
		local sw, sh = 24, 11
		local bx, by = x + w - sw, y + (h - sh) / 2
		local hover = (not disabled) and self:_hov(x, y, w, h)
		local open = state.popup and state.popup.id == id
		if hover and state.lmb_clicked and state.active_id == nil then
			if open then
				state.popup = nil
			else
				local anchor = { bx, by, sw, sh }
				state.popup = {
					id = id,
					draw = function()
						self:_draw_color_popup(id, bx + sw, by + sh + 4, anchor, col)
					end,
				}
			end
		end
		local a = anim(id .. ":h", (hover or open) and 1 or 0)
		render.rect_filled(bx, by, sw, sh, disabled and col:alpha(90) or col, 2)
		render.rect(bx, by, sw, sh, mix(t.box_edge, t.border_hi, a), 2)
		self._last_hover = hover
		if opts.tip and hover then
			state.tip = opts.tip
		end
		return col
	end

	local function rgb_to_hsv(r, g, b)
		r, g, b = r / 255, g / 255, b / 255
		local max, min = math.max(r, g, b), math.min(r, g, b)
		local d = max - min
		local h = 0
		if d > 0 then
			if max == r then
				h = ((g - b) / d) % 6
			elseif max == g then
				h = (b - r) / d + 2
			else
				h = (r - g) / d + 4
			end
			h = h * 60
			if h < 0 then
				h = h + 360
			end
		end
		local s = max == 0 and 0 or d / max
		return h, s, max
	end

	function Window:_draw_color_popup(id, px, py, anchor, cur_col)
		local t = Library.theme
		local fs = fontSize
		local ppw, pph = 200, 196
		local sw, sh = render.screen_size()
		px = px - ppw
		if px < 4 then
			px = 4
		end
		if px + ppw > sw then
			px = sw - ppw - 4
		end
		if py + pph > sh then
			py = math.max(8, anchor[2] - pph - 4)
		end
		state.popup_rect = { px, py, ppw, pph }
		if
			state.lmb_clicked
			and not point_in_rect(state.mx, state.my, px, py, ppw, pph)
			and not point_in_rect(state.mx, state.my, anchor[1], anchor[2], anchor[3], anchor[4])
		then
			state.popup = nil
			return
		end
		local ws = state.val[id .. ":hsv"]
		if not ws then
			local r, g, b, a = cur_col:unpack()
			local h, s, v = rgb_to_hsv(r, g, b)
			ws = { h = h, s = s, v = v, a = (a or 255) / 255 }
			state.val[id .. ":hsv"] = ws
		end
		local function commit()
			state.val[id] = hsv_to_color(ws.h, ws.s, ws.v, ws.a):hex()
			state.dirty = true
		end
		render.shadow(px, py, ppw, pph, t.shadow, 12, 4)
		render.rect_filled(px, py, ppw, pph, t.panel_alt, 4)
		render.rect(px, py, ppw, pph, t.border_hi, 4)

		local pad = 8
		local svx, svy = px + pad, py + pad
		local svw = ppw - pad * 2 - 24
		local svh = pph - pad * 2 - 28
		render.rect_filled(svx, svy, svw, svh, hsv_to_color(ws.h, 1, 1, 1))
		render.gradient(svx, svy, svw, svh, color(255, 255, 255, 255), color(255, 255, 255, 0), true)
		render.gradient(svx, svy, svw, svh, color(0, 0, 0, 0), color(0, 0, 0, 255), false)
		local kx, ky = svx + ws.s * svw, svy + (1 - ws.v) * svh
		render.circle_filled(kx, ky, 4, color(255, 255, 255), 14)
		render.circle(kx, ky, 4, color(0, 0, 0), 14)
		local sv_id = id .. ":sv"
		if point_in_rect(state.mx, state.my, svx, svy, svw, svh) and state.lmb_clicked and state.active_id == nil then
			state.active_id = sv_id
		end
		if state.active_id == sv_id then
			ws.s = clamp((state.mx - svx) / svw, 0, 1)
			ws.v = clamp(1 - (state.my - svy) / svh, 0, 1)
			commit()
			if not state.lmb_down then
				state.active_id = nil
			end
		end
		local hx, hy, hw, hh = svx + svw + 8, svy, 12, svh
		for i = 0, 5 do
			render.gradient(
				hx,
				hy + (i / 6) * hh,
				hw,
				hh / 6 + 1,
				hsv_to_color((i / 6) * 360, 1, 1, 1),
				hsv_to_color(((i + 1) / 6) * 360, 1, 1, 1),
				false
			)
		end
		local hy_pos = hy + (ws.h / 360) * hh
		render.line(hx - 2, hy_pos, hx + hw + 2, hy_pos, color(255, 255, 255), 2)
		local h_id = id .. ":hue"
		if point_in_rect(state.mx, state.my, hx, hy, hw, hh) and state.lmb_clicked and state.active_id == nil then
			state.active_id = h_id
		end
		if state.active_id == h_id then
			ws.h = clamp((state.my - hy) / hh, 0, 1) * 360
			commit()
			if not state.lmb_down then
				state.active_id = nil
			end
		end
		local ax, ay, aw, ah = svx, py + pph - pad - 12, ppw - pad * 2, 12
		local cur = hsv_to_color(ws.h, ws.s, ws.v, 1)
		render.rect_filled(ax, ay, aw, ah, t.box_top)
		render.gradient(ax, ay, aw, ah, cur:alpha(0), cur:alpha(255), true)
		render.rect(ax, ay, aw, ah, t.box_edge)
		local ax_pos = ax + ws.a * aw
		render.line(ax_pos, ay - 2, ax_pos, ay + ah + 2, color(255, 255, 255), 2)
		local a_id = id .. ":alpha"
		if point_in_rect(state.mx, state.my, ax, ay, aw, ah) and state.lmb_clicked and state.active_id == nil then
			state.active_id = a_id
		end
		if state.active_id == a_id then
			ws.a = clamp((state.mx - ax) / aw, 0, 1)
			commit()
			if not state.lmb_down then
				state.active_id = nil
			end
		end
		render.text(px + pad, py + pph - pad - 26, t.text_dim, hsv_to_color(ws.h, ws.s, ws.v, ws.a):hex(), nil, fs)
	end

	function Window:text_input(label, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local ltxt = lowercase(label, opts.raw)
		local lw, lh = render.text_size(ltxt, nil, fs)
		local bh = 15
		local h = lh + 2 + bh
		local w = opts.w or (self._same and 140 or nil)
		local x, y, w = self:_place(w, h)
		local v = state.val[id]
		if v == nil then
			v = opts.default or ""
			state.val[id] = v
			state.dirty = true
		end
		local disabled = opts.disabled or self._dis
		render.text(x, y, disabled and t.text_dis or t.text_dim, ltxt, nil, fs)
		local bx, by, bw = x, y + lh + 2, w
		local hover = (not disabled) and self:_hov(bx, by, bw, bh)
		local focused = (state.focus_id == id) and not disabled
		if hover and state.lmb_clicked then
			state.focus_id = id
			state.focus_next = nil
			focused = true
		end
		if focused and #state.chars > 0 then
			for i = 1, #state.chars do
				local ch = state.chars[i]
				if ch == "\b" then
					v = v:sub(1, #v - 1)
				elseif ch == "\r" then
					state.focus_next = nil
					if opts.on_enter then
						opts.on_enter(v)
					end
				elseif ch == escapeChar then
					v = opts.default or ""
					state.focus_next = nil
				elseif #v < (opts.maxlen or 256) then
					v = v .. ch
				end
			end
			state.val[id] = v
			state.dirty = true
		end
		local a = anim(id .. ":h", (hover or focused) and 1 or 0)
		field(bx, by, bw, bh, a, disabled, focused)
		local _, th = render.text_size(v ~= "" and v or "a", nil, fs)
		render.text(bx + 7, by + (bh - th) / 2, disabled and t.text_dis or t.text, v, nil, fs)
		if focused and (math.floor(state.time * 2) % 2 == 0) then
			local cw = render.text_size(v, nil, fs)
			render.rect_filled(bx + 7 + cw + 1, by + 3, 1, bh - 6, t.text)
		end
		self._last_hover = hover
		if opts.tip and hover then
			state.tip = opts.tip
		end
		return v, focused
	end

	function Window:keybind(label, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local txt = lowercase(label, opts.raw)
		local lw, lh = render.text_size(txt, nil, fs)
		local h = 17
		local w = opts.w or (self._same and 140 or nil)
		local x, y, w = self:_place(w, h)
		Library.bind(id, opts.mode, opts.start_on, opts.default)
		local v = state.val[id]
		if v == nil then
			v = opts.default or 0
			state.val[id] = v
			state.dirty = true
		end
		local disabled = opts.disabled or self._dis
		render.text(x, y + (h - lh) / 2, disabled and t.text_dis or t.text_dim, txt, nil, fs)
		local capturing = (state.keycap == id)
		local lbl = bind_text(id, v, capturing)
		local bw = render.text_size(lbl, nil, fs)
		local hover = (not disabled) and self:_hov(x + w - bw - 8, y, bw + 8, h)
		if hover and state.lmb_clicked and state.active_id == nil then
			state.keycap = id
			capturing = true
		end
		if hover and state.rmb_clicked and state.active_id == nil then
			self:_open_bind_popup(id, x + w - bw - 8, y, bw + 8, h)
		end
		if capturing and state.keycap_key then
			v = state.keycap_key
			state.val[id] = v
			state.dirty = true
			state.keycap = nil
			state.keycap_key = nil
			capturing = false
		end
		lbl = bind_text(id, v, capturing)
		bw = render.text_size(lbl, nil, fs)
		render.text(
			x + w - bw,
			y + (h - lh) / 2,
			disabled and t.text_dis or (capturing and t.accent or (hover and t.text or t.text_hint)),
			lbl,
			nil,
			fs
		)
		self._last_hover = hover
		if opts.tip and hover then
			state.tip = opts.tip
		end
		return v, Library.bind_mode(id)
	end

	function Window:tabs(name, tab_names, opts)
		opts = opts or {}
		local id = self:_id(name, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local active = state.val[id]
		if active == nil then
			active = opts.default or 1
			state.val[id] = active
			state.dirty = true
		end
		active = clamp(active, 1, #tab_names)
		local h = opts.h or 28
		local w = opts.w or (self._same and 140 or nil)
		local x, y, w = self:_place(w, h)

		render.rect_filled(x, y, w, h, t.panel_alt, h / 2)
		render.rect(x, y, w, h, t.border, h / 2)

		local pad = 3
		local seg_w = (w - pad * 2) / #tab_names
		local seg_h = h - pad * 2
		for i, nm in ipairs(tab_names) do
			local sx = x + pad + (i - 1) * seg_w
			local sy = y + pad
			local hover = self:_hov(sx, sy, seg_w, seg_h)
			if hover and state.lmb_clicked then
				active = i
				state.val[id] = active
				state.dirty = true
			end
			local a = anim(id .. ":" .. i, (i == active) and 1 or 0)
			local ha = anim(id .. ":h" .. i, hover and 1 or 0)
			if a > 0.01 then
				render.rect_filled(sx, sy, seg_w, seg_h, mix(t.bg, t.accent, 0.20 * a), seg_h / 2)
			elseif ha > 0.01 then
				render.rect_filled(sx, sy, seg_w, seg_h, mix(t.panel_alt, t.tab_hover, 0.14 * ha), seg_h / 2)
			end
			local txt = lowercase(nm, opts.raw)
			local _, th = render.text_size(txt, nil, fs)
			render.text(
				sx + seg_w / 2,
				sy + (seg_h - th) / 2,
				mix(mix(t.tab, t.tab_hover, ha), t.tab_active, a),
				txt,
				"c",
				fs
			)
		end
		self._last_hover = false
		return active
	end

	function Window:section(label, opts)
		opts = opts or {}
		local id = self:_id(label, opts)
		local t = Library.theme
		local fs = opts.size or fontSize
		local open = state.val[id]
		if open == nil then
			open = opts.default ~= false
			state.val[id] = open
			state.dirty = true
		end
		local h = 18
		local x, y, w = self:_place(nil, h)
		local hover = self:_hov(x, y, w, h)
		if hover and state.lmb_clicked then
			open = not open
			state.val[id] = open
			state.dirty = true
		end
		local txt = lowercase(label, opts.raw)
		local _, th = render.text_size(txt, nil, fs)
		local col = hover and t.text or t.text_dim
		local ax, ay = x + 5, y + h / 2
		if open then
			render.line(ax - 3, ay - 1, ax, ay + 2, col, 1)
			render.line(ax, ay + 2, ax + 3, ay - 1, col, 1)
		else
			render.line(ax - 1, ay - 3, ax + 2, ay, col, 1)
			render.line(ax + 2, ay, ax - 1, ay + 3, col, 1)
		end
		render.text(x + 14, y + (h - th) / 2, col, txt, nil, fs)
		if open then
			self._lm = self._lm + 8
		end
		self._last_hover = hover
		return open
	end

	function Window:end_section()
		self._lm = math.max(0, self._lm - 8)
		return self
	end

	function Window:label(text, opts)
		opts = opts or {}
		local fs = opts.size or fontSize
		local txt = lowercase(text, opts.raw)
		local tw, th = render.text_size(txt, nil, fs)
		local h = th + 2
		local w = opts.w or (self._same and tw or nil)
		local x, y, w = self:_place(w, h)
		local col = opts.color or (self._dis and Library.theme.text_dis or Library.theme.text_dim)
		local flags, tx = nil, x
		if opts.align == "center" then
			flags = "c"
			tx = x + w / 2
		elseif opts.align == "right" then
			flags = "r"
			tx = x + w
		end
		render.text(tx, y, col, txt, flags, fs)
		self._last_hover = false
		return self
	end

	function Window:header(text, opts)
		opts = opts or {}
		local fs = opts.size or 13
		local txt = lowercase(text, opts.raw)
		local tw, th = render.text_size(txt, nil, fs)
		local h = th + 7
		local x, y, w = self:_place(nil, h)
		render.text(x + w / 2, y, Library.theme.title, txt, "c", fs)
		fade_line(x, y + h - 2, w, 2, Library.theme.line)
		self._last_hover = false
		return self
	end

	function Window:divider(opts)
		opts = opts or {}
		local t = Library.theme
		local h = opts.h or 10
		local x, y, w = self:_place(nil, h)
		if opts.label then
			local fs = opts.size or fontSize
			local txt = lowercase(opts.label, opts.raw)
			local tw, th = render.text_size(txt, nil, fs)
			local mid = y + h / 2
			render.line(x, mid, x + w / 2 - tw / 2 - 6, mid, t.border)
			render.line(x + w / 2 + tw / 2 + 6, mid, x + w, mid, t.border)
			render.text(x + w / 2, y + (h - th) / 2, t.text_dis, txt, "c", fs)
		else
			fade_line(x, y + h / 2 - 1, w, 2, t.line)
		end
		self._last_hover = false
		return self
	end

	function Window:progress(label, frac, opts)
		opts = opts or {}
		local t = Library.theme
		local fs = opts.size or fontSize
		local txt = lowercase(label, opts.raw)
		local lw, lh = render.text_size(txt, nil, fs)
		local bar = 15
		local h = lh + 2 + bar
		local w = opts.w or (self._same and 140 or nil)
		local x, y, w = self:_place(w, h)
		local disabled = self._dis
		render.text(x, y, disabled and t.text_dis or t.text_dim, txt, nil, fs)
		local by = y + lh + 2
		field(x, by, w, bar, 0, disabled, false)
		frac = clamp(frac, 0, 1)
		if frac > 0 then
			render.gradient(x + 1, by + 1, math.max((w - 2) * frac, 1), bar - 2, t.fill_top, t.fill_bot, false)
		end
		local pct = string.format("%d%%", round(frac * 100))
		local _, pth = render.text_size(pct, nil, fs)
		render.text(x + w / 2, by + (bar - pth) / 2, disabled and t.text_val_dis or t.text_val, pct, "c", fs)
		self._last_hover = false
		return self
	end

	function Window:get(id, default)
		local v = state.val[self:_id(nil, { id = id })]
		if v == nil then
			return default
		end
		return v
	end

	function Window:register_bind(id, mode, start_on, vk_default)
		return Library.bind(self:_id(nil, { id = id }) .. ":key", mode, start_on, vk_default)
	end

	function Window:bind_active(id)
		local key = self:_id(nil, { id = id }) .. ":key"
		local b = Library.binds[key]
		if not b then
			return true
		end
		if Library.bind_mode(key) == "always" then
			return true
		end
		local vk = state.val[key]
		if type(vk) ~= "number" then
			vk = b.vk_default
		end
		if vk == 0 then
			return true
		end
		return b.on
	end

	local defaultAccent = color(180, 180, 207)
	local defaultAccentDim = color(106, 106, 130)

	function Window:_skey(name)
		return self:_id(nil, { id = "__settings/" .. name })
	end

	function Window:_apply_settings()
		local acc = state.val[self:_skey("accent")]
		if type(acc) == "string" then
			if acc ~= state.applied_accent then
				state.applied_accent = acc
				local c = color(acc):alpha(255)
				local r, g, b = c:unpack()
				Library.set_theme({
					accent = c,
					accent_dim = color(round(r * 0.58), round(g * 0.58), round(b * 0.62)),
				})
			end
		elseif state.applied_accent then
			state.applied_accent = nil
			Library.set_theme({ accent = defaultAccent, accent_dim = defaultAccentDim })
		end
		state.anim_off = state.val[self:_skey("animations")] == false
		state.tips_off = state.val[self:_skey("tooltips")] == false
		state.locked = state.val[self:_skey("lock")] == true
		state.autosave_off = state.val[self:_skey("autosave")] == false
	end

	local function info_row(self, k, v, col)
		local t = Library.theme
		k, v = lowercase(k), lowercase(v)
		local x, y, w = self:_place(nil, 15)
		local _, th = render.text_size(k, nil, fontSize)
		render.text(x, y + (15 - th) / 2, t.text_dim, k, nil, fontSize)
		local vw = render.text_size(v, nil, fontSize)
		render.text(x + w - vw, y + (15 - th) / 2, col or t.text, v, nil, fontSize)
		self._last_hover = false
	end

	function Window:_draw_settings()
		local t = Library.theme
		self._dis, self._dis_stack = false, {}
		self:columns(2)

		self:group("appearance")
		self:color("accent color", {
			id = "__settings/accent",
			default = defaultAccent,
			tip = "Highlight colour used by toggles, selections and the active tab.",
		})
		self:checkbox("animations", {
			id = "__settings/animations",
			default = true,
			tip = "Smooth fades on toggles, sliders, tabs and hover. Off = instant.",
		})
		self:checkbox("tooltips", {
			id = "__settings/tooltips",
			default = true,
			tip = "Show the help text next to the cursor while hovering a control.",
		})
		self:end_group()

		self:group("window")
		self:checkbox(
			"lock window",
			{ id = "__settings/lock", default = false, tip = "Stops the window from being dragged or resized." }
		)
		if
			self:button(
				"reset position",
				{ id = "__settings/rpos", tip = "Move the window back to its starting position." }
			)
		then
			self.x, self.y = self.def.x, self.def.y
			self:_save_geom()
		end
		if
			self:button("reset size", {
				id = "__settings/rsize",
				tip = "Restore the window to its starting size.",
			})
		then
			self.w, self.h = self.def.w, self.def.h
			self:_save_geom()
		end
		self:end_group()

		self:group("interface")
		self:checkbox(
			"watermark",
			{ id = "__settings/watermark", default = true, tip = "Show the watermark hud in the top-right corner." }
		)
		self:keybind("menu key", {
			id = "__settings/menu_key",
			default = 0xA1,
			mode = "toggle",
			tip = "Opens and closes the menu. Left click to rebind.",
		})
		self:end_group()

		if Library.extra_windows and #Library.extra_windows > 0 then
			self:group("windows")
			for _, entry in ipairs(Library.extra_windows) do
				self:checkbox(entry.label, {
					id = entry.id,
					default = entry.default ~= false,
					tip = entry.tip,
				})
			end
			self:end_group()
		end

		self:group("about")
		local n = 0
		for _ in pairs(state.val) do
			n = n + 1
		end
		info_row(self, "library", "luna ui " .. Library.version)
		info_row(self, "window", self.name)
		info_row(self, "stored values", tostring(n))
		info_row(self, "frame time", string.format("%.1f ms", (state.dt or 0) * 1000))
		self:end_group()

		self:next_column()

		self:group("configuration")
		self:label("stored as encoded .Luna files")
		self:checkbox("auto save", {
			id = "__settings/autosave",
			default = true,
			tip = "Writes the active config one second after every change, even while the menu is closed. Everything is saved when the script unloads.",
		})

		local name_id = self:_id("config name", { id = "__settings/config_name" })
		local cfg_name = self:text_input("config name", {
			id = "__settings/config_name",
			default = state.config or defaultConfig,
			maxlen = 48,
			tip = 'Name used by save, load and delete. ".Luna" is added automatically.',
		})

		local configs = list_configs()
		local items = { "(pick to fill the name)" }
		for _, name in ipairs(configs) do
			items[#items + 1] = name
		end
		local pick_id = self:_id("saved configs", { id = "__settings/config_pick" })
		local before = state.val[pick_id]
		local pick = self:combo("saved configs", items, {
			id = "__settings/config_pick",
			tip = "Every .Luna config found on disk. Picking one fills the name above; press load to apply it.",
		})
		if before and pick ~= before and pick > 1 and items[pick] then
			state.val[name_id] = items[pick]
			state.dirty = true
		end

		local bw = (self.content_w - self._lm - self._rm - 10) / 3
		if
			self:button("save", {
				id = "__settings/cfg_save",
				w = bw,
				accent = true,
				tip = "Write every control and the window layout to the named config.",
			})
		then
			state.config = sanitize_config(cfg_name)
			state.fname = state.config
			state.dirty = true
			if save_state(true) then
				client.notify("config saved: " .. state.config, self.name)
			else
				client.notify("could not write config (file access is off)", self.name)
			end
		end
		self:same_line()
		if
			self:button("load", {
				id = "__settings/cfg_load",
				w = bw,
				tip = "Apply the named config. Current unsaved changes are replaced.",
			})
		then
			local target = sanitize_config(cfg_name)
			if load_config(target) then
				state.val[name_id] = state.config
				client.notify("config loaded: " .. state.config, self.name)
			else
				client.notify("config not found: " .. target, self.name)
			end
		end
		self:same_line()
		local armed_del = self._armed_del and (state.time - self._armed_del) < 3
		if
			self:button(armed_del and "confirm" or "delete", {
				id = "__settings/cfg_del",
				w = bw,
				accent = armed_del,
				tip = "Delete the named config file. Click twice to confirm.",
			})
		then
			if armed_del then
				local target = sanitize_config(cfg_name)
				if delete_config(target) then
					state.val[name_id] = state.config
					client.notify("config deleted: " .. target, self.name)
				else
					client.notify("config not found: " .. target, self.name)
				end
				self._armed_del = nil
			else
				self._armed_del = state.time
			end
		end

		local status, scol
		if not file then
			status, scol = "persistence unavailable", color(235, 90, 90)
		elseif state.dirty then
			status, scol = state.autosave_off and "unsaved changes" or "saving...", color(255, 200, 60)
		elseif state.saved_at then
			status, scol =
				string.format("saved %ds ago", math.max(0, math.floor(now_s() - state.saved_at))), color(120, 220, 120)
		else
			status, scol = "all changes saved", color(120, 220, 120)
		end
		info_row(self, "active config", state.config or defaultConfig, t.text)
		info_row(self, "encoding", "lcf1 / base64url", t.text_dim)
		info_row(self, "configs", tostring(#configs), t.text)
		info_row(self, "status", status, scol)

		if
			self:button("save now", {
				id = "__settings/save",
				tip = "Write every setting and the window layout to the active config immediately.",
			})
		then
			if save_state(true) then
				client.notify("settings saved to " .. state.config, self.name)
			else
				client.notify("persistence unavailable (file access is off)", self.name)
			end
		end

		local armed = self._armed and (state.time - self._armed) < 3
		if
			self:button(armed and "click again to confirm" or "reset all settings", {
				id = "__settings/reset",
				accent = armed,
				tip = "Restore every control to its default value. Window position and size are kept.",
			})
		then
			if armed then
				for k in pairs(state.val) do
					state.val[k] = nil
				end
				state.dirty = true
				if file then
					save_state(true)
				end
				self._armed = nil
				client.notify("all settings reset to defaults", self.name)
			else
				self._armed = state.time
			end
		end
		self:end_group()

		self:end_columns()
	end
end

Library.api = 2
Library.state = state
Library.render = render
Library.menu_open = false
Library.menu_key = Enum.KeyCode.RightShift
Library.block_game_input = true

function Library.set_menu_open(v)
	Library.menu_open = v and true or false
	render.set_menu_open(Library.menu_open, Library.block_game_input)
	if not Library.menu_open then
		state.popup, state.active_id, state.focus_id, state.keycap = nil, nil, nil, nil
		state.wheel, state.chars = 0, {}
	end
end

function Library.on_paint(fn, opts)
	return guard.on("paint", fn, opts)
end

function Library.off_paint(handle)
	if handle then
		events.off(handle)
	end
end

function Library.remove_window(win)
	for i = #Library._all_windows, 1, -1 do
		if Library._all_windows[i] == win then
			table.remove(Library._all_windows, i)
		end
	end
	for i = #state.begun, 1, -1 do
		if state.begun[i] == win then
			table.remove(state.begun, i)
		end
	end
	if state.hovered_w == win then
		state.hovered_w = nil
	end
end

function Library.to_color3(v)
	if typeof(v) == "Color3" then
		return v
	end
	if type(v) == "string" then
		v = color(v)
	end
	if type(v) == "table" and v.r then
		return Color3.fromRGB(v.r, v.g, v.b)
	end
	return Color3.new(1, 1, 1)
end

local toasts = {}
function Library.notify(msg, title)
	toasts[#toasts + 1] = { msg = tostring(msg), title = title and tostring(title) or nil, t0 = os.clock() }
	if #toasts > 6 then
		table.remove(toasts, 1)
	end
end

local function draw_toasts()
	if #toasts == 0 then
		return
	end
	local now = os.clock()
	local sw, sh = render.screen_size()
	local t = Library.theme
	local y = sh - 16
	local toastLifetime = 3.6
	for i = #toasts, 1, -1 do
		local n = toasts[i]
		local age = now - n.t0
		if age > toastLifetime then
			table.remove(toasts, i)
		else
			local a = math.min(1, age / 0.18, (toastLifetime - age) / 0.4)
			a = math.max(a, 0)
			local function fade(c)
				return c:alpha(math.floor(c.a * a + 0.5))
			end
			local tw, th = render.text_size(n.msg, nil, 12)
			local hw = n.title and render.text_size(n.title, nil, 11) or 0
			local w = math.max(tw, hw) + 28
			local h = th + (n.title and 15 or 0) + 16
			y = y - h
			local x = sw - 16 - w + (1 - a) * 24
			render.shadow(x, y, w, h, fade(t.shadow), 10, 4)
			render.rect_filled(x, y, w, h, fade(t.panel_alt), 4)
			render.rect(x, y, w, h, fade(t.border_hi), 4)
			render.rect_filled(x + 1, y + 4, 2, h - 8, fade(t.accent), 1)
			local ty = y + 8
			if n.title then
				render.text(x + 14, ty, fade(t.text_hint), n.title:lower(), nil, 11)
				ty = ty + 15
			end
			render.text(x + 14, ty, fade(t.text), n.msg, nil, 12)
			y = y - 6
		end
	end
end

local function apply_globals()
	local w = Library._all_windows[1]
	if not w then
		return
	end
	local on = state.val[w:_skey("watermark")] ~= false
	local o = genv.LunaWatermark
	if o and o.shown ~= on then
		o.set_visible(on)
	end
end

local function frame_step(dt)
	globals.frametime = dt
	render.begin_frame()
	events.fire("paint")
	apply_globals()
	draw_toasts()
	render.end_frame()
end

local frame_err_t = -1e9
pcall(function()
	RunService:UnbindFromRenderStep("LunaUI")
end)
RunService:BindToRenderStep("LunaUI", Enum.RenderPriority.Last.Value, function(dt)
	local ok, err = pcall(frame_step, dt)
	if not ok and os.clock() - frame_err_t > 5 then
		frame_err_t = os.clock()
		guard.log("frame error: " .. tostring(err))
		pcall(render.begin_frame)
		pcall(render.end_frame)
	end
end)

local function menu_key_pressed(inp)
	local w = Library._all_windows[1]
	local vk = w and state.val[w:_skey("menu_key")]
	if type(vk) == "number" and vk ~= 0 then
		return host.keyCodeToVk[inp.KeyCode] == vk
	end
	return inp.KeyCode == Library.menu_key
end

host.conns[#host.conns + 1] = userInput.InputBegan:Connect(function(inp)
	if
		inp.UserInputType == Enum.UserInputType.Keyboard
		and not state.focus_id
		and not state.keycap
		and menu_key_pressed(inp)
	then
		Library.set_menu_open(not Library.menu_open)
	end
end)

function Library.unload()
	pcall(events.fire, "unload")
	for _, c in ipairs(host.conns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	host.conns = {}
	pcall(function()
		RunService:UnbindFromRenderStep("LunaUI")
	end)
	for _, fn in ipairs(host.unloaders) do
		pcall(fn)
	end
	host.unloaders = {}
	pcall(render.destroy)
	if genv.LunaUI == Library then
		genv.LunaUI = nil
	end
end

Library.host = host
genv.LunaUI = Library

function Library.watermark(user)
	local floor, max, min = math.floor, math.max, math.min
	local v2, ud2, ud = Vector2.new, UDim2, UDim.new
	local player = Players.LocalPlayer

	local W = {
		Background = Color3.fromRGB(18, 18, 21),
		Outline = Color3.fromRGB(70, 70, 80),
		Text = Color3.fromRGB(240, 240, 245),
		Muted = Color3.fromRGB(120, 120, 132),
		Clock = Color3.fromRGB(245, 245, 250),
		Good = Color3.fromRGB(120, 255, 170),
		Mid = Color3.fromRGB(255, 210, 100),
		Bad = Color3.fromRGB(255, 95, 95),
		CashColor = Color3.fromRGB(80, 220, 120),
		DollarSign = Color3.fromRGB(255, 255, 255),
		CashName = "Cash",
		CashZeroPad = false,
		OutlineTransparency = 0.35,
		Radius = 4,
		Height = 28,
		Edge = 16,
		Gap = 8,
		Pad = 12,
		TextSize = 13,
		Font = Enum.Font.GothamMedium,
		GradientEnabled = true,
		GradientSpeed = 0.45,
		GradientRotation = 25,
		GradientBase = Color3.fromRGB(150, 153, 164),
		GradientShine = Color3.fromRGB(255, 255, 255),
		RefreshRate = 0.1,
		FpsCapKey = Enum.KeyCode.V,
		FpsHigh = 120,
		FpsLow = 15,
	}
	for k, v in pairs(user or {}) do
		W[k] = v
	end

	if genv.LunaWatermark and genv.LunaWatermark.destroy then
		pcall(genv.LunaWatermark.destroy)
	end

	local conns = {}
	local gui = Instance.new("ScreenGui")
	gui.Name = "LunaWatermark"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	do
		local ok = false
		if type(gethui) == "function" then
			ok = pcall(function()
				gui.Parent = gethui()
			end)
		end
		if not ok then
			ok = pcall(function()
				gui.Parent = game:GetService("CoreGui")
			end)
		end
		if not ok then
			gui.Parent = player:WaitForChild("PlayerGui")
		end
	end

	local function make(class, props, parent)
		local i = Instance.new(class)
		for k, v in pairs(props) do
			i[k] = v
		end
		i.Parent = parent
		return i
	end

	local function label(parent, col, order, size)
		return make("TextLabel", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = ud2.new(0, 0, 1, 0),
			Font = W.Font,
			TextSize = size or W.TextSize,
			TextColor3 = col or W.Text,
			Text = "",
			LayoutOrder = order or 0,
		}, parent)
	end

	local function rowLayout(parent, padding, hAlign)
		return make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = ud(0, padding),
		}, parent)
	end

	local function newPill(parent, order)
		local pill = make("Frame", {
			BackgroundColor3 = W.Background,
			BorderSizePixel = 0,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = ud2.new(0, 0, 0, W.Height),
			LayoutOrder = order,
		}, parent)
		make("UICorner", { CornerRadius = ud(0, W.Radius) }, pill)
		make("UIStroke", {
			Color = W.Outline,
			Thickness = 1,
			Transparency = W.OutlineTransparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, pill)
		local content = make("Frame", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = ud2.new(0, 0, 1, 0),
		}, pill)
		make("UIPadding", { PaddingLeft = ud(0, W.Pad), PaddingRight = ud(0, W.Pad) }, content)
		rowLayout(content, 9)
		return pill, content
	end

	local gradients, seq = {}, nil
	local function shine(obj)
		if not W.GradientEnabled then
			return
		end
		if not seq then
			local base, hi = W.GradientBase, W.GradientShine
			seq = ColorSequence.new({
				ColorSequenceKeypoint.new(0, base),
				ColorSequenceKeypoint.new(0.35, base),
				ColorSequenceKeypoint.new(0.5, hi),
				ColorSequenceKeypoint.new(0.65, base),
				ColorSequenceKeypoint.new(1, base),
			})
		end
		gradients[#gradients + 1] = make("UIGradient", { Color = seq, Rotation = W.GradientRotation }, obj)
	end

	local cashCache = { n = nil, s = "0" }
	local function formatCash(n)
		n = floor(n)
		if n == cashCache.n then
			return cashCache.s
		end
		local neg = n < 0
		local s = tostring(neg and -n or n)
		if W.CashZeroPad then
			s = string.rep("0", max(0, 9 - #s)) .. s
		end
		local f = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		f = f:gsub("^,", "")
		f = (neg and "-" or "") .. f
		cashCache.n, cashCache.s = n, f
		return f
	end

	local root = make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = v2(1, 0),
		Position = ud2.new(1, -W.Edge, 0, W.Edge),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = ud2.new(0, 0, 0, W.Height),
	}, gui)
	rowLayout(root, W.Gap, Enum.HorizontalAlignment.Right)

	local _, mainContent = newPill(root, 1)
	local _, timeContent = newPill(root, 2)

	local segments = {
		{ id = "user" },
		{ id = "fps", unit = "fps" },
		{ id = "ping", unit = "ms" },
	}
	if W.CashName then
		segments[#segments + 1] = { id = "cash", prefix = "$" }
	end
	segments[#segments + 1] = { id = "spd", unit = "studs/s" }
	segments[#segments + 1] = { id = "players" }

	local segs, segCache = {}, {}
	local order = 0
	for i, def in ipairs(segments) do
		if i > 1 then
			order += 1
			make("Frame", {
				BackgroundColor3 = W.Muted,
				BackgroundTransparency = 0.5,
				BorderSizePixel = 0,
				Size = ud2.new(0, 1, 0, 12),
				LayoutOrder = order,
			}, mainContent)
		end
		order += 1
		local holder = make("Frame", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = ud2.new(0, 0, 1, 0),
			LayoutOrder = order,
		}, mainContent)
		rowLayout(holder, def.prefix and 1 or 4)
		if def.prefix then
			label(holder, W.DollarSign, 0).Text = def.prefix
		end
		segs[def.id] = label(holder, W.Text, 1)
		segCache[def.id] = ""
		if def.unit then
			label(holder, W.Muted, 2).Text = def.unit
		end
	end
	if segs.cash then
		segs.cash.TextColor3 = W.CashColor
	end

	local timeLabel = label(timeContent, W.Clock, 1)
	shine(timeLabel)
	shine(segs.user)

	local function setSeg(id, text)
		if segs[id] and segCache[id] ~= text then
			segCache[id] = text
			segs[id].Text = text
		end
	end
	local colorCache = {}
	local function setColor(id, col)
		if colorCache[id] ~= col then
			colorCache[id] = col
			segs[id].TextColor3 = col
		end
	end

	local myRoot
	local function bindChar(char)
		myRoot = nil
		if not char then
			return
		end
		task.spawn(function()
			local r = char:WaitForChild("HumanoidRootPart", 5)
			if player.Character == char then
				myRoot = r
			end
		end)
	end
	conns[#conns + 1] = player.CharacterAdded:Connect(bindChar)
	conns[#conns + 1] = player.CharacterRemoving:Connect(function()
		myRoot = nil
	end)
	bindChar(player.Character)

	local playerCount = #Players:GetPlayers()
	local maxPlayers = 0
	pcall(function()
		maxPlayers = Players.MaxPlayers
	end)
	conns[#conns + 1] = Players.PlayerAdded:Connect(function()
		playerCount += 1
	end)
	conns[#conns + 1] = Players.PlayerRemoving:Connect(function()
		playerCount -= 1
	end)

	local pingItem
	pcall(function()
		pingItem = Stats.Network.ServerStatsItem["Data Ping"]
	end)

	local cashValue
	local function resolveCash()
		if not W.CashName then
			return
		end
		if cashValue and cashValue.Parent then
			return
		end
		cashValue = nil
		local ls = player:FindFirstChild("leaderstats")
		local c = ls and ls:FindFirstChild(W.CashName)
		if c and c:IsA("ValueBase") then
			cashValue = c
		end
	end

	local function rate(value, goodAt, midAt, higherIsBetter)
		if higherIsBetter then
			return value >= goodAt and W.Good or (value >= midAt and W.Mid or W.Bad)
		end
		return value <= goodAt and W.Good or (value <= midAt and W.Mid or W.Bad)
	end

	local frames, fps, lastFps, lastRefresh, lastMinute = 0, 0, os.clock(), 0, -1
	local low = false
	setSeg("user", player.Name:lower())

	local function refresh()
		local hspd = 0
		if myRoot and myRoot.Parent then
			local v = myRoot.AssemblyLinearVelocity
			hspd = floor(((v.X * v.X) + (v.Z * v.Z)) ^ 0.5 + 0.5)
		end
		local ping = 0
		if pingItem then
			local ok, v = pcall(pingItem.GetValue, pingItem)
			if ok and v then
				ping = floor(v)
			end
		end
		resolveCash()
		setSeg("fps", tostring(fps))
		setColor("fps", low and W.Mid or rate(fps, 90, 45, true))
		setSeg("ping", tostring(ping))
		setColor("ping", rate(ping, 80, 160, false))
		if segs.cash then
			setSeg("cash", formatCash(cashValue and tonumber(cashValue.Value) or 0))
		end
		setSeg("spd", tostring(hspd))
		setSeg("players", playerCount .. "/" .. maxPlayers)
		local minute = os.time() // 60
		if minute ~= lastMinute then
			lastMinute = minute
			timeLabel.Text = os.date("%H:%M")
		end
	end

	conns[#conns + 1] = RunService.RenderStepped:Connect(function()
		frames += 1
		local now = os.clock()
		if now - lastFps >= 0.5 then
			fps = floor(frames / (now - lastFps))
			frames, lastFps = 0, now
		end
		if #gradients > 0 then
			local off = v2((now * W.GradientSpeed) % 1 * 2 - 1, 0)
			for i = 1, #gradients do
				gradients[i].Offset = off
			end
		end
		if now - lastRefresh >= W.RefreshRate then
			lastRefresh = now
			refresh()
		end
	end)

	if W.FpsCapKey then
		conns[#conns + 1] = userInput.InputBegan:Connect(function(inp, processed)
			if processed then
				return
			end
			if inp.KeyCode == W.FpsCapKey then
				low = not low
				if type(setfpscap) == "function" then
					pcall(setfpscap, low and W.FpsLow or W.FpsHigh)
				end
			end
		end)
	end

	refresh()

	local obj = { gui = gui, config = W }
	obj.shown = true
	function obj.set_visible(v)
		obj.shown = v and true or false
		gui.Enabled = obj.shown
	end
	function obj.destroy()
		for _, c in ipairs(conns) do
			pcall(function()
				c:Disconnect()
			end)
		end
		conns = {}
		pcall(function()
			gui:Destroy()
		end)
		if genv.LunaWatermark == obj then
			genv.LunaWatermark = nil
		end
	end
	host.unloaders[#host.unloaders + 1] = obj.destroy
	genv.LunaWatermark = obj
	return obj
end

function Library.demo()
	local win = Library.window({ name = "Luna", x = 220, y = 160, w = 560, h = 440, tabs = { "main", "widgets" } })
	local pct = 0

	Library.on_paint(function()
		if not Library.menu_open then
			state.wheel = 0
			state.chars = {}
			return
		end
		local ok, err = pcall(function()
			win:begin()

			if win:tab() == 1 then
				win:columns(2)
				win:group("toggles")
				local on = win:checkbox("enable feature", {
					default = false,
					bind = true,
					mode = "toggle",
					tip = "Checkbox with a keybind readout. Left click the key to bind, right click for the mode.",
				})
				win:checkbox("silent mode", { default = true })
				win:push_disabled(not on)
				win:slider_int("amount", 0, 100, { default = 50, tip = "Integer slider." })
				win:slider_float("smoothing", 0, 1, { default = 0.35, format = "%.2f" })
				win:pop_disabled()
				win:end_group()

				win:group("selection")
				win:combo("mode", { "Closest", "Lowest hp", "Crosshair" }, { default = 1 })
				win:multi_combo(
					"targets",
					{ "Head", "Torso", "Arms", "Legs" },
					{ defaults = { true, true, false, false } }
				)
				win:color("highlight", { default = color(180, 180, 207) })
				win:end_group()

				win:next_column()

				win:group("input")
				win:text_input("note", { default = "", maxlen = 32 })
				win:keybind("panic key", { default = 0, mode = "hold" })
				if win:button("say hello", { accent = true }) then
					Library.notify("hello from the luau port", "luna")
				end
				win:end_group()

				win:group("status")
				pct = (pct + (state.dt or 0) * 0.15) % 1
				win:progress("loading", pct)
				win:label("everything here is a real widget")
				win:end_group()
				win:end_columns()
			elseif win:tab() == 2 then
				win:header("typography")
				win:label("plain label")
				win:divider()
				win:divider({ label = "section" })
				local open = win:section("collapsible section")
				if open then
					win:label("hidden until opened")
					win:checkbox("inside section", { default = false })
				end
				win:end_section()
				win:spacing(6)
				local seg = win:tabs("segments", { "one", "two", "three" }, { default = 1 })
				win:label("segment " .. tostring(seg))
			end

			win:finish()
		end)
		if not ok then
			if win._clip then
				pcall(render.clip_pop)
				win._clip = false
			end
			state.begun, state.popup, state.active_id = {}, nil, nil
			error(err, 0)
		end
	end)
	return win
end

return Library
