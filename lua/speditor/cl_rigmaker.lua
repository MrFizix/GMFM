--[[
GM:FM fork — "Create a rig" (user's request; an object → Utilities). Two cases under one name:

  a model without bones (a prop, a statue): a window with the model and its future bones — laid out by
  its shape, as a person or as a chain, then dragged, added and deleted with the mouse. "Create" makes a
  model with these bones (cl_rigbuild.lua) and puts it in the place of the object (sv_rigmaker.lua);

  a model with a skeleton of its own: its arms, legs, pelvis, spine and tail are found by the shape of the
  skeleton, whatever the bones are called, and get the controls of the character rig (cl_rig.lua).

  SPeditor.RigMaker.Open(ent) / .OpenBones(ent) / .OpenControls(ent) / .Guess(ent) / .AddMenu(menu, ent)
]]
SPeditor.RigMaker = SPeditor.RigMaker or {}
local R = SPeditor.RigMaker
local B = SPeditor.RigBuild
local C = SPeditor.Client
local L = SPeditor.L

local function addStrings(code, t)
	SPeditor.Lang[code] = SPeditor.Lang[code] or {}
	for k, v in pairs(t) do SPeditor.Lang[code][k] = v end
end
addStrings("en", {
	rgm_menu = "Create a rig…", rgm_title = "Rig", rgm_title_bones = "Rig: bones for the model", rgm_title_ctl = "Rig: controls of the skeleton",
	rgm_no_files = "The files of this model cannot be read", rgm_bad_files = "The files of this model are of an unknown kind: bones cannot be added",
	rgm_host = "Only the one who runs the game can create rigs", rgm_need = "Choose a model: a prop, a statue or a character", rgm_changed = "The object was changed or deleted: open the window again",
	rgm_layout = "Lay out the bones", rgm_shape = "By the shape (animal, object)", rgm_human = "Person", rgm_chain = "Chain (snake, rope)", rgm_empty = "One bone, the rest by hand",
	rgm_count = "Bones in the chain", rgm_soft = "Softness of the folds", rgm_mirror = "The other side as in a mirror", rgm_inside = "New bone: in the middle of the body",
	rgm_inside_tip = "A new bone stands in the middle of the arm, leg or body under the cursor, near the bone it grows from. A dragged bone keeps its depth: what was put right in one view stays right in the other",
	rgm_add = "Add a bone to the selected", rgm_add_on = "Click on the model  (stop)", rgm_delete = "Delete the bone", rgm_name = "Name", rgm_ik = "Pulls the limb (IK), as a hand or a foot",
	rgm_ik_tip = "Two bones above it bend when this one is moved", rgm_front = "Front", rgm_side = "Side", rgm_top = "Top",
	rgm_create = "Create the rig", rgm_again = "Update the rig", rgm_busy = "Working… %d%%", rgm_done = "The rig is ready: bones — %d. Select a bone and turn it, or pull the squares of the rig", rgm_back = "Bring the original model back",
	rgm_hint = "Left button: select and drag a bone", rgm_many = "%d bones at most", rgm_bones = "Bones: %d",
	rgm_limbs = "Limbs (pulled by IK)", rgm_limb = "Limb %d", rgm_end = "End", rgm_mid = "Fold", rgm_root = "Beginning", rgm_pelvis = "Pelvis", rgm_rings = "Rings (turned)",
	rgm_find = "Find again", rgm_reset = "Without this rig", rgm_add_limb = "Add a limb", rgm_add_limb_need = "The selected bone has less than two bones above it", rgm_found = "Found: limbs — %d, rings — %d",
	rgm_ctl_hint = "Changes are seen in the viewport at once and kept for every object with this model. Squares pull, diamonds turn the fold, rings turn.",
	rgm_own = "Add own bones…", rgm_title_own = "Rig: own bones for the skeleton", rgm_reach = "Reach of the new bones", rgm_reach_tip = "How much of the model moves with the new bones; it is shown in orange",
	rgm_own_hint = "Choose the bone to grow from (a grey dot), press “Add a bone” and click along the tail, the hair or the cloak", rgm_own_none = "Add at least one bone first", rgm_own_n = "Own bones: %d  ·  of the model: %d",
	rgm_own_done = "Bones added: %d. Turn them as any other bones",
	hist_rig_swap = "rig",
})
addStrings("ru", {
	rgm_menu = "Создать риг…", rgm_title = "Риг", rgm_title_bones = "Риг: кости для модели", rgm_title_ctl = "Риг: управление скелетом",
	rgm_no_files = "Не удалось прочитать файлы этой модели", rgm_bad_files = "Файлы этой модели незнакомого вида: кости добавить нельзя",
	rgm_host = "Создавать риги может только тот, кто запустил игру", rgm_need = "Выберите модель: предмет, статую или персонажа", rgm_changed = "Объект изменили или удалили: откройте окно заново",
	rgm_layout = "Расставить кости", rgm_shape = "По форме (зверь, предмет)", rgm_human = "Человек", rgm_chain = "Цепочка (змея, верёвка)", rgm_empty = "Одна кость, остальные вручную",
	rgm_count = "Костей в цепочке", rgm_soft = "Мягкость сгибов", rgm_mirror = "Другую сторону зеркально", rgm_inside = "Новую кость — в середину тела",
	rgm_inside_tip = "Новая кость встаёт в середину руки, ноги или тела под курсором, рядом с костью, от которой растёт. Когда кость тянут, её глубина не меняется: исправленное в одном виде не портится в другом",
	rgm_add = "Добавить кость к выбранной", rgm_add_on = "Щёлкните по модели  (закончить)", rgm_delete = "Удалить кость", rgm_name = "Имя", rgm_ik = "Тянет конечность (IK), как кисть или стопа",
	rgm_ik_tip = "Две кости над ней сгибаются, когда её двигают", rgm_front = "Спереди", rgm_side = "Сбоку", rgm_top = "Сверху",
	rgm_create = "Создать риг", rgm_again = "Обновить риг", rgm_busy = "Работаю… %d%%", rgm_done = "Риг готов, костей: %d. Выберите кость и поверните её или тяните за квадраты рига", rgm_back = "Вернуть исходную модель",
	rgm_hint = "Левая кнопка: выбрать и тянуть кость", rgm_many = "Не больше %d костей", rgm_bones = "Костей: %d",
	rgm_limbs = "Конечности (тянутся, IK)", rgm_limb = "Конечность %d", rgm_end = "Конец", rgm_mid = "Сгиб", rgm_root = "Начало", rgm_pelvis = "Таз", rgm_rings = "Кольца (поворот)",
	rgm_find = "Найти заново", rgm_reset = "Без этого рига", rgm_add_limb = "Добавить конечность", rgm_add_limb_need = "Над выбранной костью меньше двух костей", rgm_found = "Найдено: конечностей — %d, колец — %d",
	rgm_ctl_hint = "Изменения сразу видны во вьюпорте и запоминаются для всех объектов с этой моделью. Квадраты тянут, ромбы поворачивают сгиб, кольца вращают.",
	rgm_own = "Добавить свои кости…", rgm_title_own = "Риг: свои кости в скелет", rgm_reach = "Охват новых костей", rgm_reach_tip = "Какая часть модели двигается за новыми костями; она показана оранжевым",
	rgm_own_hint = "Выберите кость, от которой растить (серая точка), нажмите «Добавить кость» и щёлкайте вдоль хвоста, волос или плаща", rgm_own_none = "Сначала добавьте хотя бы одну кость", rgm_own_n = "Своих костей: %d  ·  у модели: %d",
	rgm_own_done = "Добавлено костей: %d. Поворачивайте их как обычные кости",
	hist_rig_swap = "риг",
})

local DIR = "speditor/rigmodels"
local function rigName(model) return string.match(string.lower(model or ""), "^models/gmfm_rigs/([%w_]+)%.mdl$") end

-- what a model made here was made of: { model, joints, soft }
function R.Recipe(model)
	local n = rigName(model)
	local t = n and util.JSONToTable(file.Read(DIR .. "/" .. n .. ".json", "DATA") or "")
	return istable(t) and istable(t.joints) and t or nil
end

---------------------------------------------------------------------
-- Another model in the place of an object
---------------------------------------------------------------------
local function send(ref, model)
	local e = C.Deref(ref)
	if not IsValid(e) then return end
	C.FlushQueue()
	net.Start(SPeditor.Net.RigSwap)
	net.WriteEntity(e)
	net.WriteString(model)
	net.SendToServer()
end

function R.Swap(ent, model)
	local ref, was = C.Ref(ent), ent:GetModel()
	send(ref, model)
	C.PushHistory("rig swap", function() send(ref, was) end, function() send(ref, model) end)
end

---------------------------------------------------------------------
-- Work that takes longer than a frame
---------------------------------------------------------------------
-- fn(step) runs a little every frame; done(ok, results…)
-- quiet: no progress on the panel; a newer quiet work takes the place of the one before
function R.Run(panel, fn, done, quiet)
	local t0 = SysTime()
	local co = coroutine.create(function()
		return fn(function(p)
			if p and not quiet then panel.GMFM_Busy = p end
			if SysTime() - t0 > 0.012 then coroutine.yield() end
		end)
	end)
	if not quiet then panel.GMFM_Busy = 0 end
	local id = "GMFM.RigWork" .. (quiet and "Quiet" or "") .. tostring(panel)
	hook.Add("Think", id, function()
		if not IsValid(panel) then hook.Remove("Think", id) return end
		t0 = SysTime()
		local r = { coroutine.resume(co) }
		if coroutine.status(co) ~= "dead" then return end
		hook.Remove("Think", id)
		if not quiet then panel.GMFM_Busy = nil end
		if not r[1] then ErrorNoHalt("[GM:FM] rig: " .. tostring(r[2]) .. "\n") end
		done(unpack(r, 1, table.maxn(r)))
	end)
end

local function mirrored(name)
	local n, k = string.gsub(name, "_L_", "_\1_")
	if k > 0 then return (string.gsub(n, "\1", "R")) end
	n, k = string.gsub(name, "_R_", "_L_")
	return k > 0 and n or nil
end

-- the limbs that IK pulls: an end with two bones above it
local function chains(joints)
	local limbs, n = {}, 0
	for _, j in ipairs(joints) do
		local m = j.ik and j.parent and joints[j.parent]
		local r = m and m.parent and joints[m.parent]
		if r then limbs[j.name] = { mid = m.name, root = r.name } n = n + 1 end
	end
	return limbs, n
end

-- joints -> a model; done(path) or done(nil)
function R.Make(panel, src, V, joints, soft, done, reach)
	local name = string.gsub(string.lower(string.StripExtension(string.GetFileFromFilename(src.path))), "[^%w_]", "")
	name = string.sub(name, 1, 28) .. "_" .. os.date("%y%m%d%H%M%S")
	while file.Exists(DIR .. "/" .. name .. ".dat", "DATA") do name = name .. "b" end
	R.Run(panel, function(step)
		if src.old then return B.Extend(src, joints, B.Paint(src, B.Reach(src, V, joints, reach, soft, step), joints, step), name) end
		local w = B.Paint(src, B.Weights(src, V, joints, soft, step), joints, step)
		return B.Build(src, joints, w, name)
	end, function(ok, path, dat)
		if not ok or not path then done(nil) return end
		local mounted = game.MountGMA("data/" .. dat)
		if not mounted or not file.Exists(path, "GAME") then done(nil) return end
		local plain = {}
		local Rig = SPeditor.Rig
		if src.old then
			local fresh, plus = {}, {}
			for i = src.old + 1, #joints do
				local j = joints[i]
				plus[#plus + 1] = j.name
				plain[#plain + 1] = { name = j.name, parent = joints[j.parent].name, ik = j.ik, area = B.AreaText(j), only = j.only, pos = { j.pos.x, j.pos.y, j.pos.z }, tip = j.tip and { j.tip.x, j.tip.y, j.tip.z } or nil }
			end
			file.Write(DIR .. "/" .. name .. ".json", util.TableToJSON({ model = src.path, base = src.old, soft = soft, reach = reach, joints = plain }, true))
			-- the rig of the model itself goes on with the new bones beside it
			local was = Rig.Custom(src.path)
			for e, c in pairs(was) do if e ~= "*" and e ~= "+" then fresh[e] = c end end
			for e, c in pairs(chains(joints)) do fresh[e] = c end
			Rig.SetMade(path, fresh, was["*"] and table.Copy(was["*"]) or nil, plus)
			done(path)
			return
		end
		for i, j in ipairs(joints) do
			plain[i] = { name = j.name, parent = j.parent, ik = j.ik, area = B.AreaText(j), only = j.only, pos = { j.pos.x, j.pos.y, j.pos.z }, tip = j.tip and { j.tip.x, j.tip.y, j.tip.z } or nil }
		end
		file.Write(DIR .. "/" .. name .. ".json", util.TableToJSON({ model = src.path, soft = soft, joints = plain }, true))
		local limbs = chains(joints)
		local used, fk = {}, {}
		for e, c in pairs(limbs) do used[e], used[c.mid], used[c.root] = true, true, true end
		for i, j in ipairs(joints) do if i > 1 and not used[j.name] then fk[#fk + 1] = j.name end end
		SPeditor.Rig.SetMade(path, limbs, { pelvis = joints[1].name, fk = fk })
		done(path)
	end)
end

---------------------------------------------------------------------
-- The window of the bones
---------------------------------------------------------------------
local matReach = CreateMaterial("gmfm_rig_reach", "UnlitGeneric", { ["$basetexture"] = "color/white", ["$vertexcolor"] = 1, ["$vertexalpha"] = 1, ["$translucent"] = 1, ["$nocull"] = 1, ["$ignorez"] = 1 })
local COL_OLD = Color(165, 172, 184)
local COL_LINE, COL_DOT, COL_SEL, COL_IK = Color(120, 200, 255), Color(255, 255, 255), Color(255, 210, 50), Color(255, 140, 50)

function R.OpenBones(ent)
	local UI = SPeditor.UI
	local COL = UI.PAL
	local recipe = R.Recipe(ent:GetModel())
	local path = recipe and recipe.model or ent:GetModel()
	local src, err = B.Load(path)
	if not src then SPeditor.Notify(L(err), 1) return end
	local many = src.old          -- a model with a skeleton: its bones stay, own ones are added
	local ref = C.Ref(ent)

	local old = SPeditor.Dock.ByKey("rigmaker")
	if IsValid(old) then old:Remove() end
	local W, H = math.min(UI.S(940), ScrW() - 40), math.min(UI.S(640), ScrH() - 120)
	local win, body = SPeditor.Dock.Create({ key = "rigmaker", id = "rigmaker", title = L(many and "rgm_title_own" or "rgm_title_bones"), w = W, h = H,
		x = math.floor((ScrW() - W) / 2), y = math.floor((ScrH() - H) / 2), dockable = false, floating = true, onTop = true, icon = "icon16/group_gear.png" })
	win.minW, win.minH = UI.S(620), UI.S(440)
	R.win = win

	local joints, sel, mirror, V = {}, nil, nil, nil
	local adding = false
	local M = { src = src }
	win.GMFM_Rig = M

	local left = vgui.Create("DPanel", body)
	left:Dock(LEFT)
	left:SetWide(UI.S(270))
	left:DockMargin(4, 4, 2, 4)
	left.Paint = function() end
	local head = vgui.Create("DPanel", body)
	head:Dock(TOP)
	head:DockMargin(2, 4, 4, 0)
	head.Paint = function() end
	local view = vgui.Create("DPanel", body)
	view:Dock(FILL)
	view:DockMargin(2, 4, 4, 4)
	M.view = view

	---------------------------------------------------------------- the model and the bones
	local csm = ClientsideModel(src.path, RENDERGROUP_OTHER)
	if IsValid(csm) then
		csm:SetNoDraw(true)
		csm:SetPos(vector_origin)
		csm:SetAngles(angle_zero)
		csm:SetSkin(ent:GetSkin() or 0)
		for i = 0, ent:GetNumBodyGroups() - 1 do csm:SetBodygroup(i, ent:GetBodygroup(i)) end
	end
	local baseRemove = win.OnRemove
	win.OnRemove = function(s)
		if baseRemove then baseRemove(s) end
		SPeditor.Dock.pages.rigmaker = nil
		if IsValid(csm) then csm:Remove() end
		if M.reachMesh then M.reachMesh:Destroy() M.reachMesh = nil end
		if M.paint then M.paint.Remove() end
		if R.win == s then R.win = nil end
	end
	local mid, size = (src.mins + src.maxs) / 2, math.max((src.maxs - src.mins):Length(), 1)
	local binds = many and B.OldJoints(src)
	-- a character plays looking along X, its vertices often stand turned: where their front is
	local yaw = 0
	if many and IsValid(csm) then
		csm:SetupBones()
		local m = csm:GetBoneMatrix(0)
		if m and binds[1].bind then
			local f = (m * binds[1].bind:GetInverseTR()):GetInverseTR():GetAngles():Forward()
			if math.abs(f.z) < 0.7 then yaw = math.Round(math.deg(math.atan2(f.y, f.x)) / 90) * 90 end
		end
	end
	if many and IsValid(csm) then
		-- as the vertices of the file stand: no animation, or the bones would be put beside the body
		csm.RenderOverride = function(s)
			s:SetupBones()
			for i, j in ipairs(binds) do
				if j.bind and s:BoneHasFlag(i - 1, BONE_USED_BY_ANYTHING) then s:SetBoneMatrix(i - 1, j.bind) end
			end
			s:DrawModel()
		end
	end
	-- the camera, the floor and the ball of axes are in cl_rigview.lua
	local N = R.View(view, mid, size, src.mins.z, yaw)
	local eye, toScreen, ray = N.eye, N.Screen, N.Ray
	M.toScreen, M.eye, M.nav = toScreen, eye, N
	local paint          -- the brush

	view.Paint = function(s, w, h)
		N.Back(w, h)
		N.Begin()
		N.Grid()
		if IsValid(csm) and not (paint.on and paint.Draw3D()) then
			render.SuppressEngineLighting(true)
			render.SetLightingOrigin(mid)
			render.ResetModelLighting(0.45, 0.45, 0.48)
			render.SetModelLighting(BOX_TOP, 0.9, 0.9, 0.9)
			render.SetModelLighting(BOX_FRONT, 0.8, 0.8, 0.8)
			render.SetModelLighting(BOX_LEFT, 0.6, 0.6, 0.65)
			render.SetBlend(0.75)
			csm:DrawModel()
			render.SetBlend(1)
			render.SuppressEngineLighting(false)
			if M.reachMesh then
				render.SetMaterial(matReach)
				M.reachMesh:Draw()
			end
		end
		cam.End3D()
		draw.NoTexture()
		for i, j in ipairs(joints) do
			local x, y = toScreen(j.pos)
			local function bone(to, col)
				if j.old and to.old then col = i == sel and COL_SEL or COL_OLD end
				to = to.pos or to
				local tx, ty = toScreen(to)
				local dx, dy = tx - x, ty - y
				local d = math.sqrt(dx * dx + dy * dy)
				if d < 2 then return end
				-- a bone as Blender draws it: thick at the joint, sharp at the end
				local r = math.Clamp(d * 0.09, 2, 9)
				local nx, ny = -dy / d * r, dx / d * r
				local ax, ay = x + dx * 0.15, y + dy * 0.15
				surface.SetDrawColor(col.r, col.g, col.b, 90)
				surface.DrawPoly({ { x = x, y = y }, { x = ax - nx, y = ay - ny }, { x = tx, y = ty } })
				surface.DrawPoly({ { x = x, y = y }, { x = tx, y = ty }, { x = ax + nx, y = ay + ny } })
				surface.SetDrawColor(col.r, col.g, col.b, 230)
				surface.DrawLine(x, y, ax - nx, ay - ny) surface.DrawLine(ax - nx, ay - ny, tx, ty)
				surface.DrawLine(x, y, ax + nx, ay + ny) surface.DrawLine(ax + nx, ay + ny, tx, ty)
			end
			for _, k in ipairs(joints) do if k.parent == i then bone(k, i == sel and COL_SEL or COL_LINE) end end
			if j.tip then bone(j.tip, i == sel and COL_SEL or COL_LINE) end
		end
		for i, j in ipairs(joints) do
			local x, y = toScreen(j.pos)
			local r = UI.S(i == sel and 5 or j.old and 2.5 or 4)
			draw.RoundedBox(r, x - r, y - r, r * 2, r * 2, color_black)
			draw.RoundedBox(r - 1, x - r + 1, y - r + 1, r * 2 - 2, r * 2 - 2, i == sel and COL_SEL or j.ik and COL_IK or j.old and COL_OLD or COL_DOT)
			if i == sel or s.hover == i then draw.SimpleTextOutlined(string.gsub(j.name, "^ValveBiped%.Bip01_", ""), "SPeditor.Small", x + r + 4, y, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, color_black) end
		end
		if paint.on then paint.Draw2D(w, h) end
		N.Draw()
		if many and not paint.on then draw.SimpleText(L("rgm_own_hint"), "SPeditor.Small", w / 2, h - UI.S(42), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
		draw.SimpleText(L(paint.on and "rgp_hint" or "rgm_hint"), "SPeditor.Small", w / 2, h - UI.S(26), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(L("rgv_hint"), "SPeditor.Small", w / 2, h - UI.S(10), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		if s.GMFM_Busy then
			surface.SetDrawColor(0, 0, 0, 170)
			surface.DrawRect(0, 0, w, h)
			draw.SimpleText(string.format(L("rgm_busy"), math.Round(s.GMFM_Busy * 100)), "SPeditor.Bold", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		surface.SetDrawColor(COL.BORDER)
		surface.DrawOutlinedRect(0, 0, w, h)
	end

	local refresh
	local function jointAt(x, y)
		local best, bd
		for i, j in ipairs(joints) do
			local a, b = toScreen(j.pos)
			local d = math.sqrt((a - x) ^ 2 + (b - y) ^ 2)
			-- an added bone is taken before those of the model; while adding, a click by a model's bone adds
			if j.old then d = d + 3 end
			if d < UI.S(10) and (not bd or d < bd) and not (j.old and adding) then best, bd = i, d end
		end
		return best
	end
	local inside = true
	-- dragged: only across the view, the depth stays — else what was put right from the front went wrong
	-- from the side and back again (user's bug)
	local function across(x, y, p)
		local o, d = ray(x, y)
		local f = eye.ang:Forward()
		return o + d * ((p - o):Dot(f) / d:Dot(f))
	end
	-- a new one: in the middle of the body under the cursor, near its parent
	local function place(x, y)
		local near = sel and joints[sel] and joints[sel].pos
		local o, d = ray(x, y)
		local p = inside and V and B.Through(V, o, d, near)
		return p or near and across(x, y, near) or nil
	end
	local function twin(j)
		local n = mirror and M.mirrorOn and mirrored(j.name)
		if not n then return nil end
		for _, k in ipairs(joints) do if k.name == n then return k end end
	end
	local function reflect(p) return p - mirror.n * ((p - mirror.at):Dot(mirror.n) * 2) end
	local function move(i, p)
		local j = joints[i]
		if j.tip then j.tip = j.tip + (p - j.pos) end
		j.pos = p
		local t = twin(j)
		if t then
			t.pos = reflect(p)
			t.tip = j.tip and reflect(j.tip) or nil
		end
	end
	local function addJoint(p)
		if many and not sel then
			-- nothing chosen: from the bone of the model that is nearest
			local bd
			for i, j in ipairs(joints) do
				for _, s in ipairs(j.old and B.Segments(joints, i) or {}) do
					local d = (util.DistanceToLine(s[1], s[1] == s[2] and s[1] + Vector(0, 0, 0.001) or s[2], p))
					if not bd or d < bd - 0.01 then sel, bd = i, d end
				end
			end
		end
		if #joints - (many or 0) >= B.MAX_BONES or #joints >= 127 then SPeditor.Notify(string.format(L("rgm_many"), B.MAX_BONES), 1) return end
		local n, name = #joints + 1 - (many or 0), nil
		repeat
			name, n = (many and "own" or "bone") .. n, n + 1
			local free = true
			for _, j in ipairs(joints) do if string.lower(j.name) == name then free = false end end
		until free
		joints[#joints + 1] = { name = name, parent = sel, pos = p }
		-- what was the end now goes on
		if sel then joints[sel].tip = nil end
		sel = #joints
		refresh()
	end
	view.OnMousePressed = function(s, code)
		if s.GMFM_Busy then return end
		local x, y = s:CursorPos()
		local nav = N.Press(x, y, code)
		if nav == true then return end
		if nav then
			s.drag = { kind = nav }
		elseif code == MOUSE_LEFT and paint.on then
			if R.Ctrl() then
				local i = jointAt(x, y)
				if i then sel = i refresh() end
				return
			end
			if paint.Press(x, y) then s.drag = { kind = "paint" } end
		elseif code == MOUSE_LEFT then
			local i = jointAt(x, y)
			if adding and not i then
				local p = place(x, y)
				if p then addJoint(p) end
				return
			end
			sel = i
			refresh()
			if i and not joints[i].old then s.drag = { kind = "joint", i = i } end
		end
		if s.drag then
			s.drag.x, s.drag.y = x, y
			s:MouseCapture(true)
		end
	end
	view.OnCursorMoved = function(s, x, y)
		local d = s.drag
		if not d then s.hover = jointAt(x, y) return end
		local dx, dy = x - d.x, y - d.y
		if d.kind == "paint" then
			paint.Move(x, y)
			return
		end
		local nav = N.Drag(d, dx, dy)
		if nav == false then return end
		if nav then
			-- the view was turned
		elseif joints[d.i] then
			if not d.moved and math.abs(dx) + math.abs(dy) < 3 then return end
			d.moved = true
			move(d.i, across(x, y, joints[d.i].pos))
		end
		d.x, d.y = x, y
	end
	view.OnMouseReleased = function(s)
		local d = s.drag
		s.drag = nil
		if d and d.kind == "paint" then paint.Release() else N.Release(d) end
		if d and d.kind == "joint" and d.moved and M.ShowReach then M.ShowReach() end
		s:MouseCapture(false)
	end
	view.OnMouseWheeled = function(_, d)
		if paint.on and R.Ctrl() then paint.Resize(d) if M.SizeSlider then M.SizeSlider:SetValue(paint.size) end return true end
		N.Zoom(d > 0 and 0.88 or 1.14)
		return true
	end
	view.Think = function()
		N.Think(sel and joints[sel] and joints[sel].pos)
		paint.Think()
	end
	-- what the bones hold by themselves (M.auto) is counted for the brush too
	paint = R.Painter(view, N, src, { joints = function() return joints end, sel = function() return sel end, auto = function() return M.auto end,
		twin = function(j) return twin(j) end, reflect = function(p) return reflect(p) end, along = function(d) return d - mirror.n * (d:Dot(mirror.n) * 2) end, changed = function() M.painted = true end })
	M.paint = paint

	---------------------------------------------------------------- the left side
	local function cap(text)
		local l = UI.Label(left, text, COL.TEXT)
		l:SetFont("SPeditor.Bold")
		l:DockMargin(4, 6, 4, 2)
		return l
	end
	local kind, count = "shape", 8
	local soft = recipe and recipe.soft or 0.5
	local reach = recipe and tonumber(recipe.reach) or 1
	local function volume(step)
		if not V then V = B.Volume(src, step) M.V = V end
		return V
	end
	local function layout(id)
		if view.GMFM_Busy then return end
		kind = id or kind
		R.Run(view, function(step)
			volume(step)
			if kind == "human" then return B.AutoHuman(src, V, step) end
			if kind == "chain" then return B.AutoChain(src, V, count, step) end
			if kind == "empty" then return { { name = "root", pos = V.pos(V.snap(mid)) } } end
			return B.AutoShape(src, V, step)
		end, function(ok, list, mir)
			if not ok or not list then return end
			joints, mirror, sel, adding = list, mir, nil, false
			M.joints = joints
			refresh()
		end)
	end
	M.Layout = layout
	-- the part of the model that goes with the new bones
	function M.ShowReach()
		-- other bones: what was counted for them is of no use
		local mark = #joints
		if M.mark ~= mark then M.mark, M.auto = mark, nil end
		if not many and not paint.on then M.auto = nil return end
		timer.Create("GMFM.RigReach", 0.15, 1, function()
			if not IsValid(win) then return end
			R.Run(view, function(step)
				if many and #joints <= many then return {}, {} end
				volume(step)
				local auto
				if many then auto = B.Reach(src, V, joints, reach, soft, step) else auto = B.Weights(src, V, joints, soft, step) end
				return auto, many and B.Paint(src, auto, joints, step) or auto
			end, function(ok, auto, take)
				if not ok or not IsValid(win) or M.mark ~= #joints then return end
				M.auto, M.take = auto, take
				paint.Dirty()
				if not many then return end
				if M.reachMesh then M.reachMesh:Destroy() M.reachMesh = nil end
				local list = {}
				for _, t in ipairs(src.tris) do
					local a, b, c = take[t[1]], take[t[2]], take[t[3]]
					if (a or b or c) and #list < 60000 then
						for k = 1, 3 do
							local v = t[k]
							list[#list + 1] = { pos = Vector(src.X[v], src.Y[v], src.Z[v]), color = Color(255, 140, 30, (take[v] and take[v][1] or 0) * 130), u = 0, v = 0 }
						end
					end
				end
				if #list > 0 then
					M.reachMesh = Mesh(matReach)
					M.reachMesh:BuildFromTriangles(list)
				end
			end, true)
		end)
	end
	local lay = cap(L("rgm_layout"))
	local pick = UI.StyleCombo(vgui.Create("DComboBox", left))
	pick:Dock(TOP)
	pick:DockMargin(4, 0, 4, 2)
	pick:SetTall(UI.S(22))
	pick:SetSortItems(false)
	local num
	for _, id in ipairs({ "shape", "human", "chain", "empty" }) do pick:AddChoice(L("rgm_" .. id), id, id == kind) end
	pick.OnSelect = function(_, _, _, id)
		num:SetVisible(id == "chain")
		left:InvalidateLayout()
		layout(id)
	end
	num = UI.Slider(left, L("rgm_count"), 2, 30, 0, count, function(v)
		v = math.Round(v)
		if v == count then return end
		count = v
		timer.Create("GMFM.RigChain", 0.3, 1, function() if IsValid(win) and kind == "chain" then layout() end end)
	end)
	num:SetVisible(false)
	lay:SetVisible(not many)
	pick:SetVisible(not many)

	local total = cap("")
	local tree = UI.StyleTree(vgui.Create("DTree", left))
	tree:Dock(FILL)
	tree:DockMargin(4, 0, 4, 4)
	local foot = vgui.Create("DPanel", left)
	foot:Dock(BOTTOM)
	foot.Paint = function() end
	foot.PerformLayout = function(s) s:SizeToChildren(false, true) end
	local nameRow = vgui.Create("DPanel", foot)
	nameRow:Dock(TOP)
	nameRow:DockMargin(4, 1, 4, 1)
	nameRow:SetTall(UI.S(22))
	nameRow.Paint = function() end
	local nl = UI.Label(nameRow, L("rgm_name"), COL.TEXT)
	nl:Dock(LEFT)
	nl:SetWide(UI.S(40))
	local nameBox = vgui.Create("DTextEntry", nameRow)
	nameBox:Dock(FILL)
	nameBox:SetFont("SPeditor.Small")
	nameBox.OnEnter = function(s)
		local j = sel and joints[sel]
		local t = string.sub((string.gsub(s:GetValue(), "[^%w_%.%-]", "")), 1, 48)
		local free = t ~= ""
		for _, k in ipairs(joints) do if k ~= j and string.lower(k.name) == string.lower(t) then free = false end end
		if j and free and not j.old then j.name = t end
		refresh()
	end
	local quiet = false
	local ikBox = UI.Check(foot, L("rgm_ik"), false, function(v)
		local j = sel and joints[sel]
		if quiet or not j or j.old then return end
		j.ik = v or nil
		local t = twin(j)
		if t then t.ik = j.ik end
	end)
	ikBox:SetTooltip(L("rgm_ik_tip"))
	local addB = UI.Button(foot, L("rgm_add"), "icon16/add.png", function() adding = not adding end)
	addB.Think = function(s)
		local t = "  " .. L(adding and "rgm_add_on" or "rgm_add")
		if s.SPText ~= t then s.SPText = t s:SetText(t) end
	end
	addB.PaintOver = function(_, w, h)
		if not adding then return end
		surface.SetDrawColor(90, 200, 90)
		surface.DrawOutlinedRect(0, 0, w, h, 2)
	end
	local function delete(i)
		local j = joints[i]
		if not j or j.old or #joints < 2 then return end
		-- its children go to the one above; the first bone leaves its place to the first child
		local up, heir = j.parent, nil
		for k, o in ipairs(joints) do
			if o.parent == i then
				if up then o.parent = up elseif not heir then heir = k o.parent = nil else o.parent = heir end
			end
		end
		if not up and not heir then return end
		table.remove(joints, i)
		for _, o in ipairs(joints) do if o.parent and o.parent > i then o.parent = o.parent - 1 end end
		sel = up
		refresh()
	end
	M.Delete, M.Add = delete, function(p, parent) sel = parent or sel addJoint(p) end
	local delB = UI.Button(foot, L("rgm_delete"), "icon16/delete.png", function()
		if not sel then return end
		local t = twin(joints[sel])
		delete(sel)
		for i, j in ipairs(joints) do if j == t then delete(i) break end end
	end)
	local mir = UI.Check(foot, L("rgm_mirror"), true, function(v) M.mirrorOn = v end)
	M.mirrorOn = true
	local ins = UI.Check(foot, L("rgm_inside"), true, function(v) inside = v end)
	ins:SetTooltip(L("rgm_inside_tip"))
	local so = UI.Slider(foot, L("rgm_soft"), 0, 1, 2, soft, function(v) soft = v M.ShowReach() end)
	if many then
		local rs = UI.Slider(foot, L("rgm_reach"), 0.3, 5, 2, reach, function(v) reach = v M.ShowReach() end)
		rs:SetTooltip(L("rgm_reach_tip"))
		M.SetReach = function(v) reach = v M.ShowReach() end
	end
	local backB = UI.Button(foot, L("rgm_back"), "icon16/arrow_undo.png", function()
		local e = C.Deref(ref)
		if IsValid(e) and rigName(e:GetModel()) then R.Swap(e, src.path) win:Remove() end
	end)
	backB:SetVisible(recipe ~= nil)
	local make = UI.Button(foot, L(recipe and "rgm_again" or "rgm_create"), "icon16/tick.png", function() M.Create() end, 30)
	function M.Create(done)
		if view.GMFM_Busy or #joints == 0 then return end
		if not IsValid(C.Deref(ref)) then SPeditor.Notify(L("rgm_changed"), 1) return end
		if many and #joints <= many then SPeditor.Notify(L("rgm_own_none"), 1) return end
		-- a parent goes before its children
		local out, at = {}, {}
		local function put(i)
			out[#out + 1] = joints[i]
			at[i] = #out
			for k, j in ipairs(joints) do if j.parent == i then put(k) end end
		end
		if many then
			-- the bones of the model keep their numbers, the added ones stand after them as they were made
			for i in ipairs(joints) do at[i] = i end
		else
			for i, j in ipairs(joints) do if not j.parent then put(i) end end
		end
		local list = {}
		for i, j in ipairs(joints) do
			list[at[i]] = { name = j.name, parent = j.parent and at[j.parent], pos = Vector(j.pos), tip = j.tip and Vector(j.tip) or nil, ik = j.ik, old = j.old, bind = j.bind, area = j.area, only = j.only }
		end
		R.Run(view, function(step) return volume(step) end, function()
			R.Make(view, src, V, list, soft, function(model)
				local e = C.Deref(ref)
				if not model or not IsValid(e) then SPeditor.Notify(L(model and "rgm_changed" or "rgm_bad_files"), 1) return end
				R.Swap(e, model)
				C.SetRig(true)
				SPeditor.Notify(string.format(L(many and "rgm_own_done" or "rgm_done"), #list - (many or 0)), 2)
				if IsValid(win) then win:Remove() end
				if done then done(model) end
			end, reach)
		end)
	end

	function refresh()
		total:SetText(many and string.format(L("rgm_own_n"), #joints - many, many) or string.format(L("rgm_bones"), #joints))
		M.ShowReach()
		-- a long skeleton: only the way to what was added and to the chosen bone is open
		local open = {}
		for i, j in ipairs(joints) do
			if not j.old or i == sel then
				local b = i
				while b and not open[b] do open[b] = true b = joints[b].parent end
			end
		end
		tree:Clear()
		local nodes = {}
		local function put(i, up)
			local j = joints[i]
			local n = up:AddNode((string.gsub(j.name, "^ValveBiped%.Bip01_", "")), j.ik and "icon16/link.png" or j.old and "icon16/bullet_black.png" or "icon16/bullet_white.png")
			n.DoClick = function() sel = i refresh() return true end
			nodes[i] = n
			for k, o in ipairs(joints) do if o.parent == i then put(k, n) end end
			n:SetExpanded(not many or open[i] == true or not j.parent, true)
			if i == sel then tree:SetSelectedItem(n) end
		end
		for i, j in ipairs(joints) do if not j.parent then put(i, tree) end end
		local j = sel and joints[sel]
		nameBox:SetText(j and j.name or "")
		nameBox:SetEnabled(j ~= nil and not j.old)
		quiet = true
		ikBox:SetValue(j and j.ik and 1 or 0)
		quiet = false
		ikBox:SetEnabled(j ~= nil and j.parent ~= nil and joints[j.parent].parent ~= nil
			and not j.old and not joints[j.parent].old and not joints[joints[j.parent].parent].old)
		delB:SetEnabled(j ~= nil and not j.old and #joints > 1)
		mir:SetVisible(mirror ~= nil)
		foot:InvalidateLayout()
	end

	-- the top: bones or brush, the views, and what the brush has
	local function row(tall)
		local r = vgui.Create("DPanel", head)
		r:Dock(TOP)
		r:DockMargin(0, 0, 0, 2)
		r:SetTall(UI.S(tall or 24))
		r.Paint = function() end
		return r
	end
	local function lit(b, on)
		b.PaintOver = function(_, w, h)
			if not on() then return end
			surface.SetDrawColor(COL.ACCENT or Color(90, 150, 255))
			surface.DrawOutlinedRect(0, 0, w, h, 2)
		end
		return b
	end
	local function cell(r, w, b, tip)
		b:Dock(LEFT)
		b:DockMargin(0, 0, 3, 0)
		b:SetWide(UI.S(w))
		if tip then b:SetTooltip(L(tip)) end
		return b
	end
	local r1, r2, r3 = row(), row(), row()
	local function setPaint(on)
		if view.GMFM_Busy then return end
		adding = false
		-- the brush needs a bone: the last one added
		if on and not (sel and joints[sel] and not joints[sel].old) then
			sel = not joints[#joints].old and #joints or sel
		end
		paint.SetOn(on)
		for _, r in ipairs({ r2, r3 }) do r:SetVisible(on) end
		head:SetTall(UI.S(on and 80 or 26))
		body:InvalidateLayout()
		refresh()
	end
	M.SetPaint = setPaint
	lit(cell(r1, 90, UI.Button(r1, L("rgp_bones"), "icon16/vector.png", function() setPaint(false) end)), function() return not paint.on end)
	lit(cell(r1, 150, UI.Button(r1, L("rgp_paint"), "icon16/paintbrush.png", function() setPaint(true) end)), function() return paint.on end)
	local gap = vgui.Create("DPanel", r1)
	gap.Paint = function() end
	cell(r1, 12, gap)
	for _, v in ipairs({ { "rgm_front", "front" }, { "rgm_side", "side" }, { "rgm_top", "top" } }) do
		cell(r1, 66, UI.Button(r1, L(v[1]), nil, function() eye.off = Vector() N.Snap(N.VIEWS[v[2]]) end))
	end
	lit(cell(r2, 90, UI.Button(r2, L("rgp_add"), "icon16/add.png", function() paint.erase = false end)), function() return not paint.erase end)
	lit(cell(r2, 90, UI.Button(r2, L("rgp_erase"), "icon16/delete.png", function() paint.erase = true end)), function() return paint.erase end)
	M.SizeSlider = cell(r2, 190, UI.Slider(r2, L("rgp_size"), 5, 150, 0, paint.size, function(v) paint.size = math.Clamp(v, 5, 150) end))
	cell(r2, 190, UI.Slider(r2, L("rgp_power"), 0.05, 1, 2, paint.power, function(v) paint.power = math.Clamp(v, 0.05, 1) end))
	cell(r3, 130, UI.Button(r3, L("rgp_undo"), "icon16/arrow_undo.png", function() paint.Undo() end))
	cell(r3, 140, UI.Button(r3, L("rgp_clear"), "icon16/page_white.png", function() paint.Clear() end), "rgp_clear_tip")
	cell(r3, 130, UI.Button(r3, L("rgp_auto"), "icon16/wand.png", function() paint.Auto() end), "rgp_auto_tip")
	cell(r3, 110, UI.Check(r3, L("rgp_through"), false, function(v) paint.through = v end), "rgp_through_tip")
	r2:SetVisible(false)
	r3:SetVisible(false)
	head:SetTall(UI.S(26))

	if many then
		joints = binds
		local num2 = {}
		for i, j in ipairs(joints) do num2[j.name] = i end
		for _, j in ipairs(recipe and recipe.base and recipe.joints or {}) do
			joints[#joints + 1] = { name = j.name, parent = num2[j.parent] or 1, ik = j.ik or nil, area = B.AreaRead(j.area, src.n), only = j.only or nil, pos = Vector(j.pos[1], j.pos[2], j.pos[3]), tip = j.tip and Vector(j.tip[1], j.tip[2], j.tip[3]) or nil }
			num2[j.name] = #joints
		end
		M.joints = joints
		R.Run(view, function(step) return volume(step) end, function() refresh() end)
		refresh()
	elseif recipe then
		for i, j in ipairs(recipe.joints) do
			joints[i] = { name = j.name, parent = tonumber(j.parent), ik = j.ik or nil, area = B.AreaRead(j.area, src.n), only = j.only or nil, pos = Vector(j.pos[1], j.pos[2], j.pos[3]), tip = j.tip and Vector(j.tip[1], j.tip[2], j.tip[3]) or nil }
		end
		M.joints = joints
		R.Run(view, function(step) return volume(step) end, function() end)
		refresh()
	else
		layout("shape")
	end
	return win
end

---------------------------------------------------------------------
-- The controls of a skeleton the model has
---------------------------------------------------------------------
local HELPERS = { "twist", "helper", "attach", "weapon", "jiggle", "ik_", "_ik", "ikhand", "ikfoot", "bicep", "ulna", "wrist_roll", "trapezius", "latt", "pectoral", "shoulder_helper" }

-- the shape of the skeleton, not the names: what ends in small bones (fingers, toes) is a hand or a
-- foot, and a limb goes from it up to where the big bones part
function R.Guess(ent)
	ent:SetupBones()
	local phys = C.IsRagdoll(ent)
	local pos, up, kids, list = {}, {}, {}, {}
	local function use(b)
		local n = ent:GetBoneName(b)
		if not n or n == "__INVALIDBONE__" then return false end
		if phys then return C.PhysIndexOfBone(ent, b) ~= nil end
		n = string.lower(n)
		for _, h in ipairs(HELPERS) do if string.find(n, h, 1, true) then return false end end
		return true
	end
	local mn, mx = Vector(1e9, 1e9, 1e9), Vector(-1e9, -1e9, -1e9)
	for b = 0, ent:GetBoneCount() - 1 do
		if use(b) then
			local p = C.GetBoneWorld(ent, b)
			if p then
				pos[b], kids[b] = p, {}
				list[#list + 1] = b
				for _, a in ipairs({ "x", "y", "z" }) do mn[a], mx[a] = math.min(mn[a], p[a]), math.max(mx[a], p[a]) end
			end
		end
	end
	local name = function(b) return ent:GetBoneName(b) end
	if #list < 2 then return {}, { fk = {} } end
	for _, b in ipairs(list) do
		local p, g = ent:GetBoneParent(b), 0
		while p and p >= 0 and not pos[p] and g < 256 do p, g = ent:GetBoneParent(p), g + 1 end
		if p and p >= 0 and pos[p] then up[b] = p table.insert(kids[p], b) end
	end
	local size = (mx - mn):Length()
	local reach = {}
	local function far(b, from)
		local d = pos[b]:Distance(from)
		for _, k in ipairs(kids[b]) do d = math.max(d, far(k, from)) end
		return d
	end
	for _, b in ipairs(list) do reach[b] = far(b, pos[b]) end
	local small = size * 0.13
	local function big(b) return reach[b] >= small or (up[b] and pos[b]:Distance(pos[up[b]]) >= small * 0.5) end
	local function bigKids(b)
		local n = 0
		for _, k in ipairs(kids[b]) do if big(k) then n = n + 1 end end
		return n
	end
	local limbs, fk, used = {}, {}, {}
	local pelvis, most
	for _, b in ipairs(list) do
		-- a hand, a foot: small below, big above
		if reach[b] < small and up[b] and reach[up[b]] >= small and big(b) then
			local ups, p = {}, up[b]
			while p and bigKids(p) < 2 and #ups < 24 do ups[#ups + 1] = p p = up[p] end
			local m, r, s
			for i = 1, #ups - 1 do
				for j = i + 1, #ups do
					local v = math.min(pos[b]:Distance(pos[ups[i]]), pos[ups[i]]:Distance(pos[ups[j]]))
					if not s or v > s * 1.08 then m, r, s = ups[i], ups[j], v end
				end
			end
			if m and s > small * 0.5 and #ups < 5 then
				limbs[name(b)] = { mid = name(m), root = name(r) }
				used[b], used[m], used[r] = true, true, true
				if p then most = most or {} most[p] = (most[p] or 0) + 1 end
			end
		end
	end
	-- the lowest place where limbs begin is the pelvis
	for p in pairs(most or {}) do
		if not pelvis or pos[p].z < pos[pelvis].z then pelvis = p end
	end
	pelvis = pelvis or list[1]
	for _, b in ipairs(list) do
		-- turned: what carries something big, and the ends that are no limbs (a head, a tail)
		if not used[b] and b ~= pelvis and (bigKids(b) > 0 or big(b)) then fk[#fk + 1] = name(b) end
	end
	return limbs, { pelvis = name(pelvis), fk = fk }
end

function R.OpenControls(ent)
	local UI = SPeditor.UI
	local COL = UI.PAL
	local model = string.lower(ent:GetModel() or "")
	local Rig = SPeditor.Rig
	ent:SetupBones()
	local old = SPeditor.Dock.ByKey("rigmaker")
	if IsValid(old) then old:Remove() end
	local W, H = UI.S(400), math.min(UI.S(640), ScrH() - 150)
	local win, body = SPeditor.Dock.Create({ key = "rigmaker", id = "rigmaker", title = L("rgm_title_ctl"), w = W, h = H,
		x = ScrW() - W - 12, y = 90, dockable = false, floating = true, onTop = true, icon = "icon16/group_gear.png" })
	win.minW, win.minH = UI.S(320), UI.S(320)
	R.win = win
	local baseRemove = win.OnRemove
	win.OnRemove = function(s)
		if baseRemove then baseRemove(s) end
		SPeditor.Dock.pages.rigmaker = nil
		if R.win == s then R.win = nil end
	end
	C.SetRig(true)
	if C.selected ~= ent then C.Select(ent, -1) end

	local limbs, extra = {}, { fk = {} }          -- limbs = { { e, mid, root } }
	local M = {}
	win.GMFM_Rig = M
	local function names() return L("rgm_title") .. ": " .. string.GetFileFromFilename(model) end
	UI.Label(body, names(), COL.TEXT):DockMargin(8, 6, 8, 0)
	local hint = UI.Label(body, L("rgm_ctl_hint"))
	hint:SetWrap(true)
	hint:SetAutoStretchVertical(true)
	hint:DockMargin(8, 3, 8, 4)
	local scroll = vgui.Create("DScrollPanel", body)

	local function save()
		local t = {}
		for _, l in ipairs(limbs) do if l.e and l.mid and l.root then t[l.e] = { mid = l.mid, root = l.root } end end
		Rig.SetMade(model, t, extra)
	end
	local function short(n) return (string.gsub(n or "—", "^ValveBiped%.Bip01_", "")) end
	local function bones(p, text, cur, fn)
		local r = vgui.Create("DPanel", p)
		r:Dock(TOP)
		r:DockMargin(4, 1, 4, 1)
		r:SetTall(UI.S(21))
		r.Paint = function() end
		local l = UI.Label(r, text, COL.TEXT)
		l:Dock(LEFT)
		l:SetWide(UI.S(80))
		local c = UI.StyleCombo(vgui.Create("DComboBox", r))
		c:Dock(FILL)
		c:SetSortItems(false)
		for b = 0, (IsValid(ent) and ent:GetBoneCount() or 0) - 1 do
			local n = ent:GetBoneName(b)
			if n and n ~= "__INVALIDBONE__" then c:AddChoice(short(n), n, n == cur) end
		end
		c.OnSelect = function(_, _, _, n) fn(n) save() end
	end
	local function header(text)
		local l = UI.Label(scroll, text, COL.TEXT)
		l:SetFont("SPeditor.Bold")
		l:DockMargin(4, 6, 4, 2)
	end
	local function build()
		scroll:Clear()
		M.limbs, M.extra = limbs, extra
		header(L("rgm_limbs"))
		for i, l in ipairs(limbs) do
			local p = vgui.Create("DPanel", scroll)
			p:Dock(TOP)
			p:DockMargin(2, 1, 2, 4)
			p:SetTall(UI.S(22) + UI.S(23) * 3 + 4)
			p.Paint = function(_, w, h) surface.SetDrawColor(COL.ROW_B) surface.DrawRect(0, 0, w, h) end
			local t = UI.Button(p, string.format(L("rgm_limb"), i) .. "   ✕", nil, function()
				table.remove(limbs, i)
				save()
				timer.Simple(0, function() if IsValid(win) then build() end end)
			end)
			t:SetTooltip(L("delete"))
			bones(p, L("rgm_end"), l.e, function(n) l.e = n end)
			bones(p, L("rgm_mid"), l.mid, function(n) l.mid = n end)
			bones(p, L("rgm_root"), l.root, function(n) l.root = n end)
		end
		UI.Button(scroll, L("rgm_add_limb"), "icon16/add.png", function()
			local b = IsValid(ent) and C.selected == ent and C.selBone or -1
			local m = b >= 0 and ent:GetBoneParent(b) or -1
			local r = m >= 0 and ent:GetBoneParent(m) or -1
			if r < 0 then SPeditor.Notify(L("rgm_add_limb_need"), 1) return end
			limbs[#limbs + 1] = { e = ent:GetBoneName(b), mid = ent:GetBoneName(m), root = ent:GetBoneName(r) }
			save()
			build()
		end)
		header(L("rgm_pelvis"))
		bones(scroll, L("rgm_pelvis"), extra.pelvis, function(n) extra.pelvis = n end)
		header(L("rgm_rings"))
		local on = {}
		for _, n in ipairs(extra.fk) do on[n] = true end
		for b = 0, (IsValid(ent) and ent:GetBoneCount() or 0) - 1 do
			local n = ent:GetBoneName(b)
			if n and n ~= "__INVALIDBONE__" and (not C.IsRagdoll(ent) or C.PhysIndexOfBone(ent, b)) then
				UI.Check(scroll, short(n), on[n] == true, function(v)
					for i = #extra.fk, 1, -1 do if extra.fk[i] == n then table.remove(extra.fk, i) end end
					if v then table.insert(extra.fk, n) end
					save()
				end)
			end
		end
	end
	local function find(tell)
		if not IsValid(ent) then return end
		local t, x = R.Guess(ent)
		limbs, extra = {}, x
		for e, c in pairs(t) do limbs[#limbs + 1] = { e = e, mid = c.mid, root = c.root } end
		table.sort(limbs, function(a, b) return a.e < b.e end)
		save()
		build()
		if tell then SPeditor.Notify(string.format(L("rgm_found"), #limbs, #extra.fk), #limbs > 0 and 2 or 0) end
	end
	M.Find = find
	local ownB = UI.Button(body, L("rgm_own"), "icon16/add.png", function() R.OpenBones(ent) end)
	ownB:Dock(BOTTOM)
	local foot = vgui.Create("DPanel", body)
	foot:Dock(BOTTOM)
	foot:SetTall(UI.S(30))
	foot.Paint = function() end
	local f1 = UI.Button(foot, L("rgm_find"), "icon16/find.png", function() find(true) end)
	f1:Dock(LEFT)
	f1:SetWide(W / 2 - 8)
	local f2 = UI.Button(foot, L("rgm_reset"), "icon16/arrow_undo.png", function() Rig.SetMade(model, nil, nil) win:Remove() end)
	f2:Dock(FILL)
	scroll:Dock(FILL)
	scroll:DockMargin(4, 2, 4, 4)
	local baseThink = win.Think
	win.Think = function(s)
		if baseThink then baseThink(s) end
		if not IsValid(ent) then s:Remove() end
	end

	local made = Rig.Custom(model)
	if istable(made["*"]) then
		for e, c in pairs(made) do if e ~= "*" and e ~= "+" then limbs[#limbs + 1] = { e = e, mid = c.mid, root = c.root } end end
		table.sort(limbs, function(a, b) return a.e < b.e end)
		extra = table.Copy(made["*"])
		extra.fk = istable(extra.fk) and extra.fk or {}
		build()
	else
		find(true)
	end
	return win
end

function R.Open(ent)
	ent = ent or C.selected
	if not IsValid(ent) or C.IsAux(ent) then SPeditor.Notify(L("rgm_need"), 1) return end
	local recipe = R.Recipe(ent:GetModel())
	if (ent:GetBoneCount() or 0) > 1 and (not recipe or recipe.base) then return R.OpenControls(ent) end
	return R.OpenBones(ent)
end

function R.AddMenu(m, ent)
	if not IsValid(ent) or C.IsAux(ent) then return end
	m:AddOption(L("rgm_menu"), function() R.Open(ent) end):SetIcon("icon16/group_gear.png")
	if (ent:GetBoneCount() or 0) > 1 then m:AddOption(L("rgm_own"), function() R.OpenBones(ent) end):SetIcon("icon16/add.png") end
end
