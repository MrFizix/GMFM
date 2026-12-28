--[[
SAeditor (fork) — ready motions and model animations: the preview under the cursor and the parts of
the body that take the animation.

Preview: the motion under the cursor (a menu row or a line of the import window) is played by a copy of the
character in a small window: a part of the import window, or beside the menu. The character in the scene does
not move. A panel offers a preview with panel.SAMotionPreview = a spec or a function returning one (nil —
none): { ent, seq = sequence id, model = whose animation it is, loop, root, forward, speed, box = the
preview panel to show it in (SA.PreviewBox; nil — one beside the menu) }

Parts: head, torso, arms, pelvis with the way, legs. With only some of them chosen (SA.MotionParts) the
import writes keys of these bones alone, on top of what the character already does: it waves while it
walks (sv_saeditor.lua, bakeParts). The choice lasts until the game is closed.
]]
local COMP = SPeditor.Component("saeditor")
local SA  = COMP.SA
local C   = SPeditor.Client
local UI  = SPeditor.UI
local L   = SPeditor.L

---------------------------------------------------------------------
-- Parts of the body
---------------------------------------------------------------------
SA.BODY_PARTS = { "head", "torso", "armL", "armR", "pelvis", "legL", "legR" }
SA.BODY_PRESETS = {
	{ "all" },
	{ "upper", { head = true, torso = true, armL = true, armR = true } },
	{ "arms", { armL = true, armR = true } },
	{ "lower", { pelvis = true, legL = true, legR = true } },
}

