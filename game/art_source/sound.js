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

save('tap', knock(420), 0.35);
save('open', noise(0.5, t => 0.03 + 0.12 * Math.sin(Math.PI * t / 0.5), t => Math.sin(Math.PI * t / 0.5) ** 2), 0.5);
save('build', mix(0.5, [knock(260), 0, 1], [knock(300), 0.16, 0.8], [knock(230), 0.3, 1.1]));
save('coin', mix(0.6, [bell(784, 0.4), 0, 0.7], [bell(1047, 0.5), 0.08, 1]), 0.4);
save('hit', mix(0.7, [drum(62, 0.7), 0, 1], [noise(0.2, () => 0.3, t => Math.exp(-t * 25)), 0, 0.8]), 0.9);
save('sword', mix(0.45, [make(0.45, t => (sin(820, t) + 0.6 * sin(1370, t) + 0.25 * sin(2210, t)) * Math.exp(-t * 16)), 0.03, 0.5],
  [noise(0.12, () => 0.25, t => Math.exp(-t * 35)), 0, 1.6]), 0.45);
save('chime', mix(1.4, [bell(587.3, 1.2), 0, 1], [bell(740, 1.1), 0.1, 0.8], [bell(880, 1.1), 0.2, 0.8]), 0.45);
save('horn', mix(1.7, [horn(146.8, 0.5), 0, 1], [horn(220, 1.1), 0.5, 1]), 0.45);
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

{ // ฟ้าร้องไกล ๆ
  save('thunder', mix(3.2, [noise(3.2, t => 0.05 + 0.1 * Math.exp(-t * 3), t => Math.min(1, t / 0.05) * Math.exp(-t * 1.3) * (1 + 0.5 * Math.sin(t * 17) * Math.sin(t * 5))), 0, 1], [drum(38, 2), 0.05, 0.25]), 0.7);
  // เสียงบรรยากาศวนต่อกันสนิท: หางเสียงจางทับหัวเสียง
  const loop = (a, over) => { const n = a.length - Math.round(over * RATE); return a.slice(0, n).map((x, i) => { const u = Math.min(1, i / (a.length - n)); return x * Math.sqrt(u) + (i < a.length - n ? a[n + i] * Math.sqrt(1 - u) : 0); }); };
  save('wind', loop(noise(9, t => 0.03 + 0.02 * Math.sin(t * 0.9) + 0.008 * Math.sin(t * 2.3), t => 0.6 + 0.4 * Math.sin(t * 0.8 + 1)), 1), 0.35);
  // กองไฟ: เสียงครางต่ำกรองสามชั้นไม่ให้ซ่า กับไม้แตกเปาะทุ้ม ๆ นาน ๆ ที
  let deep = noise(9, () => 0.05, () => 1);
  for (let k = 0; k < 2; k++) { let y = 0; deep = deep.map(x => (y += 0.05 * (x - y))); }
  const low = deep.reduce((m, x) => Math.max(m, Math.abs(x)), 0);
  const pops = [];
  for (let t = 0.3; t < 7.8; t += 0.25 + 0.75 * Math.abs(rand())) {
    const hz = 260 + 340 * Math.abs(rand());
    pops.push([make(0.09, u => sin(hz * (1 - u * 2), u) * Math.min(1, u / 0.002) * Math.exp(-u * 70)), t, 0.15 + 0.4 * Math.abs(rand())]);
  }
  save('fire', loop(mix(9, [deep.map((x, i) => x / low * (0.8 + 0.2 * Math.sin(i / RATE * 1.7))), 0, 0.7], ...pops), 1), 0.3);
  seed = 230695480;   // เสียงที่สร้างต่อจากนี้จะได้เหมือนเดิม
}

// เพลง: ช่องละครึ่งจังหวะ จุด = ปล่อยเสียงค้าง วนต่อกันสนิทเพราะหางเสียงไหลกลับไปต้นเพลง
const HZ = {};
['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'].forEach((n, i) => { for (let o = 1; o < 7; o++) HZ[n + o] = 440 * 2 ** ((i - 9) / 12 + o - 4); });
const CHORDS = { Dm: ['D2', 'A2', 'D3', 'F3', 'A3'], C: ['C2', 'G2', 'C3', 'E3', 'G3'], F: ['F2', 'C3', 'F3', 'A3', 'C4'],
  G: ['G2', 'D3', 'G3', 'B3', 'D4'], Am: ['A2', 'E3', 'A3', 'C4', 'E4'], Gm: ['G2', 'D3', 'G3', 'A#3', 'D4'], Bb: ['A#1', 'F2', 'A#2', 'D3', 'F3'],
  Em: ['E2', 'B2', 'E3', 'G3', 'B3'], D: ['D2', 'A2', 'D3', 'F#3', 'A3'], A: ['A2', 'E3', 'A3', 'C#4', 'E4'], Bm: ['B1', 'F#2', 'B2', 'D3', 'F#3'],
  Eb: ['D#2', 'A#2', 'D#3', 'G3', 'A#3'] };
