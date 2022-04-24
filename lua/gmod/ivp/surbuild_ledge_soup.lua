module("ivp", package.seeall)

IVP_COMPACT_BOUNDINGBOX_STEP_SIZE = 1.0 / 250.0
P_FLOAT_RES = 1e-6

-- COMPACT SURFACE
local meta = {}
meta.__index = meta

function meta:Init()
    self.mass_center = Vector()
    self.rotation_inertia = Vector()
    self.upper_limit_radius = 0
    self.max_factor_surface_deviation = 0 -- 8
    self.byte_size = 0 -- 24
    self.offset_ledgetree_root = 0

    self.root = nil
    return self
end

function CompactSurface()
    return setmetatable({}, meta):Init()
end

-- Ledge soup builder
local meta = {}
meta.__index = meta

function meta:Init()
    self.dragAreaEpsilon = 0.25
    self.buildOuterConvexHull = false
    self.buildDragAxisAreas = false
    self.buildOptimizedTraceTables = false
    self.pForcedOuterHull = nil
    self.ledges = {}
    self.all_spheres = {}
    self.terminal_spheres = {}
    self.extents_min = Vector(math.huge, math.huge, math.huge)
    self.extents_max = Vector(-math.huge, -math.huge, -math.huge)
    self.smallest_radius = math.huge
    self.longest_axis = 0
    self.num_nodes = 0
    self.num_terminal_spheres = 0

    return self
end

