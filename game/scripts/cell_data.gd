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
var number := 0        # จำนวนรังในช่องรอบ ๆ
