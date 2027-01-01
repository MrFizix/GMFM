--[[
GM:FM fork — composite models, the server's half (the window: cl_composite.lua). After the idea of
kuma7's Composite Bonemerge Tool: one character made of many models, each either merged into the
bones of another one (S.WEAR) or held at one of its bones at an offset.

  CompositeAdd     a new model made and put on a part at once
  CompositePart    how a part is attached: to what, merged or at a bone, at what offset (one message)
  CompositeSave    a part with everything on it -> data/speditor/composites/<player>/<name>.json
  CompositeSpawn   such a file made again, or put on another character
]]
local S = SPeditor.Server
local Cfg = SPeditor.Config
local Net = SPeditor.Net

local function dir(ply) return Cfg.SaveDir .. "/composites/" .. (ply:SteamID64() or "local") end
local function path(ply, name) return dir(ply) .. "/" .. name .. ".json" end

local function common(a, b)
	local n = 0
	for i = 0, a:GetBoneCount() - 1 do
		local name = a:GetBoneName(i)
		if name and name ~= "__INVALIDBONE__" and name ~= "static_prop" and b:LookupBone(name) then n = n + 1 end
	end
	return n
end

-- off = { p, a }: the offset from the bone (or from the object, bone -1) as the client has it
local function attach(ent, parent, bone, off)
	if bone == S.WEAR then
		local pos, ang = S.GetTransform(parent)
		S.SetTransform(ent, pos, ang)
	end
	if not S.Attach(ent, parent, bone, off) then return false end
	local a = ent.SPeditor_Attach
	if off and a and not a.wear and not a.mode then
		a.lpos, a.lang = Vector(off.p), Angle(off.a)
		a.fp, a.fa = nil, nil          -- put there by S.AttachFollow
		S.SendAttachOffset(ent)
	end
	S.AttachFollow()
	return true
end

-- the bone something is put at when none is chosen: the head, or else the first one
local function usualBone(parent)
	if S.IsAux(parent) or parent:GetBoneCount() < 1 then return -1 end
	return parent:LookupBone("ValveBiped.Bip01_Head1") or parent:LookupBone("bip_head") or 0
end

S.Receive("CompositeAdd", function(ply)
	local parent = S.ReadOwned(ply)
	local model = net.ReadString()
	local merge = net.ReadBool()          -- merge the bones when the skeletons have some in common
	local bone = net.ReadInt(16)          -- otherwise at this bone; -1: the usual one
	if not parent or S.IsAux(parent) then return end
	local pos, ang = S.GetTransform(parent)
	local ent, err = S.SpawnWithState(ply, model, pos, ang)
	if not ent then
		S.Notice(ply, err or "#err_create", 1)
		return
	end
	local ok
	if merge and ent:GetBoneCount() > 0 and parent:GetBoneCount() > 1 and common(ent, parent) > 0 then
		ok = attach(ent, parent, S.WEAR)
	else
		if bone < 0 or bone >= parent:GetBoneCount() then bone = usualBone(parent) end
		ok = attach(ent, parent, bone, { p = vector_origin, a = angle_zero })
	end
	if not ok then S.Notice(ply, "#err_attach", 1) end
	S.SendSpawned(ply, ent)
end)

S.Receive("CompositePart", function(ply)
	local ent = S.ReadOwned(ply)
	local parent = S.ReadOwned(ply)
	local bone = net.ReadInt(16)
	local off = net.ReadBool() and { p = SPeditor.ReadVecF(), a = SPeditor.ReadAngF() } or nil
	local place = net.ReadBool() and { SPeditor.ReadVecF(), SPeditor.ReadAngF() } or nil
	if not ent then return end
	if off and not (SPeditor.ValidVec(off.p) and SPeditor.ValidAng(off.a)) then return end
	if place and not (SPeditor.ValidVec(place[1]) and SPeditor.ValidAng(place[2])) then return end
	-- onto its own part: refused before it is taken off where it is
	local p, n = parent, 0
	while IsValid(p) and n < 64 do
		if p == ent then S.Notice(ply, "#err_attach", 1) return end
		p, n = p.SPeditor_Attach and p.SPeditor_Attach.parent, n + 1
	end
	if place then
		S.Detach(ent)
		S.SetTransform(ent, place[1], place[2])
	end
	if parent and not attach(ent, parent, bone, off) then S.Notice(ply, "#err_attach", 1) end
end)

---------------------------------------------------------------------
-- Saved composites
---------------------------------------------------------------------
local function ensureDir(p)
	local acc = ""
	for part in string.gmatch(p, "[^/]+") do
		acc = (acc == "") and part or (acc .. "/" .. part)
		if not file.IsDir(acc, "DATA") then file.CreateDir(acc) end
	end
end

