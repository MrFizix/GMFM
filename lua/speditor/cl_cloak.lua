--[[
(fork) A spy's invisibility: an object of the scene turns into a tinted ripple of the air and
vanishes, or comes back out of it. It is an effect object of its own kind ("cloak", the
speditor_effect entity, sh_config.lua): Effects window → "Spy invisibility", or the ASE controls
of such an effect. What the effect keeps:
  SPeditor_FxOn   the UID of the object that vanishes (chosen with a click);
  FxName          the style: spy (a ripple, as the spy of a well-known shooter), flicker (the
                  same, and the invisible object flickers as if bumped), glow (it fades with a
                  coloured glow);
  FxFile          "R G B W": the colour of the ripple and W = 1 — the objects attached to it
                  (a weapon in the hand, worn clothes) vanish with it;
  FxTime          how invisible it is, 0 (seen) … 1 (gone) — keyed on the timeline like the
                  moment of any effect: "Vanish / Appear / Flicker from this frame" put the keys;
  FxScale         the strength of the ripple.

How it is drawn: while the object is at all invisible it is not drawn by the engine (NoDraw on
the client, as the editor hides objects), and here, after the translucent things of every view
(the viewports, the camera preview, the render), it is drawn in layers: the scene behind it
seen through it, bent by a moving ripple and tinted (a Refract material on its shape), then
the object itself fading out, then for "glow" a coloured shimmer. In the editor an invisible
object that is selected (or whose effect is) stays faintly seen, so it can be found and posed;
the render always shows the real thing.

  SPeditor.Cloak.Spawn(style)          a new effect on the selected object
  SPeditor.Cloak.Controls(panel, ent, ctrl)   the ASE controls (cl_ui_ase.lua)
  SPeditor.Cloak.Amount(fx)            0…1 now
]]
SPeditor.Cloak = SPeditor.Cloak or {}
local CL = SPeditor.Cloak
local C  = SPeditor.Client
local L  = SPeditor.L

local function addStrings(code, t)
	SPeditor.Lang[code] = SPeditor.Lang[code] or {}
	for k, v in pairs(t) do SPeditor.Lang[code][k] = v end
