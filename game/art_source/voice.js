// เสียงพูดภาษาสมมติของแต่ละตัวละคร สังเคราะห์เองทั้งหมด ฟังไม่รู้เรื่องโดยตั้งใจ
// ใช้: node art_source/voice.js  อ่านบทจาก scripts/story.gd แล้วเขียน assets/audio/voice/*.wav
const fs = require('fs'), path = require('path')
const RATE = 24000, STEP = RATE / 200   // คำนวณรูปปากทุก 5 มิลลิวินาที
const OUT = path.join(__dirname, '..', 'assets', 'audio', 'voice')

// pitch = เสียงสูงต่ำ (Hz), size = ขนาดช่องปาก (มาก = ตัวเล็ก), pace = พยางค์ต่อวินาที, sing = เสียงขึ้นลง
// words = คลังพยางค์ประจำตัว ทำให้แต่ละคนมีสำเนียงของตัวเอง, end = ท้ายประโยคเสียงขึ้นหรือลง
const CAST = {
  knight: { pitch: 98, size: 0.92, pace: 4.2, breath: 0.12, sing: 0.14, rough: 0.06, echo: 0.10, end: -0.16,
    words: ['vo', 'lan', 'dor', 'mo', 'ran', 'el', 'dam', 'or', 'va', 'len'] },
  girl: { pitch: 228, size: 1.18, pace: 4.6, breath: 0.20, sing: 0.16, rough: 0, echo: 0.10, end: 0.10,
    words: ['mi', 'li', 'na', 'e', 'lu', 'ni', 'ya', 'fi', 'le', 'mei'] },
  dwarf: { pitch: 122, size: 0.98, pace: 5.0, breath: 0.10, sing: 0.24, rough: 0.2, echo: 0.06, end: -0.08,
    words: ['gor', 'bra', 'dum', 'rok', 'kra', 'bu', 'gun', 'dro', 'ho', 'grum'] },
  refugee: { pitch: 148, size: 1.04, pace: 5.2, breath: 0.12, sing: 0.16, rough: 0.05, echo: 0.08, end: 0.05, shake: 0.018,
    words: ['ta', 'he', 'sa', 'pe', 'ki', 'ha', 'te', 'na', 'shi', 'pa'] },
  cursed: { pitch: 74, size: 0.82, pace: 3.4, breath: 0.2, sing: 0.06, rough: 0.2, echo: 0.35, end: -0.20,
    words: ['sho', 'zu', 'nor', 'ush', 'mor', 'hu', 'za', 'nul', 'shu', 'o'] },
  goblin_king: { pitch: 86, size: 0.9, pace: 4.6, breath: 0.14, sing: 0.26, rough: 0.3, echo: 0.1, end: 0.08,
    words: ['gra', 'zug', 'bo', 'gru', 'ka', 'mog', 'ug', 'na', 'gob', 'ro'] },
  skeleton_general: { pitch: 92, size: 1.0, pace: 3.4, breath: 0.3, sing: 0.08, rough: 0.28, echo: 0.4, end: -0.2,
    words: ['ka', 'rak', 'tor', 'e', 'kel', 'ta', 'os', 'ren', 'ek', 'dor'] },
  bandit_chief: { pitch: 112, size: 0.94, pace: 5.0, breath: 0.14, sing: 0.18, rough: 0.16, echo: 0.08, end: -0.1,
    words: ['ja', 'rek', 'to', 'va', 'sken', 'ro', 'da', 'mar', 'ke', 'so'] },
  black_knight: { pitch: 66, size: 0.84, pace: 3.2, breath: 0.16, sing: 0.07, rough: 0.14, echo: 0.42, end: -0.22,
    words: ['mor', 'va', 'dun', 'el', 'or', 'nah', 'lo', 'gar', 'um', 'the'] },
  dragon: { pitch: 52, size: 0.74, pace: 2.8, breath: 0.24, sing: 0.08, rough: 0.34, echo: 0.45, end: -0.2,
    words: ['dra', 'vor', 'gha', 'mur', 'zor', 'a', 'thu', 'rau', 'gor', 'o'] },
  witch: { pitch: 205, size: 1.08, pace: 4.0, breath: 0.34, sing: 0.3, rough: 0.12, echo: 0.36, end: 0.12,
    words: ['si', 'she', 'li', 'fe', 'ha', 'sni', 'vi', 'shi', 'e', 'sa'] },
  frost_king: { pitch: 58, size: 0.78, pace: 2.8, breath: 0.32, sing: 0.06, rough: 0.2, echo: 0.5, end: -0.22,
    words: ['hro', 'mor', 'ul', 'va', 'hum', 'no', 'gra', 'shu', 'or', 'da'] },
}
// เสียงสั้นนอกฉากเรื่อง: ตัวละคร, บท, เร่งจังหวะ
const SHOUTS = {
  raid: ['knight', 'มอนสเตอร์บุก! ตั้งแถวรับ!', 1.6],
  won: ['knight', 'เราทำได้แล้ว แสงกลับมาแล้ว!', 1.2],
  lost: ['knight', 'ยังไม่จบหรอก จุดไฟขึ้นใหม่เถอะ', 0.9],
  // จบวันได้ยินทุกวัน จึงมีหลายแบบและสั้น
  night_0: ['knight', 'คืนนี้หมอกเงียบ', 1],
  night_1: ['knight', 'พักเถอะ พรุ่งนี้ไปต่อ', 1],
  night_2: ['knight', 'ไฟยังไม่ดับ', 1],
}
const VOWELS = { a: [760, 1250, 2550], e: [480, 1900, 2600], i: [300, 2280, 3000], o: [480, 880, 2450], u: [330, 780, 2350] }
const HUM = [270, 1100, 2200], LIQUID = [350, 1250, 1900]

