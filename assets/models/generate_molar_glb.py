"""
High-Fidelity Anatomical Posterior Mandibular First Molar (Tooth 36) Generator.
Creates an anatomically accurate 3D mesh with:
- 5 realistic occlusal cusps: Mesiobuccal, Distobuccal, Distal, Mesiolingual, Distolingual.
- Natural triangular ridges, central fossa, and developmental grooves.
- Mesial and distal marginal ridges.
- Cervical constriction and buccal cervical ridge.
- Anatomically bifurcated roots (Mesial and Distal roots with longitudinal depressions).
- Multi-layered anatomical shading: Enamel, Groove Staining, Dentin, and Cementum.
- Completely smooth normals and consistent, quad-based manifold topology.
Outputs a valid, standalone GLTF 2.0 Binary (.glb) asset.
"""
import struct
import json
import math
import os

def create_high_detail_molar():
    vertices = []
    normals = []
    colors = []
    uvs = []
    indices = []

    # Resolution settings for high-density, smooth anatomical model
    R_RINGS = 36    # Concentric occlusal rings from central pit to marginal perimeter
    SECTORS = 72    # Circumferential sectors
    WALL_LAYERS = 24 # Crown axial wall layers (occlusal margin to CEJ)
    ROOT_LAYERS = 36 # Root layers (CEJ to root apices)

    # Coordinates convention (Three.js standard):
    # X = Mesiodistal axis (-1.05 Mesial to +1.05 Distal)
    # Y = Vertical apico-occlusal axis (-1.65 Root Apices to +0.85 Cusp peaks)
    # Z = Buccolingual axis (+0.95 Buccal to -0.95 Lingual)

    # -------------------------------------------------------------
    # 1. OCCLUSAL SURFACE (Cusps, Fossa, Grooves, Marginal Ridges)
    # -------------------------------------------------------------
    occlusal_start = len(vertices)

    for r_i in range(R_RINGS + 1):
        r_frac = r_i / R_RINGS  # 0 at central fossa, 1 at marginal ridge perimeter
        
        for s_j in range(SECTORS):
            angle = s_j * 2.0 * math.pi / SECTORS
            cos_a = math.cos(angle)
            sin_a = math.sin(angle)

            # Anatomical trapezoidal-rhomboid occlusal outline for Mandibular 1st Molar:
            # Buccal is +Z, Lingual is -Z, Mesial is -X, Distal is +X
            # Mesiodistal width (~11mm) is slightly larger than buccolingual (~10.5mm)
            # Mesial side is slightly wider buccolingually than distal side (tapering distally)
            distal_taper = 1.0 - 0.08 * (cos_a if cos_a > 0 else 0)
            rx = 1.12 * (1.0 + 0.05 * math.sin(angle * 2.0))
            rz = 0.98 * distal_taper * (1.0 - 0.04 * math.sin(angle))

            x = r_frac * rx * cos_a
            z = r_frac * rz * sin_a

            # --- ANATOMICAL CUSP MODELING ---
            # 5 Cusps of Mandibular First Molar:
            # 1. Mesiolingual (ML): highest, sharpest cusp (x=-0.48, z=-0.50)
            # 2. Distolingual (DL): second highest, sharp (x=0.45, z=-0.48)
            # 3. Mesiobuccal (MB): wide, rounded, prominent (x=-0.54, z=0.46)
            # 4. Distobuccal (DB): rounded, slightly smaller (x=0.18, z=0.48)
            # 5. Distal (D): smallest cusp, rounded at distobuccal line angle (x=0.68, z=0.35)

            d_ml = math.hypot(x - (-0.48), z - (-0.50))
            d_dl = math.hypot(x - (0.45), z - (-0.48))
            d_mb = math.hypot(x - (-0.54), z - (0.46))
            d_db = math.hypot(x - (0.18), z - (0.48))
            d_d  = math.hypot(x - (0.68), z - (0.35))

            # Heights with smooth natural cubic/Gaussian falloff (sloping triangular ridges)
            h_ml = 0.88 * math.exp(- (d_ml / 0.36)**2)
            h_dl = 0.80 * math.exp(- (d_dl / 0.34)**2)
            h_mb = 0.78 * math.exp(- (d_mb / 0.38)**2)
            h_db = 0.72 * math.exp(- (d_db / 0.34)**2)
            h_d  = 0.58 * math.exp(- (d_d  / 0.28)**2)

            # Central Fossa (major depression at center of occlusal table)
            d_center = math.hypot(x + 0.05, z)
            fossa_depth = -0.32 * math.exp(- (d_center / 0.38)**2)

            # Mesial and Distal triangular pits & fossae
            d_m_pit = math.hypot(x - (-0.72), z)
            d_d_pit = math.hypot(x - (0.65), z - (-0.05))
            pit_m = -0.18 * math.exp(- (d_m_pit / 0.22)**2)
            pit_d = -0.16 * math.exp(- (d_d_pit / 0.20)**2)

            # Central Developmental Groove: runs mesiodistally, dipping between triangular ridges
            # Subtle natural curvature matching the central sulcus
            groove_y_offset = 0.04 * math.sin(x * math.pi)
            groove_central = -0.18 * math.exp(- ((z - groove_y_offset) / 0.14)**2) * (1.0 - 0.45 * r_frac**2)

            # Buccal Developmental Grooves:
            # MB groove (between MB and DB cusps at x ~ -0.16, z > 0)
            groove_mb = -0.15 * math.exp(- ((x - (-0.16)) / 0.12)**2) * max(0.0, z * 1.4)
            # DB groove (between DB and D cusps at x ~ 0.44, z > 0)
            groove_db = -0.13 * math.exp(- ((x - 0.44) / 0.11)**2) * max(0.0, z * 1.3)
            # Lingual Developmental Groove: between ML and DL cusps (x ~ 0.0, z < 0)
            groove_ling = -0.15 * math.exp(- (x / 0.13)**2) * max(0.0, -z * 1.4)

            # Marginal Ridges: Mesial marginal ridge (x < -0.85) and Distal marginal ridge (x > 0.85)
            # Elevate the perimeter crest to prevent food impaction
            marginal_m = 0.35 * (r_frac**3) * max(0.0, -cos_a)**2 * 0.9
            marginal_d = 0.30 * (r_frac**3) * max(0.0, cos_a)**2 * 0.85
            marginal_ridge = marginal_m + marginal_d + 0.18 * (r_frac**4)

            # Base crown elevation
            base_elevation = 0.10

            y = base_elevation + h_ml + h_dl + h_mb + h_db + h_d + fossa_depth + pit_m + pit_d + groove_central + groove_mb + groove_db + groove_ling + marginal_ridge

            # --- REALISTIC NATURAL TOOTH SHADING (VITA A2 PALETTE) ---
            # Outer enamel: warm translucent ivory (#F5EFE4)
            # Cusps: brighter milky highlights (#FAF7F0)
            # Fissures / pits: authentic anatomical warm ochre stain (#C8A068)
            fissure_intensity = max(0.0, min(1.0, (-fossa_depth - groove_central - pit_m - pit_d) / 0.42))
            cusp_intensity = max(0.0, min(1.0, (h_ml + h_dl + h_mb + h_db + h_d) / 0.75))

            r_col = (0.96 * (1.0 - fissure_intensity) + 0.78 * fissure_intensity) + 0.03 * cusp_intensity
            g_col = (0.94 * (1.0 - fissure_intensity) + 0.63 * fissure_intensity) + 0.03 * cusp_intensity
            b_col = (0.89 * (1.0 - fissure_intensity) + 0.41 * fissure_intensity) + 0.04 * cusp_intensity

            vertices.append((x, y, z))
            colors.append((r_col, g_col, b_col, 1.0))
            uvs.append((x * 0.45 + 0.5, z * 0.45 + 0.5))

    # Connect occlusal concentric rings
    for r_i in range(R_RINGS):
        r0 = occlusal_start + r_i * SECTORS
        r1 = occlusal_start + (r_i + 1) * SECTORS
        for s_j in range(SECTORS):
            s_next = (s_j + 1) % SECTORS
            p00 = r0 + s_j
            p01 = r0 + s_next
            p10 = r1 + s_j
            p11 = r1 + s_next
            indices.extend([p00, p10, p11])
            indices.extend([p00, p11, p01])

    # -------------------------------------------------------------
    # 2. CROWN AXIAL WALLS (Buccal Bulge, Lingual, CEJ Constriction)
    # -------------------------------------------------------------
    wall_start = len(vertices)

    for w_i in range(WALL_LAYERS + 1):
        v_frac = w_i / WALL_LAYERS  # 0 at occlusal perimeter, 1 at CEJ
        y = 0.52 * (1.0 - v_frac) - 0.05 * v_frac  # height drops smoothly from ~0.52 down to -0.05 (CEJ)

        for s_j in range(SECTORS):
            angle = s_j * 2.0 * math.pi / SECTORS
            cos_a = math.cos(angle)
            sin_a = math.sin(angle)

            # Base profile
            distal_taper = 1.0 - 0.08 * (cos_a if cos_a > 0 else 0)
            rx = 1.12
            rz = 0.98 * distal_taper

            # Anatomical Cervical Constriction (CEJ waist)
            # The neck of the tooth tapers slightly inward before the root begins
            neck_taper = 1.0 - 0.16 * math.sin(v_frac * math.pi * 0.85)

            # Buccal Cervical Ridge (prominent anatomical convex bulge on buccal surface in cervical third)
            buccal_bulge = 0.12 * math.exp(- ((v_frac - 0.70) / 0.28)**2) * max(0.0, sin_a)

            # Proximal flattening (Mesial and Distal contact facets)
            proximal_mod = 1.0 - 0.06 * (cos_a**2)

            x = rx * cos_a * neck_taper * proximal_mod
            z = (rz * sin_a * neck_taper + buccal_bulge)

            # Enamel shading near CEJ: slightly warmer as enamel thins and dentin shines through
            cervical_tint = max(0.0, min(1.0, (v_frac - 0.6) / 0.4))
            r_col = 0.96 - 0.04 * cervical_tint
            g_col = 0.93 - 0.08 * cervical_tint
            b_col = 0.88 - 0.14 * cervical_tint

            vertices.append((x, y, z))
            colors.append((r_col, g_col, b_col, 1.0))
            uvs.append((s_j / SECTORS, v_frac * 0.4))

    # Stitch occlusal perimeter to crown axial walls
    occ_outer_ring = occlusal_start + R_RINGS * SECTORS
    for s_j in range(SECTORS):
        s_next = (s_j + 1) % SECTORS
        p00 = occ_outer_ring + s_j
        p01 = occ_outer_ring + s_next
        p10 = wall_start + s_j
        p11 = wall_start + s_next
        indices.extend([p00, p10, p11])
        indices.extend([p00, p11, p01])

    # Connect wall layers
    for w_i in range(WALL_LAYERS):
        r0 = wall_start + w_i * SECTORS
        r1 = wall_start + (w_i + 1) * SECTORS
        for s_j in range(SECTORS):
            s_next = (s_j + 1) % SECTORS
            p00 = r0 + s_j
            p01 = r0 + s_next
            p10 = r1 + s_j
            p11 = r1 + s_next
            indices.extend([p00, p10, p11])
            indices.extend([p00, p11, p01])

    # -------------------------------------------------------------
    # 3. ROOT STRUCTURE (Bifurcated Mesial and Distal Roots)
    # -------------------------------------------------------------
    root_start = len(vertices)

    for rk_i in range(ROOT_LAYERS + 1):
        v_frac = rk_i / ROOT_LAYERS  # 0 at CEJ, 1 at root apices
        # Roots extend from -0.05 down to -1.60
        y = -0.05 - v_frac * 1.55

        # Bifurcation begins at ~1/4 of root length (root trunk length ~3mm)
        furcation_factor = max(0.0, min(1.0, (v_frac - 0.22) / 0.35))
        distal_tilt = 0.12 * (v_frac**1.8) # Mandibular roots curve gently distally toward apex

        for s_j in range(SECTORS):
            angle = s_j * 2.0 * math.pi / SECTORS
            cos_a = math.cos(angle)
            sin_a = math.sin(angle)

            # Separation between Mesial Root (cos_a < 0) and Distal Root (cos_a > 0)
            root_spread = 0.28 * furcation_factor
            x_center = (-root_spread if cos_a < 0 else root_spread) + distal_tilt

            # Furcation groove indentation along buccal and lingual lines (cos_a ~ 0)
            furcation_indent = 0.42 * furcation_factor * (1.0 - abs(cos_a)**1.5)

            # Taper toward apices
            taper = 1.0 - 0.75 * v_frac

            # Mesial root is broader buccolingually with longitudinal depression
            # Distal root is slightly rounder
            if cos_a < 0:
                # Mesial root
                rx = 0.78 * taper * 0.95
                # Longitudinal developmental depression on mesial root surfaces (sin_a ~ 0)
                depr = 0.08 * v_frac * math.exp(- (sin_a / 0.4)**2)
                rz = max(0.06, (0.85 * taper - furcation_indent - depr))
            else:
                # Distal root
                rx = 0.72 * taper * 0.92
                rz = max(0.06, (0.75 * taper - furcation_indent))

            x = x_center + rx * cos_a
            z = rz * sin_a

            # Natural root cementum coloration: warm matte bone/ivory (#D6C6A5)
            # slightly deeper amber/tan toward apical third
            apical_shade = v_frac * 0.15
            r_col = 0.84 - apical_shade
            g_col = 0.78 - apical_shade * 1.1
            b_col = 0.65 - apical_shade * 1.2

            vertices.append((x, y, z))
            colors.append((r_col, g_col, b_col, 1.0))
            uvs.append((s_j / SECTORS, 0.4 + v_frac * 0.6))

    # Stitch CEJ ring of crown to first root ring
    cej_ring = wall_start + WALL_LAYERS * SECTORS
    for s_j in range(SECTORS):
        s_next = (s_j + 1) % SECTORS
        p00 = cej_ring + s_j
        p01 = cej_ring + s_next
        p10 = root_start + s_j
        p11 = root_start + s_next
        indices.extend([p00, p10, p11])
        indices.extend([p00, p11, p01])

    # Connect root rings
    for rk_i in range(ROOT_LAYERS):
        r0 = root_start + rk_i * SECTORS
        r1 = root_start + (rk_i + 1) * SECTORS
        for s_j in range(SECTORS):
            s_next = (s_j + 1) % SECTORS
            p00 = r0 + s_j
            p01 = r0 + s_next
            p10 = r1 + s_j
            p11 = r1 + s_next
            indices.extend([p00, p10, p11])
            indices.extend([p00, p11, p01])

    # Root Apical Caps: smoothly closed rounded apices for Mesial and Distal roots
    root_tip_ring = root_start + ROOT_LAYERS * SECTORS

    # Mesial Apex point
    idx_m_apex = len(vertices)
    vertices.append((-0.28 + 0.12, -1.62, 0.0))
    colors.append((0.72, 0.64, 0.50, 1.0))
    uvs.append((0.25, 1.0))

    # Distal Apex point
    idx_d_apex = len(vertices)
    vertices.append((0.28 + 0.12, -1.62, 0.0))
    colors.append((0.72, 0.64, 0.50, 1.0))
    uvs.append((0.75, 1.0))

    for s_j in range(SECTORS):
        s_next = (s_j + 1) % SECTORS
        angle = s_j * 2.0 * math.pi / SECTORS
        cos_a = math.cos(angle)
        apex_idx = idx_d_apex if cos_a >= 0 else idx_m_apex
        indices.extend([root_tip_ring + s_j, apex_idx, root_tip_ring + s_next])

    # -------------------------------------------------------------
    # 4. AREA-WEIGHTED SMOOTH VERTEX NORMALS COMPUTATION
    # -------------------------------------------------------------
    v_normals = [[0.0, 0.0, 0.0] for _ in range(len(vertices))]

    for i in range(0, len(indices), 3):
        i0, i1, i2 = indices[i], indices[i+1], indices[i+2]
        v0, v1, v2 = vertices[i0], vertices[i1], vertices[i2]

        e1 = (v1[0] - v0[0], v1[1] - v0[1], v1[2] - v0[2])
        e2 = (v2[0] - v0[0], v2[1] - v0[1], v2[2] - v0[2])

        # Cross product e1 x e2
        nx = e1[1]*e2[2] - e1[2]*e2[1]
        ny = e1[2]*e2[0] - e1[0]*e2[2]
        nz = e1[0]*e2[1] - e1[1]*e2[0]

        # Normal magnitude is proportional to triangle area
        for idx in (i0, i1, i2):
            v_normals[idx][0] += nx
            v_normals[idx][1] += ny
            v_normals[idx][2] += nz

    for n in v_normals:
        l = math.sqrt(n[0]*n[0] + n[1]*n[1] + n[2]*n[2]) or 1.0
        normals.append((n[0]/l, n[1]/l, n[2]/l))

    print(f"High-detail molar: {len(vertices)} vertices, {len(indices)//3} triangles.")
    return vertices, normals, colors, uvs, indices

