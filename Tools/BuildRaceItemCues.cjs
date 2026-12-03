/* Synthesize the 42 one-second cues in catalog order into one mono WAV. */
const fs = require("node:fs");
const path = require("node:path");
const cues = [
  ["rush",170],["fizz",500],["rush",95],["motor",80],["splash",280],["motor",130],
  ["slide",420],["splash",650],["plop",330],["spring",180],["clang",130],["swirl",180],
  ["quack",220],["swirl",390],["splash",130],["chime",430],["chime",610],["clang",180],
  ["swirl",600],["bubbles",460],["chime",750],["spring",230],["motor",210],["spring",140],
  ["spring",320],["swirl",720],["bubbles",680],["plop",195],["swirl",870],["chime",335],
  ["splash",720],["spring",115],["slide",690],["bubbles",560],["plop",115],["burst",460],
  ["splash",420],["quack",170],["spring",260],["rush",630],["cluck",460],["quack",105]
];
const rate = 32000;
const wav = Buffer.alloc(44 + cues.length*rate*2);
wav.write("RIFF"); wav.writeUInt32LE(wav.length-8,4); wav.write("WAVEfmt ",8);
wav.writeUInt32LE(16,16); wav.writeUInt16LE(1,20); wav.writeUInt16LE(1,22);
wav.writeUInt32LE(rate,24); wav.writeUInt32LE(rate*2,28); wav.writeUInt16LE(2,32);
wav.writeUInt16LE(16,34); wav.write("data",36); wav.writeUInt32LE(wav.length-44,40);
let seed=0x517219, low=0;
for (const [index,[kind,pitch]] of cues.entries()) {
  let phase=0;
  for (let i=0;i<rate;i++) {
    const t=i/rate, tau=2*Math.PI;
    seed=(Math.imul(1664525,seed)+1013904223)>>>0;
    low += 0.105*((seed/0x80000000-1)-low);
    let hz=pitch, env=Math.min(1,t/.012)*Math.max(0,1-t/.78)**2;
    let noise=0, harmonics=.16, step=0;
    switch(kind) {
      case "rush": hz*=.5+2.1*t; noise=.66; break;
      case "motor": hz*=.65+1.2*t+.05*Math.sin(t*65); harmonics=.65; break;
      case "slide": hz*=2.5*Math.exp(-3.3*t); break;
      case "fizz": noise=.8; hz*=2+.8*Math.sin(80*t); break;
      case "splash": noise=.82; hz*=1.3*Math.exp(-4*t); break;
      case "spring": hz*=1.1+.7*Math.sin(30*t)*Math.exp(-4*t); harmonics=.4; break;
      case "swirl": hz*=1.2+.65*Math.sin(13*t); break;
      case "clang": harmonics=.84; hz*=1+.08*Math.exp(-24*t); break;
      case "chime": hz*=2**(Math.floor(t*7)%4/3); break;
      case "quack": case "cluck":
        step=(t*(kind==="quack"?4:8))%1;
        env*=Math.sin(Math.PI*step)**1.6; hz*=1.55-.8*step; harmonics=.85; break;
      case "bubbles": case "burst":
        step=(t*(kind==="bubbles"?11:6))%1; env*=Math.exp(-3*step);
        hz*=1.85-step; break;
      case "plop": hz*=.7+2.3*Math.exp(-23*t); break;
    }
    phase+=tau*hz/rate;
    const tone=(Math.sin(phase)+harmonics*Math.sin(2*phase)+harmonics*.5*Math.sin(3.03*phase))/(1+1.5*harmonics);
    const v=env*((1-noise)*tone+noise*2.3*low);
    wav.writeInt16LE(Math.round(24000*Math.max(-1,Math.min(1,v))),44+2*(index*rate+i));
  }
}
fs.writeFileSync(path.join(__dirname,"../Assets/RaceItems/RaceItemCues.wav"),wav);