local function sendList(ply)
	local out = {}
	for _, f in ipairs(file.Find(dir(ply) .. "/*.json", "DATA") or {}) do
		if #out >= 300 then break end
		local t = util.JSONToTable(file.Read(dir(ply) .. "/" .. f, "DATA") or "")
		if istable(t) and istable(t.items) and istable(t.items[1]) then
			out[#out + 1] = { name = string.StripExtension(f), n = #t.items, model = isstring(t.items[1].model) and t.items[1].model or "" }
		end
	end
	net.Start(Net.CompositeListData)
	SPeditor.WriteTable(out)
	net.Send(ply)
end

S.Receive("CompositeList", function(ply) sendList(ply) end)

S.Receive("CompositeSave", function(ply)
	local root = S.ReadOwned(ply)
	local name = SPeditor.SafeName(net.ReadString())
	if not root or S.IsAux(root) then return end
	if name == "" then S.Notice(ply, "#err_scene_name", 1) return end
	-- the part and everything on it, whoever carries goes before what it carries
	local list, indexOf = { root }, { [root] = 1 }
	local i = 1
	while list[i] do
		for _, e in ipairs(S.List(ply)) do
			local a = IsValid(e) and e.SPeditor_Attach
			if a and a.parent == list[i] and not indexOf[e] then
				list[#list + 1] = e
				indexOf[e] = #list
			end
		end
		i = i + 1
	end
	local items = {}
	for k, e in ipairs(list) do
		local it = S.Serialize(e)
		-- what points at objects by their UID means nothing in a file
		it.uid, it.attachUID, it.attachLost, it.aimUID, it.ikUID, it.focusUID = nil, nil, nil, nil, nil, nil
		if it.kind == "effect" then it.on = nil end
		local a = e.SPeditor_Attach
		it.attachTo = k > 1 and a and indexOf[a.parent] or nil
		-- its offset, also where the server works it out itself: another pose, the same place in the hand
		if it.attachTo and a.lpos and not a.wear then it.partOff = { a.lpos.x, a.lpos.y, a.lpos.z, a.lang.p, a.lang.y, a.lang.r } end
		items[k] = it
	end
	ensureDir(dir(ply))
	file.Write(path(ply, name), util.TableToJSON({ version = 1, kind = "composite", items = items }))
	S.Notice(ply, "#cmp_saved|" .. name .. "|" .. #items, 2)
	sendList(ply)
end)

S.Receive("CompositeDelete", function(ply)
	local name = SPeditor.SafeName(net.ReadString())
	if name ~= "" and file.Exists(path(ply, name), "DATA") then file.Delete(path(ply, name)) end
	sendList(ply)
end)

S.Receive("CompositeSpawn", function(ply)
	local name = SPeditor.SafeName(net.ReadString())
	local target = S.ReadOwned(ply)          -- its parts go on this character instead
	local pos, ang = SPeditor.ReadVecF(), SPeditor.ReadAngF()
	local t = name ~= "" and util.JSONToTable(file.Read(path(ply, name), "DATA") or "")
	if not istable(t) or not istable(t.items) or not istable(t.items[1]) then
		S.Notice(ply, "#cmp_missing|" .. name, 1)
		return
	end
	if target then
		if S.IsAux(target) then return end
		pos, ang = S.GetTransform(target)
	end
	if not SPeditor.ValidVec(pos) or not SPeditor.ValidAng(ang) then return end
	local p0, a0 = SPeditor.TableToVec(t.items[1].pos), SPeditor.TableToAng(t.items[1].ang)
	if not p0 or not a0 then return end
	local spawned, new, bad = {}, {}, 0
	for i, it in ipairs(t.items) do
		if i == 1 and target then
			spawned[1] = target
		elseif istable(it) then
			local ip, ia = SPeditor.TableToVec(it.pos), SPeditor.TableToAng(it.ang)
			local done, ent
			if ip and ia then
				local lp, la = WorldToLocal(ip, ia, p0, a0)
				local wp, wa = LocalToWorld(lp, la, pos, ang)
				it.pos, it.ang, it.uid = SPeditor.VecToTable(wp), SPeditor.AngToTable(wa), nil
				done, ent = pcall(S.RestoreItem, ply, it)
			end
			if done and IsValid(ent) then
				spawned[i] = ent
				new[#new + 1] = ent
				local parent = spawned[tonumber(it.attachTo) or 0]
				if parent then
					local off = istable(it.partOff) and #it.partOff == 6 and it.partOff
					if it.attachWear == true then
						attach(ent, parent, S.WEAR)
					elseif off and not it.attachMode then
						local bone = isstring(it.attachBone) and it.attachBone ~= "" and parent:LookupBone(it.attachBone) or -1
						attach(ent, parent, bone, { p = Vector(off[1], off[2], off[3]), a = Angle(off[4], off[5], off[6]) })
					else
						S.AttachByName(ent, parent, it.attachBone, it.attachWear, it.attachMode, it.attachOff)
					end
				end
			else
				bad = bad + 1
			end
		end
	end
	net.Start(Net.CompositeSpawned)
	net.WriteUInt(target and target:EntIndex() or IsValid(spawned[1]) and spawned[1]:EntIndex() or 0, 16)
	net.WriteUInt(#new, 16)
	for _, e in ipairs(new) do net.WriteUInt(e.SPeditor_UID or 0, 32) end
	net.Send(ply)
	S.Notice(ply, bad > 0 and ("#cmp_spawned_skip|" .. name .. "|" .. #new .. "|" .. bad) or ("#cmp_spawned|" .. name .. "|" .. #new), bad > 0 and 0 or 2)
end)
