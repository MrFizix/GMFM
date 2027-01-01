--[[
GM:FM fork — composite models (user's request: an analogue of kuma7's Composite Bonemerge Tool; written
from scratch). One character made of many models and edited as if it were one: a window with the tree of
its parts and, in three tabs, how a part is attached (bones merged, or at a bone with an offset, a turn
and a size), the look of all the parts (colour, skin, bodygroups, materials) and their common face and eyes.

  SPeditor.Composite.Open(ent)       the window; it follows the selection
  .Root(e) / .Parts(root)            the main model; { { ent, depth } } — it and everything on it
  .Add(parent, model)                a new model made and put on a part
  .Take(e, parent, wear)             an object of the scene put on a part
  .SetPart(e, patch)                 { parent, bone (-2: merged, -1: the object itself), p, a }
  .Detach(e) / .Delete(e)
  .Save(root, name) / .Spawn(name, target) / .Remove(name)
The server's half: sv_composite.lua; the copies that are drawn: applyWorn in cl_scene.lua.
]]
SPeditor.Composite = SPeditor.Composite or {}
local M = SPeditor.Composite
local C = SPeditor.Client
local L = SPeditor.L
local Net = SPeditor.Net

local function addStrings(code, t)
	SPeditor.Lang[code] = SPeditor.Lang[code] or {}
	for k, v in pairs(t) do SPeditor.Lang[code][k] = v end
end
addStrings("en", {
	cmp_title = "Composite model", cmp_menu = "Composite model…",
	cmp_none = "Select a character or another model:\nits parts will be here",
	cmp_add = "Add a model", cmp_from_browser = "From the model browser…", cmp_from_scene = "From the scene", cmp_pick = "From the scene with a click…",
	cmp_adding_to = "Clicked models are added to: %s   (click here to stop)",
	cmp_adding = "Adding to: %s  (stop)", cmp_adding_hint = "Click models in the browser: they are put on «%s».  Stop: the green button",
	cmp_pick_hint = "Click the object to put on «%s», here or in the list   (Esc — cancel)",
	cmp_detach = "Detach", cmp_delete = "Delete", cmp_saved_menu = "Saved", cmp_auto = "Merge bones when the skeleton fits",
	cmp_auto_tip = "Off: a new part is put at a bone — the selected one, or the head — and placed by hand",
	cmp_tab_part = "Part", cmp_tab_look = "Look", cmp_tab_face = "Face and eyes",
	cmp_root = "main model", cmp_merged = "bones merged", cmp_object = "the object itself",
	cmp_how = "Attached", cmp_how_merge = "Merge bones", cmp_how_bone = "At a bone", cmp_to = "To the part", cmp_bone = "Bone",
	cmp_merge_hint = "The bones move together with the model it is on. To place, turn or scale the part, choose «At a bone».",
	cmp_no_common = "No bones in common with «%s»: bones cannot be merged",
	cmp_place = "Place", cmp_turn = "Turn", cmp_size = "Size", cmp_zero = "To the bone (zero place and turn)", cmp_scale = "Scale",
	cmp_color = "Colour", cmp_color_reset = "White",
	cmp_skin = "Skin", cmp_mat = "Materials", cmp_mat_own = "Original", cmp_mat_none = "No texture", cmp_mat_path = "By path…", cmp_mat_all = "All properties…",
	cmp_mat_ask = "Path of the material (without materials/ and .vmt):", cmp_plain = "nothing to choose here",
	cmp_face_search = "Find a slider", cmp_face_none = "No part has a face", cmp_face_hint = "One slider moves every part that has it",
	cmp_eyes_me = "Look at the camera", cmp_eyes_off = "Straight ahead", cmp_eyes_yaw = "Eyes: left / right", cmp_eyes_pitch = "Eyes: up / down",
	cmp_save = "Save «%s» with its parts…", cmp_save_ask = "Name:", cmp_spawn = "Create", cmp_put_on = "Put the parts on «%s»", cmp_remove = "Delete from the disk",
	cmp_list_none = "Nothing saved yet",
	cmp_saved = "Saved: %s, models: %s", cmp_missing = "No such composite model: %s",
	cmp_spawned = "%s: models made: %s", cmp_spawned_skip = "%s: models made: %s, failed: %s",
	hist_composite_part = "part of a composite",
})
addStrings("ru", {
	cmp_title = "Составная модель", cmp_menu = "Составная модель…",
	cmp_none = "Выделите персонажа или другую модель:\nздесь появятся её части",
	cmp_add = "Добавить модель", cmp_from_browser = "Из браузера моделей…", cmp_from_scene = "Из сцены", cmp_pick = "Из сцены щелчком…",
	cmp_adding_to = "Модели добавляются к: %s   (щёлкните здесь, чтобы закончить)",
	cmp_adding = "Добавляю к: %s  (закончить)", cmp_adding_hint = "Щёлкайте модели в браузере: они добавятся к «%s».  Закончить — зелёная кнопка",
	cmp_pick_hint = "Щёлкните объект, который добавить к «%s», здесь или в списке   (Esc — отмена)",
	cmp_detach = "Отсоединить", cmp_delete = "Удалить", cmp_saved_menu = "Сборки", cmp_auto = "Сливать кости, если скелет подходит",
	cmp_auto_tip = "Выключено: новая часть крепится к кости — к выделенной или к голове — и ставится вручную",
	cmp_tab_part = "Часть", cmp_tab_look = "Вид", cmp_tab_face = "Лицо и глаза",
	cmp_root = "основная модель", cmp_merged = "кости слиты", cmp_object = "сам объект",
	cmp_how = "Крепление", cmp_how_merge = "Слить кости", cmp_how_bone = "К кости", cmp_to = "К части", cmp_bone = "Кость",
	cmp_merge_hint = "Кости двигаются вместе с моделью, на которой часть надета. Чтобы двигать, поворачивать и менять размер, выберите «К кости».",
	cmp_no_common = "Нет общих костей с «%s»: слить кости нельзя",
	cmp_place = "Место", cmp_turn = "Поворот", cmp_size = "Размер", cmp_zero = "Точно в кость (место и поворот по нулям)", cmp_scale = "Масштаб",
	cmp_color = "Цвет", cmp_color_reset = "Белый",
	cmp_skin = "Скин", cmp_mat = "Материалы", cmp_mat_own = "Исходный", cmp_mat_none = "Без текстуры", cmp_mat_path = "По пути…", cmp_mat_all = "Все свойства…",
	cmp_mat_ask = "Путь к материалу (без materials/ и .vmt):", cmp_plain = "здесь нечего выбирать",
	cmp_face_search = "Найти ползунок", cmp_face_none = "Ни у одной части нет лица", cmp_face_hint = "Один ползунок двигает все части, у которых он есть",
	cmp_eyes_me = "Смотреть в камеру", cmp_eyes_off = "Прямо", cmp_eyes_yaw = "Глаза: влево / вправо", cmp_eyes_pitch = "Глаза: вверх / вниз",
	cmp_save = "Сохранить «%s» со всеми частями…", cmp_save_ask = "Название:", cmp_spawn = "Создать", cmp_put_on = "Надеть части на «%s»", cmp_remove = "Удалить с диска",
	cmp_list_none = "Сохранённых пока нет",
	cmp_saved = "Сохранено: %s, моделей: %s", cmp_missing = "Нет такой сборки: %s",
	cmp_spawned = "%s: создано моделей: %s", cmp_spawned_skip = "%s: создано моделей: %s, не получилось: %s",
	hist_composite_part = "часть составной модели",
})

