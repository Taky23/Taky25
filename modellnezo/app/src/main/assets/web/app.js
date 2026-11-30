// 3D Néző – megjelenítő (three.js, teljesen offline)
import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { unzipSync } from 'three/addons/libs/fflate.module.js';

const $ = (id) => document.getElementById(id);
const Android = window.Android || null;

// ───────────── jelenet ─────────────
const canvas = $('view');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2.5));
renderer.toneMapping = THREE.NeutralToneMapping;
renderer.toneMappingExposure = 1.0;

const scene = new THREE.Scene();
const pmrem = new THREE.PMREMGenerator(renderer);
const envTex = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environment = envTex;

const camera = new THREE.PerspectiveCamera(45, 1, 0.01, 1000);
camera.position.set(3, 2, 4);

const controls = new OrbitControls(camera, canvas);
controls.enableDamping = true;
controls.dampingFactor = 0.09;
controls.screenSpacePanning = true;
controls.touches = { ONE: THREE.TOUCH.ROTATE, TWO: THREE.TOUCH.DOLLY_PAN };

const hemi = new THREE.HemisphereLight(0xffffff, 0x445566, 0.9);
scene.add(hemi);
const sun = new THREE.DirectionalLight(0xffffff, 2.2);
scene.add(sun);
scene.add(sun.target);

let grid = null;
const root = new THREE.Group();   // ebbe kerül a modell
scene.add(root);

const state = {
  model: null, mixer: null, clips: [], action: null, clipIndex: 0, playing: true, speed: 1,
  wire: false, grid: true, env: true, light: 1.0, angle: 45, bg: 0, radius: 1,
  file: null, format: '', size: 0, home: null,
};

const BACKGROUNDS = [
  { name: 'Sötét', c: '#101318' }, { name: 'Grafit', c: '#2a2f36' }, { name: 'Szürke', c: '#7d848c' }, { name: 'Világos', c: '#d9dde2' },
  { name: 'Fehér', c: '#ffffff' }, { name: 'Fekete', c: '#000000' }, { name: 'Éjkék', c: '#0f1d33' }, { name: 'Zöld', c: '#173226' },
];
try { const s = JSON.parse(localStorage.getItem('nezo3d') || '{}'); Object.assign(state, { bg: s.bg ?? 0, grid: s.grid ?? true, env: s.env ?? true, light: s.light ?? 1, angle: s.angle ?? 45 }); } catch {}
function savePrefs() { try { localStorage.setItem('nezo3d', JSON.stringify({ bg: state.bg, grid: state.grid, env: state.env, light: state.light, angle: state.angle })); } catch {} }

function applyBg() {
  const c = new THREE.Color(BACKGROUNDS[state.bg].c);
  scene.background = c;
  document.body.style.background = BACKGROUNDS[state.bg].c;
  if (grid) {
    const light = c.getHSL({}).l > 0.5;
    grid.material.color.set(light ? 0x000000 : 0xffffff);
    grid.material.opacity = light ? 0.16 : 0.12;
  }
}
function applyLight() {
  scene.environment = state.env ? envTex : null;
  hemi.intensity = 0.9 * state.light * (state.env ? 0.6 : 1.4);
  sun.intensity = 2.2 * state.light;
  const r = state.radius * 4, a = THREE.MathUtils.degToRad(state.angle);
  sun.position.set(Math.cos(a) * r, r * 1.2, Math.sin(a) * r);
  renderer.toneMappingExposure = 0.6 + 0.4 * state.light;
}

function resize() {
  const w = window.innerWidth, h = window.innerHeight;
  renderer.setSize(w, h, false);
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
}
window.addEventListener('resize', resize);
resize();

const clock = new THREE.Clock();
renderer.setAnimationLoop(() => {
  const dt = clock.getDelta();
  if (state.mixer && state.playing) state.mixer.update(dt * state.speed);
  controls.update();
  renderer.render(scene, camera);
});

// dupla koppintás = nézet visszaállítása
let lastTap = 0, tapStart = null;
canvas.addEventListener('pointerdown', (e) => { tapStart = { x: e.clientX, y: e.clientY, t: performance.now() }; });
canvas.addEventListener('pointerup', (e) => {
  if (!tapStart) return;
  const moved = Math.hypot(e.clientX - tapStart.x, e.clientY - tapStart.y) > 12 || performance.now() - tapStart.t > 300;
  tapStart = null;
  if (moved) return;
  const now = performance.now();
  if (now - lastTap < 320) { resetView(true); lastTap = 0; } else lastTap = now;
});

