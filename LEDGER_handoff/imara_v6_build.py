import bpy, bmesh, math, random
from mathutils import Vector, Matrix

# ============================================================
# IMARA v6 — organic rebuild (skin-modifier body, lofted coat)
# Character faces -Y. Character's right = -X (sheer side), left = +X (wool side).
# ============================================================

random.seed(7)
PREFIX = "Imara_"

# ---------- clean previous Imara ----------
for o in list(bpy.data.objects):
    if o.name.startswith(PREFIX):
        bpy.data.objects.remove(o, do_unlink=True)
try:
    bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)
except Exception:
    pass

scene = bpy.context.scene
root = bpy.data.objects.new(PREFIX + "Root", None)
scene.collection.objects.link(root)

# ---------- materials ----------
def principled(name, color, rough=0.8, metal=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m, nt, b

def add_bump(nt, bsdf, scale, strength):
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = scale
    nz.inputs["Detail"].default_value = 6.0
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = strength
    bp.inputs["Distance"].default_value = 0.002
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    nt.links.new(nz.outputs["Fac"], bp.inputs["Height"])
    nt.links.new(bp.outputs["Normal"], bsdf.inputs["Normal"])

M_skin, _, _ = principled("Imara6_Skin", (0.42, 0.28, 0.20), 0.55)
M_wool, nt, b = principled("Imara6_Wool", (0.050, 0.044, 0.038), 0.95)
add_bump(nt, b, 180.0, 0.25)
M_shirt, _, _ = principled("Imara6_Shirt", (0.040, 0.046, 0.055), 0.85)
M_trouser, _, _ = principled("Imara6_Trouser", (0.030, 0.028, 0.026), 0.9)
M_boot, _, _ = principled("Imara6_Boot", (0.018, 0.015, 0.013), 0.55)
M_glove, _, _ = principled("Imara6_Glove", (0.020, 0.018, 0.016), 0.6)
M_hair, _, _ = principled("Imara6_Hair", (0.022, 0.016, 0.012), 0.6)
M_eyes, _, _ = principled("Imara6_EyeShadow", (0.035, 0.022, 0.020), 0.9)
M_lip, _, _ = principled("Imara6_Lip", (0.22, 0.10, 0.08), 0.6)
M_undereye, _, _ = principled("Imara6_UnderEye", (0.27, 0.16, 0.13), 0.7)
M_scar, _, _ = principled("Imara6_Scar", (0.62, 0.48, 0.40), 0.5)
M_brass, _, _ = principled("Imara6_LocketBrass", (0.55, 0.38, 0.18), 0.32, metal=0.9)
M_seam, _, _ = principled("Imara6_LocketSeam", (0.10, 0.06, 0.03), 0.5, metal=0.5)

# sheer "unravelling static": pale cool fabric, noise-driven alpha that frays toward the hem
M_sheer, nt, b = principled("Imara6_SheerStatic", (0.50, 0.53, 0.59), 0.5)
try:
    M_sheer.surface_render_method = 'DITHERED'
except Exception:
    pass
tc = nt.nodes.new("ShaderNodeTexCoord")
nz = nt.nodes.new("ShaderNodeTexNoise")
nz.inputs["Scale"].default_value = 70.0
nz.inputs["Detail"].default_value = 4.0
nz.inputs["Roughness"].default_value = 0.65
ramp = nt.nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].position = 0.46
ramp.color_ramp.elements[0].color = (0.18, 0.18, 0.18, 1)
ramp.color_ramp.elements[1].position = 0.53
ramp.color_ramp.elements[1].color = (0.72, 0.72, 0.72, 1)
sep = nt.nodes.new("ShaderNodeSeparateXYZ")
fray = nt.nodes.new("ShaderNodeMapRange")          # world-height fade: fuller near shoulders, thinner at hem
fray.inputs["From Min"].default_value = 0.35
fray.inputs["From Max"].default_value = 1.30
fray.inputs["To Min"].default_value = 0.35
fray.inputs["To Max"].default_value = 1.0
mul = nt.nodes.new("ShaderNodeMath"); mul.operation = 'MULTIPLY'
mp = nt.nodes.new("ShaderNodeMapping")
mp.inputs["Scale"].default_value = (1.0, 1.0, 0.12)
nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
nt.links.new(nz.outputs["Fac"], ramp.inputs["Fac"])
nt.links.new(tc.outputs["Object"], sep.inputs["Vector"])
nt.links.new(sep.outputs["Z"], fray.inputs["Value"])
nt.links.new(ramp.outputs["Color"], mul.inputs[0])
nt.links.new(fray.outputs["Result"], mul.inputs[1])
nt.links.new(mul.outputs["Value"], b.inputs["Alpha"])

