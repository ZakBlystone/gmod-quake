module("ivp", package.seeall)

IVPCompactSurface_t = Struct({
	VECTOR.mass_center,
	VECTOR.rotation_intertia,
	FLOAT.upper_limit_radius,
	INT32.size_and_max_surface_deviation,
	INT32.offset_ledgetree_root,
	INT32.dummy[3]
})

IVPCompactPolyPoint_t = VECTOR4
IVPCompactEdge_t = Struct({
	UINT32.indices, --start_point_index:16, opposite_index:15, is_virtual:1
})

IVPCompactTriangle_t = Struct({
	UINT32.indices, --tri_index:12, pierce_index:12, material_index:7, is_virtual:1
	IVPCompactEdge_t.c_three_edges[3],
})

IVPCompactLedge_t = Struct({
	INT32.c_point_offset,
	INT32.ledgetree_node_offset,
	UINT32.data,  --has_chilren_flag:2, is_compact_flag:2, dummy:4, size_div_16:24
	INT16.n_triangles,
	INT16.unknown,
})

IVPCompactLedgeTreeNode_t = Struct({
	INT32.offset_right_node,
	INT32.offset_compact_ledge,
	VECTOR.center,
	FLOAT.radius,
	UINT8.box_sizes[3],
	UINT8.free_0,
})

assert( IVPCompactLedge_t.sizeof == 16 )
assert( IVPCompactTriangle_t.sizeof == 16 )

COMPACT_SURFACE_SIZE = 48
COMPACT_EDGE_SIZE = 4
COMPACT_LEDGE_SIZE = 16
COMPACT_TRIANGLE_SIZE = 16
COMPACT_LEDGE_NODE_SIZE = 28
COMPACT_POINT_SIZE = 16