// ───────────── betöltők ─────────────
const LOADERS = {
  glb: 'gltf', gltf: 'gltf', fbx: 'fbx', obj: 'obj', stl: 'stl', dae: 'dae', '3ds': '3ds', ply: 'ply', '3mf': '3mf',
  usdz: 'usdz', wrl: 'vrml', vrml: 'vrml', amf: 'amf', lwo: 'lwo', vox: 'vox', xyz: 'xyz', pcd: 'pcd', kmz: 'kmz',
  vtk: 'vtk', vtp: 'vtk', gcode: 'gcode', gco: 'gcode', nc: 'gcode',
};
const PRIORITY = ['glb', 'gltf', 'fbx', 'obj', 'dae', 'usdz', '3mf', '3ds', 'kmz', 'stl', 'ply', 'wrl', 'vrml', 'amf', 'lwo', 'vox', 'vtk', 'vtp', 'gcode', 'gco', 'nc', 'xyz', 'pcd'];
const NAMES = {
  gltf: 'glTF', fbx: 'FBX', obj: 'OBJ', stl: 'STL', dae: 'Collada', '3ds': '3DS', ply: 'PLY', '3mf': '3MF', usdz: 'USDZ',
  vrml: 'VRML', amf: 'AMF', lwo: 'LightWave', vox: 'MagicaVoxel', xyz: 'XYZ pontfelhő', pcd: 'PCD pontfelhő', kmz: 'KMZ',
  vtk: 'VTK', gcode: 'G-code',
};

const extOf = (n) => (n.split('?')[0].split('.').pop() || '').toLowerCase();
const baseOf = (u) => { let s = u.split('?')[0].split('#')[0]; s = s.split(/[\\/]/).pop(); try { s = decodeURIComponent(s); } catch {} return s.toLowerCase(); };

function makeManager(resMap, onProgress) {
  const m = new THREE.LoadingManager();
  const known = new Set(resMap.values());
  m.setURLModifier((url) => {
    if (url.startsWith('data:') || known.has(url)) return url;
    const b = baseOf(url);
    if (resMap.has(b)) return resMap.get(b);
    // kiterjesztés nélküli egyezés (pl. a textúra .tga helyett .png-ként van meg)
    const stem = b.replace(/\.[^.]+$/, '');
    for (const [k, v] of resMap) if (k.replace(/\.[^.]+$/, '') === stem && /\.(png|jpe?g|webp|bmp|tga|dds|ktx2)$/.test(k)) return v;
    return url;
  });
  if (onProgress) m.onProgress = onProgress;
  return m;
}