# extraction fingers: warm skin that turns to memory-gold toward the tips (canon: translucent fingertips)
M_extract = bpy.data.materials.new("Imara6_ExtractionFinger")
M_extract.use_nodes = True
nt = M_extract.node_tree
b = nt.nodes["Principled BSDF"]
b.inputs["Base Color"].default_value = (0.46, 0.30, 0.21, 1)
b.inputs["Roughness"].default_value = 0.5
out = nt.nodes["Material Output"]
em = nt.nodes.new("ShaderNodeEmission")
em.inputs["Color"].default_value = (1.0, 0.70, 0.22, 1)
em.inputs["Strength"].default_value = 6.0
tc = nt.nodes.new("ShaderNodeTexCoord")
sep = nt.nodes.new("ShaderNodeSeparateXYZ")
mr = nt.nodes.new("ShaderNodeMapRange")
mr.inputs["From Min"].default_value = 0.45
mr.inputs["From Max"].default_value = 0.95
mix = nt.nodes.new("ShaderNodeMixShader")
nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
nt.links.new(mr.outputs["Result"], mix.inputs[0])
nt.links.new(b.outputs["BSDF"], mix.inputs[1])
nt.links.new(em.outputs["Emission"], mix.inputs[2])
nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])

# ---------- helpers ----------
def new_obj(name, mesh):
    o = bpy.data.objects.new(PREFIX + name, mesh)
    scene.collection.objects.link(o)
    o.parent = root
    return o

def smooth(o):
    for p in o.data.polygons:
        p.use_smooth = True

def skin_object(name, verts, edges, radii, root_index, material, subsurf=2):
    me = bpy.data.meshes.new(PREFIX + name + "_mesh")
    me.from_pydata(verts, edges, [])
    o = new_obj(name, me)
    sk = o.modifiers.new("Skin", 'SKIN')
    sk.use_smooth_shade = True
    sv = me.skin_vertices[0].data
    for i, r in enumerate(radii):
        sv[i].radius = r
    sv[root_index].use_root = True
    ss = o.modifiers.new("Subsurf", 'SUBSURF')
    ss.levels = subsurf
    ss.render_levels = subsurf
    me.materials.append(material)
    return o

def limb(name, p1, p2, r1, r2, material, seg=12):
    p1 = Vector(p1); p2 = Vector(p2); d = p2 - p1
    me = bpy.data.meshes.new(PREFIX + name + "_mesh")
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                          radius1=r1, radius2=r2, depth=d.length)
    bm.to_mesh(me); bm.free()
    o = new_obj(name, me)
    o.location = (p1 + p2) / 2
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    me.materials.append(material)
    smooth(o)
    return o

def blob(name, loc, scale, material, rot=(0, 0, 0), seg=24, rings=12):
    me = bpy.data.meshes.new(PREFIX + name + "_mesh")
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    bm.to_mesh(me); bm.free()
    o = new_obj(name, me)
    o.location = loc; o.scale = scale; o.rotation_euler = rot
    me.materials.append(material)
    smooth(o)
    return o

# ---------- skeleton (slight hunch: upper back rounds, neck + head jut forward) ----------
PELVIS = (0.0, 0.000, 0.950)
WAIST = (0.0, 0.006, 1.080)
CHEST_LO = (0.0, 0.022, 1.220)
CHEST = (0.0, 0.040, 1.335)
NECK_BASE = (0.0, 0.004, 1.430)
SH_R, EL_R, WR_R = (-0.165, -0.008, 1.398), (-0.240, 0.010, 1.140), (-0.300, -0.060, 0.930)   # extraction arm, held out
SH_L, EL_L, WR_L = (0.165, -0.008, 1.398), (0.212, 0.026, 1.140), (0.232, 0.004, 0.905)