end
addStrings("en", {
	cloak_folder = "Spy invisibility",
	cloak_hint = "A double click puts the invisibility on the selected object. Its colour, the object and when it vanishes are set in the Animation Set Editor.",
	cloak_name = "Invisibility",
	cloak_title = "Spy invisibility",
	cloak_style_spy = "Ripple (as a spy)",
	cloak_style_flicker = "Ripple with flicker",
	cloak_style_glow = "Fade with a glow",
	cloak_style = "Style",
	cloak_object = "Object",
	cloak_target = "Object: %s",
	cloak_target_none = "Object: not chosen",
	cloak_pick = "Choose the object with a click…",
	cloak_pick_hint = "Invisibility: click the object that vanishes   (Esc — cancel)",
	cloak_pick_bad = "Click a model or a ragdoll of the scene",
	cloak_attached = "With the objects attached to it",
	cloak_color = "Colour",
	cloak_color_other = "Another colour…",
	cloak_amount = "Invisibility",
	cloak_tip_amount = "0 — seen, 1 — gone. Keyed on the timeline like the moment of an effect",
	cloak_strength = "Ripple",
	cloak_tip_strength = "How strongly the air bends through the object while it vanishes",
	cloak_secs = "Transition, s",
	cloak_tip_secs = "How long vanishing and appearing take (for the buttons below)",
	cloak_keys = "Keys from the playhead",
	cloak_go = "Vanish from this frame",
	cloak_back = "Appear from this frame",
	cloak_blink = "Flicker from this frame",
	cloak_preview = "Preview",
	cloak_pct = "%d%% invisible",
	cloak_help = "The object vanishes in the viewports and in the render. In the editor a selected invisible object stays faintly seen, so it can be found.",
	cloak_spawn_pick = "Invisibility added: choose its object with a click (its controls are in the Animation Set Editor)",
	cloak_need_target = "Choose the object first",
	cloak_col_red = "Red", cloak_col_blue = "Blue", cloak_col_green = "Green", cloak_col_yellow = "Yellow",
	cloak_col_violet = "Violet", cloak_col_white = "White",
	hist_cloak_target = "invisibility object",
})
addStrings("ru", {
	cloak_folder = "Невидимость шпиона",
	cloak_hint = "Двойной щелчок ставит невидимость на выделенный объект. Цвет, объект и когда он исчезает — в редакторе набора анимаций.",
	cloak_name = "Невидимость",
	cloak_title = "Невидимость шпиона",
	cloak_style_spy = "Рябь (как у шпиона)",
	cloak_style_flicker = "Рябь с мерцанием",
	cloak_style_glow = "Растворение со свечением",
	cloak_style = "Стиль",
	cloak_object = "Объект",
	cloak_target = "Объект: %s",
	cloak_target_none = "Объект: не выбран",
	cloak_pick = "Выбрать объект щелчком…",
	cloak_pick_hint = "Невидимость: щёлкните объект, который исчезнет   (Esc — отмена)",
	cloak_pick_bad = "Щёлкните модель или рэгдолл сцены",
	cloak_attached = "Вместе с прикреплёнными к нему",
	cloak_color = "Цвет",
	cloak_color_other = "Другой цвет…",
	cloak_amount = "Невидимость",
	cloak_tip_amount = "0 — виден, 1 — исчез. Ставится ключами на таймлайне, как момент эффекта",
	cloak_strength = "Рябь",
	cloak_tip_strength = "Насколько сильно воздух искажается сквозь объект, пока он исчезает",
	cloak_secs = "Переход, с",
	cloak_tip_secs = "Сколько длится исчезновение и появление (для кнопок ниже)",
	cloak_keys = "Ключи от текущего кадра",
	cloak_go = "Исчезнуть с этого кадра",
	cloak_back = "Появиться с этого кадра",
	cloak_blink = "Мигнуть с этого кадра",
	cloak_preview = "Предпросмотр",
	cloak_pct = "Невидимость %d%%",
	cloak_help = "Объект исчезает во вьюпортах и на рендере. В редакторе выделенный невидимый объект остаётся чуть заметным, чтобы его можно было найти.",
	cloak_spawn_pick = "Невидимость добавлена: выберите её объект щелчком (настройки — в редакторе набора анимаций)",
	cloak_need_target = "Сначала выберите объект",
	cloak_col_red = "Красный", cloak_col_blue = "Синий", cloak_col_green = "Зелёный", cloak_col_yellow = "Жёлтый",
	cloak_col_violet = "Фиолетовый", cloak_col_white = "Белый",
	hist_cloak_target = "объект невидимости",
})

local STYLES = { "spy", "flicker", "glow" }
local SWATCHES = {
	{ "red", 255, 90, 70 }, { "blue", 80, 150, 255 }, { "green", 90, 230, 120 },
	{ "yellow", 255, 210, 80 }, { "violet", 190, 110, 255 }, { "white", 255, 255, 255 },
}
local GHOST = 0.8          -- in the editor a selected invisible object stays this little seen

local cvSecs = CreateClientConVar("gmfm_cloak_secs", "1", true, false,
	"GM:FM: how long a spy's invisibility takes to vanish or appear (the buttons that key it), seconds", 0.05, 10)

---------------------------------------------------------------------
-- What an effect says
---------------------------------------------------------------------
function CL.IsCloak(e) return IsValid(e) and e:GetClass() == "speditor_effect" and e:GetFxSource() == "cloak" end