async function loadModel(kind, url, mgr, resMap, files) {
  switch (kind) {
    case 'gltf': {
      const { GLTFLoader } = await import('three/addons/loaders/GLTFLoader.js');
      const { DRACOLoader } = await import('three/addons/loaders/DRACOLoader.js');
      const { KTX2Loader } = await import('three/addons/loaders/KTX2Loader.js');
      const { MeshoptDecoder } = await import('three/addons/libs/meshopt_decoder.module.js');
      const l = new GLTFLoader(mgr);
      l.setDRACOLoader(new DRACOLoader().setDecoderPath('./three/jsm/libs/draco/gltf/'));
      l.setKTX2Loader(new KTX2Loader().setTranscoderPath('./three/jsm/libs/basis/').detectSupport(renderer));
      l.setMeshoptDecoder(MeshoptDecoder);
      const g = await l.loadAsync(url, prog);
      return { object: g.scene || g.scenes[0], clips: g.animations };
    }
    case 'fbx': {
      const { FBXLoader } = await import('three/addons/loaders/FBXLoader.js');
      const o = await new FBXLoader(mgr).loadAsync(url, prog);
      return { object: o, clips: o.animations };
    }
    case 'obj': {
      const { OBJLoader } = await import('three/addons/loaders/OBJLoader.js');
      const { MTLLoader } = await import('three/addons/loaders/MTLLoader.js');
      const l = new OBJLoader(mgr);
      // MTL keresése: az OBJ-ben megadott mtllib, vagy bármelyik .mtl a fájlok között
      let mtlUrl = null;
      try {
        const text = await (await fetch(url)).text();
        const m = text.match(/^\s*mtllib\s+(.+?)\s*$/m);
        if (m && resMap.has(baseOf(m[1]))) mtlUrl = resMap.get(baseOf(m[1]));
        if (!mtlUrl) for (const [k, v] of resMap) if (k.endsWith('.mtl')) { mtlUrl = v; break; }
        if (mtlUrl) {
          const mats = await new MTLLoader(mgr).loadAsync(mtlUrl);
          mats.preload();
          l.setMaterials(mats);
        }
        return { object: l.parse(text), clips: [] };
      } catch (e) {
        if (mtlUrl) console.warn('MTL hiba', e);
        return { object: await l.loadAsync(url, prog), clips: [] };
      }
    }
    case 'stl': {
      const { STLLoader } = await import('three/addons/loaders/STLLoader.js');
      const g = await new STLLoader(mgr).loadAsync(url, prog);
      // sok STL-ben nulla normálvektor van → újraszámolás (különben fekete lenne)
      const nrm = g.attributes.normal;
      let bad = !nrm;
      if (nrm) for (let i = 0; i < Math.min(nrm.count, 300); i++) if (nrm.getX(i) === 0 && nrm.getY(i) === 0 && nrm.getZ(i) === 0) { bad = true; break; }
      if (bad) { g.deleteAttribute('normal'); g.computeVertexNormals(); }
      g.rotateX(-Math.PI / 2); // az STL (3D nyomtatás) Z-felfelé van
      const mat = new THREE.MeshStandardMaterial({ color: g.hasColors ? 0xffffff : 0xa9b6c3, metalness: 0.15, roughness: 0.55, vertexColors: !!g.hasColors });
      if (g.hasColors && g.alpha !== undefined) { mat.opacity = g.alpha; mat.transparent = g.alpha < 1; }
      return { object: new THREE.Mesh(g, mat), clips: [] };
    }
    case 'ply': {
      const { PLYLoader } = await import('three/addons/loaders/PLYLoader.js');
      const g = await new PLYLoader(mgr).loadAsync(url, prog);
      const hasColor = !!g.attributes.color;
      if (g.index) {
        if (!g.attributes.normal) g.computeVertexNormals();
        return { object: new THREE.Mesh(g, new THREE.MeshStandardMaterial({ color: hasColor ? 0xffffff : 0xb8c4cf, vertexColors: hasColor, roughness: 0.6 })), clips: [] };
      }
      return { object: makePoints(g), clips: [] };
    }
    case 'dae': {
      const { ColladaLoader } = await import('three/addons/loaders/ColladaLoader.js');
      const c = await new ColladaLoader(mgr).loadAsync(url, prog);
      return { object: c.scene, clips: c.scene.animations || c.animations || [] };
    }
    case 'kmz': {
      const { KMZLoader } = await import('three/addons/loaders/KMZLoader.js');
      const c = await new KMZLoader(mgr).loadAsync(url, prog);
      return { object: c.scene, clips: [] };
    }
    case '3ds': {
      const { TDSLoader } = await import('three/addons/loaders/TDSLoader.js');
      const l = new TDSLoader(mgr);
      return { object: await l.loadAsync(url, prog), clips: [] };
    }
    case '3mf': {
      const { ThreeMFLoader } = await import('three/addons/loaders/3MFLoader.js');
      const o = await new ThreeMFLoader(mgr).loadAsync(url, prog);
      o.rotation.x = -Math.PI / 2; // a 3MF Z-felfelé
      return { object: o, clips: [] };
    }
    case 'usdz': {
      const { USDZLoader } = await import('three/addons/loaders/USDZLoader.js');
      return { object: await new USDZLoader(mgr).loadAsync(url, prog), clips: [] };
    }
    case 'vrml': {
      const { VRMLLoader } = await import('three/addons/loaders/VRMLLoader.js');
      return { object: await new VRMLLoader(mgr).loadAsync(url, prog), clips: [] };
    }
    case 'amf': {
      const { AMFLoader } = await import('three/addons/loaders/AMFLoader.js');
      const o = await new AMFLoader(mgr).loadAsync(url, prog);
      o.rotation.x = -Math.PI / 2;
      return { object: o, clips: [] };
    }
    case 'lwo': {
      const { LWOLoader } = await import('three/addons/loaders/LWOLoader.js');
      const r = await new LWOLoader(mgr).loadAsync(url, prog);
      const g = new THREE.Group();
      r.meshes.forEach((m) => g.add(m));
      return { object: g, clips: [] };
    }
    case 'vox': {
      const { VOXLoader, VOXMesh } = await import('three/addons/loaders/VOXLoader.js');
      const chunks = await new VOXLoader(mgr).loadAsync(url, prog);
      const g = new THREE.Group();
      chunks.forEach((c) => g.add(new VOXMesh(c)));
      return { object: g, clips: [] };
    }
    case 'xyz': {
      const { XYZLoader } = await import('three/addons/loaders/XYZLoader.js');
      return { object: makePoints(await new XYZLoader(mgr).loadAsync(url, prog)), clips: [] };
    }
    case 'pcd': {
      const { PCDLoader } = await import('three/addons/loaders/PCDLoader.js');
      const p = await new PCDLoader(mgr).loadAsync(url, prog);
      return { object: makePoints(p.geometry), clips: [] };
    }
    case 'vtk': {
      const { VTKLoader } = await import('three/addons/loaders/VTKLoader.js');
      const g = await new VTKLoader(mgr).loadAsync(url, prog);
      if (!g.attributes.normal) g.computeVertexNormals();
      const hasColor = !!g.attributes.color;
      return { object: new THREE.Mesh(g, new THREE.MeshStandardMaterial({ color: hasColor ? 0xffffff : 0xb8c4cf, vertexColors: hasColor, side: THREE.DoubleSide })), clips: [] };
    }
    case 'gcode': {
      const { GCodeLoader } = await import('three/addons/loaders/GCodeLoader.js');
      const o = await new GCodeLoader(mgr).loadAsync(url, prog);
      return { object: o, clips: [] };
    }
  }
  throw new Error('Ismeretlen formátum');
}

