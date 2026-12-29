class_name CellData
extends RefCounted
## ข้อมูลของช่องหนึ่งช่องบนกระดาน

enum Terrain { GRASS, FOREST, HILL }
enum Building { NONE, FARM, SAWMILL, MINE, BARRACKS, TOWER, MAGE, STOREHOUSE, BONFIRE, TRAP }
enum Nest { GOBLIN, SKELETON, BANDIT, CURSED, SEAL, BOSS, WOLF, TROLL, WITCH }

var terrain := Terrain.GRASS
var building := Building.NONE
var cell := Vector2i(-1, -1)    # ตำแหน่งของช่องนี้ ตั้งเมื่อมีตึก
var front := Vector2i(-1, -1)   # ช่องหน้าสุดของตึกที่กินหลายช่อง
var kind := Nest.GOBLIN   # ใครอยู่ในรัง
var looted := false    # เก็บหีบบนภูเขาไปแล้ว
var nest := false      # มีรังมอนสเตอร์
var opened := false    # เปิดหมอกแล้ว
var flagged := false   # ปักธงแล้ว
var scouted := false   # ผู้เล่นรู้แน่แล้วว่ามีหรือไม่มีรัง (จากตะเกียงหรือเคยโดน)
var monsters := 0      # มอนสเตอร์ในรัง ครบ 3 จะออกโจมตี
var damaged := false   # ตึกเสียหาย ไม่ได้ผลผลิตครั้งถัดไป
var rich := 0          # เลขของช่องตอนวางตึก ผลผลิตยึดค่านี้ ตีฐานข้าง ๆ แล้วจึงไม่ลด
var number := 0        # จำนวนรังในช่องรอบ ๆ

## ช่องของตึกใหญ่ที่ไม่ใช่ช่องหน้าสุด นับตึกจึงไม่นับซ้ำ
func part() -> bool:
	return cell != front
