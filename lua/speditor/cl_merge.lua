--[[
(fork) Merging ragdolls: right click a character → Utilities → Merge ragdolls. Other bodies are put
on it so that all of them bend as one (bone merge, the editor's "Wear", S.WEAR on the server): a
head, armour, hair or a whole character made for the same skeleton. Several at once — the selected
ones — or one from the list or with a click; "Separate" takes them off again. One undo step each.

  SPeditor.Merge.Join(target, bodies)    put the bodies on the target
  SPeditor.Merge.Separate(body)          take off what is merged into it (or itself, when it is worn)
  SPeditor.Merge.AddMenu(menu, body)     the submenu
]]
SPeditor.Merge = SPeditor.Merge or {}
local M = SPeditor.Merge
local C = SPeditor.Client
local L = SPeditor.L

local function addStrings(code, t)
	SPeditor.Lang[code] = SPeditor.Lang[code] or {}
	for k, v in pairs(t) do SPeditor.Lang[code][k] = v end
end
addStrings("en", {
	mrg_menu = "Merge ragdolls",
	mrg_selected = "Merge the selected into this one (%d)",
	mrg_pick = "Choose with a click…",
	mrg_pick_hint = "Merge: click the body to put on «%s», here or in the list   (Esc — cancel)",
	mrg_separate = "Separate (%d)",
	mrg_take_off = "Take this one off",
	mrg_none = "No other bodies in the scene",
	mrg_done = "Merged: %d. They bend with «%s» now",
	mrg_no_bones = "«%s» has no bones in common with «%s»: it cannot be merged",
	mrg_few_bones = "«%s» has only %d bones in common: a different skeleton, it may look wrong",
	mrg_bad = "Click a character or another model with a skeleton",
	hist_merge_ragdolls = "merge ragdolls", hist_separate_ragdolls = "separate ragdolls",
})
addStrings("ru", {
	mrg_menu = "Объединить рэгдолы",
	mrg_selected = "Объединить выделенные с этим (%d)",
	mrg_pick = "Выбрать щелчком…",
	mrg_pick_hint = "Объединение: щёлкните тело, которое присоединить к «%s», здесь или в списке   (Esc — отмена)",
	mrg_separate = "Разъединить (%d)",
	mrg_take_off = "Отсоединить этот",
	mrg_none = "В сцене нет других тел",
	mrg_done = "Объединено: %d. Теперь они гнутся вместе с «%s»",
	mrg_no_bones = "У «%s» нет общих костей с «%s»: объединить нельзя",
	mrg_few_bones = "У «%s» только %d общих костей: другой скелет, может выглядеть неправильно",
	mrg_bad = "Щёлкните персонажа или другую модель со скелетом",
	hist_merge_ragdolls = "объединение рэгдолов", hist_separate_ragdolls = "разъединение рэгдолов",
})

local FEW = 8            -- fewer common bones than this: told that the skeletons differ
local ASIDE = 45         -- a separated body steps this far aside, or it would stand inside the other

function M.IsBody(e) return IsValid(e) and not C.IsAux(e) and (e:GetBoneCount() or 0) > 1 end

-- the body that is really posed: a worn one bends with its wearer
local function rootOf(e)
	local n = 0
	while C.IsWorn(e) and n < 16 do e, n = C.AttachParent(e), n + 1 end
	return e
end

-- what is merged into a body
function M.Merged(e)
	local out = {}
	for _, o in ipairs(C.Objects()) do
		if IsValid(o) and o ~= e and C.IsWorn(o) and C.AttachParent(o) == e then out[#out + 1] = o end
	end
	return out
end

local function common(a, b)
	local n = 0
	for i = 0, a:GetBoneCount() - 1 do
		local name = a:GetBoneName(i)
		if name and name ~= "__INVALIDBONE__" and b:LookupBone(name) then n = n + 1 end
	end
	return n
end

-- how a body stands and what it is attached to, for the undo
local function stateOf(e)
	local p, b = C.AttachParent(e), e:GetNW2Int("SPeditor_ParentBone", -1)
	if C.IsWorn(e) then b = -2 end
	local mode = e:GetNW2String("SPeditor_AttachMode", "")
	if mode == "point" then b = -100 - (b + 1) elseif mode == "orient" then b = -1000 - (b + 1) elseif mode == "rot" then b = -2000 - (b + 1) end
	local pos, ang = C.GetEntityTransform(e)
	return { ref = C.Ref(e), parent = IsValid(p) and C.Ref(p) or nil, bone = b, pos = Vector(pos), ang = Angle(ang) }
end

-- Attach once the new parent no longer hangs on the object itself: it was let go a moment ago, and
-- until the client hears of it C.SendAttach would refuse the pair as a loop.
local function attach(ref, pref, bone, untilT)
	local e, p = C.Deref(ref), C.Deref(pref)
	if not IsValid(e) or not IsValid(p) then return end
	local q, g = p, 0
	while IsValid(q) and g < 64 do
		if q == e then
			if RealTime() < untilT then timer.Simple(0.05, function() attach(ref, pref, bone, untilT) end) end
			return
		end
		q, g = C.AttachParent(q), g + 1
	end
	C.SendAttach(e, p, bone, true)
end

-- off its old parent, to its place, onto the new one (the server takes the messages in this order)
local function put(s)
	local e = C.Deref(s.ref)
	if not IsValid(e) then return end
	C.SendAttach(e, nil, -1, true)
	C.SendTransform(e, s.pos, s.ang, true)
	if s.parent then attach(s.ref, s.parent, s.bone, RealTime() + 3) end
end

local function change(label, before, after)
	local function all(list) return function() for _, s in ipairs(list) do put(s) end end end
	C.FlushQueue()
	all(after)()
	C.PushHistory(label, all(before), all(after))
end

function M.Join(target, bodies)
	if not M.IsBody(target) then return 0 end
	target = rootOf(target)
	local before, after, seen = {}, {}, { [target] = true }
	local tref = C.Ref(target)
	local pos, ang = C.GetEntityTransform(target)
	local n = 0
	local function add(e)
		if seen[e] then return end
		seen[e] = true
		before[#before + 1] = stateOf(e)
		after[#after + 1] = { ref = C.Ref(e), parent = tref, bone = -2, pos = Vector(pos), ang = Angle(ang) }
		-- its own clothes come along: put on the same body
		for _, o in ipairs(M.Merged(e)) do add(o) end
	end
	for _, e in ipairs(bodies) do
		if M.IsBody(e) and not seen[e] and not (C.IsWorn(e) and C.AttachParent(e) == target) then
			local k = common(e, target)
			if k == 0 then
				SPeditor.Notify(string.format(L("mrg_no_bones"), C.DisplayName(e), C.DisplayName(target)), 1)
			else
				if k < FEW then SPeditor.Notify(string.format(L("mrg_few_bones"), C.DisplayName(e), k), 0) end
				-- the target hanging on this very body is freed first, or they would hold each other
				local p, g = C.AttachParent(target), 0
				while IsValid(p) and g < 32 do
					if p == e then
						local s = stateOf(target)
						table.insert(before, s)
						table.insert(after, 1, { ref = tref, pos = s.pos, ang = s.ang, bone = -1 })
						break
					end
					p, g = C.AttachParent(p), g + 1
				end
				add(e)
				n = n + 1
			end
		end
	end
	if n == 0 then return 0 end
	change("merge ragdolls", before, after)
	C.Select(target, -1)
	SPeditor.Notify(string.format(L("mrg_done"), n, C.DisplayName(target)), 2)
	return n
end

function M.Separate(body)
	local list = C.IsWorn(body) and { body } or M.Merged(body)
	if #list == 0 then return 0 end
	local side = Angle(0, C.camera.ang.y, 0):Right()
	local before, after = {}, {}
	for i, e in ipairs(list) do
		local s = stateOf(e)
		before[i] = s
		after[i] = { ref = s.ref, pos = s.pos + side * (ASIDE * i), ang = s.ang, bone = -1 }
	end
	change("separate ragdolls", before, after)
	return #list
end

---------------------------------------------------------------------
-- The other body with a click
---------------------------------------------------------------------
local pick        -- { target, tool }

local function stop()
	if pick and C.placeTool == pick.tool then C.placeTool = nil end
	pick = nil
end

function M.Pick(target)
	local function take(e)
		stop()
		if not IsValid(target) then return end
		if not M.IsBody(e) or e == target then SPeditor.Notify(L("mrg_bad"), 1) return end
		if M.Join(target, { e }) > 0 then surface.PlaySound("garrysmod/ui_click.wav") end
	end
	local tool = { takeObject = take, click = function() take(C.PickEntity()) end }
	pick = { target = target, tool = tool }
	C.placeTool = tool
end

SPeditor.Hook("Think", "GMFM.Merge", function()
	if pick and (C.placeTool ~= pick.tool or not IsValid(pick.target) or not C.active) then stop() end
end)
SPeditor.Hook("OnPauseMenuShow", "GMFM.Merge", function()
	if pick then stop() return false end
end)
local HINT_BG, HINT_FG = Color(20, 20, 20, 220), Color(140, 230, 140)
SPeditor.Hook("GMFM_ViewportOverlay", "GMFM.Merge", function(view, ix, iy, iw, ih)
	if not pick or not IsValid(pick.target) then return end
	local text = string.format(L("mrg_pick_hint"), C.DisplayName(pick.target))
	surface.SetFont("SPeditor.Bold")
	local w = math.min(surface.GetTextSize(text) + 30, iw - 20)
	draw.RoundedBox(4, ix + iw / 2 - w / 2, iy + 10, w, 26, HINT_BG)
	draw.SimpleText(text, "SPeditor.Bold", ix + iw / 2, iy + 23, HINT_FG, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

---------------------------------------------------------------------
-- Utilities → Merge ragdolls. selected: what was selected when the menu was opened (the right
-- click itself selects the object under it)
---------------------------------------------------------------------
function M.AddMenu(m, ent, selected)
	if not M.IsBody(ent) then return end
	local target = rootOf(ent)
	local sub, opt = m:AddSubMenu(L("mrg_menu"))
	if opt and opt.SetIcon then opt:SetIcon("icon16/group_link.png") end
	local sel = {}
	for _, e in ipairs(selected or {}) do
		if M.IsBody(e) and e ~= ent and e ~= target and rootOf(e) ~= target then sel[#sel + 1] = e end
	end
	if #sel > 0 then
		sub:AddOption(string.format(L("mrg_selected"), #sel), function() M.Join(ent, sel) end):SetIcon("icon16/group_add.png")
	end
	local others = {}
	for _, e in ipairs(C.Objects()) do
		if M.IsBody(e) and e ~= target and rootOf(e) ~= target then others[#others + 1] = e end
	end
	if #others > 0 then
		sub:AddOption(L("mrg_pick"), function() M.Pick(ent) end):SetIcon("icon16/cursor.png")
		sub:AddSpacer()
		for _, e in ipairs(others) do
			sub:AddOption(C.DisplayName(e), function() M.Join(ent, { e }) end):SetIcon("icon16/user_add.png")
		end
	else
		local o = sub:AddOption(L("mrg_none"))
		if o.SetEnabled then o:SetEnabled(false) end
	end
	local merged = M.Merged(ent)
	if #merged > 0 or C.IsWorn(ent) then
		sub:AddSpacer()
		sub:AddOption(C.IsWorn(ent) and L("mrg_take_off") or string.format(L("mrg_separate"), #merged),
			function() M.Separate(ent) end):SetIcon("icon16/link_break.png")
	end
end
