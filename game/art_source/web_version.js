// ทำให้ลิงก์เล่นขึ้นเวอร์ชันล่าสุดเสมอ รันหลัง export: node art_source/web_version.js <โฟลเดอร์เว็บ>
const fs = require('fs'), path = require('path'), crypto = require('crypto')
const dir = process.argv[2], page = path.join(dir, 'index.html')
let html = fs.readFileSync(page, 'utf8'), engine = fs.readFileSync(path.join(dir, 'index.js'), 'utf8')
const change = (text, from, to) => {
  if (text.split(from).length !== 2) throw new Error('web files changed, cannot find ' + from)
  return text.replace(from, () => to)
}
const swap = (from, to) => { html = change(html, from, to) }
// โทรศัพท์แนวตั้ง: เกมหมุน 90 องศา (ดู sideways ใน shell.html) ขนาดจอและจุดที่แตะต้องหมุนตาม
const turned = 'window.sideways&&window.sideways()'
engine = change(engine, 'width=window.innerWidth*scale;height=window.innerHeight*scale', `width=window.innerWidth*scale;height=window.innerHeight*scale;if(${turned})[width,height]=[height,width]`)
engine = change(engine, 'computePosition:function(evt,rect){const canvas=GodotConfig.canvas;', `computePosition:function(evt,rect){const canvas=GodotConfig.canvas;if(${turned})return[(evt.clientY-rect.y)*canvas.width/rect.height,(rect.right-evt.clientX)*canvas.height/rect.width];`)
fs.writeFileSync(path.join(dir, 'index.js'), engine)
const version = crypto.createHash('md5').update(fs.readFileSync(path.join(dir, 'index.pck'))).update(engine).update(html).digest('hex').slice(0, 10)
swap('src="index.js"', `src="index.js?v=${version}"`)
const pack = 'index.pck?v=' + version
swap('"index.pck":', `"${pack}":`)
swap('"focusCanvas":true', `"focusCanvas":true,"mainPack":"${pack}"`)
// เช็กตอนเปิดหน้า และตอนกลับมาที่แท็บเดิม (เกมเซฟเองอยู่แล้ว) ถ้าเน็ตหลุดก็เล่นต่อได้
swap('<head>', `<head><script>
const check = () => fetch('version.txt?' + Date.now(), { cache: 'no-store' }).then(r => r.ok ? r.text() : '').then(v => {
  const link = new URL(location.href)
  if (/^[0-9a-f]{10}$/.test(v) && v !== '${version}' && link.searchParams.get('v') !== v) { link.searchParams.set('v', v); location.replace(link) }
}).catch(() => {})
check()
document.addEventListener('visibilitychange', () => document.hidden || check())
</script>`)
fs.writeFileSync(page, html)
// รูปของหน้าโหลด (art_source/shell.html)
fs.mkdirSync(path.join(dir, 'load'), { recursive: true })
const game = path.join(__dirname, '..')
for (const [to, from] of Object.entries({ 'logo.png': 'assets/ui/logo.png', 'bar.png': 'assets/ui/load_bar.png', 'lantern.png': 'assets/icons/lantern.png',
  'bg.jpg': 'assets/backgrounds/story_camp.jpg', 'fog.png': 'assets/backgrounds/fog.png', 'pridi.ttf': 'fonts/Pridi-SemiBold.ttf' })) fs.copyFileSync(path.join(game, from), path.join(dir, 'load', to))
fs.writeFileSync(path.join(dir, 'version.txt'), version)
console.log('version', version)