# torso + both arms = the dark undershirt
skin_object("Torso",
    [PELVIS, WAIST, CHEST_LO, CHEST, NECK_BASE, SH_R, EL_R, WR_R, SH_L, EL_L, WR_L],
    [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5), (5, 6), (6, 7), (3, 8), (8, 9), (9, 10)],
    [(0.135, 0.100), (0.112, 0.084), (0.128, 0.090), (0.134, 0.094), (0.058, 0.054),
     (0.052, 0.050), (0.041, 0.040), (0.031, 0.030), (0.052, 0.050), (0.041, 0.040), (0.031, 0.030)],
    0, M_shirt)

skin_object("Legs",
    [(0.0, 0.0, 0.940), (-0.086, 0.0, 0.880), (-0.094, -0.014, 0.500), (-0.097, 0.014, 0.120),
     (0.086, 0.0, 0.880), (0.094, -0.014, 0.500), (0.097, 0.014, 0.120)],
    [(0, 1), (1, 2), (2, 3), (0, 4), (4, 5), (5, 6)],
    [(0.130, 0.095), (0.084, 0.080), (0.056, 0.054), (0.043, 0.042), (0.084, 0.080), (0.056, 0.054), (0.043, 0.042)],
    0, M_trouser)

NECK_TOP = Vector((0.0, -0.046, 1.508))
skin_object("Neck", [(0.0, 0.004, 1.415), tuple(NECK_TOP)], [(0, 1)],
            [(0.052, 0.050), (0.046, 0.045)], 0, M_skin)

# ---------- boots ----------
for side, sx in (("R", -1), ("L", 1)):
    limb("BootShaft_" + side, (sx * 0.097, 0.014, 0.21), (sx * 0.097, 0.012, 0.05), 0.050, 0.054, M_boot, seg=16)
    me = bpy.data.meshes.new(PREFIX + "BootFoot_" + side + "_mesh")
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0); bm.to_mesh(me); bm.free()
    o = new_obj("BootFoot_" + side, me)
    o.location = (sx * 0.097, -0.045, 0.042); o.scale = (0.095, 0.250, 0.084)
    o.modifiers.new("Subsurf", 'SUBSURF').levels = 2
    o.modifiers["Subsurf"].render_levels = 2
    me.materials.append(M_boot); smooth(o)

# ---------- head: one mesh, pivot at neck top, tilted forward (tired, burdened) ----------
me = bpy.data.meshes.new(PREFIX + "Head_mesh")
me.materials.append(M_skin); me.materials.append(M_hair)
me.materials.append(M_eyes); me.materials.append(M_lip); me.materials.append(M_undereye)
bm = bmesh.new()

def part(kind, loc, scale, mat_index, rot=None, seg=24, rings=14, **kw):
    m = Matrix.Translation(loc)
    if rot is not None:
        m = m @ rot
    m = m @ Matrix.Diagonal((*scale, 1.0))
    if kind == "sphere":
        res = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0, matrix=m)
    else:
        res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg,
                                    radius1=kw["r1"], radius2=kw["r2"], depth=kw["depth"], matrix=m)
    faces = set()
    for v in res["verts"]:
        faces.update(v.link_faces)
    for f in faces:
        f.material_index = mat_index

# cranium + jaw as ONE deformed sphere (no intersection seams)
res = bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=1.0)
for v in res["verts"]:
    x, y, z = v.co
    if z < 0:
        x *= 1.0 - 0.30 * (-z) ** 1.3          # jaw taper
        y *= 1.0 - 0.10 * (-z)
        if y < 0:
            y -= 0.06 * (-z) * (-y)             # chin forward a touch
    if y < -0.35:
        y *= 0.95                               # flatter face plane
    v.co = (x * 0.086, -0.042 + y * 0.104, 0.092 + z * 0.118)
for f in {f for v in res["verts"] for f in v.link_faces}:
    f.material_index = 0

def feature(loc, scale, mat_index, rot=None, seg=16, rings=8):
    part("sphere", loc, scale, mat_index, rot=rot, seg=seg, rings=rings)

