--[[
(fork) Decals: blood, bullet holes, scorch marks, paint and the other decals of the game, put on
the map and on the objects of the scene with clicks, kept in the scene and keyed on the timeline.
A decal is an effect object of its own kind ("decal", the speditor_effect entity, sh_config.lua):
Effects window → "Decals", then clicks on surfaces in the viewport. What the effect keeps:
  FxName    the material of the decal ("decals/blood3": one variant of the decal, so that it is
            the same every time it is put);
  FxTime    above 0 — the decal is there (keyed: "Appear / Vanish from this frame");
  FxScale   its size;
  FxLength  how far its arrow reaches for a surface (0 — REACH).
The effect stands a little before the surface, its arrow pointing at it: the decal lies where the
arrow meets a surface. Put on an object of the scene (a ragdoll, a prop) the effect is attached to
the bone it lies on (the server, S.SpawnEffect), so the decal goes with the body.

How it is drawn: the engine's own decals (util.DecalEx: lit by the map, laid over the bumps of the
wall, bent with the body), so the viewports, the camera preview and the render show them alike.
The engine cannot take one decal away: a decal on an object goes with all the others of that
object (Entity:RemoveAllDecals) and they are put again; one on the map takes every decal away
(r_cleardecals) and all the decals of the scene are put again. That happens only when a decal
vanishes or changes, not while it stays.

  SPeditor.Decals.Spawn(kind)       clicks in the viewport put decals of this kind
  SPeditor.Decals.Reapply()         put every decal again (after the game lost them)
]]
SPeditor.Decals = SPeditor.Decals or {}
local D = SPeditor.Decals
local C = SPeditor.Client
local L = SPeditor.L

local function addStrings(code, t)
	SPeditor.Lang[code] = SPeditor.Lang[code] or {}
	for k, v in pairs(t) do SPeditor.Lang[code][k] = v end
end
addStrings("en", {
	dec_folder = "Decals",
	dec_hint = "A double click, then clicks on surfaces in the viewport put the decals (Esc — done). On a body or a prop a decal holds to the bone it lies on.",
	dec_name = "Decal",
	dec_k_blood = "Blood", dec_k_yblood = "Yellow blood",
	dec_k_concrete = "Bullet hole: concrete", dec_k_metal = "Bullet hole: metal", dec_k_wood = "Bullet hole: wood",
	dec_k_glass = "Bullet hole: glass", dec_k_tile = "Bullet hole: tile", dec_k_big = "Big bullet hole",
	dec_k_scorch = "Scorch", dec_k_smallscorch = "Small scorch", dec_k_paint_pink = "Paint: pink",
	dec_k_paint_green = "Paint: green", dec_k_paint_blue = "Paint: blue", dec_k_beer = "Beer splash",
	dec_k_antlion = "Antlion splat", dec_k_birdpoop = "Bird droppings", dec_k_cut = "Cut", dec_k_crater = "Crater",
	dec_k_eye = "Eye", dec_k_smile = "Smile", dec_k_nought = "Nought", dec_k_cross = "Cross",
	dec_k_light = "Light", dec_k_dark = "Dark",
	dec_place_hint = "Decal «%s»: click surfaces to put it   (Esc — done)",
	dec_move_hint = "Decal: click where it goes   (Esc — cancel)",
	dec_miss = "Click a surface: a wall, the floor, a body or a prop",
	dec_none = "The game has no such decal",
	dec_title = "Decal: %s",
	dec_variant = "Variant %d of %d",
	dec_next = "Another variant",
	dec_move = "Put it again with a click…",
	dec_reapply = "Put all decals again",
	dec_tip_reapply = "If the game lost the decals (a map cleanup, the console), the decals of the scene are put again",
	dec_on_world = "Lies on the map",
	dec_on_obj = "Lies on: %s",
	dec_on_none = "Lies on nothing: its arrow meets no surface",
	dec_shown = "Shown",
	dec_size = "Size",
	dec_tip_size = "The size of the decal (1 — as the game makes it)",
	dec_keys = "Keys from the playhead",
	dec_appear = "Appear from this frame",
	dec_vanish = "Vanish from this frame",
	dec_help = "A decal lies where the arrow of its effect meets a surface; drag the effect to move it, turn it with the gizmo to turn a decal on the map (one on a body cannot be turned: the game cannot). On a body it holds to the bone and bends with it. It shows in the viewports and on the render.",
})
addStrings("ru", {
	dec_folder = "Декали",
	dec_hint = "Двойной щелчок, затем щелчки по поверхностям во вьюпорте ставят декали (Esc — готово). На теле или предмете декаль держится за кость, на которой лежит.",
	dec_name = "Декаль",
	dec_k_blood = "Кровь", dec_k_yblood = "Жёлтая кровь",
	dec_k_concrete = "Дыра от пули: бетон", dec_k_metal = "Дыра от пули: металл", dec_k_wood = "Дыра от пули: дерево",
	dec_k_glass = "Дыра от пули: стекло", dec_k_tile = "Дыра от пули: плитка", dec_k_big = "Большая дыра от пули",
	dec_k_scorch = "Копоть", dec_k_smallscorch = "Маленькая копоть", dec_k_paint_pink = "Краска: розовая",
	dec_k_paint_green = "Краска: зелёная", dec_k_paint_blue = "Краска: синяя", dec_k_beer = "Брызги пива",
	dec_k_antlion = "Брызги муравьиного льва", dec_k_birdpoop = "Птичий помёт", dec_k_cut = "Порез", dec_k_crater = "Воронка",
	dec_k_eye = "Глаз", dec_k_smile = "Смайлик", dec_k_nought = "Нолик", dec_k_cross = "Крестик",
	dec_k_light = "Светлое пятно", dec_k_dark = "Тёмное пятно",
	dec_place_hint = "Декаль «%s»: щёлкайте по поверхностям   (Esc — готово)",
	dec_move_hint = "Декаль: щёлкните, куда её положить   (Esc — отмена)",
	dec_miss = "Щёлкните по поверхности: стене, полу, телу или предмету",
	dec_none = "В игре нет такой декали",
	dec_title = "Декаль: %s",
	dec_variant = "Вариант %d из %d",
	dec_next = "Другой вариант",
	dec_move = "Положить заново щелчком…",
	dec_reapply = "Положить все декали заново",
	dec_tip_reapply = "Если игра потеряла декали (очистка карты, консоль), декали сцены кладутся снова",
	dec_on_world = "Лежит на карте",
	dec_on_obj = "Лежит на: %s",
	dec_on_none = "Ни на чём не лежит: стрелка не встречает поверхность",
	dec_shown = "Показана",
	dec_size = "Размер",
	dec_tip_size = "Размер декали (1 — как её делает игра)",
	dec_keys = "Ключи от текущего кадра",
	dec_appear = "Появиться с этого кадра",
	dec_vanish = "Исчезнуть с этого кадра",
	dec_help = "Декаль лежит там, где стрелка её эффекта встречает поверхность; чтобы сдвинуть, перетащите эффект; поворот гизмо поворачивает декаль на карте (на теле повернуть нельзя — игра так не умеет). На теле она держится за кость и гнётся вместе с ним. Видна во вьюпортах и на рендере.",
})

