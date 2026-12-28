class_name CellData
extends RefCounted
## ข้อมูลของช่องหนึ่งช่องบนกระดาน

enum Terrain { GRASS, FOREST, HILL }
enum Building { NONE, FARM, SAWMILL }

var terrain := Terrain.GRASS
var building := Building.NONE
var nest := false      # มีรังมอนสเตอร์
var opened := false    # เปิดหมอกแล้ว
var flagged := false   # ปักธงแล้ว
var scouted := false   # ผู้เล่นรู้แน่แล้วว่ามีหรือไม่มีรัง (จากตะเกียงหรือเคยโดน)
var monsters := 0      # มอนสเตอร์ในรัง ครบ 3 จะออกโจมตี
var damaged := false   # ตึกเสียหาย ไม่ได้ผลผลิตครั้งถัดไป
var number := 0        # จำนวนรังในช่องรอบ ๆ
