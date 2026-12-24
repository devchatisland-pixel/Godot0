// The 78 wall neons of Chat City's Boulevard (ChatCityApp public/models/neons), as one Godot pack:
//
//   FREEMODELS/curated/neon_wall.glb          one node per neon, named like its file
//
// The files of the web app are packed with EXT_meshopt_compression, which Godot does not read:
// they are unpacked here, and their tubes simplified (they are drawn small on the map). Front +Z,
// centred on x / y, back on z = 0. The eight neons the app took from this project are left out.
//
// Usage:  node tools/build_wall_neons.mjs [ChatCityApp folder]
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const APP = process.argv[2] ?? 'F:/Chat-City/ChatCityApp';
const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const OUT = path.join(ROOT, 'FREEMODELS/curated/neon_wall.glb');
const SRC = path.join(APP, 'public/models/neons');
const OURS = new Set(['love', 'club-xxx', 'club-live', 'heart', 'palm', 'martini', 'woman', 'bar']);
const MAX_TRIS = 2200;      // per neon
const MAX_ERROR = 0.006;    // share of the size of the neon

const libs = path.join(APP, 'node_modules/three/examples/jsm/libs');
const { MeshoptDecoder } = await import(pathToFileURL(path.join(libs, 'meshopt_decoder.module.js')));
const { MeshoptSimplifier } = await import(pathToFileURL(path.join(libs, 'meshopt_simplifier.module.js')));
await MeshoptDecoder.ready;
await MeshoptSimplifier.ready;

const ARRAYS = { 5120: Int8Array, 5121: Uint8Array, 5122: Int16Array, 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };
const NORM = { 5120: 127, 5121: 255, 5122: 32767, 5123: 65535 };
const WIDTH = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4 };

function read(file) {
  const b = fs.readFileSync(file);
  const n = b.readUInt32LE(12);
  const j = JSON.parse(b.subarray(20, 20 + n).toString());
  const bin = b.subarray(28 + n);
  const views = j.bufferViews.map((v) => {
    const c = v.extensions?.EXT_meshopt_compression;
    if (!c) return new Uint8Array(bin.subarray(v.byteOffset ?? 0, (v.byteOffset ?? 0) + v.byteLength));
    const out = new Uint8Array(c.count * c.byteStride);
    MeshoptDecoder.decodeGltfBuffer(out, c.count, c.byteStride,
      new Uint8Array(bin.subarray(c.byteOffset ?? 0, (c.byteOffset ?? 0) + c.byteLength)), c.mode, c.filter);
    return out;
  });
  const accessor = (i) => {
    const a = j.accessors[i], T = ARRAYS[a.componentType], w = WIDTH[a.type];
    const view = views[a.bufferView], stride = j.bufferViews[a.bufferView].byteStride ?? w * T.BYTES_PER_ELEMENT;
    const out = a.type === 'SCALAR' ? new Uint32Array(a.count) : new Float32Array(a.count * w);
    for (let k = 0; k < a.count; k++) {
      const row = new T(view.buffer, (a.byteOffset ?? 0) + k * stride, w);
      for (let c = 0; c < w; c++) out[k * w + c] = a.normalized ? Math.max(row[c] / NORM[a.componentType], -1) : row[c];
    }
    return out;
  };
  return { j, accessor };
}

const g = { asset: { version: '2.0', generator: 'tools/build_wall_neons.mjs' }, extensionsUsed: ['GODOT_single_root'],
  scene: 0, scenes: [{ nodes: [0] }], nodes: [{ name: 'neon_wall', children: [] }], meshes: [], materials: [], accessors: [], bufferViews: [] };
const chunks = []; let size = 0;
function add(arr, type, target, minmax) {
  g.bufferViews.push({ buffer: 0, byteOffset: size, byteLength: arr.byteLength, target });
  const raw = Buffer.from(arr.buffer, arr.byteOffset, arr.byteLength);
  const pad = Buffer.alloc((4 - (raw.length % 4)) % 4);
  chunks.push(raw, pad); size += raw.length + pad.length;
  const w = WIDTH[type];
  const a = { bufferView: g.bufferViews.length - 1, componentType: arr instanceof Float32Array ? 5126 : 5123, count: arr.length / w, type };
  if (minmax) {
    a.min = [0, 1, 2].map((c) => { let m = Infinity; for (let i = c; i < arr.length; i += 3) m = Math.min(m, arr[i]); return m; });
    a.max = [0, 1, 2].map((c) => { let m = -Infinity; for (let i = c; i < arr.length; i += 3) m = Math.max(m, arr[i]); return m; });
  }
  return g.accessors.push(a) - 1;
}
const mats = new Map();

