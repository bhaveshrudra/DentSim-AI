"""
Builds the self-contained Three.js 3D dental operatory engine inside assets/3d/index.html.
Configured for the Sketchfab anatomical mandibular first molar GLB:
- Bundled Three.js r128, OrbitControls, and GLTFLoader (100% offline).
- Receives mandibular_first_molar.glb via the Flutter-to-JavaScript asset bridge.
- Preserves original PNG texture, UVs, vertex colors, and GLTF node transformations.
- Normalizes scale, centers pivot on turntable, frames crown + roots cleanly.
- Custom PBR shader blend exposes matte warm dentin & pulp warning without altering untouched enamel texture.
- True mesh-local raycast deformation with normal, boundingBox, and boundingSphere updates.
"""
import os


def build_index_html():
    base_dir = os.path.dirname(os.path.abspath(__file__))
    three_js_path = os.path.join(base_dir, 'three.min.js')
    orbit_controls_path = os.path.join(base_dir, 'OrbitControls.js')
    gltf_loader_path = os.path.join(base_dir, 'GLTFLoader.js')
    out_html_path = os.path.join(base_dir, 'index.html')

    print("Reading bundled Three.js libraries...")
    with open(three_js_path, 'r', encoding='utf-8') as f:
        three_js_code = f.read()
    with open(orbit_controls_path, 'r', encoding='utf-8') as f:
        orbit_controls_code = f.read()
    with open(gltf_loader_path, 'r', encoding='utf-8') as f:
        gltf_loader_code = f.read()

    html_template = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no, maximum-scale=1.0">
  <link rel="icon" href="data:,">
  <title>DentSim AI - 3D Dental Operatory</title>
  <style>
    * {{
      box-sizing: border-box;
      margin: 0;
      padding: 0;
      user-select: none;
      -webkit-user-select: none;
      -webkit-touch-callout: none;
    }}
    body, html {{
      width: 100%;
      height: 100%;
      overflow: hidden;
      background-color: #071426;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
    }}
    #canvas-container {{
      width: 100%;
      height: 100%;
      position: absolute;
      top: 0;
      left: 0;
      touch-action: none;
    }}
    .hud-overlay {{
      position: absolute;
      top: 10px;
      left: 10px;
      right: 10px;
      display: flex;
      justify-content: space-between;
      align-items: flex-start;
      pointer-events: none;
      z-index: 10;
    }}
    .hud-chip {{
      background: rgba(7, 20, 38, 0.90);
      border: 1px solid rgba(82, 224, 208, 0.35);
      border-radius: 14px;
      padding: 6px 12px;
      color: #EAF8F5;
      font-size: 11px;
      font-weight: 700;
      letter-spacing: 0.5px;
      backdrop-filter: blur(10px);
      -webkit-backdrop-filter: blur(10px);
      box-shadow: 0 4px 14px rgba(0,0,0,0.4);
      display: flex;
      align-items: center;
      gap: 7px;
      pointer-events: auto;
    }}
    .hud-chip .dot {{
      width: 8px;
      height: 8px;
      border-radius: 50%;
      background: #52E0D0;
      box-shadow: 0 0 8px #52E0D0;
    }}
    .hud-chip .dot.warning {{
      background: #FF9800;
      box-shadow: 0 0 8px #FF9800;
    }}
    .hud-chip .dot.error {{
      background: #F44336;
      box-shadow: 0 0 8px #F44336;
    }}
    .hud-controls-top {{
      display: flex;
      gap: 6px;
      pointer-events: auto;
    }}
    .btn-mode-pill {{
      background: rgba(7, 20, 38, 0.90);
      border: 1px solid rgba(82, 224, 208, 0.4);
      border-radius: 12px;
      color: #52E0D0;
      height: 32px;
      padding: 0 10px;
      display: flex;
      align-items: center;
      gap: 5px;
      cursor: pointer;
      font-size: 11px;
      font-weight: 800;
      letter-spacing: 0.5px;
      transition: all 0.2s ease;
      backdrop-filter: blur(8px);
    }}
    .btn-mode-pill.active {{
      background: #174B62;
      border-color: #52E0D0;
      color: #FFF;
      box-shadow: 0 0 10px rgba(82, 224, 208, 0.3);
    }}
    .btn-icon {{
      background: rgba(7, 20, 38, 0.90);
      border: 1px solid rgba(82, 224, 208, 0.3);
      border-radius: 10px;
      color: #52E0D0;
      width: 32px;
      height: 32px;
      display: flex;
      align-items: center;
      justify-content: center;
      cursor: pointer;
      font-size: 13px;
      transition: all 0.2s ease;
      backdrop-filter: blur(8px);
    }}
    .btn-icon:active, .btn-icon.active {{
      background: rgba(82, 224, 208, 0.25);
      border-color: #52E0D0;
      transform: scale(0.96);
    }}
    .hud-bottom {{
      position: absolute;
      bottom: 10px;
      left: 10px;
      right: 10px;
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      pointer-events: none;
      z-index: 10;
    }}
    .view-pills {{
      display: flex;
      gap: 4px;
      background: rgba(7, 20, 38, 0.90);
      border: 1px solid rgba(82, 224, 208, 0.25);
      border-radius: 20px;
      padding: 3px;
      backdrop-filter: blur(8px);
      pointer-events: auto;
    }}
    .view-pill {{
      border: none;
      background: transparent;
      color: #8CA0B8;
      font-size: 10px;
      font-weight: 700;
      padding: 5px 10px;
      border-radius: 14px;
      cursor: pointer;
      transition: all 0.2s;
    }}
    .view-pill.active {{
      background: #174B62;
      color: #52E0D0;
      box-shadow: 0 2px 6px rgba(0,0,0,0.3);
    }}
    .depth-badge {{
      background: rgba(7, 20, 38, 0.92);
      border: 1px solid rgba(82, 224, 208, 0.4);
      border-radius: 14px;
      padding: 6px 12px;
      text-align: right;
      color: #EAF8F5;
      pointer-events: auto;
      box-shadow: 0 4px 12px rgba(0,0,0,0.35);
    }}
    .depth-badge .label {{
      font-size: 9px;
      text-transform: uppercase;
      color: #8CA0B8;
      font-weight: 700;
      letter-spacing: 0.6px;
    }}
    .depth-badge .val {{
      font-size: 14px;
      font-weight: 900;
      color: #52E0D0;
    }}
    #warning-toast {{
      position: absolute;
      top: 50px;
      left: 50%;
      transform: translateX(-50%) translateY(-10px);
      background: rgba(220, 53, 69, 0.92);
      border: 1px solid #FF6B6B;
      color: #FFF;
      font-size: 11px;
      font-weight: 700;
      padding: 6px 14px;
      border-radius: 20px;
      box-shadow: 0 4px 16px rgba(220, 53, 69, 0.5);
      opacity: 0;
      pointer-events: none;
      transition: all 0.25s ease;
      z-index: 20;
      text-align: center;
      white-space: nowrap;
    }}
    #warning-toast.visible {{
      opacity: 1;
      transform: translateX(-50%) translateY(0);
    }}
  </style>
  <script>
    {three_js_code}
  </script>
  <script>
    {orbit_controls_code}
  </script>
  <script>
    {gltf_loader_code}
  </script>
