// สร้างเสียงพากย์ด้วย VoxCPM2 (Apache-2.0) ผ่านเดโมสาธารณะบน Hugging Face
// ใช้ในโฟลเดอร์เกม: node art_source/voice.js <โฟลเดอร์เก็บไฟล์ดิบ> <ไฟล์โปรแกรม godot>
// ลบไฟล์ดิบของบทไหน รันใหม่ก็ได้เสียงใหม่ของบทนั้น
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process')
const HOST = 'https://openbmb-voxcpm-demo.hf.space/gradio_api'
const RATE = 24000
const [RAW, GODOT] = process.argv.slice(2)
const OUT = path.join(__dirname, '..', 'assets', 'audio', 'voice')

// เสียงของแต่ละตัว: อัดเทปต้นแบบหนึ่งม้วนก่อน แล้วทุกบทเลียนเสียงจากม้วนนั้น จึงเป็นคนเดียวกัน
const CAST = {
  knight: ['An old male knight in his sixties, deep gravelly warm voice, slow and solemn storyteller', 'slow, solemn, dramatic storytelling'],
  girl: ['A ten year old girl, soft clear high voice, gentle and curious', 'soft, gentle, emotional'],
  dwarf: ['A stout middle-aged man, very loud booming rough voice, jolly and energetic', 'loud, jolly, energetic'],
  refugee: ['A frightened young village man, breathless and pleading', 'frightened, urgent, pleading'],
  cursed: ['A dark cursed knight, very low hollow voice, slow, sorrowful, whispering', 'very slow, low, sorrowful'],
}
const LINES = {
  t1_0: ['knight', 'มังกรเผาเมืองหลวง หมอกคำสาปกลืนทั้งแผ่นดิน'],
  t1_1: ['knight', 'เหลือเพียงกองไฟกองนี้ กับเจ้า อัศวินฝึกหัดคนสุดท้าย'],
  t1_2: ['knight', 'ถือตะเกียงไว้ให้มั่น แล้วไปทวงแสงคืนมา'],
  t2_0: ['girl', 'ข้าเห็นแสงไฟ เลยเดินตามมา ขออยู่ด้วยได้ไหม'],
  t2_1: ['knight', 'เด็กคนเดียวกลางหมอก? แล้วตราที่เจ้าถือ... นั่นตราราชวงศ์'],
  t2_2: ['dwarf', 'มีไฟ มีคน ก็ต้องมีค้อน! หาเหล็กมา ข้าจะช่วยรบเอง'],
  t3_0: ['refugee', 'โจรยึดหมู่บ้านของเราไว้ ช่วยพวกเราด้วย!'],
  t3_1: ['girl', 'ท่านอัศวิน ทำไมหมอก ถึงไม่เคยทำร้ายข้าเลย'],
  t3_2: ['knight', 'ข้าก็สงสัยเหมือนกัน... อยู่ใกล้แสงตะเกียงไว้นะ'],
  t4_0: ['cursed', 'ข้าเคยเป็นองครักษ์ของพระราชา ก่อนที่หมอกจะมา'],
  t4_1: ['cursed', 'เมื่อเจ้าหญิงสิ้นใจ พระราชาทำสัญญากับมังกร แลกชีวิตนางคืนมา'],
  t4_2: ['girl', 'เจ้าหญิงองค์นั้น... ถือตราแบบเดียวกับข้าหรือเปล่า'],
  t5_0: ['girl', 'ข้าจำได้แล้ว หมอกนี้คือลมหายใจของข้าเอง'],
  t5_1: ['knight', 'ถ้ามังกรล้ม ชะตาของหมอก จะอยู่ในมือพวกเรา'],
  t5_2: ['girl', 'ไปกันเถอะ มีท่านอยู่ ข้าไม่กลัวแล้ว'],
  end_0: ['girl', 'มังกรล้มแล้ว... แต่ถ้าหมอกหายไป ข้าก็จะหายไปด้วย'],
  end_1: ['girl', 'ท่านเลือกเถอะ ข้าเชื่อใจท่าน'],
  free_0: ['girl', 'ขอบคุณนะ ท่านอัศวิน แสงเช้าอุ่นจัง'],
  keep_0: ['girl', 'งั้นตะเกียงดวงนี้ ข้าจะช่วยท่านเฝ้าเอง'],
  raid: ['knight', 'มอนสเตอร์บุก! ตั้งแถวรับ!'],
  won: ['knight', 'เราทำได้แล้ว แสงกลับมาแล้ว!'],
  lost: ['knight', 'ยังไม่จบหรอก จุดไฟขึ้นใหม่เถอะ'],
}

const sleep = seconds => new Promise(ok => setTimeout(ok, seconds * 1000))