function sound(word) {
  const [, start, vowel, end] = word.match(/^([^aeiou]*)([aeiou])(.*)$/)
  const group = { m: 'hum', n: 'hum', l: 'liquid', r: 'roll', y: 'liquid', v: 'buzz', z: 'buzz', f: 'hiss', s: 'hiss', h: 'hiss', p: 'puff', t: 'puff', k: 'puff' }
  return { start: start ? group[start[0]] || 'stop' : '', roll: start.length > 1 && start.endsWith('r'), vowel, glide: 'iu'.includes(end) ? end : '',
    end: /[mn]$/.test(end) ? 'hum' : /[lr]$/.test(end) ? 'liquid' : /sh/.test(end) ? 'hiss' : end ? 'stop' : '' }
}

const smooth = (list, width) => list.map((_, i) => {
  let sum = 0, n = 0
  for (let j = Math.max(0, i - width); j <= Math.min(list.length - 1, i + width); j++) { sum += list[j]; n++ }
  return sum / n
})

function speak(text, who, hurry = 1) {
  const p = CAST[who]
  let seed = [...text].reduce((a, c) => (a * 31 + c.charCodeAt(0)) & 0x7fffffff, 7)
  const random = () => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff
  // เปล่งเสียงสั้น ๆ พอรู้ว่าใครพูด ไม่พูดยาวเท่าตัวหนังสือ เพราะฟังไม่รู้เรื่องนาน ๆ แล้วรำคาญ
  const phrases = [Math.min(6, Math.max(3, Math.round(text.length / 9)))]
  const total = phrases.reduce((a, b) => a + b, 0), scale = f => f.map(x => x * p.size)
  const pitch = [], amp = [], hiss = [], mouth = [[], [], []]
  const push = (f, a, h, hz) => { f.forEach((x, i) => mouth[i].push(x)); amp.push(a); hiss.push(h); pitch.push(hz) }
  let said = 0, before = ''
  phrases.forEach((count, n) => {
    const lift = random() * 0.12
    for (let i = 0; i < count; i++, said++) {
      let word
      do word = p.words[Math.floor(random() * p.words.length)]; while (word === before)
      before = word
      const s = sound(word), last = i === count - 1, tone = random() * 2 - 1
      const frames = Math.round(200 * (last ? 1.6 : 0.8 + random() * 0.4) / p.pace / hurry)
      const open = scale(VOWELS[s.vowel]), close = s.glide ? scale(VOWELS[s.glide]) : open
      for (let k = 0; k < frames; k++) {
        const u = k / frames
        let f = open.map((x, j) => x + (close[j] - x) * u), h = 0
        let a = Math.min(1, u * 8) * (last ? Math.min(1, (1 - u) * 2.4) : Math.min(1, 0.6 + (1 - u) * 2))
        if (u < 0.24) {
          const fade = 1 - u / 0.24
          if (s.start === 'hum') { f = scale(HUM); a = 0.45 }
          if (s.start === 'liquid') { f = scale(LIQUID); a = 0.6 }
          if (s.start === 'roll') { f = scale(LIQUID); a = 0.35 + 0.35 * Math.sin(k * 0.8) }
          if (s.start === 'buzz') { a = 0.4; h = 0.18 * fade }
          if (s.start === 'hiss') { a *= 0.2; h = 0.2 * fade }
          if (s.start === 'puff') { a *= 0.2; h = u < 0.07 ? 0 : 0.2 * fade }
          if (s.start === 'stop') a *= u < 0.1 ? 0.1 : 0.75
        } else if (s.roll && u < 0.42) a *= 0.6 + 0.4 * Math.sin(k * 0.8)
        if (u > 0.72) {
          if (s.end === 'hum') { f = scale(HUM); a *= 0.55 }
          if (s.end === 'liquid') { f = scale(LIQUID); a *= 0.8 }
          if (s.end === 'hiss') { a *= 0.3; h = 0.3 * Math.sin(Math.PI * (u - 0.72) / 0.28) }
          if (s.end === 'stop' && u > 0.86) a *= 0.1
        }
        const fall = 1.1 + lift - 0.2 * said / total + (last ? p.end * u : 0)
        push(f, a, h, p.pitch * fall * (1 + p.sing * (0.6 * tone * Math.sin(Math.PI * u) + 0.4 * Math.sin(said * 2.4 + u * 1.5))))
      }
    }
    if (n < phrases.length - 1) for (let k = 0; k < 40 / hurry; k++) push(scale(VOWELS.a), 0, 0, p.pitch)
  })
  // ไถลรูปปากและเสียงสูงต่ำต่อกันให้ลื่น
  const hz = smooth(pitch, 10), loud = smooth(amp, 3), air = smooth(hiss, 2), lips = mouth.map(m => smooth(m, 7))
  const length = hz.length * STEP, out = new Float32Array(length + RATE * (0.4 + p.echo))
  const state = [[0, 0], [0, 0], [0, 0], [0, 0]], width = [90, 110, 170, 260], gain = [1, 1.4, 1.6, 1.2]
  let phase = 0, jitter = 1, throat = 0, airBefore = 0, soft = 0
  for (let i = 0; i < length; i++) {
    const at = i / STEP, k = Math.floor(at), t = at - k, mix = list => list[k] + ((list[k + 1] ?? list[k]) - list[k]) * t
    const shake = 1 + (p.shake || 0.012) * Math.sin(i / RATE * 2 * Math.PI * (p.shake ? 7.5 : 5.2))
    phase += mix(hz) * shake * jitter / RATE
    if (phase >= 1) { phase -= 1; jitter = 1 + (random() - 0.5) * (0.015 + p.rough * 0.14) }
    // เส้นเสียงเปิดช้าปิดเร็วแบบคนจริง ถ้าปิดช้าเสียงจะอู้เหมือนหึ่ง
    const pulse = phase < 0.42 ? 0.5 - 0.5 * Math.cos(Math.PI * phase / 0.42) : phase < 0.6 ? Math.cos(Math.PI / 2 * (phase - 0.42) / 0.18) : 0, noise = random() * 2 - 1
    const source = ((pulse - throat) * 9 + noise * p.breath * 0.2 * (phase < 0.62 ? 1 : 0.3)) * mix(loud), h = mix(air) * noise
    throat = pulse
    let y = 0
    for (let j = 0; j < 4; j++) {
      const f = j < 3 ? mix(lips[j]) : 3500 * p.size, r = Math.exp(-Math.PI * width[j] / RATE), s = state[j]
      const v = (source + (j > 1 ? h * 0.5 : 0)) * (1 - r) * 14 * Math.sin(2 * Math.PI * f / RATE) + 2 * r * Math.cos(2 * Math.PI * f / RATE) * s[0] - r * r * s[1]
      s[1] = s[0]; s[0] = v
      y += v * gain[j] * (j % 2 ? -1 : 1)
    }
    soft += 0.6 * (y - soft)
    out[i] = soft + (h - airBefore) * 0.07
    airBefore = h
  }
  // เสียงก้องในโถงหิน
  const wet = new Float32Array(out.length)
  for (const [delay, keep] of [[0.0297, 0.76], [0.0371, 0.74], [0.0411, 0.72], [0.0437, 0.7]]) {
    const line = new Float32Array(Math.round(delay * RATE))
    let dull = 0
    for (let i = 0; i < out.length; i++) {
      const z = line[i % line.length]
      dull = dull * 0.45 + z * 0.55
      line[i % line.length] = out[i] + dull * keep
      wet[i] += z * 0.25
    }
  }
  const all = out.map((v, i) => v + wet[i] * p.echo)
  const level = 0.13 / Math.sqrt(all.subarray(0, length).reduce((a, v) => a + v * v, 0) / length)
  return all.map((v, i) => Math.tanh(v * level) * 0.97 * Math.min(1, (all.length - i) / (RATE * 0.2)))
}