local REACH = 24     -- how far the arrow of a decal reaches for a surface when its Length is 0
local GAP = 1        -- a new decal's effect stands this far before the surface (its turn then
                     -- hardly moves the decal: the engine cannot turn a decal on its surface)

-- the decal names of the game (scripts/decals_subrect.txt), as the window lists them. Not
-- Impact.BloodyFlesh: on a model the game draws it as a green splash (its own util.Decal too)
local CATALOG = {
	{ "Blood", "blood" }, { "YellowBlood", "yblood" },
	{ "Impact.Concrete", "concrete" }, { "Impact.Metal", "metal" }, { "Impact.Wood", "wood" },
	{ "Impact.Glass", "glass" }, { "Impact.Tile", "tile" }, { "ExplosiveGunshot", "big" },
	{ "Scorch", "scorch" }, { "SmallScorch", "smallscorch" }, { "Rollermine.Crater", "crater" },
	{ "PaintSplatPink", "paint_pink" }, { "PaintSplatGreen", "paint_green" }, { "PaintSplatBlue", "paint_blue" },
	{ "BeerSplash", "beer" }, { "Antlion.Splat", "antlion" }, { "BirdPoop", "birdpoop" }, { "ManhackCut", "cut" },
	{ "Eye", "eye" }, { "Smile", "smile" }, { "Nought", "nought" }, { "Cross", "cross" }, { "Light", "light" }, { "Dark", "dark" },
}
local idOf = {}
for _, c in ipairs(CATALOG) do idOf[c[1]] = c[2] end

---------------------------------------------------------------------
-- The decals of the game
---------------------------------------------------------------------
local variants = {}     -- [decal name] = { material paths } (the engine gives one of them at random)
local kindOf            -- [material path] = decal name