function makePoints(g) {
  const hasColor = !!g.attributes.color;
  g.computeBoundingSphere();
  const mat = new THREE.PointsMaterial({ size: 2.5, color: hasColor ? 0xffffff : 0x7fe3d8, vertexColors: hasColor, sizeAttenuation: false });
  return new THREE.Points(g, mat);
}

// betöltési folyamat kijelzése
let progTotal = 0;
function prog(e) {
  if (!loadingActive) return;
  const total = e.total || progTotal;
  if (total > 0) setLoading(null, Math.min(1, e.loaded / total));
}
let loadingActive = false;
function setLoading(text, frac) {
  loadingActive = true;
  $('loading').hidden = false;
  if (text != null) $('ltext').textContent = text;
  $('lbar').style.width = frac == null ? '0%' : Math.round(frac * 100) + '%';
}
function endLoading() { loadingActive = false; $('loading').hidden = true; }

// ───────────── fájlok megnyitása ─────────────
const blobUrls = [];
function freeBlobs() { while (blobUrls.length) URL.revokeObjectURL(blobUrls.pop()); }

async function openFiles(list) {
  // list: [{name, url, size}]
  closeSheet();
  if (!list.length) return;
  freeBlobs();
  try {
    setLoading('Betöltés…', null);
    let entries = list.slice();

    // ZIP: kicsomagolás a memóriába
    const zips = entries.filter((f) => extOf(f.name) === 'zip');
    for (const z of zips) {
      setLoading('ZIP kicsomagolása: ' + z.name, null);
      const buf = new Uint8Array(await (await fetch(z.url)).arrayBuffer());
      const out = unzipSync(buf);
      entries = entries.filter((f) => f !== z);
      for (const [path, data] of Object.entries(out)) {
        if (!data.length || path.endsWith('/') || path.startsWith('__MACOSX')) continue;
        const name = path.split('/').pop();
        const u = URL.createObjectURL(new Blob([data]));
        blobUrls.push(u);
        entries.push({ name, url: u, size: data.length, path });
      }
    }

    const blend = entries.find((f) => extOf(f.name) === 'blend');
    let main = null;
    for (const ext of PRIORITY) { main = entries.find((f) => extOf(f.name) === ext); if (main) break; }
    if (!main) {
      endLoading();
      if (blend) return showBlendHelp();
      return toast('Ezt a fájlt nem tudom megnyitni: ' + list.map((f) => f.name).join(', '), true);
    }

    const resMap = new Map();
    for (const f of entries) {
      resMap.set(f.name.toLowerCase(), f.url);
      if (f.path) resMap.set(f.path.toLowerCase(), f.url);
    }

    const kind = LOADERS[extOf(main.name)];
    progTotal = main.size > 0 ? main.size : 0;
    setLoading('Betöltés: ' + main.name, null);
    const mgr = makeManager(resMap, (url, done, total) => { if (loadingActive && total > 1) setLoading('Textúrák: ' + done + ' / ' + total, done / total); });
    const res = await loadModel(kind, main.url, mgr, resMap, entries);
    setModel(res.object, res.clips || []);
    state.file = main.name;
    state.format = NAMES[kind] || kind.toUpperCase();
    state.size = entries.reduce((s, f) => s + (f.size > 0 ? f.size : 0), 0);
    $('fname').textContent = main.name;
    $('fsub').textContent = state.format + (state.size > 0 ? ' · ' + fmtSize(state.size) : '') + (entries.length > 1 ? ' · ' + entries.length + ' fájl' : '');
    endLoading();
  } catch (e) {
    console.error(e);
    endLoading();
    toast('Nem sikerült megnyitni: ' + (e && e.message ? e.message : e), true);
  }
}