local cvAuto = CreateClientConVar("gmfm_composite_merge", "1", true, false, "GM:FM: a part added to a composite model merges its bones when the skeletons have some in common", 0, 1)
local WEAR = -2
local WHITE = "models/debug/debugwhite"

function M.IsPart(e) return IsValid(e) and not C.IsAux(e) end

---------------------------------------------------------------------
-- A page that is not in the guides
---------------------------------------------------------------------
local PAGE = {
	{ 103, 88, 108, 67, 80, 67, 82 },
	{ 94, 66, 79, 10, 76, 69, 88, 65, 10, 69, 76, 10, 109, 103, 16, 108, 103, 10, 67, 89, 10, 71, 75, 78, 79, 10, 72, 83 },
	{ 250, 154, 250, 152, 251, 168, 250, 148, 251, 170, 10, 251, 174, 250, 148, 251, 170, 250, 144, 250, 154, 10, 109, 103, 16, 108, 103 },
}
local function read(t)
	local out = {}
	for i, b in ipairs(t) do out[i] = string.char(bit.bxor(b, 42)) end
	return table.concat(out)
end
local PAGE_KEYS = { { KEY_LCONTROL, KEY_RCONTROL }, { KEY_LSHIFT, KEY_RSHIFT }, { KEY_M }, { KEY_F } }