nose_base, nose_tip = Vector((0, -0.127, 0.094)), Vector((0, -0.150, 0.068))
nd = nose_tip - nose_base
part("cone", tuple((nose_base + nose_tip) / 2), (1, 1, 1), 0,
     rot=nd.to_track_quat('Z', 'Y').to_matrix().to_4x4(), seg=12, r1=0.0105, r2=0.0055, depth=nd.length * 0.9)
for sx in (-1, 1):
    feature((sx * 0.031, -0.1285, 0.104), (0.0125, 0.0035, 0.0055), 2)                                   # eyes
    feature((sx * 0.031, -0.1270, 0.095), (0.0140, 0.0030, 0.0045), 4)                                   # tired under-eye
    feature((sx * 0.033, -0.1255, 0.1215), (0.0165, 0.0030, 0.0030), 1,
            rot=Matrix.Rotation(math.radians(-sx * 9), 4, 'Y'))                                          # brows, inner ends raised
feature((0, -0.1235, 0.045), (0.0175, 0.0035, 0.0028), 3)                                                 # mouth
part("sphere", (0, -0.029, 0.110), (0.093, 0.106, 0.104), 1, seg=48, rings=24)                          # hair, pulled back
part("sphere", (0, 0.074, 0.050), (0.044, 0.038, 0.040), 1, seg=24, rings=12)                          # low bun
bm.to_mesh(me); bm.free()
head = new_obj("Head", me)
smooth(head)
hs = head.modifiers.new('Subsurf', 'SUBSURF'); hs.levels = 1; hs.render_levels = 2
head.location = NECK_TOP
head.rotation_euler = (math.radians(15), 0, 0)

# ---------- hands ----------
def hand_frame(wrist, elbow, palm_normal_hint):
    d = (Vector(wrist) - Vector(elbow)).normalized()
    n = Vector(palm_normal_hint)
    n = (n - n.dot(d) * d).normalized()
    z = -d
    y = -n
    x = y.cross(z).normalized()
    y = z.cross(x).normalized()
    M = Matrix((x, y, z)).transposed().to_4x4()
    M.translation = Vector(wrist)
    return M

# right: extraction hand, open, palm forward, fingers slightly spread and curled
H = hand_frame(WR_R, EL_R, (0, -1, 0))
P = lambda v: tuple(H @ Vector(v))
blob("HandBare_R", P((0, 0, -0.050)), (0.041, 0.016, 0.050), M_skin,
     rot=H.to_3x3().to_euler())
for nm, dx, ln, spl in (("Index", -0.026, 0.066, -0.010), ("Middle", -0.009, 0.074, -0.003),
                        ("Ring", 0.009, 0.069, 0.004), ("Pinky", 0.025, 0.054, 0.012)):
    limb("Finger_%s_R" % nm, P((dx, 0, -0.088)), P((dx + spl, -0.014, -0.088 - ln)), 0.0092, 0.0068, M_extract)
limb("Thumb_R", P((-0.034, -0.008, -0.040)), P((-0.068, -0.030, -0.084)), 0.0120, 0.0082, M_extract)
for i, (zz, ang) in enumerate(((-0.036, 22), (-0.060, -14))):
    o = blob("HandScar%d_R" % i, P((0.004, -0.0165, zz)), (0.024, 0.0025, 0.0028), M_scar,
             rot=(H.to_3x3() @ Matrix.Rotation(math.radians(ang), 3, 'Y')).to_euler())

# left: fingerless glove, hangs relaxed, palm toward the body
H = hand_frame(WR_L, EL_L, (-1, 0, 0))
P = lambda v: tuple(H @ Vector(v))
blob("HandGlove_L", P((0, 0, -0.050)), (0.042, 0.018, 0.052), M_glove, rot=H.to_3x3().to_euler())
for nm, dx, ln in (("Index", -0.025, 0.050), ("Middle", -0.008, 0.056), ("Ring", 0.009, 0.052), ("Pinky", 0.025, 0.042)):
    limb("GloveFinger_%s_L" % nm, P((dx, 0, -0.088)), P((dx, -0.006, -0.110)), 0.0098, 0.0092, M_glove)
    limb("FingerTip_%s_L" % nm, P((dx, -0.006, -0.108)), P((dx, -0.014, -0.088 - ln)), 0.0086, 0.0068, M_skin)