function CL.List()
	local out = {}
	for _, s in ipairs(STYLES) do out[#out + 1] = { name = s, title = L("cloak_style_" .. s) } end
	return out
end

function CL.BaseName() return L("cloak_name") end

-- colour (0…255) and "with attached" of an effect
function CL.Look(fx)
	local s = SPeditor.CleanCloakFile(fx:GetFxFile())
	if fx.SPCloakFile ~= s then
		local r, g, b, w = string.match(s, "^(%d+) (%d+) (%d+) ([01])$")
		fx.SPCloakFile = s
		fx.SPCloakCol = Color(tonumber(r), tonumber(g), tonumber(b))
		fx.SPCloakAll = w == "1"
	end
	return fx.SPCloakCol, fx.SPCloakAll
end

local function fileOf(col, all)
	return string.format("%d %d %d %d", col.r, col.g, col.b, all and 1 or 0)
end

-- the object the effect hides (looked up by its UID, kept until it changes)
function CL.Target(fx)
	local uid = fx:GetNW2Int("SPeditor_FxOn", 0)
	if uid == 0 then return nil end
	local t = fx.SPCloakOn
	if IsValid(t) and t:GetNW2Int("SPeditor_UID", 0) == uid then return t end
	-- an object that is not there (deleted) is looked for again twice a second, not every frame
	if fx.SPCloakMiss == uid and RealTime() < (fx.SPCloakRetry or 0) then return nil end
	t = nil
	for _, e in ipairs(C.Objects()) do
		if IsValid(e) and e:GetNW2Int("SPeditor_UID", 0) == uid then t = e break end
	end
	fx.SPCloakOn = t
	fx.SPCloakMiss, fx.SPCloakRetry = (not t) and uid or nil, RealTime() + 0.5
	return t
end

local function secs() return math.Clamp(cvSecs:GetFloat(), 0.05, 10) end

-- how invisible the object is now, 0…1 (a preview plays vanish — a pause — appear)
function CL.Amount(fx)
	local pv = fx.SPCloakPreview
	if pv then
		local D, t = secs(), RealTime() - pv
		if t < D then return t / D end
		t = t - D
		if t < 0.7 then return 1 end
		t = t - 0.7
		if t < D then return 1 - t / D end
		fx.SPCloakPreview = nil
	end
	return math.Clamp(fx:GetFxTime(), 0, 1)
end

function CL.Preview(fx)
	if CL.IsCloak(fx) then fx.SPCloakPreview = RealTime() end
end

---------------------------------------------------------------------
-- Every frame: which objects are (partly) invisible, and what is drawn for them
---------------------------------------------------------------------
local active = {}     -- [target] = { a, style, col (Vector 0…1), strength, fx, list = { drawables } }
local managed = {}    -- [object] = true: kept NoDraw here

-- What is drawn for an object: its worn copy if it has one (cl_scene.lua draws worn clothing so).
-- The copy is never hidden here: cl_scene.lua gives it the NoDraw of the worn object and of the
-- wearer every frame, so hiding the objects hides their copies too.
local function drawableOf(o)
	if IsValid(o.SPWorn) then return o.SPWorn end
	return o
end

-- an object seen again: as the editor wants it (hidden there or not, cl_scene.lua keeps that)
local function release(o)
	if not IsValid(o) then return end
	local own = o.SPHidden or false
	if o:GetNoDraw() ~= own then o:SetNoDraw(own) end
end

SPeditor.Hook("Think", "GMFM.Cloak", function()
	for k in pairs(active) do active[k] = nil end
	local Fx = SPeditor.Effects
	if Fx then
		for _, fx in ipairs(Fx.All()) do
			if CL.IsCloak(fx) and not fx:GetNW2Bool("SPeditor_Hidden", false) then
				local t = CL.Target(fx)
				local a = t and CL.Amount(fx) or 0
				if t and a > 0.0005 and not (active[t] and active[t].a >= a) then
					local col, all = CL.Look(fx)
					active[t] = { a = a, style = fx:GetFxName(), col = Vector(col.r / 255, col.g / 255, col.b / 255),
						strength = math.Clamp(fx:GetFxScale(), 0, 10), fx = fx, all = all, target = t }
				end
			end
		end
	end
	-- What goes with a target: clothing worn on it always (it is part of how the character
	-- looks, and hidden with its wearer anyway), other attached objects (a weapon in the hand)
	-- when the effect says so — to any depth.
	local want = {}
	local objs
	for t, st in pairs(active) do
		local list = {}
		local function add(o)
			if o.SPHidden or want[o] then return end
			want[o] = true
			local d = drawableOf(o)
			if IsValid(d) then list[#list + 1] = d end
		end
		add(t)
		objs = objs or C.Objects()
		for _, e in ipairs(objs) do
			if IsValid(e) and e ~= t and not C.IsAux(e) and (st.all or (C.IsWorn and C.IsWorn(e))) then
				local p, n = C.AttachParent(e), 0
				while p and n < 8 do
					if p == t then add(e) break end
					p, n = C.AttachParent(p), n + 1
				end
			end
		end
		st.list = list
	end
	for o in pairs(want) do
		if not o:GetNoDraw() then o:SetNoDraw(true) end
		managed[o] = true
	end
	for o in pairs(managed) do
		if not want[o] then
			managed[o] = nil
			release(o)
		end
	end
end)

---------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------
local matRefract = CreateMaterial("gmfm_cloak_refract", "Refract", {
	["$normalmap"] = "models/shadertest/shieldnoise0_normal",
	["$refractamount"] = "0.05",
	["$refracttint"] = "[1 1 1]",
	["$model"] = "1",
	["Proxies"] = { ["TextureScroll"] = { ["texturescrollvar"] = "$bumptransform", ["texturescrollrate"] = "0.25", ["texturescrollangle"] = "60" } },
})
local matGlow = CreateMaterial("gmfm_cloak_glow", "UnlitGeneric", {
	["$basetexture"] = "models/shadertest/shieldnoise0_normal",
	["$additive"] = "1",
	["$model"] = "1",
	["Proxies"] = { ["TextureScroll"] = { ["texturescrollvar"] = "$basetexturetransform", ["texturescrollrate"] = "0.4", ["texturescrollangle"] = "80" } },
})

-- a smooth random value 0…1 along x (the flicker)
local function hash(i) return (math.sin(i * 127.1 + 311.7) * 43758.5453) % 1 end
local function vnoise(x)
	local i = math.floor(x)
	local f = x - i
	f = f * f * (3 - 2 * f)
	return hash(i) * (1 - f) + hash(i + 1) * f
end

-- the time the flicker follows: the animation's, so that a still and a render show the same
local function clock()
	local comp = SPeditor.Component and SPeditor.Component("saeditor")
	local SA = comp and comp.SA
	if SA and SA.playing ~= nil and SA.fps and SA.fps > 0 and SA.IsAnimated and SA.IsAnimated() then return SA.frame / SA.fps end
	return RealTime()
end

-- the object drawn its own way (the editor's tints and fullbright, cl_scene.lua / cl_render.lua)
local function drawOwn(d)
	local ro = d.RenderOverride
	if ro then ro(d, STUDIO_RENDER or 1) else d:DrawModel() end
end

-- The eyes and teeth of a character ignore the fading (their shaders draw solid): past the middle
-- of the transition they are left out, or they hung in the air in a face that is gone.
local matNoDraw = CreateMaterial("gmfm_cloak_nodraw", "UnlitGeneric", { ["$no_draw"] = "1" })
local function eyeSlots(d)
	local key = (d:GetModel() or "") .. "|" .. (d:GetMaterial() or "")
	if d.SPCloakEyesKey == key then return d.SPCloakEyes end
	local out = {}
	for i, name in ipairs(d:GetMaterials() or {}) do
		local sub = d:GetSubMaterial(i - 1)
		if sub and sub ~= "" then name = sub end
		local sh = string.lower(Material(name):GetShader() or "")
		if string.find(sh, "eye", 1, true) or string.find(sh, "teeth", 1, true) then out[#out + 1] = i - 1 end
	end
	d.SPCloakEyesKey, d.SPCloakEyes = key, out
	return out
end

local white = Vector(1, 1, 1)
local function drawOne(st, editorView)
	local a = st.a
	if editorView and (C.selected == st.fx or C.selected == st.target or (C.IsMulti and C.IsMulti(st.target))) then
		a = math.min(a, GHOST)
	end
	local burst = 0
	if st.style == "flicker" then
		-- an invisible object shows itself in short bursts, as when the spy is bumped
		local n = vnoise(clock() * 7 + st.fx:EntIndex() * 13.7)
		burst = math.max(n - 0.7, 0) / 0.3
		a = a * (1 - 0.6 * burst)
	end
	local s = 4 * a * (1 - a)                -- the middle of the transition
	if st.style == "flicker" then s = math.max(s, 0.35 * a * burst) end
	local glow = st.style == "glow"
	-- (at 1 nothing is left: the ripple dies out with the object)
	local refract = st.strength * (glow and 0.4 or 1) * (0.012 * (1 - a) + 0.16 * s)
	local vis = (1 - a) ^ 1.3
	local list = st.list
	if refract <= 0.002 and vis <= 0.004 and s <= 0.01 and burst <= 0 then return end

	-- 1: the scene behind the object, seen through it: bent by a moving ripple and tinted
	if refract > 0.002 then
		render.UpdateRefractTexture()
		local k = math.min(0.5 * s + 0.15 * burst, 1)
		matRefract:SetFloat("$refractamount", refract)
		matRefract:SetVector("$refracttint", white + (st.col - white) * k)
		render.MaterialOverride(matRefract)
		for _, d in ipairs(list) do if IsValid(d) then d:DrawModel() end end
		render.MaterialOverride()
	end
	-- 2: the object itself, fading out
	if vis > 0.004 then
		render.SetBlend(vis)
		for _, d in ipairs(list) do
			if IsValid(d) then
				if a > 0.45 then
					for _, idx in ipairs(eyeSlots(d)) do render.MaterialOverrideByIndex(idx, matNoDraw) end
				end
				drawOwn(d)
				render.MaterialOverrideByIndex()
			end
		end
		render.SetBlend(1)
	end
	-- 3: a coloured shimmer on it: a light sheen of the colour while it vanishes (over a dark
	-- background the tint of the ripple alone reads as darker, not as the colour), strong for glow
	local g = glow and 0.35 * s or (0.12 * s + 0.3 * burst)
	if g > 0.004 then
		render.SetColorModulation(st.col.x, st.col.y, st.col.z)
		render.SetBlend(g)
		render.MaterialOverride(matGlow)
		for _, d in ipairs(list) do if IsValid(d) then d:DrawModel() end end
		render.MaterialOverride()
		render.SetBlend(1)
		render.SetColorModulation(1, 1, 1)
	end
end

SPeditor.Hook("PostDrawTranslucentRenderables", "GMFM.Cloak", function(depth, sky)
	if depth or sky then return end
	local R = SPeditor.Render
	if R and R.DepthPassActive and R.DepthPassActive() then return end
	local editorView = C.active and not C.hideUI and not C.exporting and C.vpPass ~= "export" and C.vpPass ~= "secondary"
	for _, st in pairs(active) do
		if st.list and #st.list > 0 then
			local ok, err = pcall(drawOne, st, editorView)
			if not ok then
				render.MaterialOverride()
				render.SetBlend(1)
				render.SetColorModulation(1, 1, 1)
				ErrorNoHalt("[GM:FM] invisibility: " .. tostring(err) .. "\n")
			end
		end
	end
	-- the selected invisibility shows its object: a line from the effect to it
	if editorView and CL.IsCloak(C.selected) then
		local t = CL.Target(C.selected)
		if IsValid(t) then
			local restore = R and R.HelperLighting and R.HelperLighting() or function() end
			local p = SPeditor.LivePos and SPeditor.LivePos(C.selected) or C.selected:GetPos()
			render.DrawLine(p, t:WorldSpaceCenter(), Color(255, 210, 90, 200), false)
			restore()
		end
	end
end)

---------------------------------------------------------------------
-- Editing
---------------------------------------------------------------------
local function setLook(fx, style, col, all)
	C.SendEffectEdit(fx, { src = "cloak", name = style, file = fileOf(col, all) }, true)
end

local function setTarget(fx, uid)
	local before = fx:GetNW2Int("SPeditor_FxOn", 0)
	if before == uid then return end
	C.SendEffectEdit(fx, { on = uid }, true, true)
	local ref = C.Ref(fx)
	C.PushHistory("cloak target",
		function() local e = C.Deref(ref) if e then C.SendEffectEdit(e, { on = before }, true, true) end end,
		function() local e = C.Deref(ref) if e then C.SendEffectEdit(e, { on = uid }, true, true) end end)
end

-- choose the object with a click in the viewport
local pick
function CL.PickTarget(fx)
	if not CL.IsCloak(fx) then return end
	local tool
	tool = {
		click = function()
			C.placeTool = nil
			pick = nil
			if not IsValid(fx) then return end
			local e = C.PickEntity()
			if not IsValid(e) or C.IsAux(e) then
				SPeditor.Notify(L("cloak_pick_bad"), 1)
				return
			end
			setTarget(fx, e:GetNW2Int("SPeditor_UID", 0))
			surface.PlaySound("garrysmod/ui_click.wav")
		end,
	}
	pick = { fx = fx, tool = tool }
	C.placeTool = tool
end

function CL.Picking(fx) return pick ~= nil and C.placeTool == pick.tool and (fx == nil or pick.fx == fx) end

SPeditor.Hook("Think", "GMFM.CloakPick", function()
	if pick and (C.placeTool ~= pick.tool or not C.active or not IsValid(pick.fx)) then
		if C.placeTool == pick.tool then C.placeTool = nil end
		pick = nil
	end
end)
SPeditor.Hook("OnPauseMenuShow", "GMFM.CloakPick", function()
	if pick then
		if C.placeTool == pick.tool then C.placeTool = nil end
		pick = nil
		return false
	end
end)

local HINT_BG, HINT_FG = Color(20, 20, 20, 220), Color(255, 210, 90)
SPeditor.Hook("GMFM_ViewportOverlay", "GMFM.CloakPick", function(view, ix, iy, iw, ih)
	if not CL.Picking() then return end
	local text = L("cloak_pick_hint")
	surface.SetFont("SPeditor.Bold")
	local w = math.min(surface.GetTextSize(text) + 30, iw - 20)
	draw.RoundedBox(4, ix + iw / 2 - w / 2, iy + 10, w, 26, HINT_BG)
	draw.SimpleText(text, "SPeditor.Bold", ix + iw / 2, iy + 23, HINT_FG, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

-- keys of "how invisible" from the playhead: { time in transitions, value, interpolation }
local RUNS = {
	go    = { { 0, 0, "linear" }, { 1, 1, "hold" } },
	back  = { { 0, 1, "linear" }, { 1, 0, "hold" } },
	blink = { { 0, 1, "linear" }, { 0.12, 0.45, "linear" }, { 0.22, 0.85, "linear" }, { 0.34, 0.5, "linear" }, { 0.6, 1, "hold" } },
}
function CL.KeyRun(fx, kind)
	if not CL.IsCloak(fx) or not RUNS[kind] then return end
	if not CL.Target(fx) then SPeditor.Notify(L("cloak_need_target"), 1) return end
	local comp = SPeditor.Component and SPeditor.Component("saeditor")
	local SA = comp and comp.SA
	if not (SA and SA.SendKeyOp and SA.NextOp and SA.PushOpHistory and SA.OP) then return end
	local uid = SA.UID(fx)
	if uid == 0 then return end
	local D = secs()
	local f0 = math.Clamp(math.floor(SA.frame + 0.5), 0, math.max(SA.frames - 1, 0))
	local was = fx:GetFxTime()
	C.FlushQueue()
	local id = SA.NextOp()
	local last = -1
	for _, p in ipairs(RUNS[kind]) do
		local f = math.min(f0 + math.floor(p[1] * D * SA.fps + 0.5), SA.frames)
		if f > last then
			last = f
			C.SendEffectEdit(fx, { time = p[2] }, true, true)
			SA.SendKeyOp(id, SA.OP.SET, uid, f, 0, p[3])
		end
	end
	C.SendEffectEdit(fx, { time = was }, true, true)
	SA.PushOpHistory("sa effect", id)
	if SA.Seek then SA.Seek(SA.frame) end
end

-- a new invisibility on the selected object (Effects window)
CL.lastCol = CL.lastCol or Color(255, 90, 70)
function CL.Spawn(style)
	if not SPeditor.CloakStyles[style] then style = "spy" end
	local t = C.selected
	if not IsValid(t) or C.IsAux(t) then t = nil end
	local pos
	if t then pos = t:WorldSpaceCenter() + Vector(0, 0, t:BoundingRadius() * 0.6 + 8) end
	C.SendEffectSpawn({ src = "cloak", name = style, file = fileOf(CL.lastCol, true), time = 0.6, scale = 1, length = 0,
		on = t and t:GetNW2Int("SPeditor_UID", 0) or nil }, pos)
	if not t then SPeditor.Notify(L("cloak_spawn_pick"), 0) end
end

---------------------------------------------------------------------
-- The presets column of the Animation Set Editor (cl_ui_ase.lua: rebuildPresets)
---------------------------------------------------------------------
function CL.Presets(ent, presetHeader, presetRow)
	presetHeader(L("cloak_amount"))
	for _, p in ipairs({ 0, 25, 50, 75, 100 }) do
		presetRow(string.format(L("cloak_pct"), p), function() C.SendEffectEdit(ent, { time = p / 100 }, true) end)
	end
	presetHeader(L("cloak_keys"))
	presetRow(L("cloak_go"), function() CL.KeyRun(ent, "go") end)
	presetRow(L("cloak_back"), function() CL.KeyRun(ent, "back") end)
	presetRow(L("cloak_blink"), function() CL.KeyRun(ent, "blink") end)
	presetHeader(L("sec_actions"))
	presetRow(L("cloak_preview"), function() CL.Preview(ent) end)
	presetRow(L("cloak_pick"), function() CL.PickTarget(ent) end)
	presetRow(L("eff_replace"), function() C.Select(ent, -1) SPeditor.UI.ToggleEffects() end)
end

---------------------------------------------------------------------
-- The controls in the Animation Set Editor (cl_ui_ase.lua: effectControls)
---------------------------------------------------------------------
function CL.Controls(controls, ent, ctrl)
	local UI = SPeditor.UI
	local COL = UI.PAL
	local function header(text)
		local p = vgui.Create("DPanel", controls)
		p:Dock(TOP)
		p:DockMargin(0, 3, 0, 1)
		p:SetTall(UI.S(16))
		p.Paint = function(_, w, h)
			surface.SetDrawColor(COL.HEADER)
			surface.DrawRect(0, 0, w, h)
			draw.SimpleText(text, "SPeditor.Small", 6, h / 2, COL.DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
	local function look()
		if not IsValid(ent) then return "spy", CL.lastCol, true end
		local col, all = CL.Look(ent)
		return ent:GetFxName(), col, all
	end

	local title = UI.LinkRow(controls, "", COL.ORANGE, nil, function() UI.ToggleEffects() end)
	title.Paint = function(s, w, h)
		surface.SetDrawColor(s:IsHovered() and COL.ROW_A or COL.ROW_B)
		surface.DrawRect(0, 0, w, h)
		draw.SimpleText(L("cloak_title"), "SPeditor.Small", w / 2, h / 2, COL.ORANGE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	title:SetTooltip(L("eff_replace"))

	-- the object
	header(L("cloak_object"))
	local who = vgui.Create("DPanel", controls)
	who:Dock(TOP)
	who:DockMargin(0, 0, 0, 1)
	who:SetTall(UI.S(18))
	who.Paint = function(_, w, h)
		local t = IsValid(ent) and CL.Target(ent)
		surface.SetDrawColor(COL.ROW_B)
		surface.DrawRect(0, 0, w, h)
		local text = t and string.format(L("cloak_target"), C.DisplayName(t)) or L("cloak_target_none")
		draw.SimpleText(text, "SPeditor.Small", w / 2, h / 2, t and COL.TEXT or COL.ORANGE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	UI.LinkRow(controls, L("cloak_pick"), COL.TEXT, function() return CL.Picking(ent) end, function() CL.PickTarget(ent) end)
	UI.ToggleRow(controls, L("cloak_attached"), function() return select(3, look()) end, function(v)
		local style, col = look()
		setLook(ent, style, col, v)
	end)

	-- the style
	header(L("cloak_style"))
	for _, s in ipairs(STYLES) do
		UI.LinkRow(controls, L("cloak_style_" .. s), COL.TEXT, function() return IsValid(ent) and ent:GetFxName() == s end, function()
			local _, col, all = look()
			setLook(ent, s, col, all)
		end)
	end

	-- the colour: swatches, and any colour in a picker
	header(L("cloak_color"))
	local row = vgui.Create("DPanel", controls)
	row:Dock(TOP)
	row:DockMargin(0, 0, 0, 1)
	row:SetTall(UI.S(22))
	row.Paint = function(_, w, h)
		surface.SetDrawColor(COL.ROW_B)
		surface.DrawRect(0, 0, w, h)
	end
	local function pickColor(c)
		local style, _, all = look()
		CL.lastCol = Color(c.r, c.g, c.b)
		setLook(ent, style, c, all)
	end
	for _, sw in ipairs(SWATCHES) do
		local col = Color(sw[2], sw[3], sw[4])
		local b = vgui.Create("DButton", row)
		b:Dock(LEFT)
		b:DockMargin(3, 2, 0, 2)
		b:SetWide(UI.S(22))
		b:SetText("")
		b:SetTooltip(L("cloak_col_" .. sw[1]))
		b.Paint = function(s, w, h)
			local _, cur = look()
			local on = cur.r == col.r and cur.g == col.g and cur.b == col.b
			surface.SetDrawColor(col)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor((on or s:IsHovered()) and COL.ORANGE or COL.BORDER)
			surface.DrawOutlinedRect(0, 0, w, h, on and 2 or 1)
		end
		b.DoClick = function() pickColor(col) end
	end
	local curBox = vgui.Create("DButton", controls)
	curBox:Dock(TOP)
	curBox:DockMargin(0, 0, 0, 1)
	curBox:SetTall(UI.S(18))
	curBox:SetText("")
	curBox.Paint = function(s, w, h)
		local _, cur = look()
		surface.SetDrawColor(s:IsHovered() and COL.ROW_A or COL.ROW_B)
		surface.DrawRect(0, 0, w, h)
		surface.SetFont("SPeditor.Small")
		local tw = surface.GetTextSize(L("cloak_color_other"))
		local x = math.max(math.floor((w - tw - h) / 2), 4)
		surface.SetDrawColor(cur)
		surface.DrawRect(x, 3, h - 6, h - 6)
		surface.SetDrawColor(COL.BORDER)
		surface.DrawOutlinedRect(x, 3, h - 6, h - 6, 1)
		draw.SimpleText(L("cloak_color_other"), "SPeditor.Small", x + h, h / 2, s:IsHovered() and COL.ORANGE or COL.TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	curBox.DoClick = function()
		local _, cur = look()
		UI.OpenColorPopup(L("cloak_color"), cur, pickColor)
	end

	-- how invisible, the ripple, the transition
	header(L("cloak_amount"))
	local amount = ctrl({ label = L("cloak_amount"), min = 0, max = 1, value = IsValid(ent) and math.Clamp(ent:GetFxTime(), 0, 1) or 0,
		default = 0, decimals = 2,
		onChange = function(v, final) C.SendEffectEdit(ent, { time = v }, final) end,
		getter = function() return IsValid(ent) and math.Clamp(ent:GetFxTime(), 0, 1) end })
	amount:SetTooltip(L("cloak_tip_amount"))
	local strength = ctrl({ label = L("cloak_strength"), min = 0, max = 4, value = IsValid(ent) and ent:GetFxScale() or 1,
		default = 1, decimals = 2,
		onChange = function(v, final) C.SendEffectEdit(ent, { scale = v }, final) end,
		getter = function() return IsValid(ent) and ent:GetFxScale() end })
	strength:SetTooltip(L("cloak_tip_strength"))
	local dur = ctrl({ label = L("cloak_secs"), min = 0.05, max = 5, value = secs(), default = 1, decimals = 2,
		onChange = function(v) cvSecs:SetFloat(v) end, getter = secs })
	dur:SetTooltip(L("cloak_tip_secs"))

	header(L("cloak_keys"))
	UI.LinkRow(controls, L("cloak_go"), COL.TEXT, nil, function() CL.KeyRun(ent, "go") end)
	UI.LinkRow(controls, L("cloak_back"), COL.TEXT, nil, function() CL.KeyRun(ent, "back") end)
	UI.LinkRow(controls, L("cloak_blink"), COL.TEXT, nil, function() CL.KeyRun(ent, "blink") end)
	UI.LinkRow(controls, L("cloak_preview"), COL.TEXT, nil, function() CL.Preview(ent) end)

	local help = vgui.Create("DLabel", controls)
	help:Dock(TOP)
	help:DockMargin(6, 4, 6, 4)
	help:SetFont("SPeditor.Small")
	help:SetTextColor(COL.DIM)
	help:SetWrap(true)
	help:SetAutoStretchVertical(true)
	help:SetText(L("cloak_help"))
end