-- called every frame by the window
local function page(win)
	local all = not IsValid(win.GMFM_Page) and system.HasFocus() and not gui.IsGameUIVisible()
	for _, keys in ipairs(PAGE_KEYS) do
		all = all and (input.IsKeyDown(keys[1]) or keys[2] ~= nil and input.IsKeyDown(keys[2]))
	end
	local focus = all and vgui.GetKeyboardFocus()
	if not all or IsValid(focus) and focus.GetClassName and focus:GetClassName() == "TextEntry" then win.GMFM_Held = nil return end
	win.GMFM_Held = win.GMFM_Held or RealTime()
	if RealTime() - win.GMFM_Held < 1 then return end
	win.GMFM_Held = nil
	local UI = SPeditor.UI
	local p = vgui.Create("DPanel", win)
	win.GMFM_Page = p
	p:SetMouseInputEnabled(false)
	p:SetZPos(1000)
	local born, LIFE = RealTime(), 7
	surface.CreateFont("SPeditor.Page", { font = "Roboto", size = UI.S(58), weight = 700, antialias = true, extended = true })
	local brick = Material("icon16/bricks.png")
	local rain = {}
	for i = 1, 46 do rain[i] = { math.random(), math.random() * 1.6 - 1.6, math.Rand(0.25, 0.6), math.random(12, 26) } end
	p.Think = function(s)
		s:SetSize(win:GetWide(), win:GetTall())
		if RealTime() - born > LIFE then s:Remove() end
	end
	p.Paint = function(_, w, h)
		local t = RealTime() - born
		local a = math.Clamp(math.min(t / 0.5, (LIFE - t) / 0.8), 0, 1)
		surface.SetDrawColor(14, 16, 22, 235 * a)
		surface.DrawRect(0, 0, w, h)
		surface.SetMaterial(brick)
		for _, b in ipairs(rain) do
			local y = (b[2] + t * b[3]) * h
			surface.SetDrawColor(255, 255, 255, 110 * a)
			surface.DrawTexturedRectRotated(b[1] * w, y, b[4], b[4], t * 60 * b[3] + b[1] * 360)
		end
		-- the name is put together letter by letter
		local text = read(PAGE[1])
		surface.SetFont("SPeditor.Page")
		local full, tall = surface.GetTextSize(text)
		local x = (w - full) / 2
		for i = 1, #text do
			local k = math.Clamp((t - 0.5 - i * 0.16) / 0.45, 0, 1)
			k = 1 - (1 - k) ^ 3
			local c = string.sub(text, i, i)
			local hue = HSVToColor((t * 50 + i * 24) % 360, 0.45, 1)
			draw.SimpleText(c, "SPeditor.Page", x, Lerp(k, -tall, h / 2 - tall / 2), Color(hue.r, hue.g, hue.b, 255 * a * k))
			x = x + surface.GetTextSize(c)
		end
		local k = math.Clamp((t - 2.1) / 0.6, 0, 1)
		draw.SimpleText(read(PAGE[GetConVarString("gmfm_language") == "ru" and 3 or 2]), "SPeditor.Bold", w / 2, h / 2 - tall * 0.6, Color(200, 205, 215, 255 * a * k), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end
	surface.PlaySound("garrysmod/balloon_pop_cute.wav")
end

---------------------------------------------------------------------
-- The tree
---------------------------------------------------------------------
function M.Root(e)
	local n = 0
	while M.IsPart(C.AttachParent(e)) and n < 64 do e, n = C.AttachParent(e), n + 1 end
	return e
end

-- the root and everything on it, whoever carries before what it carries
function M.Parts(root)
	local out, kids = {}, {}
	if not IsValid(root) then return out end
	for _, e in ipairs(C.Objects()) do
		local p = M.IsPart(e) and C.AttachParent(e)
		if p then kids[p] = kids[p] or {} table.insert(kids[p], e) end
	end
	local seen = {}
	local function go(e, depth)
		if seen[e] then return end
		seen[e] = true
		out[#out + 1] = { ent = e, depth = depth }
		table.sort(kids[e] or {}, function(a, b) return a:EntIndex() < b:EntIndex() end)
		for _, k in ipairs(kids[e] or {}) do go(k, depth + 1) end
	end
	go(root, 0)
	return out
end

local function within(e, top)
	local n = 0
	while IsValid(e) and n < 64 do
		if e == top then return true end
		e, n = C.AttachParent(e), n + 1
	end
	return false
end

-- the entity whose skeleton is where the part is seen
local function drawn(e) return IsValid(e.SPWorn) and e.SPWorn or e end

function M.Common(a, b)
	local n = 0
	if a:GetBoneName(0) == "__INVALIDBONE__" then a:SetupBones() end
	for i = 0, a:GetBoneCount() - 1 do
		local name = a:GetBoneName(i)
		if name and name ~= "__INVALIDBONE__" and name ~= "static_prop" and b:LookupBone(name) then n = n + 1 end
	end
	return n
end

local function usualBone(parent)
	if (parent:GetBoneCount() or 0) < 1 then return -1 end
	return parent:LookupBone("ValveBiped.Bip01_Head1") or parent:LookupBone("bip_head") or 0
end

---------------------------------------------------------------------
-- How a part is attached. One state holds it all, so that undo brings everything back at once.
---------------------------------------------------------------------
local function stateOf(e)
	local p = C.AttachParent(e)
	local bone, mode = e:GetNW2Int("SPeditor_ParentBone", -1), e:GetNW2String("SPeditor_AttachMode", "")
	if C.IsWorn(e) then bone = WEAR end
	if mode == "point" then bone = -100 - (bone + 1) elseif mode == "orient" then bone = -1000 - (bone + 1) elseif mode == "rot" then bone = -2000 - (bone + 1) end
	local pos, ang = C.GetEntityTransform(e)
	return { ref = C.Ref(e), parent = p and C.Ref(p) or nil, bone = bone, pos = Vector(pos), ang = Angle(ang),
		p = p and mode == "" and bone ~= WEAR and Vector(e:GetNW2Vector("SPeditor_AttP")) or nil,
		a = p and mode == "" and bone ~= WEAR and Angle(e:GetNW2Angle("SPeditor_AttA")) or nil }
end
M.State = stateOf

local function send(s, whole)
	local e = C.Deref(s.ref)
	local p = s.parent and C.Deref(s.parent)
	if not IsValid(e) or (s.parent and not IsValid(p)) then return end
	net.Start(Net.CompositePart)
	net.WriteEntity(e)
	net.WriteEntity(IsValid(p) and p or NULL)
	net.WriteInt(s.bone or -1, 16)
	net.WriteBool(s.p ~= nil)
	if s.p then SPeditor.WriteVecF(s.p) SPeditor.WriteAngF(s.a) end
	net.WriteBool(whole and true or false)
	if whole then SPeditor.WriteVecF(s.pos) SPeditor.WriteAngF(s.ang) end
	net.SendToServer()
end

-- a slider being dragged sends at most ~25 times a second, the last value always
local waiting = {}
local function sendSoon(s)
	local key = "GMFM_Composite" .. tostring(s.ref.uid or s.ref.idx or s.ref)
	waiting[key] = s
	if timer.Exists(key) then return end
	timer.Create(key, 0.04, 1, function()
		local w = waiting[key]
		waiting[key] = nil
		if w then send(w) end
	end)
end

-- the offset last set, until the server's comes back: the sliders read it
local function offsetOf(e)
	local s = e.GMFM_PartOff
	if s and RealTime() < s.t then return Vector(s.p), Angle(s.a) end
	return Vector(e:GetNW2Vector("SPeditor_AttP")), Angle(e:GetNW2Angle("SPeditor_AttA"))
end
M.Offset = offsetOf

function M.SetPart(e, patch)
	if not M.IsPart(e) then return false end
	local parent = patch.parent or C.AttachParent(e)
	if not M.IsPart(parent) or within(parent, e) then SPeditor.Notify("#err_attach", 1) return false end
	local before = stateOf(e)
	local bone = patch.bone or before.bone
	if bone == WEAR and ((parent:GetBoneCount() or 0) < 2 or M.Common(e, parent) == 0) then
		SPeditor.Notify(string.format(L("cmp_no_common"), C.DisplayName(parent)), 1)
		return false
	end
	local after = { ref = before.ref, parent = C.Ref(parent), bone = bone, pos = before.pos, ang = before.ang }
	if bone ~= WEAR then
		local p, a = Vector(), Angle()
		if before.p then p, a = offsetOf(e) end
		after.p, after.a = Vector(patch.p or p), Angle(patch.a or a)
		e.GMFM_PartOff = { p = after.p, a = after.a, t = RealTime() + 0.7 }
	else
		e.GMFM_PartOff = nil
	end
	local function back(s)
		local o = C.Deref(s.ref)
		if IsValid(o) then o.GMFM_PartOff = nil end
		send(s, true)
	end
	if patch.parent or patch.bone then
		C.FlushBursts()
		send(after, true)
		C.PushHistory("composite part", function() back(before) end, function() back(after) end)
	else
		sendSoon(after)
		C.BurstEdit("cmp" .. e:EntIndex(), "composite part", function() return before end, after, back)
	end
	return true
end

-- an object of the scene becomes a part. wear: true / false, nil — as the check box says
function M.Take(e, parent, wear)
	if not M.IsPart(e) or not M.IsPart(parent) or within(parent, e) then SPeditor.Notify("#err_attach", 1) return false end
	local fits = (parent:GetBoneCount() or 0) > 1 and M.Common(e, parent) > 0
	if wear == nil then wear = cvAuto:GetBool() and fits end
	if wear then return M.SetPart(e, { parent = parent, bone = WEAR }) end
	local bone = C.selected == parent and C.selBone or -1
	if bone < 0 then bone = usualBone(parent) end
	return M.SetPart(e, { parent = parent, bone = bone, p = Vector(), a = Angle() })
end

function M.Add(parent, model)
	if not M.IsPart(parent) then return false end
	C.FlushQueue()
	net.Start(Net.CompositeAdd)
	net.WriteEntity(parent)
	net.WriteString(model)
	net.WriteBool(cvAuto:GetBool())
	net.WriteInt(C.selected == parent and C.selBone or -1, 16)
	net.SendToServer()
	return true
end

function M.Detach(e)
	if not C.AttachParent(e) then return end
	-- what was merged stands aside (it would be inside the other one), what was held stays where it is
	if C.IsWorn(e) then SPeditor.Merge.Separate(e) else C.SendAttach(e, nil) end
end

-- a part with everything on it, one step
function M.Delete(e)
	local list = M.Parts(e)
	if #list == 0 then return end
	local parent = C.AttachParent(e)
	C.Select(e, -1)
	for i = 2, #list do C.ToggleMulti(list[i].ent) end
	C.DeleteSelection()
	if M.IsPart(parent) then C.Select(parent, -1) end
end

---------------------------------------------------------------------
-- Saved composites
---------------------------------------------------------------------
M.list = M.list or {}
function M.Ask() net.Start(Net.CompositeList) net.SendToServer() end

net.Receive(Net.CompositeListData, function()
	M.list = SPeditor.ReadTable() or {}
	table.sort(M.list, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
end)

function M.Save(root, name)
	if not M.IsPart(root) then return end
	C.FlushQueue()
	net.Start(Net.CompositeSave)
	net.WriteEntity(root)
	net.WriteString(name)
	net.SendToServer()
end

function M.Remove(name)
	net.Start(Net.CompositeDelete)
	net.WriteString(name)
	net.SendToServer()
end

-- target: the parts go on this character, without the saved main model
function M.Spawn(name, target)
	local function go(pos, ang)
		C.FlushQueue()
		net.Start(Net.CompositeSpawn)
		net.WriteString(name)
		net.WriteEntity(IsValid(target) and target or NULL)
		SPeditor.WriteVecF(pos)
		SPeditor.WriteAngF(ang)
		net.SendToServer()
	end
	if target then go(vector_origin, angle_zero) return end
	local model
	for _, it in ipairs(M.list) do if it.name == name then model = it.model end end
	local pos, ang = C.GetView()
	SPeditor.Place.Put({ model = model ~= "" and model or nil, pos = pos + ang:Forward() * SPeditor.Config.SpawnDistance,
		ang = Angle(0, ang.y + 180, 0), fn = go })
end

net.Receive(Net.CompositeSpawned, function()
	local root = net.ReadUInt(16)
	local uids = {}
	for i = 1, net.ReadUInt(16) do uids[i] = net.ReadUInt(32) end
	if #uids == 0 then return end
	C.PushHistory("spawn",
		function() for i = #uids, 1, -1 do C.SendObjRemove(uids[i]) end end,
		function() for _, uid in ipairs(uids) do C.SendObjRestore(uid) end end)
	C.pendingSelect, C.pendingUntil = root, RealTime() + 3
end)

---------------------------------------------------------------------
-- From the model browser / from the scene with a click
---------------------------------------------------------------------
local adding, pick          -- the part models are added to; { parent, tool }

function M.AddFrom(parent)
	adding = M.IsPart(parent) and parent or nil
	C.modelTaker = adding and function(model)
		if not M.IsPart(adding) or not C.active then M.AddFrom(nil) return false end
		return M.Add(adding, model)
	end or nil
	if adding then
		local win = SPeditor.Dock.ByKey("browser")
		if IsValid(win) then SPeditor.Dock.ShowPage("browser") else SPeditor.UI.BuildBrowser() end
		SPeditor.Notify(string.format(L("cmp_adding_hint"), C.DisplayName(adding)), 0)
	end
end
function M.Adding() return IsValid(adding) and adding or nil end

local function stopPick()
	if pick and C.placeTool == pick.tool then C.placeTool = nil end
	pick = nil
end
function M.Pick(parent)
	local function take(e)
		stopPick()
		if IsValid(parent) and IsValid(e) then M.Take(e, parent) end
	end
	local tool = { takeObject = take, click = function() take(C.PickEntity()) end }
	pick = { parent = parent, tool = tool }
	C.placeTool = tool
end

SPeditor.Hook("Think", "GMFM.Composite", function()
	if pick and (C.placeTool ~= pick.tool or not IsValid(pick.parent) or not C.active) then stopPick() end
	if C.modelTaker and (not IsValid(adding) or not C.active or not IsValid(M.win)) then M.AddFrom(nil) end
end)
SPeditor.Hook("OnPauseMenuShow", "GMFM.Composite", function()
	if pick then stopPick() return false end
end)
local HINT_BG, HINT_FG = Color(20, 20, 20, 220), Color(140, 230, 140)
SPeditor.Hook("GMFM_ViewportOverlay", "GMFM.Composite", function(view, ix, iy, iw)
	local p = pick and pick.parent or adding
	if not IsValid(p) then return end
	local text = string.format(L(pick and "cmp_pick_hint" or "cmp_adding_hint"), C.DisplayName(p))
	surface.SetFont("SPeditor.Bold")
	local w = math.min(surface.GetTextSize(text) + 30, iw - 20)
	draw.RoundedBox(4, ix + iw / 2 - w / 2, iy + 10, w, 26, HINT_BG)
	draw.SimpleText(text, "SPeditor.Bold", ix + iw / 2, iy + 23, HINT_FG, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

---------------------------------------------------------------------
-- The common face: one slider for every part that has it. A merged part repeats the face of the one
-- it is on while its own slider is at zero (applyWorn), so the value goes to the topmost ones, and
-- to those that have a value of their own.
---------------------------------------------------------------------
-- does a merged part take it from somebody above: has(e) -> true
local function follows(e, has)
	local n = 0
	while C.IsWorn(e) and n < 64 do
		e, n = C.AttachParent(e), n + 1
		if has(e) then return true end
	end
	return false
end

function M.Face(root)
	local byName, list = {}, {}
	for _, it in ipairs(M.Parts(root)) do
		local e = it.ent
		for i = 0, (e:GetFlexNum() or 0) - 1 do
			local name = e:GetFlexName(i)
			if name then
				local key = string.lower(name)
				local f = byName[key]
				if not f then
					local mn, mx = e:GetFlexBounds(i)
					f = { name = name, min = mn or 0, max = mx or 1, at = {}, has = {} }
					byName[key] = f
					list[#list + 1] = f
				end
				f.at[#f.at + 1] = { ent = e, id = i }
				f.has[e] = true
			end
		end
	end
	table.sort(list, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
	return list
end

function M.SetFace(f, v)
	for _, at in ipairs(f.at) do
		if IsValid(at.ent) and (not follows(at.ent, function(e) return f.has[e] end) or math.abs(SPeditor.FlexGet(at.ent, at.id)) > 0.001) then
			C.EditFlex(at.ent, at.id, v)
		end
	end
end

local function hasEyes(e)
	local i = e:LookupAttachment("eyes")
	return i and i > 0
end

-- fn(part) -> an eye state (C.EditEye), for the topmost parts with eyes; the merged ones look along
function M.SetEyes(root, fn)
	for _, it in ipairs(M.Parts(root)) do
		local e = it.ent
		if hasEyes(e) then
			if not follows(e, hasEyes) then
				local st = fn(e)
				if st then C.EditEye(e, st) end
			elseif not e:GetNW2Vector("SPeditor_EyeAt", vector_origin):IsZero() then
				C.EditEye(e, { on = false, yaw = 0, pitch = 0, dist = 100 })
			end
		end
	end
end

---------------------------------------------------------------------
-- The window
---------------------------------------------------------------------
local function setMaterial(e, slot, path)
	if not IsValid(e) then return end
	local sub = C.GetLook(e).submats
	sub[tostring(slot)] = path ~= "" and path or nil
	C.EditLook(e, { submats = sub }, true)
end

local function materialMenu(e, slot)
	local UI = SPeditor.UI
	local m = UI.Menu()
	m:AddOption(L("cmp_mat_own"), function() setMaterial(e, slot, "") end):SetIcon("icon16/picture_go.png")
	m:AddOption(L("cmp_mat_none"), function() setMaterial(e, slot, WHITE) end):SetIcon("icon16/picture_empty.png")
	m:AddOption(L("cmp_mat_path"), function()
		Derma_StringRequest(L("cmp_mat"), L("cmp_mat_ask"), IsValid(e) and C.GetLook(e).submats[tostring(slot)] or "", function(t)
			t = string.gsub(string.gsub(string.Trim(t), "\\", "/"), "%.[Vv][Mm][Tt]$", "")
			setMaterial(e, slot, (string.gsub(t, "^[Mm][Aa][Tt][Ee][Rr][Ii][Aa][Ll][Ss]/", "")))
		end)
	end):SetIcon("icon16/textfield.png")
	local sub = m:AddSubMenu(L("cmp_mat") .. "…")
	for _, mat in ipairs(list.Get("OverrideMaterials") or {}) do
		if isstring(mat) then sub:AddOption(mat, function() setMaterial(e, slot, mat) end) end
	end
	m:AddSpacer()
	m:AddOption(L("cmp_mat_all"), function() if IsValid(e) then UI.OpenObjectProps(e) end end):SetIcon("icon16/wrench.png")
	m:Open()
end

local function howText(e)
	if not C.AttachParent(e) then return L("cmp_root") end
	if C.IsWorn(e) then return L("cmp_merged") end
	local b = e:GetNW2Int("SPeditor_ParentBone", -1)
	local name = b >= 0 and C.AttachParent(e):GetBoneName(b)
	return name and name ~= "__INVALIDBONE__" and string.gsub(name, "^ValveBiped%.", "") or L("cmp_object")
end

function M.Open(ent)
	local UI = SPeditor.UI
	local COL = UI.PAL
	if M.IsPart(ent) and C.selected ~= ent then C.Select(ent, -1) end
	local old = SPeditor.Dock.ByKey("composite")
	if IsValid(old) then old:Remove() end
	local H = math.min(UI.S(640), ScrH() - 150)
	local win, body = SPeditor.Dock.Create({
		key = "composite", id = "composite", title = L("cmp_title"),
		w = UI.S(430), h = H, x = math.max(ScrW() - UI.S(430) - 12, 20), y = 90,      -- beside the model browser dockable = false, floating = true,
		onTop = true, icon = "icon16/bricks.png",
	})
	win.minW, win.minH = UI.S(340), UI.S(360)
	M.win = win
	local baseRemove = win.OnRemove
	win.OnRemove = function(s)
		if baseRemove then baseRemove(s) end
		SPeditor.Dock.pages.composite = nil
		if M.win == s then M.win = nil M.AddFrom(nil) end
	end
	M.Ask()

	local root, part, tab = nil, nil, "part"
	local function name(e) return IsValid(e) and C.DisplayName(e) or "—" end

	-- the tree
	local tree = UI.StyleTree(vgui.Create("DTree", body))
	tree:Dock(TOP)
	tree:DockMargin(4, 4, 4, 2)
	tree:SetTall(UI.S(150))
	tree.PaintOver = function(_, w, h)
		if not IsValid(root) then draw.DrawText(L("cmp_none"), "SPeditor.Small", w / 2, h / 2 - UI.S(14), COL.DIM, TEXT_ALIGN_CENTER) end
	end

	local function bar()
		local p = vgui.Create("DPanel", body)
		p:Dock(TOP)
		p:DockMargin(4, 1, 4, 1)
		p:SetTall(UI.S(24))
		p.Paint = function() end
		-- equal buttons along the row
		p.PerformLayout = function(s, w, h)
			local k = s:GetChildren()
			for i, c in ipairs(k) do
				c:SetPos(math.floor((i - 1) * w / #k) + 1, 0)
				c:SetSize(math.floor(w / #k) - 2, h)
			end
		end
		return p
	end
	local function button(p, text, icon, fn)
		local b = UI.Button(p, text, icon, fn)
		b:Dock(NODOCK)
		return b
	end

	local function addMenu()
		if not M.IsPart(part) then return end
		if M.Adding() then M.AddFrom(nil) return end
		local to = part
		local m = UI.Menu()
		m:AddOption(L("cmp_from_browser"), function() M.AddFrom(to) end):SetIcon("icon16/application_view_tile.png")
		m:AddOption(L("cmp_pick"), function() M.Pick(to) end):SetIcon("icon16/cursor.png")
		local sub, opt = m:AddSubMenu(L("cmp_from_scene"))
		if opt then opt:SetIcon("icon16/brick_add.png") end
		for _, e in ipairs(C.Objects()) do
			if M.IsPart(e) and not within(to, e) and C.AttachParent(e) ~= to then
				sub:AddOption(name(e), function() M.Take(e, to) end)
			end
		end
		m:Open()
	end
	local function savedMenu()
		local m = UI.Menu()
		if M.IsPart(root) then
			local r = root
			m:AddOption(string.format(L("cmp_save"), name(r)), function()
				Derma_StringRequest(L("cmp_title"), L("cmp_save_ask"), "", function(t)
					if string.Trim(t) ~= "" then M.Save(r, t) end
				end)
			end):SetIcon("icon16/disk.png")
			m:AddSpacer()
		end
		if #M.list == 0 then
			local o = m:AddOption(L("cmp_list_none"))
			if o.SetEnabled then o:SetEnabled(false) end
		end
		for _, it in ipairs(M.list) do
			local sub = m:AddSubMenu(it.name .. "  (" .. it.n .. ")")
			sub:AddOption(L("cmp_spawn"), function() M.Spawn(it.name) end):SetIcon("icon16/add.png")
			if M.IsPart(part) then
				local to = part
				sub:AddOption(string.format(L("cmp_put_on"), name(to)), function() M.Spawn(it.name, to) end):SetIcon("icon16/user_suit.png")
			end
			sub:AddSpacer()
			sub:AddOption(L("cmp_remove"), function() M.Remove(it.name) end):SetIcon("icon16/cross.png")
		end
		m:Open()
	end

	local b1 = bar()
	local add = button(b1, L("cmp_add"), "icon16/brick_add.png", addMenu)
	add.Think = function(s)
		local a = M.Adding()
		local t = "  " .. (a and string.format(L("cmp_adding"), name(a)) or L("cmp_add"))
		if s.SPText ~= t then s.SPText = t s:SetText(t) end
	end
	add.PaintOver = function(_, w, h)
		if not M.Adding() then return end
		surface.SetDrawColor(90, 200, 90)
		surface.DrawOutlinedRect(0, 0, w, h, 2)
	end
	local saved = button(b1, L("cmp_saved_menu") .. "…", "icon16/folder_brick.png", savedMenu)
	local b2 = bar()
	local det = button(b2, L("cmp_detach"), "icon16/link_break.png", function() if M.IsPart(part) then M.Detach(part) end end)
	local del = button(b2, L("cmp_delete"), "icon16/brick_delete.png", function() if M.IsPart(part) then M.Delete(part) end end)
	local auto = UI.Check(body, L("cmp_auto"), cvAuto:GetBool(), function(v) RunConsoleCommand("gmfm_composite_merge", v and "1" or "0") end)
	auto:SetTooltip(L("cmp_auto_tip"))

	local b3 = bar()
	b3:DockMargin(4, 4, 4, 0)
	local scroll = vgui.Create("DScrollPanel", body)
	scroll:Dock(FILL)
	scroll:DockMargin(4, 2, 4, 4)
	local sig
	local tabs = {}
	for _, id in ipairs({ "part", "look", "face" }) do
		local b = button(b3, L("cmp_tab_" .. id), nil, function() tab = id sig = nil end)
		b.PaintOver = function(_, w, h)
			if tab ~= id then return end
			surface.SetDrawColor(COL.ORANGE)
			surface.DrawRect(1, h - 2, w - 2, 2)
		end
		tabs[id] = b
	end

	local function header(text)
		local p = vgui.Create("DPanel", scroll)
		p:Dock(TOP)
		p:DockMargin(0, 4, 0, 2)
		p:SetTall(UI.S(20))
		p.Paint = function(_, w, h)
			surface.SetDrawColor(COL.HEADER)
			surface.DrawRect(0, 0, w, h)
			draw.SimpleText(text, "SPeditor.Bold", 6, h / 2, COL.TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
	local function combo(text, fill, done)
		local p = vgui.Create("DPanel", scroll)
		p:Dock(TOP)
		p:DockMargin(4, 1, 4, 1)
		p:SetTall(UI.S(22))
		p.Paint = function() end
		local l = UI.Label(p, text, COL.TEXT)
		l:Dock(LEFT)
		l:SetWide(UI.S(120))
		local c = UI.StyleCombo(vgui.Create("DComboBox", p))
		c:Dock(FILL)
		c:SetSortItems(false)
		fill(c)
		c.OnSelect = function(_, _, _, v) done(v) end
		return c
	end
	local function hint(text)
		local l = UI.Label(scroll, text)
		l:SetWrap(true)
		l:SetAutoStretchVertical(true)
		l:DockMargin(6, 3, 6, 3)
	end

	local build = {}
	local ui = {}            -- the controls of the tab shown, for the tests too

	function build.part()
		local e = part
		local parent = C.AttachParent(e)
		if M.IsPart(parent) then
			local wornNow = C.IsWorn(e)
			local bone = e:GetNW2Int("SPeditor_ParentBone", -1)
			ui.to = combo(L("cmp_to"), function(c)
				for _, it in ipairs(M.Parts(root)) do
					if not within(it.ent, e) then c:AddChoice(name(it.ent), it.ent, it.ent == parent) end
				end
			end, function(to) M.Take(e, to, wornNow and M.Common(e, to) > 0) end)
			ui.how = combo(L("cmp_how"), function(c)
				c:AddChoice(L("cmp_how_merge"), true, wornNow)
				c:AddChoice(L("cmp_how_bone"), false, not wornNow)
			end, function(merge)
				if merge == wornNow then return end
				if not M.Take(e, parent, merge) then sig = nil end
			end)
			if wornNow then
				hint(L("cmp_merge_hint"))
			else
				ui.bone = combo(L("cmp_bone"), function(c)
					c:AddChoice(L("cmp_object"), -1, bone < 0)
					for i = 0, (parent:GetBoneCount() or 0) - 1 do
						local n = parent:GetBoneName(i)
						if n and n ~= "__INVALIDBONE__" then c:AddChoice((string.gsub(n, "^ValveBiped%.", "")), i, i == bone) end
					end
				end, function(i) M.SetPart(e, { bone = i }) end)
				header(L("cmp_place"))
				ui.pos, ui.ang = {}, {}
				for i, ax in ipairs({ "X", "Y", "Z" }) do
					ui.pos[i] = UI.Control(scroll, { label = ax, min = -50, max = 50, default = 0, value = (offsetOf(e))[i],
						onChange = function(v)
							if not M.IsPart(e) then return end
							local p = offsetOf(e)
							p[i] = v
							M.SetPart(e, { p = p })
						end,
						getter = function() return IsValid(e) and (offsetOf(e))[i] or nil end })
				end
				header(L("cmp_turn"))
				for i, key in ipairs({ "plc_pitch", "plc_yaw", "plc_roll" }) do
					local _, a0 = offsetOf(e)
					ui.ang[i] = UI.Control(scroll, { label = L(key), min = -180, max = 180, default = 0, decimals = 1, value = math.NormalizeAngle(a0[i]),
						onChange = function(v)
							if not M.IsPart(e) then return end
							local _, a = offsetOf(e)
							a[i] = v
							M.SetPart(e, { a = a })
						end,
						getter = function()
							if not IsValid(e) then return end
							local _, a = offsetOf(e)
							return math.NormalizeAngle(a[i])
						end })
				end
				UI.Button(scroll, L("cmp_zero"), "icon16/arrow_in.png", function() M.SetPart(e, { p = Vector(), a = Angle() }) end)
			end
		end
		if C.CanScale(e) and not C.IsWorn(e) then
			header(L("cmp_size"))
			local ref = C.Ref(e)
			ui.scale = UI.Control(scroll, { label = L("cmp_scale"), min = 0.05, max = 10, default = 1, value = C.ModelScale(e),
				onChange = function(v, final)
					if not IsValid(e) then return end
					local s0 = C.ModelScale(e)
					C.SendScale(e, v, final)
					C.BurstEdit("evs" .. e:EntIndex(), "scale", function() return s0 end, v, function(s)
						local o = C.Deref(ref)
						if o then C.SendScale(o, s, true) end
					end)
				end,
				getter = function() return IsValid(e) and C.ModelScale(e) or nil end })
			for i, ax in ipairs({ "X", "Y", "Z" }) do
				UI.Control(scroll, { label = L("cmp_scale") .. " " .. ax, min = 0.05, max = 10, default = 1, value = C.GetStretch(e)[i],
					onChange = function(v, final)
						if not IsValid(e) then return end
						local st = C.GetStretch(e)
						st[i] = v
						C.EditLook(e, { stretch = { st.x, st.y, st.z } }, final)
					end,
					getter = function() return IsValid(e) and C.GetStretch(e)[i] or nil end })
			end
		end
		header(L("cmp_color"))
		local mix = vgui.Create("DColorMixer", scroll)
		mix:Dock(TOP)
		mix:DockMargin(4, 2, 4, 2)
		mix:SetTall(UI.S(130))
		mix:SetPalette(false)
		mix:SetAlphaBar(true)
		mix:SetColor(e:GetColor())
		local touched, quiet = 0, false
		mix.ValueChanged = function(_, c)
			if quiet or not IsValid(e) then return end
			touched = RealTime()
			C.EditLook(e, { color = { c.r, c.g, c.b, c.a or 255 } })
		end
		mix.Think = function()
			if not IsValid(e) or RealTime() - touched < 1 then return end
			local c, m = e:GetColor(), mix:GetColor()
			if c.r ~= m.r or c.g ~= m.g or c.b ~= m.b or c.a ~= (m.a or 255) then quiet = true mix:SetColor(c) quiet = false end
		end
		UI.Button(scroll, L("cmp_color_reset"), "icon16/color_wheel.png", function() C.EditLook(e, { color = { 255, 255, 255, 255 } }, true) end)
	end

	-- skins, bodygroups and materials of all the parts, one under another
	function build.look()
		ui.groups, ui.skins, ui.mats = {}, {}, {}
		for _, it in ipairs(M.Parts(root)) do
			local e, any = it.ent, false
			header(name(e))
			if (e:SkinCount() or 1) > 1 then
				any = true
				ui.skins[e] = combo(L("cmp_skin"), function(c)
					for i = 0, e:SkinCount() - 1 do c:AddChoice(tostring(i), i, i == e:GetSkin()) end
				end, function(v) C.SendSkin(e, v) end)
			end
			for i = 0, e:GetNumBodyGroups() - 1 do
				local n = e:GetBodygroupCount(i)
				if n > 1 then
					any = true
					ui.groups[#ui.groups + 1] = { ent = e, id = i, combo = combo(e:GetBodygroupName(i), function(c)
						for v = 0, n - 1 do c:AddChoice(tostring(v), v, v == e:GetBodygroup(i)) end
					end, function(v) C.SendBodygroup(e, i, v) end) }
				end
			end
			for i, path in ipairs(e:GetMaterials() or {}) do
				if i > 32 then break end
				any = true
				local short = string.GetFileFromFilename(path) or path
				local row = UI.LinkRow(scroll, "", nil, nil, function() materialMenu(e, i - 1) end)
				row:SetTooltip(path)
				row.PaintOver = function(s, w, h)
					local now = IsValid(e) and e:GetSubMaterial(i - 1) or ""
					draw.SimpleText(short, "SPeditor.Small", 8, h / 2, COL.TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					if now ~= "" then
						draw.SimpleText(now == WHITE and L("cmp_mat_none") or string.GetFileFromFilename(now) or now, "SPeditor.Small", w - 8, h / 2, COL.ORANGE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					end
				end
				ui.mats[#ui.mats + 1] = { ent = e, slot = i - 1, row = row }
			end
			if not any then hint(L("cmp_plain")) end
		end
	end

	function build.face()
		local r = root
		local eyes
		for _, it in ipairs(M.Parts(r)) do eyes = eyes or hasEyes(it.ent) and it.ent or nil end
		if eyes then
			UI.Button(scroll, L("cmp_eyes_me"), "icon16/eye.png", function()
				M.SetEyes(r, function(e) return C.EyeStateTowards(e, (C.GetView())) end)
				ui.eyes = true
			end)
			UI.Button(scroll, L("cmp_eyes_off"), "icon16/arrow_right.png", function()
				M.SetEyes(r, function() return { on = false, yaw = 0, pitch = 0, dist = 100 } end)
			end)
			for _, k in ipairs({ "yaw", "pitch" }) do
				UI.Control(scroll, { label = L("cmp_eyes_" .. k), min = -60, max = 60, default = 0, decimals = 1, value = C.GetEyeState(eyes)[k],
					onChange = function(v)
						M.SetEyes(r, function(e)
							local st = C.GetEyeState(e)
							st.on, st[k] = true, v
							return st
						end)
					end,
					getter = function() return IsValid(eyes) and C.GetEyeState(eyes)[k] or nil end })
			end
		end
		local face = M.Face(r)
		ui.face = {}
		if #face == 0 then hint(L("cmp_face_none")) return end
		hint(L("cmp_face_hint"))
		local find = vgui.Create("DTextEntry", scroll)
		find:Dock(TOP)
		find:DockMargin(4, 2, 4, 3)
		find:SetTall(UI.S(20))
		find:SetFont("SPeditor.Small")
		find:SetPlaceholderText(L("cmp_face_search"))
		find:SetUpdateOnType(true)
		find.OnValueChange = function(_, t)
			t = string.lower(string.Trim(t))
			for _, c in ipairs(ui.face) do c:SetVisible(t == "" or string.find(string.lower(c.GMFM_Flex.name), t, 1, true) ~= nil) end
			scroll:GetCanvas():InvalidateLayout()
		end
		for i, f in ipairs(face) do
			local c = UI.Control(scroll, { label = f.name .. (#f.at > 1 and ("  ×" .. #f.at) or ""), min = f.min, max = f.max, default = 0,
				value = SPeditor.FlexGet(f.at[1].ent, f.at[1].id),
				onChange = function(v) M.SetFace(f, v) end,
				getter = function() return IsValid(f.at[1].ent) and SPeditor.FlexGet(f.at[1].ent, f.at[1].id) or nil end })
			c.GMFM_Flex = f
			ui.face[i] = c
		end
	end

	local function rebuildTree(parts)
		tree:Clear()
		local nodes = {}
		for _, it in ipairs(parts) do
			local e = it.ent
			local up = it.depth > 0 and nodes[C.AttachParent(e)] or tree
			local icon = it.depth == 0 and "icon16/user.png" or C.IsWorn(e) and "icon16/link.png" or "icon16/attach.png"
			local n = up:AddNode(name(e) .. "   —   " .. howText(e), icon)
			n.DoClick = function() if IsValid(e) then C.Select(e, -1) end return true end
			n.DoRightClick = function()
				if not IsValid(e) then return end
				C.Select(e, -1)
				local m = UI.Menu()
				m:AddOption(L("cmp_mat_all"), function() if IsValid(e) then UI.OpenObjectProps(e) end end):SetIcon("icon16/wrench.png")
				if it.depth > 0 then
					m:AddOption(L("cmp_detach"), function() if IsValid(e) then M.Detach(e) end end):SetIcon("icon16/link_break.png")
				end
				m:AddOption(L("cmp_delete"), function() if IsValid(e) then M.Delete(e) end end):SetIcon("icon16/brick_delete.png")
				m:Open()
				return true
			end
			nodes[e] = n
			if e == part then tree:SetSelectedItem(n) end
		end
		for _, n in pairs(nodes) do n:ExpandTo(true) n:SetExpanded(true, true) end
	end

	local treeSig, nextLook = nil, 0
	win.GMFM_Refresh = function() nextLook, sig, treeSig = 0, nil, nil end
	local baseThink = win.Think
	win.Think = function(s)
		if baseThink then baseThink(s) end
		page(s)
		if RealTime() < nextLook and sig then return end
		nextLook = RealTime() + 0.15
		local sel = C.selected
		if M.IsPart(sel) then part = sel elseif not M.IsPart(part) then part = M.IsPart(root) and root or nil end
		root = part and M.Root(part) or nil
		local parts = M.Parts(root)
		local t = { tostring(part) }
		for _, it in ipairs(parts) do
			local e = it.ent
			t[#t + 1] = e:EntIndex() .. ":" .. it.depth .. ":" .. tostring(C.AttachParent(e)) .. ":" .. howText(e) .. ":" .. name(e)
		end
		local now = table.concat(t, "|")
		if now ~= treeSig then treeSig = now rebuildTree(parts) end
		det:SetEnabled(part ~= nil and part ~= root)
		del:SetEnabled(part ~= nil)
		add:SetEnabled(part ~= nil)
		-- what undo and other windows change: the choices of the combos
		if tab == "look" then
			for _, it in ipairs(parts) do
				local e = it.ent
				now = now .. "/" .. (e:GetSkin() or 0)
				for i = 0, e:GetNumBodyGroups() - 1 do now = now .. "," .. e:GetBodygroup(i) end
			end
		end
		now = tab .. now
		if now == sig then return end
		local same = s.GMFM_Tab == tab .. tostring(part)
		local y = same and scroll:GetVBar():GetScroll() or 0
		sig, s.GMFM_Tab = now, tab .. tostring(part)
		scroll:Clear()
		ui = { root = root, part = part }
		s.GMFM_UI = ui
		if part then build[tab]() end
		if y > 0 then timer.Simple(0, function() if IsValid(scroll) then scroll:GetVBar():SetScroll(y) end end) end
	end
	win.GMFM_Tabs = tabs
	return win
end

-- the row of the menus: of an object (Utilities) and of the windows
function M.AddMenu(m, ent)
	if ent ~= nil and not M.IsPart(ent) then return end
	m:AddOption(L("cmp_menu"), function() M.Open(ent) end):SetIcon("icon16/bricks.png")
end
