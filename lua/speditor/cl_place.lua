--[[
GM:FM fork — where and how new objects appear: the place and the turn of a new model, light, effect or
curve (user's request). By default as before: in front of the work camera, facing it.

  SPeditor.Place.Put(o)       asks for a place and calls o.fn(pos, ang) — at once, or at the click in
                              the viewport; o = { pos, ang = the usual place and turn, fn,
                              model = its path (it stands on its bottom), floor = false — never put on
                              the floor (lights) }
  SPeditor.Place.OpenWindow() the settings: menu Create → Where and how…, "+" of the ASE, the model browser

Not here: cameras (they are made from what the work camera sees), decals and what goes on a chosen object.
]]
SPeditor.Place = SPeditor.Place or {}
local PL = SPeditor.Place
local C = SPeditor.Client
local L = SPeditor.L

local function addStrings(code, t)
	SPeditor.Lang[code] = SPeditor.Lang[code] or {}
	for k, v in pairs(t) do SPeditor.Lang[code][k] = v end
end
addStrings("en", {
	plc_title = "Where and how to create objects",
	plc_menu = "Where and how to create…",
	plc_hint = "For new models, lights, effects and curves. Cameras are made from what you see, decals are put with clicks.",
	plc_where = "Place", plc_view = "In front of the camera", plc_click = "Where I click in the viewport",
	plc_selected = "Beside the selected object", plc_point = "At this point",
	plc_side = "Side", plc_right = "On the right", plc_left = "On the left", plc_above = "On top", plc_below = "Below", plc_front = "In front (nearer to the camera)", plc_back = "Behind",
	plc_shift_r = "Left  −  /  +  right", plc_shift_u = "Down  −  /  +  up",
	plc_dist = "Distance", plc_take = "Take from the selected object",
	plc_floor = "Put on the floor",
	plc_floor_tip = "The object goes down to the floor under its place. Lights stay where they are.",
	plc_rot = "Turn", plc_auto = "As usual (models face the camera)", plc_camera = "As the camera looks", plc_zero = "No turn (0, 0, 0)",
	plc_same = "As the selected object", plc_random = "A random side", plc_angle = "These angles",
	plc_pitch = "Pitch", plc_yaw = "Yaw", plc_roll = "Roll", plc_reset = "As it was",
	plc_click_hint = "Click where to put it  ·  wheel: turn  ·  Shift + click: one more  ·  Esc: cancel",
	plc_miss = "Nothing to put it on there", plc_none = "Nothing is selected: created in front of the camera",
	plc_need = "Select an object first",
})
addStrings("ru", {
	plc_title = "Где и как создавать объекты",
	plc_menu = "Где и как создавать…",
	plc_hint = "Для новых моделей, света, эффектов и кривых. Камеры создаются из текущего вида, декали ставятся щелчками.",
	plc_where = "Место", plc_view = "Перед камерой", plc_click = "Куда щёлкну во вьюпорте",
	plc_selected = "Рядом с выделенным объектом", plc_point = "В этой точке",
	plc_side = "Сторона", plc_right = "Справа", plc_left = "Слева", plc_above = "Сверху", plc_below = "Снизу", plc_front = "Спереди (ближе к камере)", plc_back = "Сзади",
	plc_shift_r = "Влево  −  /  +  вправо", plc_shift_u = "Вниз  −  /  +  вверх",
	plc_dist = "Расстояние", plc_take = "Взять у выделенного объекта",
	plc_floor = "Ставить на пол",
	plc_floor_tip = "Объект опускается на пол под своим местом. Свет остаётся там, где создан.",
	plc_rot = "Поворот", plc_auto = "Как обычно (модели лицом к камере)", plc_camera = "Куда смотрит камера", plc_zero = "Без поворота (0, 0, 0)",
	plc_same = "Как у выделенного объекта", plc_random = "В случайную сторону", plc_angle = "Под этими углами",
	plc_pitch = "Наклон", plc_yaw = "Поворот", plc_roll = "Крен", plc_reset = "Как было",
	plc_click_hint = "Щёлкните, куда поставить  ·  колесо: повернуть  ·  Shift + щелчок: ещё один  ·  Esc: отмена",
	plc_miss = "Там не на что поставить", plc_none = "Ничего не выделено: создано перед камерой",
	plc_need = "Сначала выделите объект",
})

local DIST = 120
local cvWhere = CreateClientConVar("gmfm_new_place", "view", true, false, "GM:FM: where new objects appear: view, click, selected, point")
local cvDist = CreateClientConVar("gmfm_new_dist", tostring(DIST), true, false, "GM:FM: how far in front of the camera", 10, 4000)
local cvSide = CreateClientConVar("gmfm_new_side", "right", true, false, "GM:FM: the side of the selected object: right, left, above, below, front, back")
local cvRight = CreateClientConVar("gmfm_new_right", "0", true, false, "GM:FM: new objects are shifted to the right (minus: left), as the camera sees it", -4000, 4000)
local cvUp = CreateClientConVar("gmfm_new_up", "0", true, false, "GM:FM: new objects are shifted up (minus: down)", -4000, 4000)
local cvPoint = CreateClientConVar("gmfm_new_point", "0 0 0", true, false, "GM:FM: the point where new objects appear")
local cvFloor = CreateClientConVar("gmfm_new_floor", "0", true, false, "GM:FM: new objects are put on the floor", 0, 1)
local cvRot = CreateClientConVar("gmfm_new_turn", "auto", true, false, "GM:FM: the turn of new objects: auto, camera, zero, same, random, angle")
local cvAng = CreateClientConVar("gmfm_new_angles", "0 0 0", true, false, "GM:FM: the turn of new objects, pitch yaw roll")

PL.WHERE = { "view", "click", "selected", "point" }
PL.SIDES = { "right", "left", "above", "below", "front", "back" }
PL.TURNS = { "auto", "camera", "zero", "same", "random", "angle" }

local function where() local v = cvWhere:GetString() return table.HasValue(PL.WHERE, v) and v or "view" end
local function side() local v = cvSide:GetString() return table.HasValue(PL.SIDES, v) and v or "right" end
local function turn() local v = cvRot:GetString() return table.HasValue(PL.TURNS, v) and v or "auto" end
local function three(cv)
	local t = {}
	for x in string.gmatch(cv:GetString(), "%S+") do
		local n = tonumber(x)
		t[#t + 1] = (n and n == n and math.abs(n) < 1e6) and n or 0
	end
	return t[1] or 0, t[2] or 0, t[3] or 0
end

---------------------------------------------------------------------
-- The place and the turn
---------------------------------------------------------------------
-- the bounds of a model (its lowest point under the origin, how wide it is)
local bounds = {}
local function boundsOf(model)
	if not model then return nil end
	local b = bounds[model]
	if b == nil then
		b = false
		local m = util.IsValidModel(model) and ClientsideModel(model, RENDERGROUP_OTHER)
		if IsValid(m) then
			m:SetNoDraw(true)
			local mn, mx = m:GetModelBounds()
			b = { mn = mn, mx = mx }
			m:Remove()
		end
		bounds[model] = b
	end
	return b or nil
end

-- the eight corners of the model, turned: how far they reach against the direction dir
local function reach(model, ang, dir)
	local b = boundsOf(model)
	if not b then return 0 end
	local low = 0
	for i = 0, 7 do
		local v = Vector(i % 2 == 0 and b.mn.x or b.mx.x, math.floor(i / 2) % 2 == 0 and b.mn.y or b.mx.y, i < 4 and b.mn.z or b.mx.z)
		v:Rotate(ang)
		low = i == 0 and v:Dot(dir) or math.min(low, v:Dot(dir))
	end
	return -low
end

local UP = Vector(0, 0, 1)
local function filter(e) return e ~= LocalPlayer() and e ~= (C.camera and C.camera.viewEnt) end

local function toFloor(pos, ang, model)
	local tr = util.TraceLine({ start = pos + UP * 8, endpos = pos - UP * 16384, mask = MASK_SOLID, filter = filter })
	if not tr.Hit or tr.StartSolid then return pos end
	return Vector(pos.x, pos.y, tr.HitPos.z + (model and reach(model, ang, UP) or 2))
end

local function isObject(e) return IsValid(e) and SPeditor.IsEditable(e) end

-- middle, half width, the lowest and the highest point of an object of the scene as it stands
local function boxOf(ent)
	if C.IsAux(ent) then return ent:GetPos(), 16, ent:GetPos().z, ent:GetPos().z end
	if C.IsRagdoll(ent) then
		local mid, r, low, high = C.CenterOf(ent), 0, nil, nil
		for b = 0, ent:GetBoneCount() - 1 do
			if C.PhysIndexOfBone(ent, b) then
				local p = C.GetBoneWorld(ent, b)
				if p then
					r = math.max(r, (p - mid):Length2D())
					low = math.min(low or p.z, p.z)
					high = math.max(high or p.z, p.z)
				end
			end
		end
		-- the ankles are a little above the soles, the head bone is at the neck end of the head
		return mid, r + 6, (low or mid.z) - 4, (high or mid.z) + 9
	end
	local mn, mx = ent:WorldSpaceAABB()
	return (mn + mx) / 2, math.max(mx.x - mn.x, mx.y - mn.y) / 2, mn.z, mx.z
end

local function angleFor(o)
	local t = turn()
	if t == "camera" then return Angle(C.camera.ang) end
	if t == "zero" then return Angle(0, 0, 0) end
	if t == "random" then return Angle(0, math.random(0, 359), 0) end
	if t == "angle" then local p, y, r = three(cvAng) return Angle(p, y, r) end
	if t == "same" and isObject(C.selected) then
		local e = C.selected
		-- the pelvis of a ragdoll is turned its own way: only the side the character faces is taken
		if C.IsRagdoll(e) then return Angle(0, PL.FacingOf(e), 0) end
		local _, a = C.GetEntityTransform(e)
		return Angle(a)
	end
	return Angle(o.ang)
end

-- the side a character faces: across the line of its hips (thighs, or feet), else its own turn
function PL.FacingOf(ent)
	for _, n in ipairs({ { "ValveBiped.Bip01_L_Thigh", "ValveBiped.Bip01_R_Thigh" }, { "bip_hip_L", "bip_hip_R" } }) do
		local l, r = ent:LookupBone(n[1]), ent:LookupBone(n[2])
		local a, b = l and C.GetBoneWorld(ent, l), r and C.GetBoneWorld(ent, r)
		if a and b then
			local side = b - a
			side.z = 0
			if side:LengthSqr() > 0.01 then return side:Angle().y + 90 end
		end
	end
	return ent:GetAngles().y
end

local function placeFor(o, ang)
	local w = where()
	local pos = o.pos
	if w == "view" then
		local d = cvDist:GetFloat()
		-- untouched, every kind keeps its own distance
		if math.abs(d - DIST) > 0.01 then pos = C.camera.pos + C.camera.ang:Forward() * d end
	elseif w == "point" then
		pos = Vector(three(cvPoint))
	elseif w == "selected" then
		if isObject(C.selected) then
			local mid, r, low, high = boxOf(C.selected)
			local flat, at = Angle(0, C.camera.ang.y, 0), side()
			local b = boundsOf(o.model)
			-- a model with its arms spread takes less room than its box
			local own = b and math.min(math.max(b.mx.x - b.mn.x, b.mx.y - b.mn.y) / 2, 200) or 16
			if at == "above" or at == "below" then
				local up = at == "above"
				local gap = o.model and reach(o.model, ang, up and UP or -UP) or (o.floor == false and 12 or 2)
				pos = Vector(mid.x, mid.y, up and high + gap or low - gap)
			else
				local dir = (at == "right" and flat:Right()) or (at == "left" and -flat:Right()) or (at == "front" and -flat:Forward()) or flat:Forward()
				pos = mid + dir * (r + own + 8)
				pos.z = o.floor == false and mid.z or low + (o.model and reach(o.model, ang, UP) or 2)
			end
		else
			SPeditor.Notify(L("plc_none"), 0)
		end
	end
	if w == "view" or w == "selected" then
		pos = pos + Angle(0, C.camera.ang.y, 0):Right() * cvRight:GetFloat() + UP * cvUp:GetFloat()
	end
	if cvFloor:GetBool() and o.floor ~= false then pos = toFloor(pos, ang, o.model) end
	return pos
end

---------------------------------------------------------------------
-- Placing with a click
---------------------------------------------------------------------
local placing        -- { o, tool, ang, turned, hit, ghost }
local hidden = {}    -- the windows that cover the viewport, put away until the object is placed

local function putAway()
	local UI, Dock = SPeditor.UI, SPeditor.Dock
	for _, w in ipairs({ UI.BrowserFrame or false, Dock.ByKey("effects") or false, Dock.ByKey("place") or false }) do
		if IsValid(w) and w:IsVisible() then
			w:SetVisible(false)
			hidden[#hidden + 1] = w
		end
	end
end

local function stop()
	if not placing then return end
	if C.placeTool == placing.tool then C.placeTool = nil end
	if IsValid(placing.ghost) then placing.ghost:Remove() end
	placing = nil
	for _, w in ipairs(hidden) do if IsValid(w) then w:SetVisible(true) end end
	hidden = {}
end
PL.Stop = stop
function PL.Placing() return placing ~= nil and C.placeTool == placing.tool end

local function underMouse(o, ang)
	local from, dir = C.MouseRay()
	local tr = util.TraceLine({ start = from, endpos = from + dir * 32768, mask = MASK_SOLID, filter = filter })
	if not tr.Hit or tr.HitSky or tr.StartSolid then return nil end
	local n = tr.HitNormal
	-- it stands on a floor, touches a wall or a ceiling with its side; a light hangs a little off it
	local off = o.model and reach(o.model, ang, n) or (o.floor == false and 12 or 2)
	return tr.HitPos + n * off, tr.HitPos, n
end

local function angNow() return Angle(placing.ang.p, placing.ang.y + placing.turned, placing.ang.r) end

local function startPlacing(o)
	stop()
	local tool
	tool = {
		click = function()
			if not placing or placing.tool ~= tool then return end
			local ang = angNow()
			local pos = underMouse(o, ang)
			if not pos then SPeditor.Notify(L("plc_miss"), 1) return end
			surface.PlaySound("garrysmod/ui_click.wav")
			if input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT) then
				if turn() == "random" then placing.ang = angleFor(o) end
			else
				stop()
			end
			o.fn(pos, ang)
		end,
		wheel = function(d)
			if placing then placing.turned = math.NormalizeAngle(placing.turned + d * 15) end
		end,
	}
	placing = { o = o, tool = tool, ang = angleFor(o), turned = 0 }
	C.placeTool = tool
	putAway()
	if o.model then
		local g = ClientsideModel(o.model, RENDERGROUP_TRANSLUCENT)
		if IsValid(g) then
			g:SetNoDraw(true)
			if o.skin then g:SetSkin(o.skin) end
			placing.ghost = g
		end
	end
end

function PL.Put(o)
	if where() == "click" then startPlacing(o) return end
	stop()
	local ang = angleFor(o)
	o.fn(placeFor(o, ang), ang)
end

SPeditor.Hook("Think", "GMFM.Place", function()
	if not placing then return end
	if C.placeTool ~= placing.tool or not C.active then stop() return end
	placing.pos, placing.at, placing.normal = nil, nil, nil
	if C.MouseInViewport() then placing.pos, placing.at, placing.normal = underMouse(placing.o, angNow()) end
end)
SPeditor.Hook("OnPauseMenuShow", "GMFM.Place", function()
	if placing then
		stop()
		return false
	end
end)

local MARK = Color(255, 170, 60)
SPeditor.Hook("PostDrawTranslucentRenderables", "GMFM.Place", function(depth, sky)
	if depth or sky or not placing or not placing.pos or C.hideUI or C.exporting or C.vpPass == "secondary" then return end
	local ang = angNow()
	local g = placing.ghost
	if IsValid(g) then
		g:SetPos(placing.pos)
		g:SetAngles(ang)
		g:SetupBones()
		render.SetBlend(0.6)
		g:DrawModel()
		render.SetBlend(1)
	else
		render.SetColorMaterial()
		render.DrawSphere(placing.pos, 3, 12, 8, MARK)
	end
	-- the spot and the side it faces
	local b = boundsOf(placing.o.model)
	local len = b and math.Clamp(b.mx.x + 14, 20, 200) or 30
	local a, e = placing.at + placing.normal, placing.at + placing.normal + ang:Forward() * len
	local s = ang:Right() * 5
	render.DrawLine(a, e, MARK, false)
	render.DrawLine(e, e - ang:Forward() * 8 + s, MARK, false)
	render.DrawLine(e, e - ang:Forward() * 8 - s, MARK, false)
end)

local HINT_BG = Color(20, 20, 20, 220)
SPeditor.Hook("GMFM_ViewportOverlay", "GMFM.Place", function(view, ix, iy, iw)
	if not PL.Placing() then return end
	local text = L("plc_click_hint")
	surface.SetFont("SPeditor.Small")
	local w = math.min(surface.GetTextSize(text) + 24, iw - 10)
	draw.RoundedBox(4, ix + iw / 2 - w / 2, iy + 10, w, 24, HINT_BG)
	draw.SimpleText(text, "SPeditor.Small", ix + iw / 2, iy + 22, MARK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

---------------------------------------------------------------------
-- The settings window
---------------------------------------------------------------------
function PL.WhereText() return L("plc_" .. where()) end

function PL.Reset()
	for _, cv in ipairs({ cvWhere, cvDist, cvSide, cvRight, cvUp, cvPoint, cvFloor, cvRot, cvAng }) do RunConsoleCommand(cv:GetName(), cv:GetDefault()) end
end

function PL.OpenWindow()
	local UI = SPeditor.UI
	local COL = UI.PAL
	local old = SPeditor.Dock.ByKey("place")
	if IsValid(old) then old:Remove() end
	local win, body = SPeditor.Dock.Create({
		key = "place", id = "place", title = L("plc_title"),
		w = UI.S(400), h = UI.S(450), x = math.floor(ScrW() / 2 - UI.S(200)), y = 110, dockable = false, floating = true,
		onTop = true, icon = "icon16/arrow_in.png",
	})
	local baseRemove = win.OnRemove
	win.OnRemove = function(s)
		if baseRemove then baseRemove(s) end
		SPeditor.Dock.pages.place = nil
	end
	local hint = UI.Label(body, L("plc_hint"), COL.DIM)
	hint:SetWrap(true)
	hint:SetAutoStretchVertical(true)
	hint:DockMargin(8, 6, 8, 6)

	local refresh
	local function set(cv, v)
		RunConsoleCommand(cv:GetName(), tostring(v))
		timer.Simple(0.05, function() if IsValid(win) then refresh() end end)
	end
	local function row(text)
		local p = vgui.Create("DPanel", body)
		p:Dock(TOP)
		p:DockMargin(8, 3, 8, 3)
		p:SetTall(UI.S(24))
		p.Paint = function() end
		local l = vgui.Create("DLabel", p)
		l:Dock(LEFT)
		l:SetWide(UI.S(84))
		l:SetFont("SPeditor.Small")
		l:SetTextColor(COL.TEXT)
		l:SetText(text)
		return p
	end
	local function choice(text, list, cv, cur)
		local c = UI.StyleCombo(vgui.Create("DComboBox", row(text)))
		c:Dock(FILL)
		c:SetSortItems(false)
		for _, id in ipairs(list) do c:AddChoice(L("plc_" .. id), id, id == cur) end
		c.OnSelect = function(_, _, _, id) set(cv, id) end
		return c
	end
	-- three numbers of a convar
	local function numbers(cv, names)
		local p = row("")
		local e = {}
		for i = 1, 3 do
			local l = vgui.Create("DLabel", p)
			l:Dock(LEFT)
			l:SetFont("SPeditor.Small")
			l:SetTextColor(COL.DIM)
			l:SetText(names[i])
			l:SizeToContentsX(6)
			l:DockMargin(i > 1 and 6 or 0, 0, 0, 0)
			local n = vgui.Create("DTextEntry", p)
			n:Dock(LEFT)
			n:SetWide(UI.S(52))
			n:SetNumeric(true)
			n:SetFont("SPeditor.Small")
			local function send()
				local t = {}
				for k = 1, 3 do t[k] = tostring(math.Clamp(tonumber(e[k]:GetValue()) or 0, -65536, 65536)) end
				set(cv, table.concat(t, " "))
			end
			n.OnEnter = send
			local lose = n.OnLoseFocus
			n.OnLoseFocus = function(s)
				if lose then lose(s) end
				send()
			end
			e[i] = n
		end
		return p, e
	end

	local wc = choice(L("plc_where"), PL.WHERE, cvWhere, where())
	local dist = UI.Slider(body, L("plc_dist"), 10, 1000, 0, cvDist:GetFloat(), function(v) RunConsoleCommand("gmfm_new_dist", tostring(math.Round(v))) end)
	dist:DockMargin(8, 3, 8, 3)
	local sc = choice(L("plc_side"), PL.SIDES, cvSide, side())
	local function shift(text, cv)
		local s = UI.Slider(body, L(text), -500, 500, 0, cv:GetFloat(), function(v) RunConsoleCommand(cv:GetName(), tostring(math.Round(v))) end)
		s:DockMargin(8, 3, 8, 3)
		return s
	end
	local sr, su = shift("plc_shift_r", cvRight), shift("plc_shift_u", cvUp)
	local pRow, pt = numbers(cvPoint, { "X", "Y", "Z" })
	local function take(cv, fn)
		return function()
			if not isObject(C.selected) then SPeditor.Notify(L("plc_need"), 1) return end
			set(cv, fn(C.selected))
		end
	end
	local pTake = UI.Button(body, L("plc_take"), "icon16/arrow_in.png", take(cvPoint, function(e)
		local mid, _, low = boxOf(e)
		if C.IsAux(e) then mid, low = e:GetPos(), e:GetPos().z end
		return string.format("%.2f %.2f %.2f", mid.x, mid.y, low)
	end))
	pTake:DockMargin(8, 2, 8, 4)
	local fl = UI.Check(body, L("plc_floor"), cvFloor:GetBool(), function(v) RunConsoleCommand("gmfm_new_floor", v and "1" or "0") end)
	fl:SetTooltip(L("plc_floor_tip"))
	fl:DockMargin(8, 4, 8, 10)
	local rc = choice(L("plc_rot"), PL.TURNS, cvRot, turn())
	local aRow, an = numbers(cvAng, { L("plc_pitch"), L("plc_yaw"), L("plc_roll") })
	local aTake = UI.Button(body, L("plc_take"), "icon16/arrow_in.png", take(cvAng, function(e)
		local _, a = C.GetEntityTransform(e)
		if C.IsRagdoll(e) then a = Angle(0, PL.FacingOf(e), 0) end
		return string.format("%.2f %.2f %.2f", a.p, math.NormalizeAngle(a.y), a.r)
	end))
	aTake:DockMargin(8, 2, 8, 4)
	local reset = UI.Button(body, L("plc_reset"), "icon16/arrow_undo.png", function()
		PL.Reset()
		timer.Simple(0.05, function() if IsValid(win) then PL.OpenWindow() end end)
	end)
	reset:Dock(BOTTOM)
	reset:DockMargin(8, 4, 8, 8)

	function refresh()
		local w, t = where(), turn()
		dist:SetVisible(w == "view")
		sc:GetParent():SetVisible(w == "selected")
		sr:SetVisible(w == "view" or w == "selected")
		su:SetVisible(w == "view" or w == "selected")
		pRow:SetVisible(w == "point")
		pTake:SetVisible(w == "point")
		fl:SetVisible(w ~= "click")
		aRow:SetVisible(t == "angle")
		aTake:SetVisible(t == "angle")
		for i, v in ipairs({ three(cvPoint) }) do if not pt[i]:HasFocus() then pt[i]:SetText(tostring(math.Round(v, 2))) end end
		for i, v in ipairs({ three(cvAng) }) do if not an[i]:HasFocus() then an[i]:SetText(tostring(math.Round(v, 2))) end end
		body:InvalidateLayout()
	end
	refresh()
	win.SPlace = { side = sc, right = sr, up = su, where = wc, turn = rc, point = pt, angles = an, take = pTake, takeAng = aTake, reset = reset }
	return win
end

-- the row of the Create menus
function PL.AddMenu(m)
	m:AddOption(L("plc_menu"), function() PL.OpenWindow() end):SetIcon("icon16/arrow_in.png")
end
