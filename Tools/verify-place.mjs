// Read the Studio binary without opening or modifying the place. Requires Node 24.
import fs from 'node:fs';
import { zstdDecompressSync } from 'node:zlib';
import { fileURLToPath } from 'node:url';

const root = new URL('../', import.meta.url);
const read = (path) => fs.readFileSync(new URL(path, root));
const binary = read('Paddle Panic.rbxl');
const manifest = JSON.parse(read('Source/place-scripts.json'));
const classes = new Map(), instances = new Map(), sharedStrings = [];
const scriptClasses = new Set(['Script', 'LocalScript', 'ModuleScript']);
for (let offset = 32; offset < binary.length;) {
  const tag = binary.toString('ascii', offset, offset + 4);
  const compressed = binary.readUInt32LE(offset + 4);
  const size = binary.readUInt32LE(offset + 8);
  offset += 16;
  const raw = binary.subarray(offset, offset + (compressed || size));
  offset += raw.length;
  if (!['INST', 'PRNT', 'PROP', 'SSTR'].includes(tag)) continue;
  const data = compressed ? zstdDecompressSync(raw) : raw;
  let cursor = 0;
  const uint = () => { const n = data.readUInt32LE(cursor); cursor += 4; return n; };
  const bytes = () => { const n = uint(); cursor += n; return data.subarray(cursor - n, cursor); };
  function integers(count, references) {
    let sum = 0;
    const result = Array.from({ length: count }, (_, i) => {
      let n = 0;
      for (let j = 0; j < 4; j++) n = n * 256 + data[cursor + i + count * j];
      return references ? (sum += (n >>> 1) ^ -(n & 1)) : n;
    });
    cursor += count * 4;
    return result;
  }
  if (tag === 'INST') {
    const id = uint(), type = bytes().toString();
    cursor++;
    const refs = integers(uint(), true);
    classes.set(id, { type, refs });
    for (const ref of refs) instances.set(ref, { type, name: type });
  } else if (tag === 'PRNT') {
    cursor++;
    const count = uint(), children = integers(count, true), parents = integers(count, true);
    children.forEach((child, i) => { instances.get(child).parent = parents[i]; });
  } else if (tag === 'SSTR') {
    uint();
    const count = uint();
    for (let i = 0; i < count; i++) { cursor += 16; sharedStrings.push(bytes()); }
  } else {
    const { type, refs } = classes.get(uint());
    const key = bytes().toString(), format = data[cursor++];
    if (key === 'Name' && format === 1) {
      refs.forEach(ref => { instances.get(ref).name = bytes().toString(); });
    } else if (key === 'Source' && scriptClasses.has(type)) {
      const strings = format === 28 ? integers(refs.length, false).map(i => sharedStrings[i]) : null;
      if (!strings && format !== 1) throw new Error('Unsupported Source format ' + format);
      refs.forEach((ref, i) => { instances.get(ref).source = (strings ? strings[i] : bytes()).toString(); });
    }
  }
}

const normalize = text => text.replace(/\r\n/g, '\n').trimEnd();
const seen = new Set(), errors = [];
for (const inst of instances.values()) {
  if (!scriptClasses.has(inst.type)) continue;
  const parts = [];
  for (let node = inst; node; node = instances.get(node.parent)) parts.unshift(node.name);
  const path = parts.join('.');
  if (seen.has(path)) errors.push('Duplicate ' + path);
  seen.add(path);
  const target = manifest[path];
  if (!target) errors.push('Unmapped ' + path);
  else if (normalize(read('Source/' + target).toString()) !== normalize(inst.source))
    errors.push('Source mismatch ' + path + ' -> ' + target);
}
for (const path of Object.keys(manifest)) if (!seen.has(path)) errors.push('Missing ' + path);
console.log(fileURLToPath(new URL('Paddle Panic.rbxl', root)), seen.size, 'scripts');
for (const error of errors) console.error(error);
if (errors.length) process.exitCode = 1;