</head>
<body>
  <div id="canvas-container"></div>

  <!-- HUD Overlays -->
  <div class="hud-overlay">
    <div class="hud-chip" id="instrument-hud">
      <span class="dot warning" id="status-dot"></span>
      <span id="instrument-title">Round bur</span>
    </div>

    <div class="hud-controls-top">
      <button class="btn-mode-pill active" id="btn-mode" title="Toggle Touch Mode: Drill / Inspect">
        <span id="mode-icon">🎯</span>
        <span id="mode-text">DRILL</span>
      </button>
      <button class="btn-icon" id="btn-handpiece" title="Toggle Handpiece Visibility">
        <span>🔧</span>
      </button>
      <button class="btn-icon active" id="btn-guide" title="Toggle Class I Preparation Guide">
        <span>📐</span>
      </button>
      <button class="btn-icon" id="btn-reset-cam" title="Reset Camera View" onclick="resetCamera()">
        <span>⟲</span>
      </button>
    </div>
  </div>

  <div id="warning-toast">⚠ MARGIN VIOLATION: Drilled outside Class I boundary</div>

  <div class="hud-bottom">
    <div class="view-pills">
      <button class="view-pill" id="view-occlusal" onclick="setCameraPreset('occlusal')">TOP</button>
      <button class="view-pill active" id="view-perspective" onclick="setCameraPreset('perspective')">ANGLED</button>
      <button class="view-pill" id="view-buccal" onclick="setCameraPreset('buccal')">SIDE</button>
    </div>

    <div class="depth-badge">
      <div class="label" id="depth-hud-label">PREP DEPTH</div>
      <div class="val" id="depth-hud-val">0.00 mm</div>
    </div>
  </div>

  <script>
    // Error logging & diagnostic hooks
    window.onerror = function(msg, url, line, col, error) {{
      var errMsg = msg + ' at ' + (url || 'script') + ':' + line + ':' + col;
      console.error('[3D Error]', errMsg);
      notifyFlutter({{ type: 'error', stage: 'javascript_runtime', message: errMsg }});
    }};

    window.addEventListener('unhandledrejection', function(event) {{
      var reason = event.reason ? (event.reason.message || event.reason.toString()) : 'Unhandled promise rejection';
      console.error('[3D Promise Error]', reason);
      notifyFlutter({{ type: 'error', stage: 'promise_rejection', message: reason }});
    }});

    // --- SIMULATION STATE ---
    const simState = {{
      running: false,
      instrument: 'Round bur',
      pressure: 0.42,
      targetDepthNorm: 0.48,
      speed: 0.62,
      currentDepthMm: 0.0,
      maxTargetDepthMm: 2.0,
      cavityProgress: 0.0,
      mistakeCount: 0,
      mode: 'drill', // 'drill' or 'orbit'
      showHandpiece: true,
      showGuide: true,
      isDrillingNow: false,
      lastMistakeTime: 0,
      occlusalSurfaceY: 1.05,
      modelCenter: new THREE.Vector3(0, 0, 0),
      modelReady: false
    }};

    // Check WebGL availability
    function checkWebGLSupport() {{
      try {{
        const c = document.createElement('canvas');
        return !!(window.WebGLRenderingContext && (c.getContext('webgl') || c.getContext('experimental-webgl')));
      }} catch (e) {{
        return false;
      }}
    }}

    if (!checkWebGLSupport()) {{
      notifyFlutter({{
        type: 'error',
        stage: 'webgl_initialization',
        message: 'WebGL hardware acceleration is unavailable on this device.'
      }});
    }}

    // --- THREE.JS SCENE SETUP ---
    const container = document.getElementById('canvas-container');
    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0x071426);

    const camera = new THREE.PerspectiveCamera(40, window.innerWidth / window.innerHeight, 0.05, 100);
    camera.position.set(0.5, 2.3, 4.7);

    let renderer;
    try {{
      renderer = new THREE.WebGLRenderer({{ antialias: true, alpha: false, powerPreference: 'high-performance' }});
      renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2.0));
      renderer.setSize(window.innerWidth, window.innerHeight);
      renderer.outputEncoding = THREE.sRGBEncoding;
      renderer.shadowMap.enabled = true;
      renderer.shadowMap.type = THREE.PCFSoftShadowMap;
      renderer.toneMapping = THREE.ACESFilmicToneMapping;
      renderer.toneMappingExposure = 1.08;
      container.appendChild(renderer.domElement);
    }} catch (e) {{
      notifyFlutter({{ type: 'error', stage: 'webgl_renderer', message: e.message }});
      throw e;
    }}

    // Orbit Controls
    const controls = new THREE.OrbitControls(camera, renderer.domElement);
    controls.enableDamping = true;
    controls.dampingFactor = 0.07;
    controls.minDistance = 1.6;
    controls.maxDistance = 8.5;
    controls.maxPolarAngle = Math.PI * 0.78;
    controls.target.set(0, 0.0, 0);
    // Default mode is drill; OrbitControls enabled when switching to inspect/orbit mode
    controls.enabled = false;

    // --- CLINICAL OPERATORY LIGHTING ---
    // Hemisphere light simulates natural soft ambient occlusion between sky & lab stage
    const hemiLight = new THREE.HemisphereLight(0xF0F6FF, 0x162436, 0.90);
    scene.add(hemiLight);

    // Primary Overhead Surgical Operatory Lamp (crisp highlights + soft shadows)
    const surgicalLight = new THREE.DirectionalLight(0xFFFDF8, 1.95);
    surgicalLight.position.set(1.8, 5.2, 2.6);
    surgicalLight.castShadow = true;
    surgicalLight.shadow.mapSize.width = 1024;
    surgicalLight.shadow.mapSize.height = 1024;
    surgicalLight.shadow.camera.near = 0.5;
    surgicalLight.shadow.camera.far = 14;
    surgicalLight.shadow.camera.left = -2.6;
    surgicalLight.shadow.camera.right = 2.6;
    surgicalLight.shadow.camera.top = 2.6;
    surgicalLight.shadow.camera.bottom = -2.6;
    surgicalLight.shadow.bias = -0.0006;
    scene.add(surgicalLight);

    // Cool Rim Light (clinical contrast along cusp edges & root contour)
    const rimLight = new THREE.DirectionalLight(0x52E0D0, 0.55);
    rimLight.position.set(-3.2, 2.2, -2.5);
    scene.add(rimLight);

    // Warm Anterior Fill Light (subtle natural enamel reflection)
    const warmKeyLight = new THREE.DirectionalLight(0xFFF2DC, 0.60);
    warmKeyLight.position.set(-1.0, 3.0, 3.4);
    scene.add(warmKeyLight);

    // --- DENTAL LAB TURNTABLE & CONTACT SHADOWS ---
    const turntableGeo = new THREE.CylinderGeometry(1.78, 1.94, 0.12, 64);
    const turntableMat = new THREE.MeshStandardMaterial({{
      color: 0x060E18,
      roughness: 0.88,
      metalness: 0.06
    }});
    const turntable = new THREE.Mesh(turntableGeo, turntableMat);
    turntable.position.y = -1.48;
    turntable.receiveShadow = true;
    scene.add(turntable);

    const ringGeo = new THREE.RingGeometry(1.22, 1.25, 64);
    const ringMat = new THREE.MeshBasicMaterial({{ color: 0x1D6582, side: THREE.DoubleSide }});
    const ringMesh = new THREE.Mesh(ringGeo, ringMat);
    ringMesh.rotation.x = -Math.PI / 2;
    ringMesh.position.y = -1.418;
    scene.add(ringMesh);

    const shadowPlaneGeo = new THREE.CircleGeometry(1.76, 48);
    const shadowPlaneMat = new THREE.ShadowMaterial({{ opacity: 0.55 }});
    const shadowPlane = new THREE.Mesh(shadowPlaneGeo, shadowPlaneMat);
    shadowPlane.rotation.x = -Math.PI / 2;
    shadowPlane.position.y = -1.416;
    shadowPlane.receiveShadow = true;
    scene.add(shadowPlane);

    // --- TOOTH GROUP & MESH STATE ---
    const toothGroup = new THREE.Group();
    scene.add(toothGroup);

    let molarMesh = null;
    let basePositionsBackup = null;
    let dentinMixArray = null;
    let guideOutlineMesh = null;
    let glbBase64Buffer = '';

    // Create PBR Material preserving original GLTF texture + vertexColors + dentin preparation shader
    function createEnamelDentinMaterial(origMat) {{
      const mat = new THREE.MeshPhysicalMaterial({{
        color: 0xFFFFFF, // Keep 0xFFFFFF so original texture & vertexColors render faithfully
        map: origMat && origMat.map ? origMat.map : null,
        normalMap: origMat && origMat.normalMap ? origMat.normalMap : null,
        roughnessMap: origMat && origMat.roughnessMap ? origMat.roughnessMap : null,
        aoMap: origMat && origMat.aoMap ? origMat.aoMap : null,
        vertexColors: !!(molarMesh && molarMesh.geometry && molarMesh.geometry.attributes.color),
        roughness: 0.30,
        metalness: 0.0,
        clearcoat: 0.35,
        clearcoatRoughness: 0.24,
        reflectivity: 0.45,
        transparent: false,
        opacity: 1.0,
        side: THREE.DoubleSide
      }});

      if (mat.map) {{
        mat.map.encoding = THREE.sRGBEncoding;
        mat.map.anisotropy = renderer.capabilities.getMaxAnisotropy();
        mat.map.needsUpdate = true;
      }}

      mat.onBeforeCompile = function(shader) {{
        shader.vertexShader = shader.vertexShader
          .replace(
            '#include <common>',
            '#include <common>\\nattribute float aDentinMix;\\nvarying float vDentinMix;'
          )
          .replace(
            '#include <begin_vertex>',
            '#include <begin_vertex>\\nvDentinMix = aDentinMix;'
          );

        shader.fragmentShader = shader.fragmentShader
          .replace(
            '#include <common>',
            '#include <common>\\nvarying float vDentinMix;'
          )
          .replace(
            '#include <map_fragment>',
            `#include <map_fragment>
            if (vDentinMix > 0.001) {{
              vec3 dentinColor = vec3(0.80, 0.54, 0.20);
              vec3 pulpColor = vec3(0.74, 0.18, 0.20);
              float dMix = clamp(vDentinMix, 0.0, 1.0);
              float pMix = clamp(vDentinMix - 1.0, 0.0, 1.0);
              vec3 prepColor = mix(dentinColor, pulpColor, pMix);
              diffuseColor.rgb = mix(diffuseColor.rgb, prepColor, dMix * 0.94);
            }}`
          )
          .replace(
            '#include <roughnessmap_fragment>',
            `#include <roughnessmap_fragment>
            if (vDentinMix > 0.001) {{
              roughnessFactor = mix(roughnessFactor, 0.78, clamp(vDentinMix, 0.0, 1.0));
            }}`
          );
      }};

      return mat;
    }}

    // Build Class I conservative guide conforming directly to the sampled occlusal surface
    function buildConformingGuideOutline() {{
      if (guideOutlineMesh) toothGroup.remove(guideOutlineMesh);
      if (!molarMesh) return;

      const guideRay = new THREE.Raycaster();
      const downDir = new THREE.Vector3(0, -1, 0);
      const guidePoints = [];

      // Sample elliptical central fossa loop on actual occlusal table
      const N_STEPS = 48;
      for (let i = 0; i <= N_STEPS; i++) {{
        const theta = (i / N_STEPS) * Math.PI * 2;
        const rx = 0.34 * Math.cos(theta);
        const rz = 0.22 * Math.sin(theta);
        guideRay.set(new THREE.Vector3(rx, 4.0, rz), downDir);
        const hits = guideRay.intersectObject(molarMesh, false);
        if (hits.length > 0) {{
          guidePoints.push(new THREE.Vector3(rx, hits[0].point.y + 0.015, rz));
        }}
      }}

      if (guidePoints.length > 2) {{
        const guideGeo = new THREE.BufferGeometry().setFromPoints(guidePoints);
        const guideMat = new THREE.LineDashedMaterial({{
          color: 0x52E0D0,
          dashSize: 0.06,
          gapSize: 0.03,
          linewidth: 2
        }});
        guideOutlineMesh = new THREE.Line(guideGeo, guideMat);
        guideOutlineMesh.computeLineDistances();
        guideOutlineMesh.visible = simState.showGuide;
        toothGroup.add(guideOutlineMesh);
      }}
    }}

    // Sample occlusal center height to park handpiece accurately
    function sampleOcclusalCenterY() {{
      if (!molarMesh) return 1.05;
      const sampleRay = new THREE.Raycaster(new THREE.Vector3(0, 4.0, 0), new THREE.Vector3(0, -1, 0));
      const hits = sampleRay.intersectObject(molarMesh, false);
      if (hits.length > 0) {{
        return hits[0].point.y;
      }}
      return 1.05;
    }}

    // Mount Sketchfab GLTF preserving node transforms, textures, UVs, and vertex colors
    function setupMolarFromGLTF(gltf) {{
      while (toothGroup.children.length > 0) {{
        toothGroup.remove(toothGroup.children[0]);
      }}

      const modelRoot = gltf.scene;
      modelRoot.updateMatrixWorld(true);

      // Compute raw bounding box (with original GLTF node matrix already applied!)
      const rawBox = new THREE.Box3().setFromObject(modelRoot);
      const rawSize = rawBox.getSize(new THREE.Vector3());
      const maxDim = Math.max(rawSize.x, rawSize.y, rawSize.z) || 1.0;

      // Normalize scale to ~2.8 world units height
      const targetMaxDim = 2.8;
      const normScale = targetMaxDim / maxDim;
      modelRoot.scale.multiplyScalar(normScale);
      modelRoot.updateMatrixWorld(true);

      // Center bounding box pivot at (0, 0, 0)
      const scaledBox = new THREE.Box3().setFromObject(modelRoot);
      const scaledCenter = scaledBox.getCenter(new THREE.Vector3());
      modelRoot.position.sub(scaledCenter);
      modelRoot.updateMatrixWorld(true);

      const finalBox = new THREE.Box3().setFromObject(modelRoot);
      const finalCenter = finalBox.getCenter(new THREE.Vector3());
      simState.modelCenter.copy(finalCenter);

      // Position turntable & contact shadow plane cleanly beneath the roots
      const rootBottomY = finalBox.min.y;
      turntable.position.y = rootBottomY - 0.065;
      ringMesh.position.y = rootBottomY - 0.003;
      shadowPlane.position.y = rootBottomY - 0.001;

      toothGroup.add(modelRoot);

      // Find the combined tooth mesh and enhance its material & attributes
      molarMesh = null;
      modelRoot.traverse((child) => {{
        if (child.isMesh) {{
          molarMesh = child;
          child.castShadow = true;
          child.receiveShadow = true;

          const geo = child.geometry;
          if (geo) {{
            if (geo.attributes.position) {{
              basePositionsBackup = new Float32Array(geo.attributes.position.array);
              const vCount = geo.attributes.position.count;
              dentinMixArray = new Float32Array(vCount);
              geo.setAttribute('aDentinMix', new THREE.BufferAttribute(dentinMixArray, 1));
            }}
            geo.computeBoundingBox();
            geo.computeBoundingSphere();
          }}

          // Preserve original texture & vertexColors inside PBR material
          child.material = createEnamelDentinMaterial(child.material);
        }}
      }});

      if (!molarMesh) {{
        notifyFlutter({{
          type: 'error',
          stage: 'glb_missing_mesh',
          message: 'Loaded GLB does not contain any renderable mesh.'
        }});
        return;
      }}

      simState.occlusalSurfaceY = sampleOcclusalCenterY();
      buildConformingGuideOutline();

      // Park handpiece cleanly above central occlusal fossa
      parkHandpieceAbovePoint(new THREE.Vector3(0, simState.occlusalSurfaceY + 0.14, 0));

      // Frame entire crown + roots cleanly with OrbitControls centered on modelCenter
      controls.target.copy(simState.modelCenter);
      setCameraPreset('perspective');

      simState.modelReady = true;
      console.log(
        'Sketchfab molar mounted: vertices=' + molarMesh.geometry.attributes.position.count +
        ', hasMap=' + !!(molarMesh.material && molarMesh.material.map) +
        ', occlusalY=' + simState.occlusalSurfaceY.toFixed(3)
      );

      notifyFlutter({{
        type: 'glb_loaded',
        vertices: molarMesh.geometry.attributes.position.count,
        hasTexture: !!(molarMesh.material && molarMesh.material.map)
      }});
      notifyFlutter({{ type: 'ready' }});
    }}

    // In-memory GLB parser
    function loadGLBFromBase64(base64Str) {{
      try {{
        const binaryString = atob(base64Str);
        const len = binaryString.length;
        const bytes = new Uint8Array(len);
        for (let i = 0; i < len; i++) {{
          bytes[i] = binaryString.charCodeAt(i);
        }}
        const gltfLoader = new THREE.GLTFLoader();
        gltfLoader.parse(bytes.buffer, '', function(gltf) {{
          setupMolarFromGLTF(gltf);
        }}, function(err) {{
          console.error('GLTF parse error:', err);
          notifyFlutter({{ type: 'error', stage: 'glb_parse_error', message: err.toString() }});
        }});
      }} catch (err) {{
        console.error('loadGLBFromBase64 exception:', err);
        notifyFlutter({{ type: 'error', stage: 'glb_decode_exception', message: err.toString() }});
      }}
    }}

    // --- 3D DENTAL HANDPIECE & INTERCHANGEABLE BURS ---
    const handpieceGroup = new THREE.Group();
    scene.add(handpieceGroup);

    const handpieceBodyMat = new THREE.MeshStandardMaterial({{
      color: 0xD8DFE8,
      metalness: 0.90,
      roughness: 0.24
    }});
    const handpieceGripMat = new THREE.MeshStandardMaterial({{
      color: 0x324458,
      metalness: 0.60,
      roughness: 0.42
    }});
    const burCarbideMat = new THREE.MeshStandardMaterial({{
      color: 0x909EAE,
      metalness: 0.88,
      roughness: 0.26
    }});
    const burDiamondMat = new THREE.MeshStandardMaterial({{
      color: 0x52E0D0,
      metalness: 0.60,
      roughness: 0.35
    }});

    // Contra-Angle Head (16 degree ergonomic tilt)
    const headGroup = new THREE.Group();
    headGroup.rotation.x = Math.PI * 0.09;

    const headGeo = new THREE.CylinderGeometry(0.11, 0.125, 0.28, 24);
    const headMesh = new THREE.Mesh(headGeo, handpieceBodyMat);
    headMesh.castShadow = true;
    headGroup.add(headMesh);

    const capGeo = new THREE.CylinderGeometry(0.085, 0.085, 0.04, 24);
    const capMesh = new THREE.Mesh(capGeo, handpieceGripMat);
    capMesh.position.y = 0.15;
    headGroup.add(capMesh);

    const neckGeo = new THREE.CylinderGeometry(0.065, 0.09, 1.15, 24);
    const neckMesh = new THREE.Mesh(neckGeo, handpieceBodyMat);
    neckMesh.rotation.z = Math.PI / 2;
    neckMesh.position.set(-0.62, 0.04, 0);
    neckMesh.castShadow = true;
    headGroup.add(neckMesh);

    const gripGeo = new THREE.CylinderGeometry(0.095, 0.105, 0.95, 24);
    const gripMesh = new THREE.Mesh(gripGeo, handpieceGripMat);
    gripMesh.rotation.z = Math.PI / 2;
    gripMesh.position.set(-1.55, 0.04, 0);
    headGroup.add(gripMesh);

    const nozzleGeo = new THREE.CylinderGeometry(0.012, 0.016, 0.10, 12);
    const nozzleMesh = new THREE.Mesh(nozzleGeo, handpieceBodyMat);
    nozzleMesh.position.set(0.075, -0.10, 0);
    nozzleMesh.rotation.z = -Math.PI / 4;
    headGroup.add(nozzleMesh);

    // High-speed bur spindle
    const burSpindle = new THREE.Group();
    burSpindle.position.y = -0.14;
    headGroup.add(burSpindle);

    const burShaftGeo = new THREE.CylinderGeometry(0.018, 0.018, 0.44, 16);
    const burShaftMesh = new THREE.Mesh(burShaftGeo, burCarbideMat);
    burShaftMesh.position.y = -0.20;
    burSpindle.add(burShaftMesh);

    // Exact tip marker used for world-space alignment onto hit.point
    const burTipMarker = new THREE.Object3D();
    burTipMarker.position.set(0, -0.46, 0);
    burSpindle.add(burTipMarker);

    const burHeads = {{
      'Round bur': null,
      'Fissure bur': null,
      'Inverted cone': null,
      'Explorer': null,
      'Diamond bur': null
    }};

    // 1. Round Bur (#4 Carbide)
    burHeads['Round bur'] = new THREE.Mesh(new THREE.SphereGeometry(0.062, 16, 16), burCarbideMat);
    burHeads['Round bur'].position.y = -0.42;
    burSpindle.add(burHeads['Round bur']);

    // 2. Straight Fissure Bur (#557)
    burHeads['Fissure bur'] = new THREE.Mesh(new THREE.CylinderGeometry(0.048, 0.048, 0.16, 16), burCarbideMat);
    burHeads['Fissure bur'].position.y = -0.41;
    burHeads['Fissure bur'].visible = false;
    burSpindle.add(burHeads['Fissure bur']);

    // 3. Inverted Cone Bur (#33.5)
    burHeads['Inverted cone'] = new THREE.Mesh(new THREE.ConeGeometry(0.062, 0.12, 16), burCarbideMat);
    burHeads['Inverted cone'].rotation.x = Math.PI;
    burHeads['Inverted cone'].position.y = -0.42;
    burHeads['Inverted cone'].visible = false;
    burSpindle.add(burHeads['Inverted cone']);

    // 4. Explorer Probe (Tactile shepherd's hook - Non-cutting diagnostic probe)
    const explorerGroup = new THREE.Group();
    const probeMesh = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.020, 0.34, 12), burCarbideMat);
    probeMesh.position.y = -0.20;
    explorerGroup.add(probeMesh);
    const hookMesh = new THREE.Mesh(new THREE.TorusGeometry(0.052, 0.010, 8, 16, Math.PI * 0.75), burCarbideMat);
    hookMesh.position.set(0.04, -0.40, 0);
    hookMesh.rotation.z = Math.PI / 4;
    explorerGroup.add(hookMesh);
    burHeads['Explorer'] = explorerGroup;
    burHeads['Explorer'].visible = false;
    burSpindle.add(explorerGroup);

    // 5. Diamond Bur
    burHeads['Diamond bur'] = new THREE.Mesh(new THREE.ConeGeometry(0.055, 0.16, 16), burDiamondMat);
    burHeads['Diamond bur'].position.y = -0.41;
    burHeads['Diamond bur'].visible = false;
    burSpindle.add(burHeads['Diamond bur']);

    handpieceGroup.add(headGroup);
    handpieceGroup.position.set(0, 1.65, 0);

    function parkHandpieceAbovePoint(targetWorldPt) {{
      handpieceGroup.updateMatrixWorld(true);
      const tipWorld = new THREE.Vector3();
      burTipMarker.getWorldPosition(tipWorld);
      const offset = targetWorldPt.clone().sub(tipWorld);
      handpieceGroup.position.add(offset);
    }}

    function moveHandpieceTipToward(targetWorldPt, alpha) {{
      handpieceGroup.updateMatrixWorld(true);
      const tipWorld = new THREE.Vector3();
      burTipMarker.getWorldPosition(tipWorld);
      const desiredPos = handpieceGroup.position.clone().add(targetWorldPt.clone().sub(tipWorld));
      handpieceGroup.position.lerp(desiredPos, alpha);
    }}

    // --- COOLANT SPRAY PARTICLES ---
    const PARTICLE_COUNT = 36;
    const particleGeo = new THREE.BufferGeometry();
    const particlePos = new Float32Array(PARTICLE_COUNT * 3);
    const particleVels = [];
    for (let i = 0; i < PARTICLE_COUNT; i++) {{
      particlePos[i * 3] = 0;
      particlePos[i * 3 + 1] = 0;
      particlePos[i * 3 + 2] = 0;
      particleVels.push(new THREE.Vector3(
        (Math.random() - 0.5) * 0.04,
        -Math.random() * 0.08 - 0.03,
        (Math.random() - 0.5) * 0.04
      ));
    }}
    particleGeo.setAttribute('position', new THREE.BufferAttribute(particlePos, 3));
    const particleMat = new THREE.PointsMaterial({{
      color: 0x9CECFB,
      size: 0.020,
      transparent: true,
      opacity: 0.0,
      blending: THREE.AdditiveBlending
    }});
    const sprayParticles = new THREE.Points(particleGeo, particleMat);
    scene.add(sprayParticles);

    // Warning Aura Ring
    const warningRingGeo = new THREE.RingGeometry(0.11, 0.16, 24);
    const warningRingMat = new THREE.MeshBasicMaterial({{
      color: 0xFF3B30,
      side: THREE.DoubleSide,
      transparent: true,
      opacity: 0.0
    }});
    const warningRingMesh = new THREE.Mesh(warningRingGeo, warningRingMat);
    warningRingMesh.rotation.x = -Math.PI / 2;
    scene.add(warningRingMesh);

    function setInstrument(instrumentName) {{
      simState.instrument = instrumentName;
      document.getElementById('instrument-title').textContent = instrumentName;
      Object.keys(burHeads).forEach(key => {{
        if (burHeads[key]) {{
          burHeads[key].visible = (key === instrumentName);
        }}
      }});
      if (instrumentName === 'Explorer') {{
        recordMistake('Non-cutting instrument selected for cavity preparation');
      }}
    }}

    // Class I Target Zone check in world coordinates
    function isInsideClassIBoundary(wx, wy, wz) {{
      // Must be on the occlusal table (not axial wall or roots)
      if (wy < simState.occlusalSurfaceY - 0.35) return false;
      // Central occlusal fossa / developmental groove region
      const rNorm = Math.hypot(wx / 0.42, wz / 0.30);
      return rNorm <= 1.05;
    }}

    // --- MESH-LOCAL 3D CAVITY DEFORMATION ---
    function performLocalizedCavityCut(hitPoint, depthIncrementWorld) {{
      if (!molarMesh || !molarMesh.geometry || !basePositionsBackup || !dentinMixArray) return;

      const geo = molarMesh.geometry;
      const posAttr = geo.attributes.position;
      const dentinAttr = geo.attributes.aDentinMix;
      const positions = posAttr.array;

      molarMesh.updateWorldMatrix(true, false);

      // Convert world hitPoint into molarMesh local space
      const localContact = molarMesh.worldToLocal(hitPoint.clone());

      // Convert world downward direction (0, -1, 0) into molarMesh local space
      const worldDownPt = hitPoint.clone().add(new THREE.Vector3(0, -1, 0));
      const localDownPt = molarMesh.worldToLocal(worldDownPt);
      const localDownVec = localDownPt.sub(localContact);
      const localUnitsPerWorldUnit = localDownVec.length() || 1.0;
      localDownVec.normalize();

      // World cutting radius by bur instrument
      let worldCutRadius = 0.14;
      if (simState.instrument === 'Fissure bur') worldCutRadius = 0.17;
      else if (simState.instrument === 'Round bur') worldCutRadius = 0.14;
      else if (simState.instrument === 'Inverted cone') worldCutRadius = 0.16;
      else if (simState.instrument === 'Diamond bur') worldCutRadius = 0.13;

      const localCutRadius = worldCutRadius * localUnitsPerWorldUnit;
      const maxAxialExtent = localCutRadius * 1.9;
      const maxCarveWorldUnits = 0.42; // Max ~2.8 mm depth

      const insideTarget = isInsideClassIBoundary(hitPoint.x, hitPoint.y, hitPoint.z);
      if (!insideTarget) {{
        recordMistake('Margin violation: cut outside Class I conservative boundary');
        flashWarningToast('⚠ MARGIN VIOLATION: Drilled outside Class I boundary');
        trigger3DWarningAura(hitPoint.x, hitPoint.y + 0.04, hitPoint.z);
      }}

      if (simState.currentDepthMm >= 2.2) {{
        recordMistake('Excessive depth: drilled beyond recommended 2.2mm pulpal floor');
        flashWarningToast('⚠ PULP PROXIMITY: Pulpal floor compromised');
        trigger3DWarningAura(hitPoint.x, hitPoint.y + 0.04, hitPoint.z);
      }}

      let modified = false;
      let maxCarvedWorldHere = 0.0;

      for (let i = 0; i < posAttr.count; i++) {{
        const vx = positions[i * 3];
        const vy = positions[i * 3 + 1];
        const vz = positions[i * 3 + 2];

        const dx = vx - localContact.x;
        const dy = vy - localContact.y;
        const dz = vz - localContact.z;

        const axialProj = dx * localDownVec.x + dy * localDownVec.y + dz * localDownVec.z;
        if (Math.abs(axialProj) > maxAxialExtent) continue;

        const radialSq = (dx * dx + dy * dy + dz * dz) - axialProj * axialProj;
        if (radialSq >= localCutRadius * localCutRadius) continue;

        const radialDist = Math.sqrt(Math.max(0.0, radialSq));
        const rRatio = radialDist / localCutRadius;

        let falloff;
        if (simState.instrument === 'Round bur') {{
          falloff = Math.sqrt(Math.max(0.0, 1.0 - rRatio * rRatio));
        }} else if (simState.instrument === 'Fissure bur') {{
          falloff = Math.max(0.0, 1.0 - Math.pow(rRatio, 4));
        }} else if (simState.instrument === 'Inverted cone') {{
          falloff = Math.cos(rRatio * (Math.PI / 2));
        }} else {{
          falloff = Math.max(0.0, 1.0 - rRatio);
        }}

        const localDelta = depthIncrementWorld * localUnitsPerWorldUnit * falloff;
        const newX = vx + localDownVec.x * localDelta;
        const newY = vy + localDownVec.y * localDelta;
        const newZ = vz + localDownVec.z * localDelta;

        const origX = basePositionsBackup[i * 3];
        const origY = basePositionsBackup[i * 3 + 1];
        const origZ = basePositionsBackup[i * 3 + 2];

        const carvedLocal =
          (newX - origX) * localDownVec.x +
          (newY - origY) * localDownVec.y +
          (newZ - origZ) * localDownVec.z;
        const carvedWorld = carvedLocal / localUnitsPerWorldUnit;

        if (carvedWorld <= maxCarveWorldUnits) {{
          positions[i * 3] = newX;
          positions[i * 3 + 1] = newY;
          positions[i * 3 + 2] = newZ;

          const localMm = Math.max(0.0, (carvedWorld / maxCarveWorldUnits) * 2.8);
          if (localMm > maxCarvedWorldHere) maxCarvedWorldHere = localMm;

          // Smoothly expose warm dentin (0.35mm -> 1.8mm) and pulp warning (> 2.2mm)
          let mixVal = 0.0;
          if (localMm > 2.2) {{
            mixVal = 1.0 + Math.min(1.0, (localMm - 2.2) / 0.5);
          }} else if (localMm > 0.25) {{
            mixVal = Math.min(1.0, (localMm - 0.25) / 0.95);
          }} else if (localMm > 0.05) {{
            mixVal = 0.20;
          }}
          if (mixVal > dentinMixArray[i]) {{
            dentinMixArray[i] = mixVal;
          }}
          modified = true;
        }}
      }}

      if (modified) {{
        posAttr.needsUpdate = true;
        dentinAttr.needsUpdate = true;
        geo.computeVertexNormals();
        geo.computeBoundingBox();
        geo.computeBoundingSphere();
      }}

      simState.currentDepthMm = Math.max(simState.currentDepthMm, maxCarvedWorldHere);
      simState.currentDepthMm = Math.min(2.8, simState.currentDepthMm + depthIncrementWorld * 2.2);
      simState.cavityProgress = Math.min(1.0, simState.currentDepthMm / simState.maxTargetDepthMm);

      updateDepthHUD();
      sendTelemetry();
    }}

    function updateDepthHUD() {{
      const valElem = document.getElementById('depth-hud-val');
      const labelElem = document.getElementById('depth-hud-label');
      valElem.textContent = simState.currentDepthMm.toFixed(2) + ' mm';

      if (simState.currentDepthMm > 2.2) {{
        valElem.style.color = '#F44336';
        labelElem.textContent = 'PULP DANGER';
        labelElem.style.color = '#F44336';
      }} else if (simState.currentDepthMm >= 1.5) {{
        valElem.style.color = '#52E0D0';
        labelElem.textContent = 'IDEAL FLOOR';
        labelElem.style.color = '#52E0D0';
      }} else {{
        valElem.style.color = '#FF9800';
        labelElem.textContent = 'PREP DEPTH';
        labelElem.style.color = '#8CA0B8';
      }}
    }}

    function trigger3DWarningAura(x, y, z) {{
      warningRingMesh.position.set(x, y, z);
      warningRingMat.opacity = 0.88;
    }}

    function flashWarningToast(msg) {{
      const toast = document.getElementById('warning-toast');
      toast.textContent = msg;
      toast.classList.add('visible');
      const dot = document.getElementById('status-dot');
      dot.className = 'dot error';

      clearTimeout(simState.toastTimeout);
      simState.toastTimeout = setTimeout(() => {{
        toast.classList.remove('visible');
        dot.className = simState.running ? 'dot' : 'dot warning';
      }}, 2400);
    }}

    function recordMistake(reason) {{
      const now = Date.now();
      if (now - simState.lastMistakeTime > 1500) {{
        simState.mistakeCount++;
        simState.lastMistakeTime = now;
        notifyFlutter({{
          type: 'mistake',
          mistakeCount: simState.mistakeCount,
          reason: reason
        }});
      }}
    }}

    // --- RAYCASTING & TOUCH INTERACTION ---
    const raycaster = new THREE.Raycaster();
    const pointer = new THREE.Vector2();
    let isTouching = false;

    function getCanvasCoords(e) {{
      const rect = renderer.domElement.getBoundingClientRect();
      const clientX = e.clientX || (e.touches && e.touches[0] ? e.touches[0].clientX : 0);
      const clientY = e.clientY || (e.touches && e.touches[0] ? e.touches[0].clientY : 0);
      return {{
        x: ((clientX - rect.left) / rect.width) * 2 - 1,
        y: -((clientY - rect.top) / rect.height) * 2 + 1
      }};
    }}

    renderer.domElement.addEventListener('pointerdown', (e) => {{
      isTouching = true;
      const coords = getCanvasCoords(e);
      pointer.x = coords.x;
      pointer.y = coords.y;

      if (simState.mode === 'drill') {{
        handleDrillInteraction();
      }}
    }});

    renderer.domElement.addEventListener('pointermove', (e) => {{
      const coords = getCanvasCoords(e);
      pointer.x = coords.x;
      pointer.y = coords.y;

      if (isTouching && simState.mode === 'drill') {{
        handleDrillInteraction();
      }}
    }});

    renderer.domElement.addEventListener('pointerup', () => {{
      isTouching = false;
      simState.isDrillingNow = false;
    }});

    renderer.domElement.addEventListener('pointercancel', () => {{
      isTouching = false;
      simState.isDrillingNow = false;
    }});

    function handleDrillInteraction() {{
      if (!molarMesh) return;
      raycaster.setFromCamera(pointer, camera);
      const intersects = raycaster.intersectObject(molarMesh, false);

      if (intersects.length > 0) {{
        const hit = intersects[0];
        moveHandpieceTipToward(hit.point, 0.45);

        if (simState.running) {{
          if (simState.instrument === 'Explorer') {{
            recordMistake('Non-cutting diagnostic probe cannot perform cavity cutting');
            flashWarningToast('⚠ EXPLORER: Non-cutting diagnostic probe');
            return;
          }}

          simState.isDrillingNow = true;
          const depthInc = 0.0045 * simState.pressure * (0.45 + simState.speed * 0.55);
          performLocalizedCavityCut(hit.point, depthInc);
        }}
      }}
    }}

    // --- CAMERA VIEW PRESETS ---
    function setCameraPreset(mode) {{
      document.querySelectorAll('.view-pill').forEach(btn => btn.classList.remove('active'));
      const activeBtn = document.getElementById('view-' + mode);
      if (activeBtn) activeBtn.classList.add('active');

      const mc = simState.modelCenter;
      if (mode === 'occlusal') {{
        animateCameraTo(0, 4.5, 0.01, mc.x, simState.occlusalSurfaceY * 0.75, mc.z);
      }} else if (mode === 'perspective') {{
        animateCameraTo(0.55, 2.35, 4.75, mc.x, mc.y, mc.z);
      }} else if (mode === 'buccal') {{
        animateCameraTo(0, 0.15, 5.0, mc.x, mc.y, mc.z);
      }}
    }}

    function resetCamera() {{
      setCameraPreset('perspective');
    }}

    function animateCameraTo(tx, ty, tz, cx, cy, cz) {{
      const startPos = camera.position.clone();
      const endPos = new THREE.Vector3(tx, ty, tz);
      const startTarget = controls.target.clone();
      const endTarget = new THREE.Vector3(cx, cy, cz);
      const duration = 450;
      const startTime = performance.now();

      function updateAnim(now) {{
        const progress = Math.min(1.0, (now - startTime) / duration);
        const ease = 0.5 - 0.5 * Math.cos(progress * Math.PI);
        camera.position.lerpVectors(startPos, endPos, ease);
        controls.target.lerpVectors(startTarget, endTarget, ease);
        controls.update();
        if (progress < 1.0) {{
          requestAnimationFrame(updateAnim);
        }}
      }}
      requestAnimationFrame(updateAnim);
    }}

    // Mode Toggle: DRILL vs ORBIT / INSPECT
    const btnMode = document.getElementById('btn-mode');
    btnMode.addEventListener('click', () => {{
      if (simState.mode === 'drill') {{
        simState.mode = 'orbit';
        controls.enabled = true;
        document.getElementById('mode-icon').textContent = '🔄';
        document.getElementById('mode-text').textContent = 'ORBIT';
        btnMode.classList.remove('active');
      }} else {{
        simState.mode = 'drill';
        controls.enabled = false;
        document.getElementById('mode-icon').textContent = '🎯';
        document.getElementById('mode-text').textContent = 'DRILL';
        btnMode.classList.add('active');
      }}
    }});

    const btnHandpiece = document.getElementById('btn-handpiece');
    btnHandpiece.addEventListener('click', () => {{
      simState.showHandpiece = !simState.showHandpiece;
      handpieceGroup.visible = simState.showHandpiece;
      btnHandpiece.classList.toggle('active', !simState.showHandpiece);
    }});

    const btnGuide = document.getElementById('btn-guide');
    btnGuide.addEventListener('click', () => {{
      simState.showGuide = !simState.showGuide;
      if (guideOutlineMesh) guideOutlineMesh.visible = simState.showGuide;
      btnGuide.classList.toggle('active', simState.showGuide);
    }});

    // --- ANIMATION LOOP ---
    const clock = new THREE.Clock();
    const autoRay = new THREE.Raycaster();
    const downDirVec = new THREE.Vector3(0, -1, 0);

    function animate() {{
      requestAnimationFrame(animate);
      const delta = clock.getDelta();

      if (simState.running && simState.instrument !== 'Explorer') {{
        const rpmSpeed = 45.0 * (0.35 + simState.speed * 0.65);
        burSpindle.rotation.y += rpmSpeed * delta;
      }}

      // Gentle autonomous fissure motion only when running, untouched, and in drill mode
      if (simState.running && !isTouching && simState.mode === 'drill' && molarMesh) {{
        const t = Math.sin(clock.getElapsedTime() * 0.75);
        const autoX = t * 0.26;
        const autoZ = 0.04 * Math.sin(t * Math.PI * 2);
        autoRay.set(new THREE.Vector3(autoX, 4.0, autoZ), downDirVec);
        const hits = autoRay.intersectObject(molarMesh, false);
        if (hits.length > 0) {{
          moveHandpieceTipToward(hits[0].point, 0.12);
          if (simState.instrument !== 'Explorer') {{
            const inc = 0.0018 * simState.pressure * simState.speed;
            performLocalizedCavityCut(hits[0].point, inc);
            simState.isDrillingNow = true;
          }}
        }}
      }}

      // Fine coolant spray mist particles
      if (simState.running && simState.isDrillingNow && simState.instrument !== 'Explorer') {{
        particleMat.opacity = THREE.MathUtils.lerp(particleMat.opacity, 0.65, 0.15);
        const positions = particleGeo.attributes.position.array;
        const tipPos = new THREE.Vector3();
        burTipMarker.getWorldPosition(tipPos);

        for (let i = 0; i < PARTICLE_COUNT; i++) {{
          positions[i * 3] += particleVels[i].x;
          positions[i * 3 + 1] += particleVels[i].y;
          positions[i * 3 + 2] += particleVels[i].z;

          if (positions[i * 3 + 1] < tipPos.y - 0.12 || Math.random() < 0.06) {{
            positions[i * 3] = tipPos.x + (Math.random() - 0.5) * 0.03;
            positions[i * 3 + 1] = tipPos.y + 0.08;
            positions[i * 3 + 2] = tipPos.z + (Math.random() - 0.5) * 0.03;
          }}
        }}
        particleGeo.attributes.position.needsUpdate = true;
      }} else {{
        particleMat.opacity = THREE.MathUtils.lerp(particleMat.opacity, 0.0, 0.25);
      }}

      if (warningRingMat.opacity > 0.01) {{
        warningRingMat.opacity -= delta * 0.85;
      }}

      controls.update();
      renderer.render(scene, camera);
    }}
    animate();

    window.addEventListener('resize', () => {{
      camera.aspect = window.innerWidth / window.innerHeight;
      camera.updateProjectionMatrix();
      renderer.setSize(window.innerWidth, window.innerHeight);
    }});

    // --- FLUTTER TWO-WAY BRIDGE ---
    function notifyFlutter(payload) {{
      const jsonStr = JSON.stringify(payload);
      if (window.DentSimChannel && window.DentSimChannel.postMessage) {{
        window.DentSimChannel.postMessage(jsonStr);
      }} else {{
        console.log('DentSimChannel payload:', jsonStr);
      }}
    }}

    function sendTelemetry() {{
      const depthRatio = Math.min(1.0, simState.currentDepthMm / simState.maxTargetDepthMm);
      const depthAccuracy = Math.max(0, 100 - Math.abs(depthRatio - simState.targetDepthNorm) * 120);
      const pressureAccuracy = Math.max(0, 100 - Math.abs(simState.pressure - 0.48) * 150);
      const precision = Math.round((depthAccuracy * 0.5 + pressureAccuracy * 0.5));

      notifyFlutter({{
        type: 'telemetry',
        depthMm: simState.currentDepthMm,
        depthScore: Math.round(depthAccuracy),
        pressureScore: Math.round(pressureAccuracy),
        precision: precision,
        mistakeCount: simState.mistakeCount,
        cavityProgress: simState.cavityProgress,
        isDrilling: simState.isDrillingNow
      }});
    }}

    window.DentSimEngine = {{
      start: function() {{
        simState.running = true;
        document.getElementById('status-dot').className = 'dot';
      }},
      pause: function() {{
        simState.running = false;
        simState.isDrillingNow = false;
        document.getElementById('status-dot').className = 'dot warning';
      }},
      reset: function() {{
        simState.running = false;
        simState.isDrillingNow = false;
        simState.currentDepthMm = 0.0;
        simState.cavityProgress = 0.0;
        simState.mistakeCount = 0;

        if (molarMesh && basePositionsBackup && dentinMixArray) {{
          const geo = molarMesh.geometry;
          const posAttr = geo.attributes.position;
          const pos = posAttr.array;
          for (let i = 0; i < pos.length; i++) {{
            pos[i] = basePositionsBackup[i];
          }}
          for (let i = 0; i < dentinMixArray.length; i++) {{
            dentinMixArray[i] = 0.0;
          }}
          posAttr.needsUpdate = true;
          geo.attributes.aDentinMix.needsUpdate = true;
          geo.computeVertexNormals();
          geo.computeBoundingBox();
          geo.computeBoundingSphere();
        }}

        parkHandpieceAbovePoint(new THREE.Vector3(0, simState.occlusalSurfaceY + 0.14, 0));
        updateDepthHUD();
        document.getElementById('status-dot').className = 'dot warning';
        sendTelemetry();
      }},
      setPressure: function(val) {{
        simState.pressure = parseFloat(val);
      }},
      setDepth: function(val) {{
        simState.targetDepthNorm = parseFloat(val);
      }},
      setSpeed: function(val) {{
        simState.speed = parseFloat(val);
      }},
      setInstrument: function(name) {{
        setInstrument(name);
      }},
      setCameraPreset: function(name) {{
        setCameraPreset(name);
      }},
      toggleHandpiece: function() {{
        btnHandpiece.click();
      }},
      toggleMode: function() {{
        btnMode.click();
      }},
      beginGLBTransfer: function() {{
        glbBase64Buffer = '';
      }},
      appendGLBChunk: function(chunk) {{
        glbBase64Buffer += chunk;
      }},
      finalizeGLBLoad: function() {{
        const data = glbBase64Buffer;
        glbBase64Buffer = '';
        loadGLBFromBase64(data);
      }},
      loadGLBFromBase64: function(base64Str) {{
        loadGLBFromBase64(base64Str);
      }}
    }};

    // Signal HTML DOM ready (GLB will arrive immediately via Flutter-JS asset bridge)
    setTimeout(() => {{
      notifyFlutter({{ type: 'dom_ready' }});
    }}, 40);
  </script>
</body>
</html>
"""

    print(f"Writing self-contained index.html to {out_html_path}...")
    with open(out_html_path, 'w', encoding='utf-8') as f:
        f.write(html_template)

    out_size = os.path.getsize(out_html_path)
    print(f"Successfully generated assets/3d/index.html ({out_size} bytes)")


if __name__ == '__main__':
    build_index_html()