function D.Variants(key)
	local v = variants[key]
	if v then return v end
	v = {}
	local seen = {}
	for _ = 1, 48 do
		local ok, m = pcall(util.DecalMaterial, key)
		m = ok and isstring(m) and SPeditor.CleanDecalPath(m) or nil
		if m and not seen[m] then
			seen[m] = true
			local mat = Material(m)
			if mat and not mat:IsError() then v[#v + 1] = m end
		end
	end
	table.sort(v)
	variants[key] = v
	return v
end

-- the decal name a material is a variant of (nil — a material of its own)
function D.KindOf(path)
	if not kindOf then
		kindOf = {}
		for _, c in ipairs(CATALOG) do
			for _, m in ipairs(D.Variants(c[1])) do kindOf[m] = kindOf[m] or c[1] end
		end
	end
	return kindOf[path]
end

function D.Title(key)
	local id = idOf[key]
	return id and L("dec_k_" .. id) or tostring(key)
end

function D.List()
	local out = {}
	for _, c in ipairs(CATALOG) do
		if #D.Variants(c[1]) > 0 then out[#out + 1] = { name = c[1], title = D.Title(c[1]) } end
	end
	return out
end

function D.BaseName(fx)
	local key = IsValid(fx) and D.KindOf(fx:GetFxName())
	return key and D.Title(key) or L("dec_name")
end

local function randomVariant(key, not_)
	local v = D.Variants(key)
	if #v == 0 then return nil end
	if #v == 1 then return v[1] end
	local m
	for _ = 1, 8 do
		m = v[math.random(#v)]
		if m ~= not_ then break end
	end
	return m
end

function D.IsDecal(e) return IsValid(e) and e:GetClass() == "speditor_effect" and e:GetFxSource() == "decal" end

---------------------------------------------------------------------
-- Surfaces
---------------------------------------------------------------------
local function solid(e)
	if not IsValid(e) then return true end           -- the world
	if e == LocalPlayer() or C.IsAux(e) then return false end
	if e:GetNW2Bool("SPeditor_Hidden", false) then return false end
	if e:IsWeapon() and e:GetOwner() == LocalPlayer() then return false end
	return true
end

local function surfaceTrace(start, dir, len)
	return util.TraceLine({ start = start, endpos = start + dir * len, mask = MASK_SHOT, filter = solid })
end

-- the bone of an object nearest to a point (-1: the object itself)
local function nearestBone(e, pos)
	local n = e:GetBoneCount() or 0
	if n < 2 then return -1 end
	e:SetupBones()
	local best, bd = -1, math.huge
	for b = 0, n - 1 do
		if not C.IsRagdoll(e) or (C.PhysIndexOfBone and C.PhysIndexOfBone(e, b)) then
			local m = e:GetBoneMatrix(b)
			if m then
				local d = m:GetTranslation():DistToSqr(pos)
				if d < bd then best, bd = b, d end
			end
		end
	end
	return best
end

-- what is under the mouse in the viewport: { pos, normal, ent (an object of the scene or nil) }
local function underMouse()
	local origin, dir = C.MouseRay()
	local tr = surfaceTrace(origin, dir, 32768)
	if not tr.Hit or tr.HitSky then return nil end
	local hit = { pos = tr.HitPos, normal = tr.HitNormal }
	local e = tr.Entity
	if IsValid(e) and C.IsMine(e) and not C.IsAux(e) then hit.ent = e end
	return hit
end

---------------------------------------------------------------------
-- Putting decals with clicks
---------------------------------------------------------------------
local placing        -- { key, tool, fx (moving that decal) }
local autoKeys = {}  -- frames to key new decals at, in the order they were put (SPeditor_ObjectSpawned)
D.lastSize = D.lastSize or 1

local SHOW = { { 0, 0, "hold", -1 }, { 0, 1, "hold" } }
local HIDE = { { 0, 1, "hold", -1 }, { 0, 0, "hold" } }

local function SAof()
	local comp = SPeditor.Component and SPeditor.Component("saeditor")
	return comp and comp.SA
end

-- which way a decal faces, kept in its effect (FxFile): a turn of the effect does not turn the
-- decal — the engine cannot turn a decal on its surface, and a turned arrow would find another
-- surface. On an object the normal is kept in the frame of the bone, so it turns with the body.
local function boneFrame(e, bone)
	local m = bone and bone >= 0 and e:GetBoneMatrix(bone)
	if m then return m:GetAngles() end
	return e:GetAngles()
end

local function facing(n, e, bone)
	if IsValid(e) then
		n = WorldToLocal(n, angle_zero, vector_origin, boneFrame(e, bone))
		return string.format("b %.3f %.3f %.3f", n.x, n.y, n.z)
	end
	return string.format("w %.3f %.3f %.3f", n.x, n.y, n.z)
end

local facingCache = {}
-- the normal of the decal's surface in the world now, or nil (an old decal: its arrow)
local function normalOf(fx)
	local f = fx:GetFxFile()
	if f == "" then return nil end
	local c = facingCache[f]
	if not c then
		local k, x, y, z = string.match(f, "^([wb]) (%S+) (%S+) (%S+)$")
		c = { k = k, n = Vector(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 1) }
		facingCache[f] = c
	end
	if c.k == "b" then
		local par = fx:GetNW2Entity("SPeditor_Parent")
		if not IsValid(par) then return nil end
		return LocalToWorld(c.n, angle_zero, vector_origin, boneFrame(par, fx:GetNW2Int("SPeditor_ParentBone", -1)))
	end
	return c.n
end

local function placeOf(hit)
	return hit.pos + hit.normal * GAP, (-hit.normal):Angle()
end

function D.Place(key, hit)
	local path = randomVariant(key)
	if not path then SPeditor.Notify(L("dec_none"), 1) return end
	local pos, ang = placeOf(hit)
	local fx = { src = "decal", name = path, file = facing(hit.normal), time = 1, scale = D.lastSize, length = 0 }
	if hit.ent then
		fx.stick = hit.ent:GetNW2Int("SPeditor_UID", 0)
		fx.bone = nearestBone(hit.ent, hit.pos)
		fx.file = facing(hit.normal, hit.ent, fx.bone)
	end
	-- in a scene with animation a new decal appears at the playhead, as a new effect plays from
	-- it (gmfm_fx_autoplay, cl_ui_effects.lua)
	local SA = SAof()
	local auto = GetConVar("gmfm_fx_autoplay")
	if SA and SA.IsAnimated and SA.IsAnimated() and not SA.playing and auto and auto:GetBool() then
		autoKeys[#autoKeys + 1] = { untilT = RealTime() + 5 }
	end
	C.SendEffectSpawn(fx, pos, ang)
end

SPeditor.Hook("SPeditor_ObjectSpawned", "GMFM.Decals", function(ent)
	if not D.IsDecal(ent) then return end
	while autoKeys[1] and RealTime() > autoKeys[1].untilT do table.remove(autoKeys, 1) end
	local k = table.remove(autoKeys, 1)
	if not k then return end
	SPeditor.Cloak.KeyRunWith(ent, SHOW, 0)
end)

-- a decal put again with a click: its effect moves there (and to the object there)
function D.MoveTo(fx, hit)
	if not D.IsDecal(fx) then return end
	local pos, ang = placeOf(hit)
	local par = fx:GetNW2Entity("SPeditor_Parent")
	local bone = hit.ent and nearestBone(hit.ent, hit.pos) or -1
	local rebone = hit.ent and (par ~= hit.ent or fx:GetNW2Int("SPeditor_ParentBone", -1) ~= bone)
	if IsValid(par) and (par ~= hit.ent or rebone) then C.SendAttach(fx, nil) end
	C.SendEffectEdit(fx, { src = "decal", name = fx:GetFxName(), file = facing(hit.normal, hit.ent, bone) }, true)
	C.SendTransform(fx, pos, ang)
	if rebone then
		local ref = C.Ref(fx)
		local e = hit.ent
		-- after the move has reached the server: the offset from the bone is taken from there
		timer.Simple(0.15, function()
			local f = C.Deref(ref)
			if IsValid(f) and IsValid(e) then C.SendAttach(f, e, bone) end
		end)
	end
end

function D.StartPlacing(key, fx)
	local tool
	tool = {
		click = function()
			if not placing or placing.tool ~= tool then return end
			local hit = underMouse()
			if not hit then SPeditor.Notify(L("dec_miss"), 1) return end
			if placing.fx then
				local f = placing.fx
				C.placeTool = nil
				placing = nil
				D.MoveTo(f, hit)
			else
				D.Place(placing.key, hit)
			end
			surface.PlaySound("garrysmod/ui_click.wav")
		end,
	}
	placing = { key = key, tool = tool, fx = fx }
	C.placeTool = tool
end

function D.Placing(fx)
	return placing ~= nil and C.placeTool == placing.tool and (fx == nil or placing.fx == fx)
end

function D.Spawn(key)
	if #D.Variants(key) == 0 then SPeditor.Notify(L("dec_none"), 1) return end
	D.StartPlacing(key)
end

SPeditor.Hook("Think", "GMFM.DecalPlace", function()
	if placing and (C.placeTool ~= placing.tool or not C.active or (placing.fx and not IsValid(placing.fx))) then
		if C.placeTool == placing.tool then C.placeTool = nil end
		placing = nil
	end
end)
SPeditor.Hook("OnPauseMenuShow", "GMFM.DecalPlace", function()
	if placing then
		if C.placeTool == placing.tool then C.placeTool = nil end
		placing = nil
		return false
	end
end)

local HINT_BG, HINT_FG = Color(20, 20, 20, 220), Color(255, 210, 90)
SPeditor.Hook("GMFM_ViewportOverlay", "GMFM.DecalPlace", function(view, ix, iy, iw, ih)
	if not D.Placing() then return end
	local text = placing.fx and L("dec_move_hint") or string.format(L("dec_place_hint"), D.Title(placing.key))
	surface.SetFont("SPeditor.Bold")
	local w = math.min(surface.GetTextSize(text) + 30, iw - 20)
	draw.RoundedBox(4, ix + iw / 2 - w / 2, iy + 10, w, 26, HINT_BG)
	draw.SimpleText(text, "SPeditor.Bold", ix + iw / 2, iy + 23, HINT_FG, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

---------------------------------------------------------------------
-- Every frame: the decals that are there, put on the surfaces
---------------------------------------------------------------------
local applied = {}       -- [effect] = { base, place, on = drawn object | "world" | false, retry }
local clearAt            -- the frame r_cleardecals was sent: every decal is put again after it
local WORLD = "world"

local function visible(fx)
	return not fx:GetNW2Bool("SPeditor_Hidden", false) and fx:GetFxTime() > 0.0005
end

-- what a decal is, apart from where it lies
local function baseKey(fx)
	local par = fx:GetNW2Entity("SPeditor_Parent")
	return string.format("%s|%.3f|%.1f|%d|%d", fx:GetFxName(), fx:GetFxScale(), fx:GetFxLength(),
		IsValid(par) and par:EntIndex() or 0, fx:GetNW2Int("SPeditor_ParentBone", -1))
end

-- the surface the decal lies on: where the arrow of its effect meets one; an arrow turned away
-- from its surface still finds it behind the effect (so turning the effect does not throw the
-- decal onto another surface)
local function hitOf(fx)
	local pos, ang = SPeditor.LivePos(fx)
	local n = normalOf(fx)
	local dir = n and -n or ang:Forward()
	local reach = fx:GetFxLength() > 0 and fx:GetFxLength() or REACH
	local tr = surfaceTrace(pos - dir * 0.5, dir, reach + 0.5)
	if not tr.Hit or tr.HitSky or tr.StartSolid then
		local back = surfaceTrace(pos + dir * 0.5, -dir, reach + 0.5)
		if back.Hit and not back.HitSky and not back.StartSolid then return back end
	end
	return tr
end

-- where it lies: the point of the surface (in the world, or from the bone the effect is attached
-- to) — a turn of the effect that leaves that point is no change
local function placeKey(fx)
	local tr = hitOf(fx)
	if not tr.Hit or tr.HitSky then return "none" end
	local pos, nrm = tr.HitPos, tr.HitNormal
	local par = fx:GetNW2Entity("SPeditor_Parent")
	if IsValid(par) then
		local bone = fx:GetNW2Int("SPeditor_ParentBone", -1)
		local m = bone >= 0 and par:GetBoneMatrix(bone)
		local o, a = par:GetPos(), par:GetAngles()
		if m then o, a = m:GetTranslation(), m:GetAngles() end
		pos = WorldToLocal(pos, angle_zero, o, a)
		nrm = WorldToLocal(nrm, angle_zero, vector_origin, a)
	end
	return string.format("%d %d %d %d %d %d", math.Round(pos.x), math.Round(pos.y), math.Round(pos.z),
		math.Round(nrm.x * 4), math.Round(nrm.y * 4), math.Round(nrm.z * 4))
end

-- a decal of the map is a piece of a sheet of decals ("Subrect"); on a model it is drawn with the
-- material it names for models ($modelmaterial), as the game's own decals are
local modelMats = {}
local function onModel(path, mat)
	local m = modelMats[path]
	if m == nil then
		m = false
		local name = mat:GetString("$modelmaterial")
		if (not name or name == "") then
			local kv = mat:GetKeyValues()
			name = kv and kv["$modelmaterial"]
		end
		if isstring(name) and name ~= "" then
			local mm = Material(name)
			if mm and not mm:IsError() then m = mm end
		end
		modelMats[path] = m
	end
	return m or mat
end

-- put one decal: what it lies on (the drawn object, WORLD) or false
local function apply(fx)
	local mat = Material(fx:GetFxName())
	if not mat or mat:IsError() then return false end
	local tr = hitOf(fx)
	if not tr.Hit or tr.HitSky then return false end
	local on, target
	if tr.HitWorld or not IsValid(tr.Entity) then
		on, target = WORLD, game.GetWorld()
	else
		-- worn clothing is drawn by its copy (cl_scene.lua): the decal goes on what is seen
		target = IsValid(tr.Entity.SPWorn) and tr.Entity.SPWorn or tr.Entity
		on = target
	end
	-- a decal of the map is drawn here, every frame (below): the engine cannot turn one
	if on == WORLD then return WORLD end
	local s = math.Clamp(fx:GetFxScale(), 0.05, 20)
	mat = onModel(fx:GetFxName(), mat)
	local ok = pcall(util.DecalEx, mat, target, tr.HitPos, tr.HitNormal, color_white, s, s)
	return ok and on or false
end

---------------------------------------------------------------------
-- The decals of the map, drawn as a picture lying on the surface: the engine's own decals there
-- all face one way (util.DecalEx has no turn), these turn with the effect around the surface's
-- normal, as the gizmo turns it. The picture is the decal's material for models (one picture, not
-- a piece of a sheet), as big as the engine would make the decal.
---------------------------------------------------------------------
local LIFT = 0.25
local quadCache = {}
local function quadMaterial(fx)
	local path = fx:GetFxName()
	local q = quadCache[path]
	if q == nil then
		q = false
		local mat = Material(path)
		if mat and not mat:IsError() then
			local m = onModel(path, mat)
			local sc = m:GetFloat("$decalscale")
			if not sc or sc <= 0 then sc = 1 end
			local w, h = m:Width(), m:Height()
			if not w or w <= 0 then w, h = 64, 64 end
			local shader = string.lower(m:GetShader() or "")
			q = { mat = m, w = w * sc, h = h * sc }
			-- a model's lit material comes out black on a flat picture: its texture is drawn
			-- unlit and tinted by the light of the place instead
			if string.find(shader, "vertexlit", 1, true) then
				local tex = m:GetTexture("$basetexture")
				if tex and not tex:IsError() then
					q.mat = CreateMaterial("gmfm_decalq_" .. util.CRC(path), "UnlitGeneric", {
						["$basetexture"] = tex:GetName(), ["$translucent"] = "1",
						["$vertexcolor"] = "1", ["$vertexalpha"] = "1" })
					q.lit = true
				end
			end
		end
		quadCache[path] = q
	end
	return q or nil
end

local function drawQuad(fx)
	local q = quadMaterial(fx)
	if not q then return end
	local tr = hitOf(fx)
	if not tr.Hit or tr.HitSky then return end
	local n = tr.HitNormal
	local _, ang = SPeditor.LivePos(fx)
	-- the effect's up, laid on the surface: its turn around the arrow turns the picture
	local u = ang:Up()
	u = u - n * u:Dot(n)
	if u:LengthSqr() < 0.01 then
		u = ang:Right()
		u = u - n * u:Dot(n)
	end
	u:Normalize()
	local r = u:Cross(n)
	local s = math.Clamp(fx:GetFxScale(), 0.05, 20)
	local hw, hh = q.w * s / 2, q.h * s / 2
	local c = tr.HitPos + n * LIFT
	local col = color_white
	if q.lit then
		local l = render.ComputeLighting(c, n) + render.ComputeDynamicLighting(c, n)
		col = Color(math.min(l.x * 255, 255), math.min(l.y * 255, 255), math.min(l.z * 255, 255))
	end
	render.SetMaterial(q.mat)
	render.DrawQuad(c + u * hh - r * hw, c + u * hh + r * hw, c - u * hh + r * hw, c - u * hh - r * hw, col)
end

local function clearObject(o)
	if IsValid(o) then o:RemoveAllDecals() end
	for fx, rec in pairs(applied) do
		if rec.on == o then applied[fx] = nil end
	end
end

function D.Reapply()
	RunConsoleCommand("r_cleardecals")
	clearAt = FrameNumber()
	for k in pairs(applied) do applied[k] = nil end
end

-- a cleanup of the map took every decal away: the decals of the scene are put again
SPeditor.Hook("PostCleanupMap", "GMFM.Decals", function()
	clearAt = FrameNumber()
	for k in pairs(applied) do applied[k] = nil end
end)

SPeditor.Hook("Think", "GMFM.Decals", function()
	local Fx = SPeditor.Effects
	if not Fx then return end
	-- after the map was cleared everything is put again, once the command has run
	if clearAt then
		if FrameNumber() < clearAt + 2 then return end
		clearAt = nil
	end
	local SA = SAof()
	local playing = SA and SA.playing
	local want = {}
	for _, fx in ipairs(Fx.All()) do
		if D.IsDecal(fx) and visible(fx) then want[fx] = true end
	end
	-- what went or changed
	local worldGone = false
	local objGone = {}
	for fx, rec in pairs(applied) do
		local gone = not IsValid(fx) or not want[fx]
		if not gone then
			if rec.base ~= baseKey(fx) then gone = true end
			-- where it lies is watched while nothing moves it but the user: a decal on a body
			-- goes with the body by itself, its effect follows that body a little behind
			local par = fx:GetNW2Entity("SPeditor_Parent")
			-- a decal being dragged or turned is put again once it stays still a moment (not
			-- every frame: on the map that takes every decal away and puts them back)
			if not gone and (not IsValid(par) or (C.selected == fx and not playing)) then
				local k = placeKey(fx)
				if k == rec.place then
					rec.moving = nil
				elseif rec.moving ~= k then
					rec.moving, rec.movedAt = k, RealTime()
				elseif RealTime() - rec.movedAt > 0.2 then
					gone = true
				end
			end
			if not gone and rec.on and rec.on ~= WORLD and not IsValid(rec.on) then gone = true end
		end
		if gone then
			if rec.on == WORLD then applied[fx] = nil
			elseif rec.on and IsValid(rec.on) then objGone[rec.on] = true
			else applied[fx] = nil end
		end
	end
	if worldGone then
		D.Reapply()
		return
	end
	for o in pairs(objGone) do clearObject(o) end
	-- what is to be put: in the order the effects were made, the later on top
	local list = {}
	for fx in pairs(want) do
		local rec = applied[fx]
		if not rec or (rec.on == false and RealTime() > rec.retry) then list[#list + 1] = fx end
	end
	if #list == 0 then return end
	table.sort(list, function(a, b) return a:EntIndex() < b:EntIndex() end)
	for _, fx in ipairs(list) do
		local on = apply(fx)
		applied[fx] = { base = baseKey(fx), place = placeKey(fx), on = on, retry = RealTime() + 0.5 }
	end
end)

-- what the decal lies on now (the ASE shows it)
function D.LiesOn(fx)
	local rec = applied[fx]
	if not rec then return nil end
	return rec.on
end

---------------------------------------------------------------------
-- In the editor: the arrow of the selected decal
---------------------------------------------------------------------
SPeditor.Hook("PostDrawOpaqueRenderables", "GMFM.DecalsDraw", function(depth, sky)
	if depth or sky then return end
	local R = SPeditor.Render
	if R and R.DepthPassActive and R.DepthPassActive() then return end
	for fx, rec in pairs(applied) do
		if rec.on == WORLD and IsValid(fx) and visible(fx) then
			local ok, err = pcall(drawQuad, fx)
			if not ok then
				ErrorNoHalt("[GM:FM] decal: " .. tostring(err) .. "\n")
				break
			end
		end
	end
end)

SPeditor.Hook("PostDrawTranslucentRenderables", "GMFM.Decals", function(depth, sky)
	if depth or sky then return end
	if not (C.active and not C.hideUI and not C.exporting and C.vpPass ~= "export" and C.vpPass ~= "secondary") then return end
	local fx = C.selected
	if not D.IsDecal(fx) then return end
	local R = SPeditor.Render
	local restore = R and R.HelperLighting and R.HelperLighting() or function() end
	local pos = SPeditor.LivePos(fx)
	local tr = hitOf(fx)
	render.DrawLine(pos, tr.HitPos, Color(255, 210, 90, 220), false)
	if tr.Hit then
		local r = 3 * math.Clamp(fx:GetFxScale(), 0.2, 6)
		local na = tr.HitNormal:Angle()
		local up, rt = na:Up(), na:Right()
		render.DrawLine(tr.HitPos - up * r, tr.HitPos + up * r, Color(255, 120, 60, 220), false)
		render.DrawLine(tr.HitPos - rt * r, tr.HitPos + rt * r, Color(255, 120, 60, 220), false)
	end
	restore()
end)

---------------------------------------------------------------------
-- Editing
---------------------------------------------------------------------
function D.NextVariant(fx)
	if not D.IsDecal(fx) then return end
	local key = D.KindOf(fx:GetFxName())
	local v = key and D.Variants(key) or {}
	if #v < 2 then return end
	local i = 1
	for j, m in ipairs(v) do if m == fx:GetFxName() then i = j end end
	-- the server takes a new name only with its source (SPeditor.CleanEffect)
	C.SendEffectEdit(fx, { src = "decal", name = v[i % #v + 1], file = fx:GetFxFile() }, true)
end

function D.Replace(ent, item)
	local path = randomVariant(item.name)
	if not path then SPeditor.Notify(L("dec_none"), 1) return end
	C.SendEffectEdit(ent, { src = "decal", name = path, file = ent:GetFxSource() == "decal" and ent:GetFxFile() or "" }, true)
end

function D.KeyRun(fx, run)
	if D.IsDecal(fx) then SPeditor.Cloak.KeyRunWith(fx, run, 0) end
end

local function onName(fx)
	local on = D.LiesOn(fx)
	if on == nil then return "" end
	if on == WORLD then return L("dec_on_world") end
	if on and IsValid(on) then
		local obj = on
		-- the copy of worn clothing: named as the worn object
		for _, e in ipairs(C.Objects()) do if IsValid(e) and e.SPWorn == on then obj = e break end end
		return string.format(L("dec_on_obj"), C.DisplayName(obj))
	end
	return L("dec_on_none")
end

---------------------------------------------------------------------
-- The presets column of the Animation Set Editor
---------------------------------------------------------------------
function D.Presets(ent, presetHeader, presetRow)
	presetHeader(L("dec_name"))
	presetRow(L("dec_next"), function() D.NextVariant(ent) end)
	presetRow(L("dec_move"), function() D.StartPlacing(D.KindOf(ent:GetFxName()), ent) end)
	presetRow(L("dec_reapply"), function() D.Reapply() end)
	presetHeader(L("dec_keys"))
	presetRow(L("dec_appear"), function() D.KeyRun(ent, SHOW) end)
	presetRow(L("dec_vanish"), function() D.KeyRun(ent, HIDE) end)
	presetHeader(L("sec_actions"))
	presetRow(L("eff_replace"), function() C.Select(ent, -1) SPeditor.UI.ToggleEffects() end)
end

---------------------------------------------------------------------
-- The controls in the Animation Set Editor
---------------------------------------------------------------------
function D.Controls(controls, ent, ctrl)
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
	local function kindTitle()
		local key = IsValid(ent) and D.KindOf(ent:GetFxName())
		return key and D.Title(key) or (IsValid(ent) and ent:GetFxName() or "")
	end

	local title = UI.LinkRow(controls, "", COL.ORANGE, nil, function() UI.ToggleEffects() end)
	title.Paint = function(s, w, h)
		surface.SetDrawColor(s:IsHovered() and COL.ROW_A or COL.ROW_B)
		surface.DrawRect(0, 0, w, h)
		draw.SimpleText(string.format(L("dec_title"), kindTitle()), "SPeditor.Small", w / 2, h / 2, COL.ORANGE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	title:SetTooltip(L("eff_replace"))

	-- the decal itself and its variant
	local look = vgui.Create("DPanel", controls)
	look:Dock(TOP)
	look:DockMargin(0, 0, 0, 1)
	look:SetTall(UI.S(64))
	local matCache, matPath
	look.Paint = function(_, w, h)
		surface.SetDrawColor(COL.ROW_B)
		surface.DrawRect(0, 0, w, h)
		if not IsValid(ent) then return end
		local path = ent:GetFxName()
		if path ~= matPath then matPath, matCache = path, Material(path) end
		local s = h - 8
		surface.SetDrawColor(COL.LIST_BG)
		surface.DrawRect(8, 4, s, s)
		if matCache and not matCache:IsError() then
			surface.SetDrawColor(255, 255, 255)
			surface.SetMaterial(matCache)
			surface.DrawTexturedRect(8, 4, s, s)
		end
		surface.SetDrawColor(COL.BORDER)
		surface.DrawOutlinedRect(8, 4, s, s, 1)
		local key = D.KindOf(path)
		local v = key and D.Variants(key) or {}
		local i = 0
		for j, m in ipairs(v) do if m == path then i = j end end
		draw.SimpleText(kindTitle(), "SPeditor.Bold", s + 18, h / 2 - 9, COL.TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(i > 0 and string.format(L("dec_variant"), i, #v) or path, "SPeditor.Small", s + 18, h / 2 + 9, COL.DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	UI.LinkRow(controls, L("dec_next"), COL.TEXT, nil, function() D.NextVariant(ent) end)

	-- where it lies
	local where = vgui.Create("DPanel", controls)
	where:Dock(TOP)
	where:DockMargin(0, 0, 0, 1)
	where:SetTall(UI.S(18))
	where.Paint = function(_, w, h)
		surface.SetDrawColor(COL.ROW_B)
		surface.DrawRect(0, 0, w, h)
		local text = IsValid(ent) and onName(ent) or ""
		local none = IsValid(ent) and D.LiesOn(ent) == false
		draw.SimpleText(text, "SPeditor.Small", w / 2, h / 2, none and COL.ORANGE or COL.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	UI.LinkRow(controls, L("dec_move"), COL.TEXT, function() return D.Placing(ent) end,
		function() D.StartPlacing(D.KindOf(ent:GetFxName()), ent) end)

	header(L("dec_name"))
	UI.ToggleRow(controls, L("dec_shown"), function() return IsValid(ent) and ent:GetFxTime() > 0.0005 end, function(v)
		C.SendEffectEdit(ent, { time = v and 1 or 0 }, true)
	end)
	local size = ctrl({ label = L("dec_size"), min = 0.1, max = 8, value = IsValid(ent) and ent:GetFxScale() or 1,
		default = 1, decimals = 2,
		onChange = function(v, final)
			D.lastSize = v
			C.SendEffectEdit(ent, { scale = v }, final)
		end,
		getter = function() return IsValid(ent) and ent:GetFxScale() end })
	size:SetTooltip(L("dec_tip_size"))

	header(L("dec_keys"))
	UI.LinkRow(controls, L("dec_appear"), COL.TEXT, nil, function() D.KeyRun(ent, SHOW) end)
	UI.LinkRow(controls, L("dec_vanish"), COL.TEXT, nil, function() D.KeyRun(ent, HIDE) end)
	local re = UI.LinkRow(controls, L("dec_reapply"), COL.TEXT, nil, function() D.Reapply() end)
	re:SetTooltip(L("dec_tip_reapply"))

	local help = vgui.Create("DLabel", controls)
	help:Dock(TOP)
	help:DockMargin(6, 4, 6, 4)
	help:SetFont("SPeditor.Small")
	help:SetTextColor(COL.DIM)
	help:SetWrap(true)
	help:SetAutoStretchVertical(true)
	help:SetText(L("dec_help"))
end

SPeditor.Effects.RegisterKind("decal", {
	folder = "dec_folder", hint = "dec_hint", icon = "icon16/paintcan.png",
	List = D.List, Spawn = D.Spawn, Replace = D.Replace, BaseName = D.BaseName, Presets = D.Presets, Controls = D.Controls,
})