function save(file, data) {
  const b = Buffer.alloc(44 + data.length * 2)
  b.write('RIFF'); b.writeUInt32LE(36 + data.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16)
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28)
  b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(data.length * 2, 40)
  data.forEach((v, i) => b.writeInt16LE(Math.round(v * 32000), 44 + i * 2))
  fs.writeFileSync(file, b)
}

const lines = { ...SHOUTS }
let scene = '', n = 0
for (const row of fs.readFileSync(path.join(__dirname, '..', 'scripts', 'story.gd'), 'utf8').split('const CHOICES')[0].split(/\r?\n/)) {
  const name = row.match(/^\t"(\w+)": \[/)
  if (name) { scene = name[1]; n = 0 }
  const said = row.match(/\["(\w+)", "[^"]+", "([^"]+)"\]/)
  if (said) lines[`${scene}_${n++}`] = [said[1], said[2].replace(/\\n/g, ' ')]
}
fs.mkdirSync(OUT, { recursive: true })
for (const id in lines) {
  const data = speak(lines[id][1], lines[id][0], lines[id][2])
  if (data.some(Number.isNaN)) throw new Error('broken sound ' + id)
  save(path.join(OUT, id + '.wav'), data)
  console.log(id, lines[id][0], (data.length / RATE).toFixed(1) + 's')
}