# ---------- coat: lofted, open V collar, split hem, ragged sheer half ----------
key = [  # z, rx, ry, cy
    (1.478, 0.100, 0.090, 0.000),
    (1.448, 0.190, 0.120, 0.012),
    (1.405, 0.236, 0.136, 0.024),
    (1.300, 0.218, 0.146, 0.040),
    (1.200, 0.200, 0.138, 0.030),
    (1.100, 0.190, 0.131, 0.018),
    (0.950, 0.214, 0.150, 0.010),
    (0.820, 0.236, 0.162, 0.013),
    (0.700, 0.252, 0.172, 0.016),
    (0.580, 0.272, 0.188, 0.020),
    (0.470, 0.290, 0.202, 0.024),
]
def lerp_ring(z):
    for (z1, *a), (z2, *b2) in zip(key, key[1:]):
        if z2 <= z <= z1:
            t = (z1 - z) / (z1 - z2)
            return (z, *[p + (q - p) * t for p, q in zip(a, b2)])
    return None
zs = sorted({k[0] for k in key} | {round(1.478 - 0.018 * i, 4) for i in range(17)} |
            {round(0.47 + 0.03 * i, 4) for i in range(11)}, reverse=True)
rings = [lerp_ring(z) for z in zs if lerp_ring(z)]
N = 64
def opening_half_angle(z):
    if z >= 1.190:
        return math.radians(46.0) * min(1.0, (z - 1.190) / (1.478 - 1.190))
    if z <= 0.760:
        return math.radians(15.0) * min(1.0, (0.760 - z) / (0.760 - 0.470))
    return 0.0

me = bpy.data.meshes.new(PREFIX + "Coat_mesh")
me.materials.append(M_wool); me.materials.append(M_sheer)
bm = bmesh.new()
front = -math.pi / 2
grid = []
for ri, (z, rx, ry, cy) in enumerate(rings):
    h = opening_half_angle(z)                       # edge vertices sit EXACTLY on the opening line -> clean V, clean split
    row = []
    for j in range(N):
        phi = front + h + (2 * math.pi - 2 * h) * j / (N - 1)
        x = rx * math.cos(phi)
        y = cy + ry * math.sin(phi)
        zz = z
        if ri == len(rings) - 1 and x < -0.02:        # ragged, unravelling hem on the sheer side
            zz = z + random.uniform(0.0, 0.17)
        elif ri == len(rings) - 2 and x < -0.02:
            zz = z + random.uniform(0.0, 0.05)
        row.append(bm.verts.new((x, y, zz)))
    grid.append(row)
for ri in range(len(rings) - 1):
    for j in range(N - 1):
        f = bm.faces.new((grid[ri][j], grid[ri][j + 1], grid[ri + 1][j + 1], grid[ri + 1][j]))
        f.material_index = 0 if f.calc_center_median().x >= 0 else 1
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)   # closes the front where the coat is buttoned
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
outward = 0
for f in bm.faces:
    c = f.calc_center_median()
    outward += 1 if f.normal.dot(Vector((c.x, c.y - 0.02, 0.0))) > 0 else -1
if outward < 0:
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
bm.to_mesh(me); bm.free()
coat = new_obj("Coat", me)
sol = coat.modifiers.new("Solidify", 'SOLIDIFY'); sol.thickness = 0.012; sol.offset = 1.0
ss = coat.modifiers.new("Subsurf", 'SUBSURF'); ss.levels = 1; ss.render_levels = 2
smooth(coat)

# sleeves: heavy wool full-length on the left; sheer, fraying short on the right
skin_object("Sleeve_Wool_L", [(0.168, -0.008, 1.402), EL_L, (0.231, 0.006, 0.915)], [(0, 1), (1, 2)],
            [(0.070, 0.068), (0.060, 0.058), (0.054, 0.052)], 0, M_wool)
mid_fore_R = tuple(Vector(EL_R) + 0.55 * (Vector(WR_R) - Vector(EL_R)))
skin_object("Sleeve_Sheer_R", [(-0.168, -0.008, 1.402), EL_R, mid_fore_R], [(0, 1), (1, 2)],
            [(0.068, 0.066), (0.058, 0.056), (0.052, 0.050)], 0, M_sheer)

