-- tests for the hatch logic, see mtt.lua

local CLOSED = "scifi_nodes:black_hatch_closed"
local OPENED = "scifi_nodes:black_hatch_opened"

mtt.register_with_area("hatch: open and close", {
	size = { x = 3, y = 3, z = 3 },
	emerged = true
}, function(pos1, _, callback)
	local pos = vector.add(pos1, { x = 1, y = 1, z = 1 })
	core.set_node(pos, { name = CLOSED, param2 = 1 })

	-- node definitions
	assert(core.registered_nodes[CLOSED].climbable)
	assert(core.registered_nodes[OPENED].climbable)
	assert(core.registered_nodes[OPENED].drop == CLOSED)

	-- open via api, rotation is kept
	assert(scifi_nodes.open_door(pos))
	local node = core.get_node(pos)
	assert(node.name == OPENED)
	assert(node.param2 == 1)
	assert(core.get_node_timer(pos):is_started())

	-- an open hatch can't be opened again
	assert(not scifi_nodes.open_door(pos))

	-- timer closes the hatch
	local on_timer = core.registered_nodes[OPENED].on_timer
	assert(not on_timer(pos))
	node = core.get_node(pos)
	assert(node.name == CLOSED)
	assert(node.param2 == 1)

	callback()
end)

mtt.register_with_area("hatch: stays open while occupied", {
	size = { x = 3, y = 3, z = 3 },
	emerged = true
}, function(pos1, _, callback)
	local player = mtt.join_player("hatch_tester")
	local pos = vector.add(pos1, { x = 1, y = 1, z = 1 })
	core.set_node(pos, { name = CLOSED })
	assert(scifi_nodes.open_door(pos))

	local on_timer = core.registered_nodes[OPENED].on_timer

	-- climbing through: feet below the hatch, body inside
	player:set_pos(vector.add(pos, { x = 0, y = -1, z = 0 }))
	assert(scifi_nodes.player_in_hatch(pos))
	assert(on_timer(pos) == true)
	assert(core.get_node(pos).name == OPENED)

	-- next to the hatch: not occupied
	player:set_pos(vector.add(pos, { x = 1, y = 0, z = 0 }))
	assert(not scifi_nodes.player_in_hatch(pos))
	-- standing in the node above the hatch: not occupied
	player:set_pos(vector.add(pos, { x = 0, y = 0.5, z = 0 }))
	assert(not scifi_nodes.player_in_hatch(pos))

	assert(not on_timer(pos))
	assert(core.get_node(pos).name == CLOSED)

	mtt.leave_player("hatch_tester")
	callback()
end)

mtt.register_with_area("hatch: access card and mesecons", {
	size = { x = 3, y = 3, z = 3 },
	emerged = true
}, function(pos1, _, callback)
	local player = mtt.join_player("hatch_tester2")
	local pos = vector.add(pos1, { x = 1, y = 1, z = 1 })
	core.set_node(pos, { name = CLOSED })
	core.get_meta(pos):set_string("access", core.serialize({ abc123 = "Alice" }))

	local def = core.registered_nodes[CLOSED]

	-- restricted: mesecon signal and api are refused
	def.mesecons.effector.action_on(pos, core.get_node(pos), { x = 1, y = 0, z = 0 })
	assert(core.get_node(pos).name == CLOSED)
	-- note: open_door() reports success as long as the node is a door, even if access is denied
	scifi_nodes.open_door(pos)
	assert(core.get_node(pos).name == CLOSED)

	-- restricted: rightclick without card is refused
	def.on_rightclick(pos, core.get_node(pos), player, ItemStack(""))
	assert(core.get_node(pos).name == CLOSED)

	-- restricted: rightclick with matching card opens, metadata survives
	local card = ItemStack("scifi_nodes:access_card")
	card:get_meta():set_string("id", "abc123")
	def.on_rightclick(pos, core.get_node(pos), player, card)
	assert(core.get_node(pos).name == OPENED)
	assert(core.get_meta(pos):get_string("access") ~= "")

	-- unrestricted: mesecon signal opens
	core.set_node(pos, { name = CLOSED })
	def.mesecons.effector.action_on(pos, core.get_node(pos), { x = 1, y = 0, z = 0 })
	assert(core.get_node(pos).name == OPENED)

	mtt.leave_player("hatch_tester2")
	callback()
end)

mtt.register_with_area("hatch: placement", {
	size = { x = 3, y = 3, z = 3 },
	emerged = true
}, function(pos1, _, callback)
	local player = mtt.join_player("hatch_tester3")
	local pos = vector.add(pos1, { x = 1, y = 1, z = 1 })
	local below = vector.add(pos, { x = 0, y = -1, z = 0 })
	core.set_node(pos, { name = "air" })
	core.set_node(below, { name = "scifi_nodes:grey" })

	-- looking down and towards -x: only the yaw counts, the hatch lies flat
	player:set_look_horizontal(math.pi / 2)
	player:set_look_vertical(math.pi / 2 - 0.1)

	local pt = { type = "node", under = below, above = pos }
	local stack = core.registered_nodes[CLOSED].on_place(ItemStack(CLOSED), player, pt)
	local node = core.get_node(pos)
	assert(node.name == CLOSED)
	assert(node.param2 >= 0 and node.param2 <= 3)
	assert(node.param2 == core.dir_to_facedir(player:get_look_dir()))
	assert(stack:is_empty())

	mtt.leave_player("hatch_tester3")
	callback()
end)