const flute = (hz, secs) => make(secs, t => (Math.sin(2 * Math.PI * hz * t + 0.25 * Math.sin(t * 32)) + 0.22 * sin(hz * 2, t) + 0.06 * rand()) * Math.min(1, t / 0.07) * Math.min(1, (secs - t) / 0.18));
const LEADS = { harp: hz => pluck(hz, 2.2, 0.35), horn: (hz, secs) => horn(hz / 2, secs), flute, bell: hz => bell(hz, 2.6) };
const tap = noise(0.12, () => 0.35, t => Math.exp(-t * 40));
// lead = เครื่องที่เล่นทำนอง loud = ดังเท่าไร beat = กลองต่อห้อง (D หนัก t เบา) pick = ลำดับสายพิณ
function compose(name, { bpm, bars, tune, lead = 'harp', loud = 0.75, beat = '', pick = [1, 2, 3, 2, 1, 2, 3, 2], bright = 0.45 }) {
  const BEAT = 60 / bpm, BAR = BEAT * 4, song = new Float64Array(Math.round(bars.length * BAR * RATE));
  const add = (a, at, vol) => a.forEach((x, i) => { song[(i + Math.round(at * RATE)) % song.length] += x * vol; });
  bars.forEach((c, b) => {
    const [root, ...rest] = CHORDS[c];
    add(pluck(HZ[root], 3.4, 0.7), b * BAR, 0.9);
    pick.forEach((k, i) => { if (i && k) add(pluck(HZ[rest[k]], 1.6, 0.7), b * BAR + i * BEAT / 2 + rand() * 0.008, 0.36); });
    add(make(BAR * 1.2, t => (sin(HZ[root] * 2, t) + 0.5 * sin(HZ[rest[0]] * 2, t)) * Math.sin(Math.PI * t / (BAR * 1.2)) ** 2), b * BAR, 0.05);
    const notes = tune[b].trim().split(/\s+/);
    notes.forEach((n, i) => {
      if (n === '.') return;
      let long = 1; while (notes[i + long] === '.') long++;
      add(LEADS[lead](HZ[n], long * BEAT / 2 + 0.08), b * BAR + i * BEAT / 2 + rand() * 0.01, loud);
    });
    [...beat].forEach((d, i) => { if (d !== '.') add(d === 'D' ? drum(58, 0.6) : tap, b * BAR + i * BAR / beat.length, d === 'D' ? 0.7 : 0.5); });
  });
  let warm = 0;   // ตัดเสียงแหลมให้นุ่มแบบพิณสายไส้
  const out = song.map(x => (warm += bright * (x - warm)));
  const top = out.reduce((m, x) => Math.max(m, Math.abs(x)), 0), mean = Math.sqrt(out.reduce((a, x) => a + x * x, 0) / out.length);
  save(name, out, Math.min(0.9, top / mean * 0.125));   // ทุกเพลงดังเท่ากัน
}
// หน้าแรกและด่าน 1: พิณเดี่ยวโหมดดอเรียน
compose('music', { bpm: 80, bars: 'Dm C Dm Am Dm G F C F C G Dm F Am C Dm'.split(' '), tune: `A4 . . F4 G4 . A4 . | G4 . E4 . C4 . . . | D4 . F4 . A4 . D5 . | C5 . A4 . E4 . . .
| A4 . . F4 A4 . D5 . | B4 . A4 . G4 . . . | A4 . C5 . A4 . F4 . | G4 . . E4 C4 . . .
| C5 . . A4 C5 . F5 . | E5 . D5 . C5 . . . | B4 . D5 . B4 . G4 . | A4 . F4 . D4 . . .
| F4 . A4 . C5 . A4 . | E4 . A4 . C5 . B4 A4 | G4 . E4 . G4 . E4 . | D4 . . . . . . .`.split('|') });
// ด่าน 2 ค่ายทหาร: จังหวะเดินทัพ แตรนำ
compose('music_2', { bpm: 92, lead: 'horn', loud: 0.2, beat: 'D..tD.tt', pick: [0, 2, 0, 2, 0, 2, 0, 2], bars: 'Dm Dm Bb C Dm Gm Am Dm F C Gm Am'.split(' '), tune: `D4 . . D4 F4 . A4 . | G4 . F4 . D4 . . . | F4 . . F4 A#4 . D5 . | C5 . . . G4 . . .
| A4 . . A4 D5 . A4 . | G4 . A#4 . G4 . . . | E4 . A4 . C5 . B4 . | A4 . . . . . . .
| C5 . . A4 F4 . A4 . | G4 . E4 . C4 . . . | D4 . G4 . A#4 . G4 . | E4 . . . A4 . . .`.split('|') });
// ด่าน 3 ดงโจร: เร็ว ลับ ๆ ล่อ ๆ
compose('music_3', { bpm: 116, beat: 'D.t.tDt.', pick: [0, 2, 3, 1, 2, 3, 1, 3], bright: 0.5, bars: 'Am Am G Am F G Em Am Dm Am G Em F G Am Am'.split(' '), tune: `A4 . C5 A4 E5 . D5 C5 | B4 C5 A4 . E4 . . . | G4 . B4 G4 D5 . B4 . | C5 B4 A4 . . . E4 .
| F4 . A4 F4 C5 . A4 . | B4 . D5 . G4 . B4 . | E4 G4 B4 . G4 . E4 . | A4 . . . . . . .
| D5 . F5 D5 A4 . D5 . | C5 . E5 C5 A4 . . . | B4 . D5 B4 G4 . B4 . | E4 . G4 . B4 . . .
| A4 C5 F5 . E5 . C5 . | D5 . B4 . G4 . B4 . | A4 . E5 . C5 B4 A4 . | A4 . . . . . . .`.split('|') });
// ด่าน 4 คำสาป: ช้า ระฆังลอยอยู่ในโถงร้าง
compose('music_4', { bpm: 58, lead: 'bell', loud: 0.4, bright: 0.35, pick: [0, 0, 3, 0, 2, 0, 1, 0], bars: 'Em F Em C Em Am F Em'.split(' '), tune: `B4 . . . G4 . . E4 | F4 . . . A4 . C5 . | B4 . . . . . E5 . | D#5 . . . C5 . . .
| B4 . G4 . E4 . . . | C5 . . A4 E4 . . . | F4 . A4 . F4 . . . | E4 . . . . . . .`.split('|') });
// ด่าน 5 รังมังกร: กลองศึก แตรต่ำ
compose('music_5', { bpm: 126, lead: 'horn', loud: 0.24, bright: 0.5, beat: 'D.tD.tD.D.tDttDt', pick: [0, 0, 1, 0, 0, 1, 0, 1], bars: 'Dm Dm Eb Dm Dm Bb Eb Dm Gm Dm Bb C Dm Eb Eb Dm'.split(' '), tune: `D4 . . . A4 . . . | G4 . F4 . D4 . . . | D#4 . . . G4 . A#4 . | A4 . . . . . . .
| D5 . . . A4 . F4 . | A#4 . . . D5 . . . | D#5 . . . A#4 . G4 . | A4 . . . D4 . . .
| G4 . A#4 . D5 . . . | A4 . . . F4 . . . | F4 . A#4 . D5 . F5 . | E5 . . . C5 . . .
| D5 . . . A4 . . . | D#5 . D5 . A#4 . . . | G4 . . . D#4 . . . | D4 . . . . . . .`.split('|') });
// ตอนจบ: อบอุ่น ขลุ่ยกับพิณ
compose('music_end', { bpm: 74, lead: 'flute', loud: 0.26, bars: 'D A Bm G D G A D G A'.split(' '), tune: `F#4 . . A4 D5 . . . | C#5 . B4 . A4 . . . | B4 . . D5 F#5 . D5 . | B4 . . . G4 . . .
| A4 . D5 . F#5 . . E5 | D5 . B4 . G4 . B4 . | C#5 . . E5 C#5 . A4 . | D5 . . . . . . .
| B4 . D5 . G5 . F#5 . | E5 . . . C#5 . . .`.split('|') });
// ด่าน 6 แดนน้ำแข็ง: ระฆังแก้วบนลมหนาว กลองห่าง ๆ (อยู่ท้ายสุด เสียงเก่าจะได้ไม่เปลี่ยน)
compose('music_6', { bpm: 76, lead: 'bell', loud: 0.42, bright: 0.4, beat: 'D...t.D.', pick: [0, 2, 4, 2, 3, 2, 4, 2], bars: 'Am F C Em Am F G Am Dm Am F Em Am C G Am'.split(' '), tune: `A4 . . E5 . . C5 . | A4 . C5 . F5 . . . | E5 . . G4 . . C5 . | B4 . . . . . . .
| A4 . C5 . E5 . A5 . | F5 . . C5 . . A4 . | G4 . B4 . D5 . . . | E5 . . . . . . .
| F5 . . D5 . . A4 . | E5 . . C5 . . A4 . | A4 . C5 . F5 . E5 . | B4 . . . G4 . . .
| A4 . . E5 . . A5 . | G5 . E5 . C5 . . . | D5 . . B4 . . G4 . | A4 . . . . . . .`.split('|') });