function showBlendHelp() {
  openSheet('Blender fájl (.blend)', `
    <p>A .blend a Blender saját mentése, ami szinte minden Blender-verzióval változik, ezért telefonon egyik néző sem tudja rendesen megnyitni.</p>
    <p><b>Így nyisd meg:</b> Blenderben <b>File → Export → glTF 2.0 (.glb/.gltf)</b>, a formátumnál válaszd a <b>glTF Binary (.glb)</b>-t. Az anyagok, textúrák és animációk is átjönnek.</p>
    <div class="btnrow"><button class="btn pri" id="blOk">Értem</button></div>`);
  $('blOk').onclick = closeSheet;
}

function disposeModel() {
  if (state.mixer) { state.mixer.stopAllAction(); state.mixer = null; }
  if (!state.model) return;
  root.remove(state.model);
  state.model.traverse((o) => {
    if (o.geometry) o.geometry.dispose();
    const ms = Array.isArray(o.material) ? o.material : o.material ? [o.material] : [];
    for (const m of ms) {
      for (const k in m) { const v = m[k]; if (v && v.isTexture) v.dispose(); }
      m.dispose();
    }
  });
  state.model = null;
}

function setModel(obj, clips) {
  disposeModel();
  state.model = obj;
  root.add(obj);

  // anyagok: dupla oldal a vékony modelleknél, drótváz állapot
  obj.traverse((o) => {
    if (o.isMesh) {
      const ms = Array.isArray(o.material) ? o.material : [o.material];
      ms.forEach((m) => { if (m) { m.side = THREE.DoubleSide; if (m.wireframe !== undefined) m.userData.wire0 = m.wireframe; } });
    }
  });

  // középre, a talajra
  obj.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(obj, true);
  if (box.isEmpty()) box.set(new THREE.Vector3(-1, -1, -1), new THREE.Vector3(1, 1, 1));
  const center = box.getCenter(new THREE.Vector3());
  obj.position.x -= center.x; obj.position.z -= center.z; obj.position.y -= box.min.y;
  obj.updateMatrixWorld(true);
  const size = box.getSize(new THREE.Vector3());
  state.dims = size.clone();
  state.radius = Math.max(size.length() / 2, 1e-4);

  // rács
  if (grid) { scene.remove(grid); grid.geometry.dispose(); grid.material.dispose(); }
  const gsize = niceGrid(Math.max(size.x, size.z) * 2.2);
  grid = new THREE.GridHelper(gsize, 20);
  grid.material.transparent = true;
  grid.material.depthWrite = false;
  grid.visible = state.grid;
  scene.add(grid);

  // kamera
  camera.near = state.radius / 200;
  camera.far = state.radius * 400;
  camera.updateProjectionMatrix();
  controls.minDistance = state.radius * 0.05;
  controls.maxDistance = state.radius * 40;
  state.home = { target: new THREE.Vector3(0, size.y / 2, 0) };
  resetView(false);

  // animációk
  state.clips = clips || [];
  state.clipIndex = 0;
  state.playing = true;
  if (state.clips.length) {
    state.mixer = new THREE.AnimationMixer(obj);
    playClip(0);
  }
  $('bAnim').hidden = !state.clips.length;

  applyWire();
  applyBg();
  applyLight();
  $('empty').hidden = true;
  $('tools').hidden = false;
}

