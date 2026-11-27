class_name AtlasQuads
extends RefCounted

# Geometry comes from presentation coordinates. The simulation owns every collision shape.
var positions := PackedVector2Array()
var uv := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var used := 0

func begin(expected: int) -> void:
	used=0
	_resize(expected)

func _resize(count: int) -> void:
	var previous := positions.size()/4
	if count==previous: return
	positions.resize(count*4)
	uv.resize(count*4)
	colors.resize(count*4)
	indices.resize(count*6)
	for item: int in range(previous,count):
		var v := item*4
		var i := item*6
		indices[i]=v
		indices[i+1]=v+1
		indices[i+2]=v+2
		indices[i+3]=v
		indices[i+4]=v+2
		indices[i+5]=v+3

func add(center: Vector2, x: Vector2, y: Vector2, cell: Rect2, tint: Color) -> void:
	var v := used*4
	if v>=positions.size(): _resize(used+1)
	positions[v]=center-x-y
	positions[v+1]=center+x-y
	positions[v+2]=center+x+y
	positions[v+3]=center-x+y
	uv[v]=cell.position
	uv[v+1]=Vector2(cell.end.x,cell.position.y)
	uv[v+2]=cell.end
	uv[v+3]=Vector2(cell.position.x,cell.end.y)
	for j: int in 4: colors[v+j]=tint
	used+=1

func paint(canvas: CanvasItem, texture: Texture2D) -> void:
	if used==0: return
	_resize(used)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,positions,colors,uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