let before = 0, after = 0;
for (const f of fs.readdirSync(SRC).filter((x) => x.endsWith('.glb')).sort()) {
  const id = f.slice(0, -4);
  if (OURS.has(id)) continue;
  const { j, accessor } = read(path.join(SRC, f));
  const parts = [];
  for (const node of j.nodes) {
    if (node.mesh === undefined) continue;
    if (node.rotation || node.matrix || node.children) throw new Error(`${id}: node transform not handled`);
    const s = node.scale ?? [1, 1, 1], t = node.translation ?? [0, 0, 0];
    for (const p of j.meshes[node.mesh].primitives) {
      const pos = accessor(p.attributes.POSITION), nrm = accessor(p.attributes.NORMAL), idx = accessor(p.indices);
      for (let i = 0; i < pos.length; i++) pos[i] = pos[i] * s[i % 3] + t[i % 3];
      parts.push({ pos, nrm, idx, mat: j.materials[p.material] });
    }
  }
  const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
  for (const p of parts) p.pos.forEach((v, i) => { lo[i % 3] = Math.min(lo[i % 3], v); hi[i % 3] = Math.max(hi[i % 3], v); });
  const off = [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]];
  const span = Math.max(hi[0] - lo[0], hi[1] - lo[1]);
  const total = parts.reduce((n, p) => n + p.idx.length / 3, 0);
  before += total;
  const primitives = [];
  let kept = 0;
  for (const p of parts) {
    const want = Math.floor((p.idx.length / 3) * Math.min(1, MAX_TRIS / total)) * 3;
    const [idx] = MeshoptSimplifier.simplify(p.idx, p.pos, 3, want, MAX_ERROR * span, ['ErrorAbsolute']);
    const map = new Map(), pos = [], nrm = [], out = new Uint16Array(idx.length);
    idx.forEach((v, k) => {
      if (!map.has(v)) {
        map.set(v, map.size);
        for (let c = 0; c < 3; c++) { pos.push(p.pos[v * 3 + c] - off[c]); nrm.push(p.nrm[v * 3 + c]); }
      }
      out[k] = map.get(v);
    });
    if (!idx.length) continue;
    kept += idx.length / 3;
    const key = JSON.stringify(p.mat);
    if (!mats.has(key)) mats.set(key, g.materials.push(p.mat) - 1);
    primitives.push({ attributes: { POSITION: add(new Float32Array(pos), 'VEC3', 34962, true), NORMAL: add(new Float32Array(nrm), 'VEC3', 34962) },
      indices: add(out, 'SCALAR', 34963), material: mats.get(key) });
  }
  after += kept;
  g.meshes.push({ name: id, primitives });
  g.nodes[0].children.push(g.nodes.push({ name: id, mesh: g.meshes.length - 1 }) - 1);
  console.log(`${id.padEnd(20)} ${(hi[0] - lo[0]).toFixed(2)} x ${(hi[1] - lo[1]).toFixed(2)} x ${(hi[2] - lo[2]).toFixed(2)}  ${total} -> ${kept}`);
}
g.buffers = [{ byteLength: size }];
let js = Buffer.from(JSON.stringify(g));
js = Buffer.concat([js, Buffer.alloc((4 - (js.length % 4)) % 4, ' ')]);
const u32 = (...v) => { const b = Buffer.alloc(v.length * 4); v.forEach((x, i) => b.writeUInt32LE(x, i * 4)); return b; };
fs.writeFileSync(OUT, Buffer.concat([u32(0x46546c67, 2, 28 + js.length + size), u32(js.length, 0x4e4f534a), js, u32(size, 0x004e4942), ...chunks]));
console.log(`${g.meshes.length} neons, ${before} -> ${after} triangles, ${g.materials.length} materials, ${Math.round(fs.statSync(OUT).size / 1024)} KB -> ${OUT}`);