function meta:AddLedge( compact_ledge )
    self.ledges[#self.ledges+1] = compact_ledge
end

function meta:LedgesToBoxesAndSpheres()

    local num_ledges = #self.ledges
    self.num_terminal_spheres = num_ledges

    self.spheres_cluster = {}
    for i=1, self.num_terminal_spheres+1 do
        self.spheres_cluster[#self.spheres_cluster+1] = {}
    end
    self.spheres_cluster[1].next = 2

    local n = 2
    for k, compact_ledge in ipairs(self.ledges) do

        assert(compact_ledge.n_triangles > 0)

        local sphere = {}
        self.all_spheres[#self.all_spheres+1] = sphere

        local min, max = compact_ledge:GetBoundingBox()
        sphere.center = (min + max) / 2
        local rad = max - sphere.center
        sphere.radius = rad:Length()

        util.v_min(self.extents_min, sphere.center, sphere.radius)
        util.v_max(self.extents_max, sphere.center, sphere.radius)

        local work = sphere.radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE
        sphere.box_sizes = Vector(
           math.floor( (max.x - sphere.center.x) / work ) + 1,
           math.floor( (max.y - sphere.center.y) / work ) + 1,
           math.floor( (max.z - sphere.center.z) / work ) + 1)

        sphere.compact_ledge = compact_ledge
        sphere.child_1 = nil
        sphere.child_2 = nil
        sphere.number = n

        self.spheres_cluster[n].previous = n-1
        self.spheres_cluster[n].next = n+1
        self.spheres_cluster[n].sphere = sphere


        self.smallest_radius = math.min(sphere.radius, self.smallest_radius)
        self.terminal_spheres[#self.terminal_spheres+1] = sphere

        n = n + 1

    end

    self.spheres_cluster[n-1].next = 1

    if #self.ledges > 1 then
        local ext = self.extents_max - self.extents_min
        if ext.x < ext.y then
            if ext.y < ext.z then
                self.longest_axis = 3
            else
                self.longest_axis = 2
            end
        else
            if ext.x < ext.z then
                self.longest_axis = 3
            else
                self.longest_axis = 1
            end
        end
    end

end

function meta:GetTerminalListBoundingBox(terminals)

    local ext_min = Vector(math.huge, math.huge, math.huge)
    local ext_max = Vector(-math.huge, -math.huge, -math.huge)

    for _, sphere in ipairs(terminals) do
        local work = sphere.radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE
        local min = sphere.center - sphere.box_sizes * work
        local max = sphere.center + sphere.box_sizes * work
        util.v_min(ext_min, min)
        util.v_min(ext_max, max)
    end

    return ext_min, ext_max

end

function meta:ClusterSpheresRecursively(terminals, depth)

    depth = depth or 0

    print("RECURSE AT: " .. depth)

    if depth > 20 then
        error("MAXXED OUT DEPTH!!!!")
    end

    assert(#terminals > 0)

    if #terminals == 1 then return terminals[1] end

    local ext_min, ext_max = self:GetTerminalListBoundingBox(terminals)
    local new_center = (ext_min + ext_max) / 2
    local new_radius = (ext_max - new_center):Length()
    local work = new_radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE

    local new_sphere = {
        number = 0,
        radius = new_radius,
        center = new_center,
        compact_ledge = nil,
    }

    new_sphere.box_sizes = Vector(
        math.floor( (ext_max.x - new_center.x) / work ) + 1,
        math.floor( (ext_max.y - new_center.y) / work ) + 1,
        math.floor( (ext_max.z - new_center.z) / work ) + 1)

    if #terminals == 2 then
        new_sphere.child_1 = self:ClusterSpheresRecursively( { terminals[1] }, depth+1 )
        new_sphere.child_2 = self:ClusterSpheresRecursively( { terminals[2] }, depth+1 )
        assert(new_sphere.child_1 ~= nil)
        assert(new_sphere.child_2 ~= nil)
        self.num_nodes = self.num_nodes + 1
        return new_sphere
    end

    local left_terminals = {{}, {}, {}}
    local right_terminals = {{}, {}, {}}
    local bounding_difference = {}

    -- Split on each axis
    local exts = ext_max - ext_min
    local axes_order = util.v_orderaxes( exts )
    for _, axis in ipairs(axes_order) do
        local left, right = left_terminals[axis], right_terminals[axis]
        local median = 0
        for _, sphere in ipairs(terminals) do
            median = median + sphere.center[axis]
        end
        median = median / #terminals
       
        local toggle = true

        for k, terminal_sphere in ipairs(terminals) do

            if terminal_sphere.center[axis] < median - P_FLOAT_RES then
                left[#left+1] = terminal_sphere
            elseif terminal_sphere.center[axis] > median + P_FLOAT_RES then
                right[#right+1] = terminal_sphere
            else
                local reference = nil
                if k == #terminals then
                    reference = terminals[k-1]
                else
                    reference = terminals[k+1]
                end

                if reference.center[axis] < median - P_FLOAT_RES then
                    right[#right+1] = terminal_sphere
                    continue
                end

                if reference.center[axis] > median + P_FLOAT_RES then
                    left[#left+1] = terminal_sphere
                    continue
                end

                -- reference on median
                if #left == 0 then left[1] = terminal_sphere continue end
                if #right == 0 then right[1] = terminal_sphere continue end

                if toggle then
                    left[#left+1] = terminal_sphere
                else
                    right[#right+1] = terminal_sphere
                end

                toggle = not toggle

            end

        end

        local left_min, left_max = self:GetTerminalListBoundingBox(left)
        local right_min, right_max = self:GetTerminalListBoundingBox(right)
        local left_ext = util.v_abs(left_max - left_min)
        local right_ext = util.v_abs(right_max - right_min)
        local left_vol = left_ext.x * left_ext.y * left_ext.z
        local right_vol = right_ext.x * right_ext.y * right_ext.z
        bounding_difference[axis] = left_vol + right_vol

    end

    -- Find the best split
    local chosen = 0
    local max_diff = math.huge
    for i=1, 3 do
        if bounding_difference[i] < max_diff then
            if #left_terminals ~= 0 and #right_terminals ~= 0 then
                chosen = i
            end
            max_diff = bounding_difference[i]
        end
    end

    new_sphere.child_1 = self:ClusterSpheresRecursively( left_terminals[chosen], depth+1 )
    new_sphere.child_2 = self:ClusterSpheresRecursively( right_terminals[chosen], depth+1 )

    assert(new_sphere.child_1 ~= nil)
    assert(new_sphere.child_2 ~= nil)

    self.num_nodes = self.num_nodes + 1

    return new_sphere

end

function meta:ClusterSpheresTopDown()

    local terminals = {}
    local next_sphere = self.spheres_cluster[1].next
    while next_sphere ~= 1 do
        terminals[#terminals+1] = self.spheres_cluster[next_sphere].sphere
        next_sphere = self.spheres_cluster[next_sphere].next
    end

    for _, term in ipairs(terminals) do
        print("TERMINAL SPHERE: ", term.center, term.radius)
    end

    self.num_nodes = self.num_terminal_spheres
    self.spheres_cluster[self.spheres_cluster[1].next].sphere = self:ClusterSpheresRecursively(terminals)

end

function meta:Compile()

    self:LedgesToBoxesAndSpheres()
    self:ClusterSpheresTopDown()

end

function SurfaceBuilder_Ledge_Soup()

    return setmetatable({}, meta):Init()

end