def build_glb(output_path):
    vertices, normals, colors, uvs, indices = create_high_detail_molar()

    min_pos = [min(v[i] for v in vertices) for i in range(3)]
    max_pos = [max(v[i] for v in vertices) for i in range(3)]

    pos_bytes = bytearray()
    norm_bytes = bytearray()
    col_bytes = bytearray()
    uv_bytes = bytearray()
    for v in vertices:
        pos_bytes.extend(struct.pack('<fff', *v))
    for n in normals:
        norm_bytes.extend(struct.pack('<fff', *n))
    for c in colors:
        col_bytes.extend(struct.pack('<ffff', *c))
    for u in uvs:
        uv_bytes.extend(struct.pack('<ff', *u))

    idx_bytes = bytearray()
    # Check if indices exceed unsigned short (65535)
    use_uint32 = len(vertices) > 65535
    for idx in indices:
        if use_uint32:
            idx_bytes.extend(struct.pack('<I', idx))
        else:
            idx_bytes.extend(struct.pack('<H', idx))

    def pad(b):
        while len(b) % 4 != 0:
            b.append(0)
        return b

    pos_bytes = pad(pos_bytes)
    norm_bytes = pad(norm_bytes)
    col_bytes = pad(col_bytes)
    uv_bytes = pad(uv_bytes)
    idx_bytes = pad(idx_bytes)

    total_bin = bytearray()
    pos_offset = len(total_bin)
    total_bin.extend(pos_bytes)

    norm_offset = len(total_bin)
    total_bin.extend(norm_bytes)

    col_offset = len(total_bin)
    total_bin.extend(col_bytes)

    uv_offset = len(total_bin)
    total_bin.extend(uv_bytes)

    idx_offset = len(total_bin)
    total_bin.extend(idx_bytes)

    gltf_dict = {
        "asset": {
            "version": "2.0",
            "generator": "DentSim AI High-Fidelity Anatomical Engine"
        },
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": "Tooth_36_PosteriorMolar"}],
        "meshes": [{
            "name": "Molar_Mandibular_Mesh",
            "primitives": [{
                "attributes": {
                    "POSITION": 0,
                    "NORMAL": 1,
                    "COLOR_0": 2,
                    "TEXCOORD_0": 3
                },
                "indices": 4,
                "material": 0
            }]
        }],
        "materials": [{
            "name": "Natural_Dental_Enamel_PBR",
            "pbrMetallicRoughness": {
                "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                "metallicFactor": 0.02,
                "roughnessFactor": 0.28
            },
            "doubleSided": False
        }],
        "accessors": [
            {
                "bufferView": 0,
                "byteOffset": 0,
                "componentType": 5126,  # FLOAT
                "count": len(vertices),
                "type": "VEC3",
                "max": max_pos,
                "min": min_pos
            },
            {
                "bufferView": 1,
                "byteOffset": 0,
                "componentType": 5126,  # FLOAT
                "count": len(normals),
                "type": "VEC3"
            },
            {
                "bufferView": 2,
                "byteOffset": 0,
                "componentType": 5126,  # FLOAT
                "count": len(colors),
                "type": "VEC4"
            },
            {
                "bufferView": 3,
                "byteOffset": 0,
                "componentType": 5126,  # FLOAT
                "count": len(uvs),
                "type": "VEC2"
            },
            {
                "bufferView": 4,
                "byteOffset": 0,
                "componentType": 5125 if use_uint32 else 5123,
                "count": len(indices),
                "type": "SCALAR"
            }
        ],
        "bufferViews": [
            {"buffer": 0, "byteOffset": pos_offset, "byteLength": len(pos_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": norm_offset, "byteLength": len(norm_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": col_offset, "byteLength": len(col_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": uv_offset, "byteLength": len(uv_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": idx_offset, "byteLength": len(idx_bytes), "target": 34963}
        ],
        "buffers": [{"byteLength": len(total_bin)}]
    }

    json_str = json.dumps(gltf_dict, separators=(',', ':'))
    json_bytes = json_str.encode('utf-8')
    while len(json_bytes) % 4 != 0:
        json_bytes += b' '

    total_glb_len = 12 + 8 + len(json_bytes) + 8 + len(total_bin)
    glb = bytearray()
    glb.extend(struct.pack('<III', 0x46546C67, 2, total_glb_len))
    glb.extend(struct.pack('<II', len(json_bytes), 0x4E4F534A))
    glb.extend(json_bytes)
    glb.extend(struct.pack('<II', len(total_bin), 0x004E4942))
    glb.extend(total_bin)

    with open(output_path, 'wb') as f:
        f.write(glb)

    print(f"Created GLB at {output_path} ({len(glb)} bytes)")

if __name__ == '__main__':
    out_dir = os.path.dirname(os.path.abspath(__file__))
    out_file = os.path.join(out_dir, "molar.glb")
    build_glb(out_file)