// เดโมรับทีละงาน ถ้างานก่อนยังค้างหรือคนใช้เยอะให้รอแล้วลองใหม่
async function speak(text, style, tape) {
  let ref = null
  if (tape) {
    const form = new FormData()
    form.append('files', new Blob([fs.readFileSync(tape)]), 'tape.mp3')
    const [p] = await (await fetch(HOST + '/upload', { method: 'POST', body: form })).json()
    ref = { path: p, meta: { _type: 'gradio.FileData' } }
  }
  for (let tries = 0; tries < 30; tries++) {
    const start = await fetch(HOST + '/call/generate', { method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ data: [text, style, ref, false, '', 2, false, false] }) })
    const { event_id } = await start.json()
    const log = await (await fetch(`${HOST}/call/generate/${event_id}`)).text()
    const done = log.match(/event: complete\s*\ndata: (.*)/)
    if (done) return Buffer.from(await (await fetch(JSON.parse(done[1])[0].url)).arrayBuffer())
    if (!/in progress|busy/.test(log)) throw new Error(log.slice(-300))
    await sleep(60)
  }
  throw new Error('queue stayed busy')
}

function samples(wav) {
  let at = 12, rate = 0, channels = 1, bits = 16, tag = 1
  while (at < wav.length) {
    const id = wav.toString('latin1', at, at + 4), size = wav.readUInt32LE(at + 4)
    if (id === 'fmt ') { tag = wav.readUInt16LE(at + 8); channels = wav.readUInt16LE(at + 10); rate = wav.readUInt32LE(at + 12); bits = wav.readUInt16LE(at + 22) }
    if (id === 'data') {
      const step = bits / 8 * channels, n = Math.floor(Math.min(size, wav.length - at - 8) / step), out = new Float32Array(n)
      for (let i = 0; i < n; i++) out[i] = bits === 32 ? wav.readFloatLE(at + 8 + i * step) : wav.readInt16LE(at + 8 + i * step) / 32768
      return { rate, out }
    }
    at += 8 + size + size % 2
  }
  throw new Error('no audio data')
}

// ลดอัตราเสียงให้ไฟล์เล็ก
function shrink({ rate, out }) {
  const step = rate / RATE, low = new Float32Array(Math.floor(out.length / step))
  for (let i = 0; i < low.length; i++) {
    const from = Math.floor(i * step), to = Math.max(from + 1, Math.floor((i + 1) * step))
    for (let j = from; j < to; j++) low[i] += out[j] / (to - from)
  }
  return low
}

// ตัดเงียบหัวท้าย และให้ทุกบทดังเท่ากัน
function master(low) {
  const hop = RATE / 100, loud = []
  for (let i = 0; i + hop <= low.length; i += hop) loud.push(Math.sqrt(low.subarray(i, i + hop).reduce((a, v) => a + v * v, 0) / hop) > 0.012)
  const cut = low.slice(Math.max(0, loud.indexOf(true) * hop - RATE * 0.05), loud.lastIndexOf(true) * hop + RATE * 0.2)
  const rms = Math.sqrt(cut.reduce((s, v) => s + v * v, 0) / cut.length)
  const gain = 0.13 / rms
  const pcm = Buffer.alloc(44 + cut.length * 2)
  pcm.write('RIFF', 0); pcm.writeUInt32LE(36 + cut.length * 2, 4); pcm.write('WAVEfmt ', 8)
  pcm.writeUInt32LE(16, 16); pcm.writeUInt16LE(1, 20); pcm.writeUInt16LE(1, 22); pcm.writeUInt32LE(RATE, 24)
  pcm.writeUInt32LE(RATE * 2, 28); pcm.writeUInt16LE(2, 32); pcm.writeUInt16LE(16, 34)
  pcm.write('data', 36); pcm.writeUInt32LE(cut.length * 2, 40)
  cut.forEach((v, i) => pcm.writeInt16LE(Math.round(Math.tanh(v * gain) * 32000), 44 + i * 2))
  return pcm
}

;(async () => {
  fs.mkdirSync(OUT, { recursive: true })
  for (const id in LINES) {
    const [who, text] = LINES[id], tape = path.join(RAW, who + '.mp3'), mp3 = path.join(RAW, id + '.mp3'), raw = path.join(RAW, id + '.wav')
    if (!fs.existsSync(tape)) fs.writeFileSync(tape, await speak(Object.values(LINES).filter(l => l[0] === who).map(l => l[1]).join('\n\n'), CAST[who][0]))
    if (!fs.existsSync(mp3)) fs.writeFileSync(mp3, await speak(text, CAST[who][1], tape))
    execFileSync(GODOT, ['--headless', '-s', path.join(__dirname, 'mp3_to_wav.gd'), '--', mp3, raw])
    const wav = master(shrink(samples(fs.readFileSync(raw))))
    fs.writeFileSync(path.join(OUT, id + '.wav'), wav)
    console.log(id, who, ((wav.length - 44) / 2 / RATE).toFixed(1) + 's')
  }
})().catch(e => { console.error('FAILED', e.message); process.exit(1) })
