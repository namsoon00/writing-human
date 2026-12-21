// Optional offline simplification. Supply meshoptimizer's installed package path.
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const [folder, library] = process.argv.slice(2);
if (!folder || !library) throw new Error('Usage: node tool/pack_cafe_avatar_lod.mjs <asset-folder> <meshoptimizer-directory>');
const {MeshoptSimplifier} = await import(pathToFileURL(path.join(library, 'meshopt_simplifier.js')));
await MeshoptSimplifier.ready;
for (const name of ['man', 'woman']) {
  const filename = path.join(folder, `avatar-${name}-v1.bin`);
  const buffer = fs.readFileSync(filename);
  const vertexCount = buffer.readUInt32LE(4), indexCount = buffer.readUInt32LE(8);
  const boneCount = buffer.readUInt32LE(12);
  let offset = 16;
  for (let i = 0; i < boneCount; i++) offset += 1 + buffer[offset] + 12;
  function floats(count) {
    const result = Float32Array.from({length: count}, (_, i) => buffer.readFloatLE(offset + 4 * i));
    offset += count * 4;
    return result;
  }
  const positions = floats(vertexCount * 3), normals = floats(vertexCount * 3), uv = floats(vertexCount * 2);
  offset += vertexCount * 20;
  const indices = Uint32Array.from({length: indexCount}, (_, i) => buffer.readUInt16LE(offset + 2 * i));
  offset += indexCount * 2;
  const attributes = new Float32Array(vertexCount * 5);
  const locked = new Uint8Array(vertexCount);
  for (let i = 0; i < vertexCount; i++) {
    attributes.set(normals.subarray(i * 3, i * 3 + 3), i * 5);
    attributes.set(uv.subarray(i * 2, i * 2 + 2), i * 5 + 3);
    // Keep the most sensitive face and finger silhouettes and simplify fabric.
    if (positions[i * 3 + 1] > 1.065 || Math.abs(positions[i * 3]) > .48) locked[i] = 1;
  }
  const [compact, error] = MeshoptSimplifier.simplifyWithAttributes(indices, positions, 3,
      attributes, 5, [.35, .35, .35, 1, 1], locked, 4200 * 3, .018, ['RegularizeLight']);
  const extra = Buffer.alloc(4 + compact.length * 2);
  extra.writeUInt32LE(compact.length, 0);
  compact.forEach((index, i) => extra.writeUInt16LE(index, 4 + 2 * i));
  fs.writeFileSync(filename, Buffer.concat([buffer.subarray(0, offset), extra]));
  console.log(name, indices.length / 3, '→', compact.length / 3, 'error', error);
}