function niceGrid(v) {
  const p = Math.pow(10, Math.floor(Math.log10(v)));
  for (const m of [1, 2, 5, 10]) if (m * p >= v) return m * p;
  return 10 * p;
}

function resetView(smooth) {
  if (!state.home) return;
  const r = state.radius;
  const fov = THREE.MathUtils.degToRad(camera.fov);
  const fit = r / Math.sin(fov / 2) * (camera.aspect < 1 ? 1.15 / Math.max(camera.aspect, 0.45) : 1.05);
  const dir = new THREE.Vector3(0.9, 0.55, 1.2).normalize();
  const to = state.home.target.clone().add(dir.multiplyScalar(fit));
  if (!smooth) { camera.position.copy(to); controls.target.copy(state.home.target); controls.update(); return; }
  const fromP = camera.position.clone(), fromT = controls.target.clone(), t0 = performance.now();
  const step = () => {
    const k = Math.min(1, (performance.now() - t0) / 380), e = 1 - Math.pow(1 - k, 3);
    camera.position.lerpVectors(fromP, to, e);
    controls.target.lerpVectors(fromT, state.home.target, e);
    if (k < 1) requestAnimationFrame(step);
  };
  step();
}

function applyWire() {
  if (!state.model) return;
  state.model.traverse((o) => {
    if (!o.isMesh) return;
    const ms = Array.isArray(o.material) ? o.material : [o.material];
    ms.forEach((m) => { if (m && 'wireframe' in m) m.wireframe = state.wire || !!m.userData.wire0; });
  });
}

function playClip(i) {
  if (!state.mixer) return;
  if (state.action) state.action.stop();
  state.clipIndex = i;
  state.action = state.mixer.clipAction(state.clips[i]);
  state.action.reset().play();
}

// ───────────── felület ─────────────
function fmtSize(b) {
  if (b < 1024) return b + ' B';
  if (b < 1048576) return (b / 1024).toFixed(1) + ' KB';
  return (b / 1048576).toFixed(1) + ' MB';
}
const fmtNum = (n) => n.toLocaleString('hu-HU');
const fmtLen = (v) => (v >= 100 ? v.toFixed(0) : v >= 1 ? v.toFixed(2) : v.toPrecision(3));

let toastT = 0;
function toast(msg, err) {
  const t = $('toast');
  t.textContent = msg;
  t.classList.toggle('err', !!err);
  t.hidden = false;
  clearTimeout(toastT);
  toastT = setTimeout(() => (t.hidden = true), err ? 4500 : 2200);
}

function openSheet(title, html) {
  $('shTitle').textContent = title;
  $('shBody').innerHTML = html;
  $('sheet').hidden = false;
  $('scrim').hidden = false;
}
function closeSheet() { $('sheet').hidden = true; $('scrim').hidden = true; }
$('scrim').onclick = closeSheet;

function sliderHtml(id, label, min, max, step, val, fmt) {
  return `<div class="slider"><div class="lbl"><span>${label}</span><span id="${id}V">${fmt(val)}</span></div>
    <input type="range" id="${id}" min="${min}" max="${max}" step="${step}" value="${val}"></div>`;
}
function bindSlider(id, fmt, fn) {
  const el = $(id);
  el.oninput = () => { const v = parseFloat(el.value); $(id + 'V').textContent = fmt(v); fn(v); };
}
function bindSwitch(id, fn) {
  const el = $(id);
  el.onclick = () => { el.classList.toggle('on'); fn(el.classList.contains('on')); };
}

