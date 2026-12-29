// สร้างเสียงทั้งหมดของเกมด้วยสูตร ไม่มีไฟล์เสียงของคนอื่น: node art_source/sound.js (รันในโฟลเดอร์เกม)
const fs = require('fs');
const RATE = 22050;
let seed = 7;
const rand = () => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 1073741824 - 1; };
const make = (secs, f) => Float64Array.from({ length: Math.round(secs * RATE) }, (_, i) => f(i / RATE, i));
const sin = (hz, t) => Math.sin(2 * Math.PI * hz * t);

function save(name, a, peak = 0.8) {
  const top = a.reduce((m, x) => Math.max(m, Math.abs(x)), 0);
  const b = Buffer.alloc(44 + a.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + a.length * 2, 4); b.write('WAVEfmt ', 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write('data', 36); b.writeUInt32LE(a.length * 2, 40);
  a.forEach((x, i) => b.writeInt16LE(Math.round(x / top * peak * 32767), 44 + i * 2));
  fs.writeFileSync(`assets/audio/${name}.wav`, b);
}
// กรองเสียงซ่าให้นุ่ม cut(t) = ความแหลม 0..1
function noise(secs, cut, vol) {
  let y = 0;
  return make(secs, t => { y += cut(t) * (rand() - y); return y * vol(t); });
}
function mix(secs, ...parts) {   // [เสียง, เริ่มวินาทีที่, ดังเท่าไร]
  const out = new Float64Array(Math.round(secs * RATE));
  for (const [a, at, vol] of parts) a.forEach((x, i) => { const j = i + Math.round(at * RATE); if (j < out.length) out[j] += x * vol; });
  return out;
}
// สายพิณ (Karplus-Strong)
function pluck(hz, secs, soft = 0.5) {
  const n = RATE / hz, size = Math.floor(n - 0.5), frac = n - 0.5 - size;
  const buf = Array.from({ length: size + 2 }, rand);
  for (let k = 0; k < 3; k++) for (let i = 1; i < buf.length; i++) buf[i] = buf[i] * (1 - soft) + buf[i - 1] * soft;
  const mean = buf.reduce((a, x) => a + x, 0) / buf.length, loud = Math.max(...buf.map(x => Math.abs(x - mean)));
  buf.forEach((x, i) => { buf[i] = (x - mean) / loud; });   // ทุกโน้ตดังเท่ากัน
  const out = new Float64Array(Math.round(secs * RATE));
  for (let i = 0; i < out.length; i++) {
    const at = k => k < 0 ? 0 : k < buf.length ? buf[k] : out[k];
    out[i] = i < buf.length ? buf[i] : 0.997 * 0.5 * ((at(i - size) + at(i - size - 1)) * (1 - frac) + (at(i - size - 1) + at(i - size - 2)) * frac);
  }
  const fade = 0.05 * RATE;
  return out.map((x, i) => x * Math.min(1, i / 40, (out.length - i) / fade));
}
const horn = (hz, secs) => make(secs, t => {
  let s = 0;
  for (let k = 1; k <= 6; k++) s += sin(hz * k * (1 + 0.003 * Math.sin(t * 30)), t) / k;
  return s * Math.min(1, t / 0.06) * Math.min(1, (secs - t) / 0.12);
});
const drum = (hz, secs) => make(secs, t => Math.sin(2 * Math.PI * (hz * t + hz * 0.06 * (1 - Math.exp(-t * 25)))) * Math.exp(-t * 7));
const knock = (hz) => make(0.16, t => (sin(hz, t) + 0.5 * sin(hz * 2.7, t) + rand() * 0.5 * Math.exp(-t * 200)) * Math.exp(-t * 38));
const bell = (hz, secs) => make(secs, t => (sin(hz, t) + 0.5 * sin(hz * 2.76, t) * Math.exp(-t * 4) + 0.25 * sin(hz * 5.4, t) * Math.exp(-t * 9)) * Math.exp(-t * 3.2));

save('tap', knock(620), 0.45);
save('open', noise(0.5, t => 0.05 + 0.35 * Math.sin(Math.PI * t / 0.5), t => Math.sin(Math.PI * t / 0.5) ** 2), 0.5);
save('build', mix(0.5, [knock(260), 0, 1], [knock(300), 0.16, 0.8], [knock(230), 0.3, 1.1]));
save('coin', mix(0.6, [bell(1320, 0.4), 0, 0.7], [bell(1760, 0.5), 0.08, 1]), 0.5);
save('hit', mix(0.7, [drum(62, 0.7), 0, 1], [noise(0.2, () => 0.3, t => Math.exp(-t * 25)), 0, 0.8]), 0.9);
save('sword', mix(0.45, [make(0.45, t => (sin(2130, t) + 0.8 * sin(3170, t) + 0.6 * sin(4310, t)) * Math.exp(-t * 13)), 0.03, 0.5],
  [noise(0.12, () => 0.8, t => Math.exp(-t * 35)), 0, 1.2]), 0.5);
save('chime', mix(1.4, [bell(880, 1.2), 0, 1], [bell(1108.7, 1.1), 0.1, 0.8], [bell(1318.5, 1.1), 0.2, 0.8]), 0.5);
save('horn', mix(1.7, [horn(146.8, 0.5), 0, 1], [horn(220, 1.1), 0.5, 1]), 0.7);
save('win', mix(2.2, [horn(293.7, 0.2), 0, 1], [horn(293.7, 0.2), 0.22, 1], [horn(370, 0.2), 0.44, 1],
  [horn(440, 1.4), 0.68, 1], [horn(293.7, 1.4), 0.68, 0.6], [horn(587.3, 1.4), 0.68, 0.4]), 0.7);
save('lose', mix(2.4, [horn(220, 0.5), 0, 1], [horn(196, 0.5), 0.5, 1], [horn(146.8, 1.3), 1, 1], [drum(55, 0.8), 1, 2]), 0.6);
{ // มังกรคำราม
  let phase = 0;
  const growl = make(1.6, t => { phase += (95 - 35 * t + 12 * Math.sin(t * 40)) / RATE; return ((phase % 1) * 2 - 1) * Math.sin(Math.PI * t / 1.6); });
  let y = 0;
  save('roar', mix(1.6, [growl.map(x => (y += 0.22 * (Math.tanh(x * 3) - y))), 0, 1],
    [noise(1.6, () => 0.18, t => Math.sin(Math.PI * t / 1.6)), 0, 1.6]), 0.85);
}

// เพลง: พิณเดี่ยวโหมดดอเรียน 16 ห้อง วนต่อกันสนิทเพราะหางเสียงไหลกลับไปต้นเพลง
const BEAT = 60 / 80, BAR = BEAT * 4;
const song = new Float64Array(Math.round(16 * BAR * RATE));
const add = (a, at, vol) => a.forEach((x, i) => { song[(i + Math.round(at * RATE)) % song.length] += x * vol; });
const HZ = {};
['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'].forEach((n, i) => { for (let o = 1; o < 7; o++) HZ[n + o] = 440 * 2 ** ((i - 9) / 12 + o - 4); });
const CHORDS = { Dm: ['D2', 'A2', 'D3', 'F3', 'A3'], C: ['C2', 'G2', 'C3', 'E3', 'G3'], F: ['F2', 'C3', 'F3', 'A3', 'C4'],
  G: ['G2', 'D3', 'G3', 'B3', 'D4'], Am: ['A2', 'E3', 'A3', 'C4', 'E4'] };
const BARS = 'Dm C Dm Am Dm G F C F C G Dm F Am C Dm'.split(' ');
// ทำนอง หนึ่งช่อง = ครึ่งจังหวะ จุด = ปล่อยเสียงค้าง
const TUNE = `A4 . . F4 G4 . A4 . | G4 . E4 . C4 . . . | D4 . F4 . A4 . D5 . | C5 . A4 . E4 . . .
| A4 . . F4 A4 . D5 . | B4 . A4 . G4 . . . | A4 . C5 . A4 . F4 . | G4 . . E4 C4 . . .
| C5 . . A4 C5 . F5 . | E5 . D5 . C5 . . . | B4 . D5 . B4 . G4 . | A4 . F4 . D4 . . .
| F4 . A4 . C5 . A4 . | E4 . A4 . C5 . B4 A4 | G4 . E4 . G4 . E4 . | D4 . . . . . . .`.split('|');
BARS.forEach((c, b) => {
  const [root, ...rest] = CHORDS[c];
  add(pluck(HZ[root], 3.4, 0.7), b * BAR, 0.9);
  [1, 2, 3, 2, 1, 2, 3, 2].forEach((k, i) => { if (i) add(pluck(HZ[rest[k]], 1.6, 0.7), b * BAR + i * BEAT / 2 + rand() * 0.008, 0.36); });
  add(make(BAR * 1.2, t => (sin(HZ[root] * 2, t) + 0.5 * sin(HZ[rest[0]] * 2, t)) * Math.sin(Math.PI * t / (BAR * 1.2)) ** 2), b * BAR, 0.05);
  TUNE[b].trim().split(/\s+/).forEach((n, i) => { if (n !== '.') add(pluck(HZ[n], 2.2, 0.35), b * BAR + i * BEAT / 2 + rand() * 0.01, 0.75); });
});
let warm = 0;   // ตัดเสียงแหลมให้นุ่มแบบพิณสายไส้
save('music', song.map(x => (warm += 0.45 * (x - warm))), 0.8);