local chosen = nil          -- { [part] = true }; nil — the whole body
function SA.MotionParts() return chosen and table.Copy(chosen) or nil end
function SA.SetMotionParts(set)
	local out, n = {}, 0
	for _, p in ipairs(SA.BODY_PARTS) do if set and set[p] then out[p] = true n = n + 1 end end
	chosen = (n > 0 and n < #SA.BODY_PARTS) and out or nil
end

function SA.MotionPartsText()
	if not chosen then return L("sa_bp_all") end
	for _, pr in ipairs(SA.BODY_PRESETS) do
		if pr[2] and table.Count(pr[2]) == table.Count(chosen) then
			local same = true
			for p in pairs(chosen) do same = same and pr[2][p] end
			if same then return L("sa_bp_" .. pr[1]) end
		end
	end
	local t = {}
	for _, p in ipairs(SA.BODY_PARTS) do if chosen[p] then t[#t + 1] = L("sa_bp_" .. p) end end
	return #t <= 2 and table.concat(t, ", ") or string.format(L("sa_bp_n"), #t, #SA.BODY_PARTS)
end

-- { [bone] = part } of a character; nil — a model without arms or legs (nothing to choose from).
-- The groups of the timeline (cl_saeditor_groups.lua), with the body split into pelvis, torso and head.
function SA.BodyPartsOf(ent)
	local G = SA.BoneGroups(ent)
	if not G.nodes.body then return nil end
	local n = ent:GetBoneCount()
	local function par(b)
		local p = ent:GetBoneParent(b)
		return p and p >= 0 and p ~= b and p or nil
	end
	-- the pelvis: the bones the legs hang from, up to the root (no legs — the root)
	local pelvis = {}
	local function up(b)
		while b do pelvis[b] = true b = par(b) end
	end
	local legs = false
	for b = 0, n - 1 do
		local p = par(b)
		if string.sub(G.of[b] or "", 1, 3) == "leg" and p and G.of[p] == "body" then up(p) legs = true end
	end
	local function own(b)
		local g = G.of[b]
		if not g or g == "other" then return nil end
		local a, s = string.match(g, "^(%a%a%a)%a*([LR])")
		if string.sub(g, 1, 4) == "hand" then return "arm" .. string.sub(g, 5, 5) end
		if a == "arm" or a == "leg" then return a .. s end
		if pelvis[b] or (not legs and not par(b)) then return "pelvis" end
		local name = string.lower(ent:GetBoneName(b) or "")
		if string.find(name, "head", 1, true) or string.find(name, "neck", 1, true) then return "head" end
		return "torso"
	end
	local out = {}
	for b = 0, n - 1 do
		-- hair, skirts, holsters go with what they hang on
		local x = b
		while x and not out[b] do out[b] = own(x) x = par(x) end
	end
	return out
end

-- rows of the choice in a menu; they are ticked without closing it. preview — what goes on being shown
local function fillParts(m, changed, preview)
	local rows = {}
	local function sync()
		for p, o in pairs(rows) do o:SetChecked(chosen == nil or chosen[p] == true) end
		if changed then changed() end
	end
	local function row(text, fn)
		local o = m:AddOption(text)
		-- DMenuOption closes the menus when it is let go after a press on it: a plain button does not
		o.OnMousePressed = function(s, code) DButton.OnMousePressed(s, code) end
		o.OnMouseReleased = function(s, code) DButton.OnMouseReleased(s, code) end
		o.DoClickInternal = function() end
		o.DoClick = function() fn() sync() end
		o.SAMotionPreview = preview
		return o
	end
	for _, pr in ipairs(SA.BODY_PRESETS) do
		row(L("sa_bp_" .. pr[1]), function() SA.SetMotionParts(pr[2]) end)
	end
	m:AddSpacer()
	for _, p in ipairs(SA.BODY_PARTS) do
		rows[p] = row(L("sa_bp_" .. p), function()
			local set = {}
			for _, q in ipairs(SA.BODY_PARTS) do set[q] = chosen == nil or chosen[q] == true end
			set[p] = not set[p]
			-- the last part cannot be taken off
			local left = false
			for _, v in pairs(set) do left = left or v end
			if left then SA.SetMotionParts(set) end
		end)
	end
	sync()
end

function SA.PartsMenu(m, ent, preview)
	local sub, o = m:AddSubMenu("")
	if o.SetIcon then o:SetIcon("icon16/user_edit.png") end
	local function label() if IsValid(o) then o:SetText(L("sa_bp_title") .. ": " .. SA.MotionPartsText()) end end
	if IsValid(ent) and not SA.BodyPartsOf(ent) then
		o:SetText(L("sa_bp_title") .. ": " .. L("sa_bp_all"))
		o:SetEnabled(false)
		return o
	end
	fillParts(sub, label, preview)
	return o
end

-- the same choice as a button of a window
function SA.PartsButton(parent, ent, preview)
	local b
	local ok = SA.BodyPartsOf(ent) ~= nil
	local function label() if IsValid(b) then b:SetText("  " .. L("sa_bp_title") .. ": " .. (ok and SA.MotionPartsText() or L("sa_bp_all"))) end end
	b = UI.Button(parent, "", "icon16/user_edit.png", function()
		local m = UI.Menu()
		fillParts(m, label, preview)
		m:Open()
	end)
	b:SetTooltip(L(ok and "sa_bp_tip" or "sa_bp_none"))
	b:SetEnabled(ok)
	label()
	return b
end

---------------------------------------------------------------------
-- Preview
---------------------------------------------------------------------
local P = nil               -- what is shown now: { ent, csm = the copy playing the animation, doll = the drawn one, … }
local float = nil           -- the window beside a menu

function SA.PreviewState() return P end

function SA.StopPreview()
	local p = P
	P = nil
	if IsValid(float) then float:Remove() end
	float = nil
	if not p then return end
	if IsValid(p.csm) then p.csm:Remove() end
	if IsValid(p.doll) then p.doll:Remove() end
end

-- the pose to draw: the character as it stands now, the chosen bones turned as in the animation
local function poseOf(p)
	local ent = p.ent
	C.GetBoneWorld(ent, 0)      -- its bones are set up, stretched ones too
	local orig, new = {}, {}
	local n = ent:GetBoneCount()
	for b = 0, n - 1 do orig[b] = ent:GetBoneMatrix(b) end
	for b = 0, n - 1 do
		local o = orig[b]
		if o then
			local par = ent:GetBoneParent(b)
			local m = o
			if par and par >= 0 and new[par] and orig[par] then
				local inv = orig[par]:GetInverse()
				if inv then m = new[par] * (inv * o) end
			end
			local r = p.rel[b]
			if r then
				local at, ang = m:GetTranslation(), nil
				if not r.ref then
					at, ang = r.pos, r.ang
				elseif new[r.ref] then
					local _, wa = LocalToWorld(vector_origin, r.ang, vector_origin, new[r.ref]:GetAngles())
					ang = wa
				end
				if ang then
					local sc = o:GetScale()
					m = Matrix()
					m:SetTranslation(at)
					m:SetAngles(ang)
					m:SetScale(sc)
				end
			end
			new[b] = m
		end
	end
	p.bones = new
end

-- the drawn copy: the look of the character
local function makeDoll(p)
	local ent = p.ent
	local d = ClientsideModel(ent:GetModel(), RENDERGROUP_OTHER)
	if not IsValid(d) then return nil end
	d:SetNoDraw(true)
	d:SetIK(false)
	d:SetSkin(ent:GetSkin())
	for i = 0, ent:GetNumBodyGroups() - 1 do d:SetBodygroup(i, ent:GetBodygroup(i)) end
	d:SetMaterial(ent:GetMaterial())
	for i = 0, math.min(#(ent:GetMaterials() or {}), 32) - 1 do
		local m = ent:GetSubMaterial(i) or ""
		if m ~= "" then d:SetSubMaterial(i, m) end
	end
	for i = 0, ent:GetFlexNum() - 1 do SPeditor.FlexSet(d, i, SPeditor.FlexGet(ent, i)) end
	d:AddCallback("BuildBonePositions", function(e, n)
		if not p.bones then return end
		for b = 0, n - 1 do
			-- bones the model does not use at this level of detail cannot be written
			if p.bones[b] and e:GetBoneMatrix(b) then e:SetBoneMatrix(b, p.bones[b]) end
		end
	end)
	return d
end

local function start(s, key)
	if P then
		if IsValid(P.csm) then P.csm:Remove() end
		if IsValid(P.doll) then P.doll:Remove() end
		P = nil
	end
	local ent = s.ent
	local model = s.model or ent:GetModel()
	local csm = ClientsideModel(model, RENDERGROUP_OTHER)
	if not IsValid(csm) then return end
	csm:SetNoDraw(true)
	csm:SetIK(false)
	csm:ResetSequence(s.seq)
	csm:SetPlaybackRate(0)
	if csm:LookupPoseParameter("move_x") >= 0 then csm:SetPoseParameter("move_x", 1) end
	local foreign = model ~= ent:GetModel()
	local function copyBone(b)
		if not foreign then return b end
		return csm:LookupBone(ent:GetBoneName(b) or "")
	end
	local p = { ent = ent, csm = csm, key = key, s = s, t0 = RealTime(), rel = {}, list = {} }
	p.dur = math.max(csm:SequenceDuration(s.seq) or 1, 0.05) / math.Clamp(s.speed or 1, 0.1, 4)
	local set = chosen and SA.BodyPartsOf(ent)
	local rag = C.IsRagdoll(ent)
	local below = {}
	if rag then
		-- as the import does: bodies turn, and so do the bones with no body under them (fingers)
		for b = 0, ent:GetBoneCount() - 1 do
			if C.PhysIndexOfBone(ent, b) then
				local q = ent:GetBoneParent(b)
				while q and q >= 0 and not below[q] do below[q] = true q = ent:GetBoneParent(q) end
			end
		end
	end
	for b = 0, ent:GetBoneCount() - 1 do
		local cb = copyBone(b)
		if cb and (not set or chosen[set[b] or ""]) then
			local ref = ent:GetBoneParent(b)
			if not ref or ref < 0 then ref = nil end
			local ok = true
			if rag then
				if C.PhysIndexOfBone(ent, b) then
					while ref and not C.PhysIndexOfBone(ent, ref) do
						ref = ent:GetBoneParent(ref)
						if ref and ref < 0 then ref = nil end
					end
				else
					ok = ref ~= nil and not below[b]
				end
			end
			local cr = ref and copyBone(ref)
			if ok and (not ref or cr) then p.list[#p.list + 1] = { b = b, cb = cb, ref = ref, cr = cr } end
		end
	end
	p.root = rag and ent:TranslatePhysBoneToBone(0) or (ent:LookupBone("ValveBiped.Bip01_Pelvis") or 0)
	if rag then
		local root = copyBone(p.root)
		if not root then csm:Remove() return end
		p.pos, p.yaw = SA.PlaceCopy(ent, csm, root, function()
			csm:SetCycle(0)
			csm:InvalidateBoneCache()
			csm:SetupBones()
		end, {})
		p.ang = Angle(0, p.yaw, 0)
	else
		p.pos, p.ang = C.GetEntityTransform(ent)
		p.scale = ent:GetModelScale() or 1
	end
	p.doll = makeDoll(p)
	if not p.doll then csm:Remove() return end
	local mn, mx = p.doll:GetModelBounds()
	p.height = math.max(mx.z - mn.z, 8) * (p.scale or 1)
	P = p
end

-- the copy at the moment to show; what it gives the bones of the character
local LOOPS = 3             -- a walk goes three cycles forward, then from the start again
local function step(p)
	local s, csm = p.s, p.csm
	local t = RealTime() - p.t0
	local whole, part
	if s.loop then
		t = (t / p.dur) % LOOPS
		whole, part = math.floor(t), t % 1
	else
		-- once, a short rest in the last pose, again
		whole, part = 0, math.min((t % (p.dur + 0.5)) / p.dur, 0.9999)
	end
	p.cycle = part
	local move = Vector(0, 0, 0)
	if s.root then
		local ok, d = csm:GetSequenceMovement(s.seq, 0, 1)
		if ok and d then move = d * whole end
		ok, d = csm:GetSequenceMovement(s.seq, 0, part)
		if ok and d then move = move + d end
	end
	if (s.forward or 0) > 0 then move = move + Vector(s.forward * (whole + part) * p.dur, 0, 0) end
	move:Rotate(p.ang)
	csm:SetPos(p.pos + move)
	csm:SetAngles(p.ang)
	csm:SetCycle(part)
	csm:InvalidateBoneCache()
	csm:SetupBones()
	for _, x in ipairs(p.list) do
		local m = csm:GetBoneMatrix(x.cb)
		local r = x.cr and csm:GetBoneMatrix(x.cr)
		if m and (r or not x.ref) then
			if x.ref then
				local _, a = WorldToLocal(vector_origin, m:GetAngles(), vector_origin, r:GetAngles())
				p.rel[x.b] = { ref = x.ref, ang = a }
			else
				local at = m:GetTranslation()
				if p.scale and p.scale ~= 1 then at = p.pos + move + (at - p.pos - move) * p.scale end
				p.rel[x.b] = { pos = at, ang = m:GetAngles() }
			end
		end
	end
	poseOf(p)
end

-- The panel the model is drawn in. The view goes along with the pelvis, so a walk stays in it; a drag
-- turns the view.
local FOV = 30
function SA.PreviewBox(parent)
	local b = vgui.Create("DPanel", parent)
	b.turn = 25
	b:SetTooltip(L("sa_pv_tip"))
	b:SetCursor("sizewe")
	b.OnMousePressed = function(s) s.drag = gui.MouseX() s:MouseCapture(true) end
	b.OnMouseReleased = function(s) s.drag = nil s:MouseCapture(false) end
	b.Think = function(s)
		if s.drag then
			local x = gui.MouseX()
			s.turn, s.drag = s.turn + (x - s.drag) * 0.6, x
		end
	end
	b.Paint = function(s, w, h)
		surface.SetDrawColor(UI.PAL.LIST_BG)
		surface.DrawRect(0, 0, w, h)
		local p = P
		local at = p and p.bones and p.bones[p.root]
		if not p or p.panel ~= s or not at or not IsValid(p.doll) then
			draw.DrawText(s.hint or "", "SPeditor.Small", w / 2, h / 2 - 10, UI.PAL.DIM, TEXT_ALIGN_CENTER)
			return
		end
		local target = at:GetTranslation()
		local dir = Angle(8, p.ang.y + 180 - s.turn, 0)
		-- the whole height, and arms spread to the sides, fit in
		local wide = p.height * math.max(0.8, 1.35 * w / h)
		local dist = wide / 2 / math.tan(math.rad(FOV / 2))
		local x, y = s:LocalToScreen(0, 0)
		local doll = p.doll
		doll:SetPos(target)
		doll:InvalidateBoneCache()
		doll:SetupBones()
		-- clipped by the panels around: a window lower than its content does not show it outside
		local x0, y0, x1, y1 = x, y, x + w, y + h
		local par = s:GetParent()
		while IsValid(par) do
			local px, py = par:LocalToScreen(0, 0)
			x0, y0 = math.max(x0, px), math.max(y0, py)
			x1, y1 = math.min(x1, px + par:GetWide()), math.min(y1, py + par:GetTall())
			par = par:GetParent()
		end
		cam.Start3D(target - dir:Forward() * dist, dir, FOV, x, y, w, h, 5, 4096)
		render.SetScissorRect(x0, y0, x1, y1, true)
		-- the viewports leave the depth of their scene behind: it would cut the model
		render.ClearDepth()
		render.SuppressEngineLighting(true)
		render.SetLightingOrigin(target)
		render.ResetModelLighting(0.35, 0.35, 0.38)
		render.SetModelLighting(BOX_TOP, 0.9, 0.9, 0.9)
		render.SetModelLighting(BOX_FRONT, 0.55, 0.55, 0.55)
		render.SetModelLighting(BOX_BACK, 0.55, 0.55, 0.55)
		local col = p.ent:GetColor()
		render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
		render.SetBlend(1)
		local ok, err = pcall(doll.DrawModel, doll)
		render.SetColorModulation(1, 1, 1)
		render.SuppressEngineLighting(false)
		render.SetScissorRect(0, 0, 0, 0, false)
		cam.End3D()
		if not ok then
			ErrorNoHalt("[SAeditor] preview: " .. tostring(err) .. "\n")
			SA.StopPreview()
		end
	end
	b.hint = L("sa_pv_hint")
	return b
end

-- the motion under the cursor: the panel there or one of those around it
local function hovered()
	local pnl = vgui.GetHoveredPanel()
	for _ = 1, 12 do
		if not IsValid(pnl) then return nil end
		local v = pnl.SAMotionPreview
		if v then
			if isfunction(v) then v = v() end
			return v, pnl
		end
		pnl = pnl:GetParent()
	end
end

-- the window beside the menu row under the cursor: on its right, or on its left where there is no room
local function floatBox(row)
	if not IsValid(float) then
		float = SA.PreviewBox()
		float:SetSize(UI.S(210), UI.S(270))
		float:SetMouseInputEnabled(false)
		float:SetKeyboardInputEnabled(false)
		float:SetDrawOnTop(true)
		float.PaintOver = function(s, w, h)
			surface.SetDrawColor(UI.PAL.DIM)
			surface.DrawOutlinedRect(0, 0, w, h)
		end
	end
	local x, y = row:LocalToScreen(0, 0)
	local fx = x + row:GetWide() + 6
	if fx + float:GetWide() > ScrW() then
		-- left of the whole chain of menus
		local left = x
		for _, m in ipairs(vgui.GetWorldPanel():GetChildren()) do
			if m.ClassName == "DMenu" and m:IsVisible() then left = math.min(left, (m:LocalToScreen(0, 0))) end
		end
		fx = math.max(left - float:GetWide() - 6, 0)
	end
	float:SetPos(fx, math.Clamp(y - 20, 0, ScrH() - float:GetTall()))
	return float
end

COMP:Hook("Think", function()
	local s, row = nil, nil
	if C.active and not SA.rendering and not C.exporting then
		s, row = hovered()
		-- the import window goes on showing the last animation
		if not s and P and IsValid(P.s.box) then s = P.s end
	end
	if s and not (IsValid(s.ent) and SA.CanImport(s.ent) and s.seq and s.seq >= 0) then s = nil end
	if not s then
		if P then SA.StopPreview() end
		return
	end
	local key = table.concat({ s.ent:EntIndex(), s.seq, s.model or "", tostring(s.loop), tostring(s.root), s.forward or 0, s.speed or 1,
		chosen and table.concat(table.GetKeys(chosen), ",") or "" }, "|")
	if not P or P.key ~= key or not IsValid(P.csm) or not IsValid(P.doll) then start(s, key) end
	if not P then return end
	P.s = s
	if IsValid(s.box) then
		if IsValid(float) then float:Remove() end
		P.panel = s.box
	elseif IsValid(row) then
		P.panel = floatBox(row)
	end
	step(P)
end, "motion_preview")

COMP:Hook("SPeditor_StateChanged", function(on) if not on then SA.StopPreview() end end, "motion_preview")