function showLight() {
  const pct = (v) => Math.round(v * 100) + '%';
  const deg = (v) => Math.round(v) + '°';
  openSheet('Fény', `
    ${sliderHtml('sLight', 'Fényerő', 0.2, 2.5, 0.05, state.light, pct)}
    ${sliderHtml('sAngle', 'Irány', 0, 360, 1, state.angle, deg)}
    <div class="row"><label>Környezeti tükröződés<br><small style="color:var(--dim)">Fém és fényes anyagokhoz</small></label><div class="switch ${state.env ? 'on' : ''}" id="swEnv"></div></div>
    <div class="btnrow"><button class="btn" id="lReset">Alapértelmezett</button></div>`);
  bindSlider('sLight', pct, (v) => { state.light = v; applyLight(); savePrefs(); });
  bindSlider('sAngle', deg, (v) => { state.angle = v; applyLight(); savePrefs(); });
  bindSwitch('swEnv', (on) => { state.env = on; applyLight(); savePrefs(); });
  $('lReset').onclick = () => { state.light = 1; state.angle = 45; state.env = true; applyLight(); savePrefs(); showLight(); };
}

function showBg() {
  openSheet('Háttér', `<div class="swatches">${BACKGROUNDS.map((b, i) =>
    `<button class="sw ${i === state.bg ? 'on' : ''}" data-i="${i}" style="background:${b.c}"><span>${b.name}</span></button>`).join('')}</div>`);
  $('shBody').querySelectorAll('.sw').forEach((el) => el.onclick = () => {
    state.bg = +el.dataset.i; applyBg(); savePrefs();
    $('shBody').querySelectorAll('.sw').forEach((x) => x.classList.toggle('on', x === el));
  });
}

function showAnim() {
  const x = (v) => v.toFixed(2).replace(/\.?0+$/, '') + '×';
  openSheet('Animáció', `
    <div class="chips">${state.clips.map((c, i) =>
      `<button class="chip ${i === state.clipIndex ? 'on' : ''}" data-i="${i}">${esc(c.name || ('Animáció ' + (i + 1)))} · ${c.duration.toFixed(1)} mp</button>`).join('')}</div>
    ${sliderHtml('sSpeed', 'Sebesség', 0.1, 3, 0.05, state.speed, x)}
    <div class="btnrow"><button class="btn" id="aRestart">Elölről</button><button class="btn pri" id="aPlay">${state.playing ? 'Szünet' : 'Lejátszás'}</button></div>`);
  $('shBody').querySelectorAll('.chip').forEach((el) => el.onclick = () => {
    playClip(+el.dataset.i); state.playing = true;
    $('shBody').querySelectorAll('.chip').forEach((c) => c.classList.toggle('on', c === el));
    $('aPlay').textContent = 'Szünet';
  });
  bindSlider('sSpeed', x, (v) => { state.speed = v; });
  $('aPlay').onclick = () => { state.playing = !state.playing; $('aPlay').textContent = state.playing ? 'Szünet' : 'Lejátszás'; };
  $('aRestart').onclick = () => { playClip(state.clipIndex); state.playing = true; $('aPlay').textContent = 'Szünet'; };
}

function showInfo() {
  let verts = 0, tris = 0, meshes = 0, points = 0, lines = 0, bones = 0;
  const mats = new Set(), texs = new Set();
  state.model.traverse((o) => {
    if (o.isBone) bones++;
    const g = o.geometry;
    if (g && g.attributes && g.attributes.position) {
      const n = g.attributes.position.count;
      verts += n;
      if (o.isMesh) { meshes++; tris += (g.index ? g.index.count : n) / 3; }
      else if (o.isPoints) points += n;
      else if (o.isLine) lines++;
    }
    const ms = Array.isArray(o.material) ? o.material : o.material ? [o.material] : [];
    ms.forEach((m) => { mats.add(m); for (const k in m) { const v = m[k]; if (v && v.isTexture) texs.add(v); } });
  });
  const d = state.dims;
  const rows = [
    ['Formátum', state.format], ['Méret', state.size > 0 ? fmtSize(state.size) : '–'],
    ['Csúcsok', fmtNum(verts)], ['Háromszögek', fmtNum(Math.round(tris))], ['Hálók', fmtNum(meshes)],
    ...(points ? [['Pontok', fmtNum(points)]] : []), ...(lines ? [['Vonalak', fmtNum(lines)]] : []),
    ['Anyagok', fmtNum(mats.size)], ['Textúrák', fmtNum(texs.size)],
    ...(bones ? [['Csontok', fmtNum(bones)]] : []), ...(state.clips.length ? [['Animációk', fmtNum(state.clips.length)]] : []),
    ['Méretek (Sz × M × H)', `${fmtLen(d.x)} × ${fmtLen(d.y)} × ${fmtLen(d.z)}`],
  ];
  openSheet(state.file || 'Infó', `<table class="info">${rows.map((r) => `<tr><td>${r[0]}</td><td>${esc(String(r[1]))}</td></tr>`).join('')}</table>`);
}

