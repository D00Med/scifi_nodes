-- horizontal floor/ceiling hatches
-- single node, always lies flat, opens downwards and is climbable

local mesecon_only = core.settings:get_bool("scifi_nodes.doors_open_with_mesecon_only", false)

local hatches = {
	{base_name = "Doom", sound = "scifi_nodes_door_normal"},
	{base_name = "black", sound = "scifi_nodes_door_normal"},
	{base_name = "white", sound = "scifi_nodes_door_normal"},
	{base_name = "green", sound = "scifi_nodes_door_normal"},
	{base_name = "blue", sound = "scifi_nodes_door_normal"}
}

-- flat slab lying on the ground, underside flush with the node below
local closed_box = {-0.5, -0.5, -0.5, 0.5, -0.375, 0.5}
-- panel hanging down at the hinge side (+z for param2 = 0)
local opened_box = {-0.5, -0.5, 0.375, 0.5, 0.5, 0.5}

local mesecon_rules = {
	-- same level
	{x=1, y=0, z=0}, {x=-1, y=0, z=0}, {x=0, y=0, z=1}, {x=0, y=0, z=-1},
	-- room above (pressure plates / buttons next to the hatch)
	{x=1, y=1, z=0}, {x=-1, y=1, z=0}, {x=0, y=1, z=1}, {x=0, y=1, z=-1},
	-- shaft below (buttons on the shaft walls)
	{x=1, y=-1, z=0}, {x=-1, y=-1, z=0}, {x=0, y=-1, z=1}, {x=0, y=-1, z=-1},
}

-- returns true if a player's body overlaps the hatch node
function scifi_nodes.player_in_hatch(pos)
	for _, player in ipairs(core.get_connected_players()) do
		local p = player:get_pos()
		if p and math.abs(p.x - pos.x) < 0.8 and math.abs(p.z - pos.z) < 0.8
			and p.y > pos.y - 1.8 and p.y < pos.y + 0.5 then
			return true
		end
	end
	return false
end

local function no_rotate()
	return false
end

local function on_place(itemstack, placer, pointed_thing)
	-- yaw-only facedir (0..3): the hatch always lies flat
	local param2 = 0
	if placer and placer:is_player() then
		param2 = core.dir_to_facedir(placer:get_look_dir())
	end
	-- handles the pointed node's on_rightclick, protection, buildable_to and creative mode
	return core.item_place(itemstack, placer, pointed_thing, param2)
end

for _, def in ipairs(hatches) do
	local base_name = def.base_name
	local closed = "scifi_nodes:" .. base_name .. "_hatch_closed"
	local opened = "scifi_nodes:" .. base_name .. "_hatch_opened"
	local door = "scifi_nodes:" .. base_name .. "_door_closed"
	-- the hinge is drawn on the image top, which is the +Z edge on the top face
	local tex = "scifi_nodes_hatch_" .. base_name .. ".png"
	local underside = tex .. "^[colorize:#000000:60"
	-- the bottom face is mapped the other way round: rotate to keep the hinge on +Z
	local underside_closed = underside .. "^[transformR180"
	local edge = "scifi_nodes_door_" .. base_name .. "_edge.png"

	local function play_sound(pos)
		core.sound_play(def.sound, {
			max_hear_distance = 16,
			pos = pos,
			gain = 1.0
		}, true)
	end

	local function open_hatch(pos, node, player, itemstack)
		if not scifi_nodes.door_check_access_card(pos, itemstack or ItemStack(""), player) then
			return
		end

		play_sound(pos)
		core.swap_node(pos, {name = opened, param2 = node.param2})
		core.get_node_timer(pos):start(3)
	end

	local function on_timer(pos)
		if scifi_nodes.player_in_hatch(pos) then
			-- never close on somebody, try again later
			return true
		end

		local node = core.get_node(pos)
		play_sound(pos)
		core.swap_node(pos, {name = closed, param2 = node.param2})
	end

	core.register_node(closed, {
		description = base_name .. " hatch",
		inventory_image = tex,
		wield_image = tex,
		tiles = {tex, underside_closed, edge, edge, edge, edge},
		drawtype = "nodebox",
		paramtype = "light",
		paramtype2 = "facedir",
		node_box = {
			type = "fixed",
			fixed = closed_box
		},
		climbable = true,
		groups = {
			cracky = 3,
			dig_generic = 3,
			scifi_nodes_door = 1
		},
		is_ground_content = false,
		sounds = scifi_nodes.node_sound_metal_defaults(),
		on_place = on_place,
		on_rotate = no_rotate,
		on_rightclick = (not mesecon_only) and open_hatch or nil,
		_open = open_hatch,
		mesecons = {
			effector = {
				rules = mesecon_rules,
				-- mesecons passes (pos, node, rule): don't forward the rule as "player"
				action_on = function(pos, node)
					open_hatch(pos, node)
				end
			}
		}
	})

	core.register_node(opened, {
		-- swung down on its +Z hinge: the former top faces -Z (into the shaft),
		-- the underside faces +Z (against the wall)
		tiles = {
			edge, edge, edge, edge,
			underside .. "^[transformR180",
			tex .. "^[transformR180"
		},
		drawtype = "nodebox",
		paramtype = "light",
		paramtype2 = "facedir",
		node_box = {
			type = "fixed",
			fixed = opened_box
		},
		climbable = true,
		drop = closed,
		groups = {
			cracky = 3,
			dig_generic = 3,
			scifi_nodes_door = 1,
			not_in_creative_inventory = 1
		},
		is_ground_content = false,
		sounds = scifi_nodes.node_sound_metal_defaults(),
		on_rotate = no_rotate,
		on_timer = on_timer
	})

	core.register_craft({
		output = closed,
		recipe = {
			{door, "scifi_nodes:grey"}
		}
	})
end