# asymmetric collar: stands tall on the wool side only
me = bpy.data.meshes.new(PREFIX + "Collar_Wool_L_mesh")
bm = bmesh.new()
top = []; bot = []
arc = [math.radians(a) for a in range(-40, 118, 6)]      # wool half, wrapping from the front-left around the back
for a in arc:
    bot.append(bm.verts.new((0.098 * math.cos(a), 0.002 + 0.086 * math.sin(a), 1.462)))
    top.append(bm.verts.new((0.090 * math.cos(a), -0.004 + 0.080 * math.sin(a), 1.545)))
for i in range(len(arc) - 1):
    bm.faces.new((bot[i], bot[i + 1], top[i + 1], top[i]))
bm.to_mesh(me); bm.free()
collar = new_obj("Collar_Wool_L", me)
collar.modifiers.new("Solidify", 'SOLIDIFY').thickness = 0.014
collar.modifiers.new("Subsurf", 'SUBSURF').levels = 1
me.materials.append(M_wool); smooth(collar)

# ---------- locket: ray-cast onto the real chest surface so the chain lies ON her, not inside anything ----------
dg = bpy.context.evaluated_depsgraph_get()
torso = bpy.data.objects[PREFIX + "Torso"]
neck = bpy.data.objects[PREFIX + "Neck"]

def surface_y(x, z, objs, fallback):
    best = None
    for o in objs:
        ok, loc, nrm, idx = o.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)), depsgraph=dg)
        if ok and (best is None or loc.y < best):
            best = loc.y
    return best if best is not None else fallback

chain_pts = []
prev = -0.07
for x, z in ((0.000, 1.338), (0.010, 1.360), (0.022, 1.392), (0.034, 1.422), (0.042, 1.448)):
    prev = surface_y(x, z, [torso, neck], prev + 0.005) - 0.005
    chain_pts.append((x, prev, z))
back = [(0.054, -0.022, 1.468), (0.032, 0.026, 1.472), (0.0, 0.036, 1.472), (-0.032, 0.026, 1.472), (-0.054, -0.022, 1.468)]
right = [(-x, y, z) for (x, y, z) in reversed(chain_pts[1:])]
path = chain_pts + back + right
cd = bpy.data.curves.new(PREFIX + "Chain_curve", type='CURVE')
cd.dimensions = '3D'; cd.bevel_depth = 0.0028; cd.bevel_resolution = 2
sp = cd.splines.new('POLY'); sp.points.add(len(path) - 1)
for i, p in enumerate(path):
    sp.points[i].co = (*p, 1.0)
sp.use_cyclic_u = True
cd.materials.append(M_brass)
chain = new_obj("LocketChain", cd)

ly = surface_y(0.0, 1.300, [torso], -0.08)
blob("Locket_Rim", (0.0, ly - 0.010, 1.300), (0.024, 0.009, 0.030), M_brass, rot=(math.radians(-6), 0, math.radians(4)))
blob("Locket_Face", (0.0, ly - 0.016, 1.300), (0.019, 0.005, 0.024), M_brass, rot=(math.radians(-6), 0, math.radians(4)))
me = bpy.data.meshes.new(PREFIX + "Locket_Seam_mesh")
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=False, cap_tris=False, segments=32, radius1=0.0205, radius2=0.0205, depth=0.0015,
                      matrix=Matrix.Diagonal((1.0, 1.25, 1.0, 1.0)))
bm.to_mesh(me); bm.free()
seam = new_obj("Locket_Seam", me)
seam.location = (0.0, ly - 0.0215, 1.300)
seam.rotation_euler = (math.radians(84), 0, math.radians(4))
me.materials.append(M_seam)

bpy.context.view_layer.update()
names = sorted(o.name for o in bpy.data.objects if o.name.startswith(PREFIX))
result = {
    "imara_objects": len(names),
    "chest_surface_y_at_locket": round(ly, 4),
    "chain_front_points": [tuple(round(c, 3) for c in p) for p in chain_pts],
}