function showRecent() {
  let list = [];
  if (Android) { try { list = JSON.parse(Android.getRecent()); } catch {} }
  const ago = (t) => {
    const m = Math.round((Date.now() - t) / 60000);
    if (m < 1) return 'most'; if (m < 60) return m + ' perce'; const h = Math.round(m / 60);
    if (h < 24) return h + ' órája'; return Math.round(h / 24) + ' napja';
  };
  openSheet('Legutóbbiak', list.length ? list.map((r, i) => `
    <div class="rec" data-i="${i}"><div class="ext">${esc(extOf(r.title).toUpperCase().slice(0, 4) || '3D')}</div>
    <div class="nm"><div>${esc(r.title)}</div><div>${ago(r.time)}${r.count > 1 ? ' · ' + r.count + ' fájl' : ''}</div></div>
    <button class="x" data-del="${i}"><svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6 6 18"/></svg></button></div>`).join('')
    + '<div class="btnrow"><button class="btn" id="rClear">Lista törlése</button></div>'
    : '<div class="muted">Még nem nyitottál meg semmit.</div>');
  $('shBody').querySelectorAll('.rec').forEach((el) => el.onclick = (e) => {
    const del = e.target.closest('[data-del]');
    if (del) { Android.removeRecentAt(+del.dataset.del); showRecent(); return; }
    closeSheet();
    setLoading('Megnyitás…', null);
    if (!Android.openRecent(+el.dataset.i)) { endLoading(); toast('A fájl már nem érhető el (törölve vagy áthelyezve).', true); }
  });
  const c = $('rClear'); if (c) c.onclick = () => { Android.clearRecent(); showRecent(); };
}

function screenshot() {
  renderer.render(scene, camera);
  const data = canvas.toDataURL('image/png');
  const name = (state.file || 'modell').replace(/\.[^.]+$/, '') + '_' + new Date().toISOString().replace(/[-:T]/g, '').slice(0, 14);
  if (Android) {
    toast(Android.saveImage(data, name) ? 'Elmentve: Képek / 3D Nezo' : 'Nem sikerült menteni', false);
  } else {
    const a = document.createElement('a'); a.href = data; a.download = name + '.png'; a.click();
  }
}

const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

// eszköztár
$('tools').addEventListener('click', (e) => {
  const b = e.target.closest('button'); if (!b) return;
  switch (b.dataset.act) {
    case 'reset': resetView(true); break;
    case 'wire': state.wire = !state.wire; b.classList.toggle('on', state.wire); applyWire(); break;
    case 'grid': state.grid = !state.grid; b.classList.toggle('on', state.grid); if (grid) grid.visible = state.grid; savePrefs(); break;
    case 'light': showLight(); break;
    case 'bg': showBg(); break;
    case 'anim': showAnim(); break;
    case 'info': showInfo(); break;
    case 'shot': screenshot(); break;
  }
});
document.querySelector('[data-act="grid"]').classList.toggle('on', state.grid);

function pick() {
  if (Android) Android.pickFiles();
  else $('fileInput').click();
}
$('bOpen').onclick = pick;
$('bOpen2').onclick = pick;
$('bRecent').onclick = () => (Android ? showRecent() : toast('Csak az appban érhető el.'));
$('fileInput').onchange = (e) => {
  const fl = [...e.target.files].map((f) => { const u = URL.createObjectURL(f); return { name: f.name, url: u, size: f.size }; });
  e.target.value = '';
  openFiles(fl);
};

// az Android oldal hívja
window.hpOpenFiles = (json) => { try { openFiles(JSON.parse(json)); } catch (e) { toast('Hiba: ' + e.message, true); } };
window.hpBack = () => {
  if (!$('sheet').hidden) { closeSheet(); return true; }
  return false;
};

applyBg();
applyLight();
if (Android) Android.ready();
