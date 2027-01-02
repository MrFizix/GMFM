--[[
GM:FM fork — the view of the bones windows (cl_rigmaker.lua), as in Blender (user's request): the grid of
the floor, the ball of axes in the corner, the same mouse buttons and numpad keys; and the brush that
paints which part of the model goes with a bone.

  R.View(panel, mid, size, floor, yaw) -> N   the camera and everything that turns it
  R.Painter(panel, N, src, ctx) -> P     the brush; ctx: joints(), sel(), auto(), twin(j), reflect(p), changed()
]]
SPeditor.RigMaker = SPeditor.RigMaker or {}
local R = SPeditor.RigMaker
local B = SPeditor.RigBuild
local L = SPeditor.L

local function addStrings(code, t)
	SPeditor.Lang[code] = SPeditor.Lang[code] or {}
	for k, v in pairs(t) do SPeditor.Lang[code][k] = v end
end
addStrings("en", {
	rgv_persp = "Perspective", rgv_ortho = "Ortho", rgv_user = "User", rgv_back = "Back", rgv_other = "Other side", rgv_bottom = "Bottom",
	rgv_hint = "Middle button: turn  ·  Shift + middle: move  ·  wheel: closer  ·  numpad 1, 3, 7: front, side, top;  5: ortho",
	rgp_bones = "Bones", rgp_paint = "Paint the area", rgp_add = "Add", rgp_erase = "Erase", rgp_size = "Brush", rgp_power = "Strength",
	rgp_through = "Right through", rgp_through_tip = "The brush takes everything under the circle, on the far side of the model too",
	rgp_clear = "Clear the area", rgp_clear_tip = "The bone holds nothing but what you paint", rgp_auto = "Automatic", rgp_auto_tip = "Forget what was painted for this bone",
	rgp_undo = "Undo the stroke", rgp_need = "Choose a bone in the list (or Ctrl + click it)", rgp_need_own = "The bones of the model itself are not painted: add an own bone first",
	rgp_hint = "Left button: paint  ·  Shift + left: erase  ·  Ctrl + click: another bone  ·  Ctrl + wheel: size of the brush", rgp_wait = "Working out the areas…",
	rgp_legend = "Area of the bone: %s",
})
addStrings("ru", {
	rgv_persp = "Перспектива", rgv_ortho = "Орто", rgv_user = "Свободный вид", rgv_back = "Сзади", rgv_other = "С другого бока", rgv_bottom = "Снизу",
	rgv_hint = "Средняя кнопка: вращать  ·  Shift + средняя: сдвинуть  ·  колесо: ближе  ·  Num 1, 3, 7: спереди, сбоку, сверху;  5: орто",
	rgp_bones = "Кости", rgp_paint = "Рисовать область", rgp_add = "Добавить", rgp_erase = "Стереть", rgp_size = "Кисть", rgp_power = "Сила",
	rgp_through = "Насквозь", rgp_through_tip = "Кисть берёт всё под кругом, и на обратной стороне модели тоже",
	rgp_clear = "Очистить область", rgp_clear_tip = "Кость держит только то, что вы закрасите", rgp_auto = "Автоматически", rgp_auto_tip = "Забыть нарисованное для этой кости",
	rgp_undo = "Отменить мазок", rgp_need = "Выберите кость в списке (или Ctrl + щелчок по ней)", rgp_need_own = "Кости самой модели не закрашиваются: сначала добавьте свою кость",
	rgp_hint = "Левая кнопка: красить  ·  Shift + левая: стирать  ·  Ctrl + щелчок: другая кость  ·  Ctrl + колесо: размер кисти", rgp_wait = "Считаю области…",
	rgp_legend = "Область кости: %s",
})

---------------------------------------------------------------------
-- The camera
---------------------------------------------------------------------
local AXES = {
	{ v = Vector(1, 0, 0), name = "X", col = Color(250, 54, 82) }, { v = Vector(0, 1, 0), name = "Y", col = Color(139, 220, 0) }, { v = Vector(0, 0, 1), name = "Z", col = Color(44, 143, 255) },
}
local BACK, GRID, LETTER = Color(61, 61, 61), Color(84, 84, 84), Color(20, 20, 20)
-- the front of a model of the game looks along X; the vertices of a character may stand turned (R.View: yaw)
local FRONT = { front = Angle(0, 180, 0), back = Angle(0, 0, 0), side = Angle(0, 90, 0), other = Angle(0, 270, 0), top = Angle(90, 180, 0), bottom = Angle(-90, 180, 0) }
local NAMES = { front = "rgm_front", back = "rgv_back", side = "rgm_side", other = "rgv_other", top = "rgm_top", bottom = "rgv_bottom" }

local function disc(x, y, r, col) draw.RoundedBox(r, x - r, y - r, r * 2, r * 2, col) end
local function shift() return input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT) end
local function ctrl() return input.IsKeyDown(KEY_LCONTROL) or input.IsKeyDown(KEY_RCONTROL) end
R.Shift, R.Ctrl = shift, ctrl

function R.View(view, mid, size, floor, yaw)
	local UI = SPeditor.UI
	yaw = yaw or 0
	local VIEWS = {}
	for id, a in pairs(FRONT) do VIEWS[id] = Angle(a.p, a.y + yaw, 0) end
	local N = { VIEWS = VIEWS }
	local eye = { ang = Angle(8, 205 + yaw, 0), zoom = 1, off = Vector() }
	N.eye = eye

	-- without perspective: the same camera from very far
	local function fov() return eye.ortho and 1.2 or 24 end
	function N.Camera()
		local w, h = view:GetSize()
		local t = math.tan(math.rad(fov()) / 2)
		-- the field of view goes across: a wide panel sees less in height
		local dist = size * 0.56 / math.min(t, t * h / math.max(w, 1)) * eye.zoom
		return mid + eye.off - eye.ang:Forward() * dist, eye.ang, dist
	end
	function N.Screen(p)
		local w, h = view:GetSize()
		local o, a = N.Camera()
		local d = p - o
		local f = math.max(d:Dot(a:Forward()), 0.01)
		local k = w / 2 / math.tan(math.rad(fov()) / 2) / f
		return w / 2 + d:Dot(a:Right()) * k, h / 2 - d:Dot(a:Up()) * k, f
	end
	function N.Ray(x, y)
		local w, h = view:GetSize()
		local o, a = N.Camera()
		local t = math.tan(math.rad(fov()) / 2) / (w / 2)
		return o, (a:Forward() + a:Right() * (x - w / 2) * t + a:Up() * (h / 2 - y) * t):GetNormalized()
	end
	-- units in one pixel at the depth f
	function N.Pixel(f) return f * math.tan(math.rad(fov()) / 2) / (view:GetWide() / 2) end

	function N.Begin()
		local w, h = view:GetSize()
		local o, a, dist = N.Camera()
		local x, y = view:LocalToScreen(0, 0)
		render.ClearDepth()
		cam.Start3D(o, a, fov(), x, y, w, h, math.max(dist * 0.02, dist - size * 5, 0.1), dist + size * 5)
	end

	-- the floor: a grid, the line of X red, the line of Y green
	local step = 10 ^ math.floor(math.log10(size / 4))
	if size / step > 20 then step = step * 2 end
	local reach = step * 20
	function N.Grid()
		local cx, cy = math.Round(mid.x / step) * step, math.Round(mid.y / step) * step
		for i = -20, 20 do
			local x, y = cx + i * step, cy + i * step
			if math.abs(x) > 0.001 then render.DrawLine(Vector(x, cy - reach, floor), Vector(x, cy + reach, floor), GRID, true) end
			if math.abs(y) > 0.001 then render.DrawLine(Vector(cx - reach, y, floor), Vector(cx + reach, y, floor), GRID, true) end
		end
		render.DrawLine(Vector(cx - reach, 0, floor), Vector(cx + reach, 0, floor), Color(150, 60, 70), true)
		render.DrawLine(Vector(0, cy - reach, floor), Vector(0, cy + reach, floor), Color(100, 140, 40), true)
	end
	function N.Back(w, h)
		surface.SetDrawColor(BACK)
		surface.DrawRect(0, 0, w, h)
	end

	---------------------------------------------------------------- turning
	function N.Snap(ang)
		eye.from, eye.to, eye.t0 = Angle(eye.ang), Angle(ang), RealTime()
		if not eye.ortho then eye.ortho, eye.auto = true, true end
	end
	local function same(a, b)
		return math.abs(math.AngleDifference(a.p, b.p)) < 0.5 and math.abs(math.AngleDifference(a.y, b.y)) < 0.5
	end
	function N.Turn(dx, dy)
		eye.to = nil
		eye.ang = Angle(math.Clamp(eye.ang.p + dy * 0.4, -90, 90), eye.ang.y - dx * 0.4, 0)
		-- a view along an axis has no perspective, a turned one has it again, as in Blender
		if eye.auto then eye.ortho, eye.auto = false, nil end
	end
	function N.Pan(dx, dy)
		local _, a, dist = N.Camera()
		local k = N.Pixel(dist)
		eye.off = eye.off - a:Right() * dx * k + a:Up() * dy * k
	end
	function N.Zoom(k) eye.zoom = math.Clamp(eye.zoom * k, 0.05, 4) end
	function N.Title()
		local mode = L(eye.ortho and "rgv_ortho" or "rgv_persp")
		for id, a in pairs(VIEWS) do
			if same(a, eye.ang) or math.abs(a.p) > 1 and math.abs(a.p - eye.ang.p) < 0.5 then return L(NAMES[id]) .. "  ·  " .. mode end
		end
		return L("rgv_user") .. "  ·  " .. mode
	end

	---------------------------------------------------------------- the ball of axes
	local function centre() return view:GetWide() - UI.S(50), UI.S(50) end
	local ARM, BALL = UI.S(32), UI.S(9)
	local function balls()
		local cx, cy = centre()
		local f, r, u = eye.ang:Forward(), eye.ang:Right(), eye.ang:Up()
		local t = {}
		for _, a in ipairs(AXES) do
			for s = 1, -1, -2 do
				local v = a.v * s
				t[#t + 1] = { x = cx + v:Dot(r) * ARM, y = cy - v:Dot(u) * ARM, z = v:Dot(f), v = v, axis = a, plus = s == 1 }
			end
		end
		table.sort(t, function(a, b) return a.z > b.z end)      -- the far ones first
		return t, cx, cy
	end
	N.Balls = balls
	local BUTTONS = {
		{ id = "zoom", icon = Material("icon16/magnifier.png") }, { id = "pan", icon = Material("icon16/arrow_inout.png") }, { id = "ortho", icon = Material("icon16/application_view_tile.png") },
	}
	local function buttonAt(i) return view:GetWide() - UI.S(24), UI.S(112) + (i - 1) * UI.S(30), UI.S(12) end
	-- what of the corner is under the cursor: a ball, a button, or the disc itself
	function N.Over(x, y)
		local t, cx, cy = balls()
		for i = #t, 1, -1 do
			local b = t[i]
			if (b.x - x) ^ 2 + (b.y - y) ^ 2 <= (BALL + 1) ^ 2 then return "ball", b end
		end
		for i, b in ipairs(BUTTONS) do
			local bx, by, br = buttonAt(i)
			if (bx - x) ^ 2 + (by - y) ^ 2 <= (br + 1) ^ 2 then return "button", b end
		end
		if (cx - x) ^ 2 + (cy - y) ^ 2 <= (ARM + BALL + 2) ^ 2 then return "disc" end
	end
	function N.Draw()
		local t, cx, cy = balls()
		local mx, my = view:CursorPos()
		local over, what = nil, nil
		if view:IsHovered() or N.held then over, what = N.Over(mx, my) end
		if over == "ball" or over == "disc" or N.held == "turn" then disc(cx, cy, ARM + BALL + 2, Color(255, 255, 255, 26)) end
		for _, b in ipairs(t) do
			local c = b.axis.col
			-- what is far is darker
			local k = Lerp((b.z + 1) / 2, 1, 0.62)
			local col = Color(c.r * k, c.g * k, c.b * k)
			if b.plus then
				local nx, ny = b.y - cy, cx - b.x
				local len = math.max(math.sqrt(nx * nx + ny * ny), 0.01)
				nx, ny = nx / len, ny / len
				surface.SetDrawColor(col)
				draw.NoTexture()
				for o = -1, 1, 0.5 do surface.DrawLine(cx + nx * o, cy + ny * o, b.x + nx * o, b.y + ny * o) end
				disc(b.x, b.y, BALL, col)
			else
				disc(b.x, b.y, BALL, col)
				disc(b.x, b.y, BALL - 2, Color(Lerp(0.68, c.r * k, 61), Lerp(0.68, c.g * k, 61), Lerp(0.68, c.b * k, 61)))
			end
			local hot = what and what.v == b.v
			if b.plus or hot then
				draw.SimpleText(b.plus and b.axis.name or "-" .. b.axis.name, "SPeditor.Bold", b.x, b.y, hot and color_white or LETTER, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
		for i, b in ipairs(BUTTONS) do
			local bx, by, br = buttonAt(i)
			local hot = what == b or N.held == b.id or b.id == "ortho" and eye.ortho
			disc(bx, by, br, hot and Color(110, 110, 110, 230) or Color(40, 40, 40, 170))
			surface.SetDrawColor(255, 255, 255, 220)
			surface.SetMaterial(b.icon)
			surface.DrawTexturedRect(bx - 8, by - 8, 16, 16)
		end
		draw.SimpleText(N.Title(), "SPeditor.Small", 10, 8, color_white)
	end

	-- a press in the corner or of another button: what the drag then does, or true — it was a click
	function N.Press(x, y, code)
		if code == MOUSE_LEFT then
			local over, b = N.Over(x, y)
			if over == "ball" or over == "disc" then return "nav" end
			if over == "button" then
				if b.id == "ortho" then eye.ortho, eye.auto = not eye.ortho, nil return true end
				return b.id
			end
			return nil
		elseif code == MOUSE_MIDDLE then
			return shift() and "pan" or ctrl() and "zoom" or "turn"
		elseif code == MOUSE_RIGHT then
			return "turn"
		end
	end
	function N.Drag(d, dx, dy)
		N.held = d.kind == "nav" and "turn" or d.kind
		if d.kind == "turn" or d.kind == "nav" then
			if d.kind == "nav" and not d.moved and math.abs(dx) + math.abs(dy) < 3 then return false end
			d.moved = true
			N.Turn(dx, dy)
		elseif d.kind == "pan" then N.Pan(dx, dy)
		elseif d.kind == "zoom" then N.Zoom(1.008 ^ (dy - dx))
		else return nil end
		return true
	end
	function N.Release(d)
		N.held = nil
		if not d or d.kind ~= "nav" or d.moved then return end
		-- a click on a ball: look along this axis; once more — from the other side
		local over, b = N.Over(d.x, d.y)
		if over ~= "ball" then return end
		local function along(v)
			if math.abs(v.z) > 0.5 then return Angle(v.z > 0 and 90 or -90, math.Round(eye.ang.y / 90) * 90, 0) end
			return (-v):Angle()
		end
		local a = along(b.v)
		if same(a, eye.ang) then a = along(-b.v) end
		N.Snap(a)
	end

	---------------------------------------------------------------- the numpad
	local PAD = {
		[KEY_PAD_1] = { "front", "back" }, [KEY_PAD_3] = { "side", "other" }, [KEY_PAD_7] = { "top", "bottom" },
		[KEY_PAD_4] = { -37.5, 0 }, [KEY_PAD_6] = { 37.5, 0 }, [KEY_PAD_8] = { 0, 37.5 }, [KEY_PAD_2] = { 0, -37.5 },
	}
	local down = {}
	function N.Think(target)
		if eye.to then
			local k = math.Clamp((RealTime() - eye.t0) / 0.18, 0, 1)
			eye.ang = LerpAngle(k * k * (3 - 2 * k), eye.from, eye.to)
			if k >= 1 then eye.ang, eye.to = Angle(eye.to), nil end
		end
		local function hit(key)
			local d = input.IsKeyDown(key)
			local was = down[key]
			down[key] = d
			return d and not was
		end
		local free = view:IsHovered() and not SPeditor.Client.TypingIn(vgui.GetKeyboardFocus())
		for key, v in pairs(PAD) do
			if hit(key) and free then
				if isstring(v[1]) then N.Snap(VIEWS[v[ctrl() and 2 or 1]]) else N.Turn(v[1], v[2]) end
			end
		end
		if hit(KEY_PAD_5) and free then eye.ortho, eye.auto = not eye.ortho, nil end
		if hit(KEY_PAD_DECIMAL) and free then
			eye.off = target and target - mid or Vector()
			eye.zoom = target and math.min(eye.zoom, 0.35) or 1
		end
		if hit(KEY_HOME) and free then eye.off, eye.zoom = Vector(), 1 end
	end
	return N
end

---------------------------------------------------------------------
-- The brush
---------------------------------------------------------------------
local matHeat = CreateMaterial("gmfm_rig_heat", "UnlitGeneric", { ["$basetexture"] = "color/white", ["$vertexcolor"] = 1, ["$nocull"] = 1 })
local CHUNK = 700          -- triangles drawn by one mesh: only those under the brush are made anew
-- as Blender shows weights: blue — none, green — half, red — all
local HEAT = {}
for i = 0, 100 do HEAT[i] = HSVToColor(240 * (1 - i / 100), i == 0 and 0.85 or 1, i == 0 and 0.65 or 1) end

function R.Painter(view, N, src, ctx)
	local UI = SPeditor.UI
	local P = { on = false, erase = false, size = 34, power = 1, through = false, undo = {} }
	local X, Y, Z = src.X, src.Y, src.Z
	local verts, chunks, where                    -- made when the brush is first taken
	local last

	local function prepare(step)
		local nx, ny, nz = {}, {}, {}
		for v = 0, src.n - 1 do nx[v], ny[v], nz[v] = 0, 0, 0 end
		for k, t in ipairs(src.tris) do
			local a, b, c = t[1], t[2], t[3]
			local ux, uy, uz = X[b] - X[a], Y[b] - Y[a], Z[b] - Z[a]
			local vx, vy, vz = X[c] - X[a], Y[c] - Y[a], Z[c] - Z[a]
			local x, y, z = vy * uz - vz * uy, vz * ux - vx * uz, vx * uy - vy * ux
			for i = 1, 3 do local v = t[i] nx[v], ny[v], nz[v] = nx[v] + x, ny[v] + y, nz[v] + z end
			if k % 500 == 0 then step() end
		end
		local vs, list, at = {}, {}, {}
		local sun = Vector(0.5, 0.35, 0.8):GetNormalized()
		for v = 0, src.n - 1 do
			local l = math.max(math.sqrt(nx[v] ^ 2 + ny[v] ^ 2 + nz[v] ^ 2), 1e-9)
			local d = (nx[v] * sun.x + ny[v] * sun.y + nz[v] * sun.z) / l
			vs[v] = { pos = Vector(X[v], Y[v], Z[v]), color = Color(0, 0, 255), u = 0, v = 0, shade = 0.72 + 0.28 * d }
			if v % 500 == 0 then step() end
		end
		for from = 1, #src.tris, CHUNK do
			local c = { dirty = true, tri = {}, own = {} }
			local id = #list + 1
			list[id] = c
			local seen = {}
			for k = from, math.min(from + CHUNK - 1, #src.tris) do
				for i = 1, 3 do
					local v = src.tris[k][i]
					c.tri[#c.tri + 1] = vs[v]
					if not seen[v] then
						seen[v] = true
						c.own[#c.own + 1] = v
						at[v] = at[v] or {}
						at[v][#at[v] + 1] = id
					end
				end
			end
			step()
		end
		return vs, list, at
	end

	-- how much of a vertex goes with the bone now
	local painted = {}
	function P.Weight(v, i)
		local row = B.Mix(src, ctx.joints(), painted, B.Row(src, ctx.auto(), v), v)
		for k = 1, #row, 2 do if row[k] == i then return row[k + 1] end end
		return 0
	end
	local function paintable(i)
		local j = i and ctx.joints()[i]
		return j ~= nil and not j.old
	end
	P.Paintable = function() return paintable(ctx.sel()) end
	function P.Dirty()
		painted = B.PaintedJoints(ctx.joints())
		for _, c in ipairs(chunks or {}) do c.dirty = true end
	end

	local function rebuild(c, i)
		for _, v in ipairs(c.own) do
			local t = verts[v]
			local h = i and HEAT[math.Round(math.Clamp(P.Weight(v, i), 0, 1) * 100)] or GRID
			local k = t.shade
			t.color = Color(h.r * k, h.g * k, h.b * k)
		end
		if c.mesh then c.mesh:Destroy() end
		c.mesh = Mesh(matHeat)
		c.mesh:BuildFromTriangles(c.tri)
		c.dirty = false
	end
	function P.Ready() return chunks ~= nil and ctx.auto() ~= nil end
	function P.Think()
		if not P.on or not P.Ready() then return end
		local i = P.Paintable() and ctx.sel() or nil
		if last ~= i then last = i P.Dirty() end
		local t0 = SysTime()
		for _, c in ipairs(chunks) do
			if c.dirty then
				rebuild(c, i)
				if SysTime() - t0 > 0.006 then return end
			end
		end
	end
	function P.Draw3D()
		if not chunks then return false end
		render.SetMaterial(matHeat)
		local all = true
		for _, c in ipairs(chunks) do if c.mesh then c.mesh:Draw() else all = false end end
		return all
	end
	function P.SetOn(on)
		P.on = on
		if on and not verts then
			R.Run(view, prepare, function(ok, a, b, c)
				if ok and IsValid(view) then verts, chunks, where = a, b, c P.Dirty() end
			end, true)
		end
		if on then P.Dirty() end
	end
	function P.Remove()
		for _, c in ipairs(chunks or {}) do if c.mesh then c.mesh:Destroy() end end
		chunks = nil
	end

	---------------------------------------------------------------- strokes
	local stroke
	-- the circle on the screen is a tube along the look d round the point p; deep — right through the
	-- model, else a ball round p. Counted from p: the eye is so far without perspective that it is not exact
	local function dab(i, p, d, deep, tri, r)
		local j = ctx.joints()[i]
		local ox, oy, oz, dx, dy, dz = p.x, p.y, p.z, d.x, d.y, d.z
		local r2, near, nd = r * r, nil, nil
		local got, best = {}, 1
		for v = 0, src.n - 1 do
			local x, y, z = X[v] - ox, Y[v] - oy, Z[v] - oz
			local t = x * dx + y * dy + z * dz
			local q = x * x + y * y + z * z - t * t
			if q < r2 and (deep or t * t + q < r2) then
				local f = math.sqrt(math.max(q, 0)) / r
				got[#got + 1], best = { v, f }, math.min(best, f)
			end
		end
		if best > 0.65 and tri then
			-- a brush smaller than the triangles takes the corner that is nearest
			got = {}
			for k = 1, 3 do
				local v = src.tris[tri][k]
				local q = (X[v] - p.x) ^ 2 + (Y[v] - p.y) ^ 2 + (Z[v] - p.z) ^ 2
				if not nd or q < nd then near, nd = v, q end
			end
			for v = 0, src.n - 1 do if X[v] == X[near] and Y[v] == Y[near] and Z[v] == Z[near] then got[#got + 1] = { v, 0 } end end
		end
		local done = stroke.done[i] or {}
		stroke.done[i] = done
		for _, g in ipairs(got) do
			local v, f = g[1], g[2]
			-- full in the middle, soft at the rim
			local k = math.Clamp((1 - f) / 0.35, 0, 1)
			k = k * k * (3 - 2 * k) * P.power
			local s = done[v]
			if not s then s = { was = P.Weight(v, i), k = 0 } done[v] = s end
			if k > s.k then
				s.k = k
				local a = stroke.erase and s.was * (1 - k) or s.was + (1 - s.was) * k
				if a > 0.985 then a = 1 elseif a < 0.015 then a = 0 end
				local rec = stroke.rec
				local function put(o2, val)
					rec[o2] = rec[o2] or {}
					if rec[o2][v] == nil then rec[o2][v] = o2.area and o2.area[v] or false end
					o2.area = o2.area or {}
					o2.area[v] = val
				end
				put(j, a)
				-- what other bones were given by hand makes room
				local sum = 0
				for n, o2 in ipairs(ctx.joints()) do if o2 ~= j and o2.area and o2.area[v] then sum = sum + o2.area[v] end end
				if sum > 1 - a then
					for n, o2 in ipairs(ctx.joints()) do if o2 ~= j and o2.area and o2.area[v] then put(o2, o2.area[v] * (1 - a) / sum) end end
				end
				for _, c in ipairs(where[v] or {}) do chunks[c].dirty = true end
			end
		end
		stroke.any = stroke.any or #got > 0
		painted = B.PaintedJoints(ctx.joints())
	end
	local function at(x, y)
		local i = ctx.sel()
		if not paintable(i) then return end
		local o, d = N.Ray(x, y)
		local hit, tri = B.Hit(src, o, d)
		if not hit and not P.through then return end
		local far = hit or select(3, N.Camera())
		local f = far * d:Dot(N.eye.ang:Forward())
		local p = o + d * far
		local r = N.Pixel(f) * UI.S(P.size)
		dab(i, p, d, P.through, tri, r)
		local t = ctx.twin(ctx.joints()[i])
		if t then
			local k
			for n, j in ipairs(ctx.joints()) do if j == t then k = n end end
			if k then
				local q = ctx.reflect(p)
				-- a small brush on big triangles: what is nearest on the other side
				local _, near = B.Hit(src, q - ctx.along(d) * r * 4, ctx.along(d))
				dab(k, q, ctx.along(d), P.through, near, r)
			end
		end
	end
	function P.Press(x, y)
		if not P.Ready() then return false end
		if not P.Paintable() then SPeditor.Notify(L(src.old and "rgp_need_own" or "rgp_need"), 1) return false end
		stroke = { rec = {}, done = {}, x = x, y = y, erase = P.erase ~= shift() }
		at(x, y)
		return true
	end
	function P.Move(x, y)
		if not stroke then return end
		-- a quick move leaves no gaps
		local dx, dy = x - stroke.x, y - stroke.y
		local n = math.Clamp(math.ceil(math.sqrt(dx * dx + dy * dy) / (UI.S(P.size) * 0.5)), 1, 12)
		for k = 1, n do at(stroke.x + dx * k / n, stroke.y + dy * k / n) end
		stroke.x, stroke.y = x, y
	end
	local function remember(rec)
		P.undo[#P.undo + 1] = rec
		if #P.undo > 40 then table.remove(P.undo, 1) end
	end
	function P.Release()
		if stroke and stroke.any then remember({ area = stroke.rec }) ctx.changed() end
		stroke = nil
	end
	local function whole(j, area, only)
		remember({ whole = { [j] = { j.area, j.only } } })
		j.area, j.only = area, only
		local t = ctx.twin(j)
		if t then
			P.undo[#P.undo].whole[t] = { t.area, t.only }
			t.area, t.only = area and {} or nil, only
		end
		P.Dirty()
		ctx.changed()
	end
	function P.Clear() if P.Paintable() then whole(ctx.joints()[ctx.sel()], {}, true) end end
	function P.Auto() if P.Paintable() then whole(ctx.joints()[ctx.sel()], nil, nil) end end
	function P.Undo()
		local u = table.remove(P.undo)
		if not u then return end
		for j, t in pairs(u.area or {}) do
			j.area = j.area or {}
			for v, a in pairs(t) do j.area[v] = a or nil end
			if next(j.area) == nil and not j.only then j.area = nil end
		end
		for j, t in pairs(u.whole or {}) do j.area, j.only = t[1], t[2] end
		P.Dirty()
		ctx.changed()
	end
	function P.Resize(d) P.size = math.Clamp(P.size * (d > 0 and 1.12 or 0.89), 5, 150) end

	function P.Draw2D(w, h)
		local x, y = view:CursorPos()
		if (view:IsHovered() or stroke) and not N.held and not N.Over(x, y) then
			local erase = P.erase ~= shift()
			surface.DrawCircle(x, y, UI.S(P.size), 0, 0, 0, 200)
			surface.DrawCircle(x, y, UI.S(P.size) - 1, erase and 120 or 255, erase and 170 or 255, 255, 255)
		end
		if not P.Ready() then draw.SimpleText(L("rgp_wait"), "SPeditor.Bold", w / 2, UI.S(20), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) return end
		local j = P.Paintable() and ctx.joints()[ctx.sel()]
		-- the scale: blue — none of it, red — all
		local bw, bh, bx, by = UI.S(120), UI.S(8), 10, h - UI.S(58)
		for i = 0, 29 do
			local c = HEAT[math.Round(i / 29 * 100)]
			surface.SetDrawColor(c)
			surface.DrawRect(bx + bw * i / 30, by, math.ceil(bw / 30), bh)
		end
		draw.SimpleText("0", "SPeditor.Small", bx, by + bh + 2, color_white)
		draw.SimpleText("1", "SPeditor.Small", bx + bw, by + bh + 2, color_white, TEXT_ALIGN_RIGHT)
		draw.SimpleText(j and string.format(L("rgp_legend"), (string.gsub(j.name, "^ValveBiped%.Bip01_", ""))) or L(src.old and "rgp_need_own" or "rgp_need"), "SPeditor.Small", bx, by - 3, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	end
	return P
end
