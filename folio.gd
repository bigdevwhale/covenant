extends Control

const GOLD = Color("f1e2c9")
const LINE = Color("92a6bd")
const INK = Color("162338")
const SEAL = Color("ae3936")
const TEXT = Color("fff7eb")
const MUTED = Color("c2ceda")
const STOCK = Color("eee5d7")
const NIGHT = Color("0d1625")
const RED = Color("e09a87")
const BLUE = Color("a3c6d6")
const GREEN = Color("b0c1a0")
var paper: ImageTexture

func rim(points, color, width=1.0):
	var loop = PackedVector2Array(points)
	loop.append(loop[0])
	draw_polyline(loop,color,width,true)

func stain(points, pigment):
	var uv = PackedVector2Array()
	for v in points: uv.append(v/256.0)
	draw_colored_polygon(points,pigment,uv,paper)

func cut(r, d):
	var a = r.position
	var b = r.end
	return PackedVector2Array([a+Vector2(d,0),Vector2(b.x-d,a.y),Vector2(b.x,a.y+d),b-Vector2(0,d),b-Vector2(d,0),Vector2(a.x+d,b.y),Vector2(a.x,b.y-d),a+Vector2(0,d)])

func box(r, fill=INK, edge=LINE, weight=1):
	var d = minf(18,minf(r.size.x,r.size.y)*0.16)
	var path = cut(r,d)
	stain(cut(Rect2(r.position+Vector2(1,3),r.size),d),Color("050a1399"))
	stain(path,fill)
	rim(path,edge,weight)
	if r.size.y>190 and r.size.x>270:
		rim(cut(r.grow(-6),d-2),Color(edge,0.5))
		for sx in [-1,1]:
			for sy in [-1,1]:
				var c = r.get_center()+(r.size/2-Vector2(16,16))*Vector2(sx,sy)
				gem(c.x,c.y,5,edge)

func gem(x,y,r,c=GOLD):
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)]),c)

func star(c, radius, col):
	var shape = PackedVector2Array()
	for i in 16:
		var length = radius*(1.0 if i%4==0 else (0.53 if i%2==0 else 0.19))
		shape.append(c+Vector2.from_angle(i*PI/8)*length)
	draw_colored_polygon(shape,col)

func trim(x,y,w):
	for k in [-1,1]:
		draw_line(Vector2(x+k*18,y),Vector2(x+k*w/2,y),LINE,1,true)
		gem(x+k*w/2,y,3)
		gem(x+k*23,y,4)
		draw_line(Vector2(x+k*30,y+4),Vector2(x+k*w*0.35,y+4),Color(LINE,0.55),1,true)
	draw_arc(Vector2(x,y),9,0,TAU,32,LINE,1,true)
	star(Vector2(x,y),15,GOLD)

func clasp(r):
	var h = r.size.y
	var w = r.size.x
	var k = minf(h*0.37,w*0.14)
	var a = r.position
	var b = r.end
	var m = r.get_center()
	var points = PackedVector2Array()
	for sign_x in [-1,1]:
		var sign_y = sign_x
		var x = a.x if sign_x<0 else b.x
		var y = a.y if sign_y<0 else b.y
		var other = b.y if sign_y<0 else a.y
		points.append_array(PackedVector2Array([Vector2(x-sign_x*k,other),Vector2(x-sign_x*k*0.75,other+sign_y*h*0.14),Vector2(x-sign_x*k*0.43,other+sign_y*h*0.14),Vector2(x-sign_x*k*0.43,m.y-sign_y*h*0.19),Vector2(x,m.y),Vector2(x-sign_x*k*0.43,m.y+sign_y*h*0.19),Vector2(x-sign_x*k*0.43,y-sign_y*h*0.14),Vector2(x-sign_x*k*0.75,y-sign_y*h*0.14),Vector2(x-sign_x*k,y)]))
	return points

func gild(r,primary,enabled,over,space):
	var hot = primary and enabled
	var base = SEAL if hot else INK
	var ink = GOLD if hot else LINE
	if over:
		base = base.lightened(0.13)
		ink = TEXT
	elif not enabled:
		base = NIGHT
		ink = Color("50627a")
	var path = clasp(r.grow(-2))
	var depth = minf(6,r.size.y*0.07)
	stain(clasp(Rect2(r.position+Vector2(1,depth),r.size).grow(-2)),Color("050b16"))
	stain(clasp(Rect2(r.position+Vector2(0,depth*0.52),r.size).grow(-2)),base.darkened(0.47))
	stain(path,base)
	rim(path,ink,1.8 if hot or over else 1.15)
	if r.size.x<100 or space<1.6: return
	var c = r.get_center()
	for k in [-1,1]:
		var p = c+Vector2(k*(r.size.x*0.5-r.size.y*0.51),0)
		var rad = r.size.y*0.137
		gem(p.x,p.y+2,rad,NIGHT)
		gem(p.x,p.y,rad,ink)

func arch(r,roundness):
	var a = r.position
	var b = r.end
	var points = PackedVector2Array()
	var rise = minf(r.size.y*0.38,r.size.x*roundness)
	for i in 41:
		var angle = PI+i*PI/40
		points.append(Vector2(r.get_center().x+r.size.x*0.5*cos(angle),a.y+rise*(1+sin(angle))))
	var d = minf(16,r.size.x*0.09)
	points.append_array(PackedVector2Array([b-Vector2(0,d),b-Vector2(d,0),Vector2(a.x+d,b.y),Vector2(a.x,b.y-d)]))
	return points

func engraving(tex,src,r,tint,roundness):
	var path = arch(r,roundness)
	var uv = PackedVector2Array()
	for v in path:
		uv.append((src.position+(v-r.position)/r.size*src.size)/tex.get_size())
	draw_colored_polygon(path,tint,uv,tex)
	rim(path,Color("100a09"),4)
	rim(path,GOLD,1.5)
	rim(arch(r.grow(-4),roundness),Color("25130eb5"),1.2)
	if r.size.x>180:
		for k in [-1,1]:
			var x = r.get_center().x+k*(r.size.x*0.5-9)
			gem(x,r.end.y-10,7,INK)
			gem(x,r.end.y-10,4,GOLD)

func aureole(c,r):
	for i in 72:
		var u = Vector2.from_angle(i*TAU/72)
		var length = 1.09 if i%3==0 else 1.03
		draw_line(c+u*r*0.73,c+u*r*length,Color("d8954b85"),1.45,true)
	for k in [0.83,0.92,0.95]:
		draw_arc(c,r*k,0,TAU,128,LINE,1.3,true)
	for i in 12:
		var v = c+Vector2.from_angle(i*TAU/12)*r*0.92
		star(v,r*0.05,GOLD)

func shrine(r,selected):
	var shape = arch(r,0.24)
	stain(shape,SEAL if selected else INK)
	rim(shape,GOLD if selected else LINE,3 if selected else 1.4)
	if selected:
		var c = Vector2(r.get_center().x,r.end.y-3)
		draw_circle(c,12,INK)
		star(c,15,GOLD)

func sigil(c,r,col):
	for i in [0.72,0.88,1.0]:
		draw_arc(c,r*i,0,TAU,48,Color(col,0.52),1.2,true)
	for i in 12:
		var u = Vector2.from_angle(PI*i/6)
		if i%3==0: star(c+r*0.94*u,r*0.2,col)
		else: draw_line(c+r*0.72*u,c+r*u,col,1,true)

func binding(bounds,calm):
	var ink = Color(LINE,0.48 if calm else 0.18)
	for d in [5,10]:
		rim(cut(Rect2(Vector2.ZERO,bounds).grow(-d),32-d),ink,1)
	if not calm: return
	for sx in [-1,1]:
		for sy in [-1,1]:
			var a = Vector2(0 if sx==1 else bounds.x,0 if sy==1 else bounds.y)
			var u = Vector2(sx,0)
			var v = Vector2(0,sy)
			star(a+(u+v)*24,12,GOLD)
			for j in 2:
				var p = a+u*15+v*39
				draw_polyline(PackedVector2Array([p,p+v*77,p+v*45+u*5,p+v*26+u*5,p+u*17+v*7,p+u*17-v*7]),ink,1.6,true)
				gem(p.x+u.x*10+v.x*19,p.y+u.y*10+v.y*19,4,LINE)
				var swap = u
				u = v
				v = swap

func milestones(x,y,spacing,n,filled,radius):
	var start = x-spacing*(n-1)*0.5
	draw_line(Vector2(start,y),Vector2(start+spacing*(n-1),y),LINE,1,true)
	for i in n:
		var px = start+i*spacing
		if i==filled-1:
			draw_circle(Vector2(px,y),radius*1.35,INK)
			star(Vector2(px,y),radius*1.8,GOLD)
			gem(px,y,radius*0.52,SEAL)
		else:
			gem(px,y,radius,GOLD if i<filled else LINE)
			gem(px,y,radius*0.65,SEAL if i<filled else INK)

# Normalized silhouettes keep ability marks legible at both UI scales.
func hourglass(c,r):
	var brass = Color("c48c4c")
	var sand = Color("f4bd65")
	for k in [-1,1]:
		var post = c+Vector2(k*r*0.68,0)
		draw_line(post+Vector2.UP*r*0.86,post+Vector2.DOWN*r*0.86,brass,r*0.095,true)
		var glass = PackedVector2Array()
		for p in [Vector2(-0.49,0.79),Vector2(-0.44,0.48),Vector2(0,0),Vector2(0.44,0.48),Vector2(0.49,0.79)]:
			glass.append(c+p*Vector2(1,k)*r)
		draw_colored_polygon(glass,Color("3b383a"))
		rim(glass,Color("eedcbb"),r*0.087)
		var cap = c+Vector2(0,k*r*0.89)
		draw_line(cap-Vector2.RIGHT*r*0.84,cap+Vector2.RIGHT*r*0.84,brass,r*0.21,true)
		draw_line(cap-Vector2(0.8,0.06)*r,cap+Vector2(0.8,-0.06)*r,GOLD,r*0.077,true)
		draw_circle(cap+Vector2(k*r*0.68,0),r*0.104,TEXT)
	draw_colored_polygon(PackedVector2Array([c+Vector2(-0.39,-0.55)*r,c+Vector2(0.39,-0.55)*r,c]),sand)
	draw_line(c,c+Vector2.DOWN*r*0.49,sand,r*0.076,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(-0.43,0.73)*r,c+Vector2(0,0.38)*r,c+Vector2(0.43,0.73)*r]),sand)

func poison_vial(c,r):
	var glass = Color("dce5bc")
	var bulb = c+Vector2.DOWN*r*0.28
	draw_rect(Rect2(c-Vector2(0.24,1)*r,Vector2(0.48,0.4)*r),Color("ce975d"))
	draw_rect(Rect2(c-Vector2(0.3,0.66)*r,Vector2(0.6,0.58)*r),glass)
	draw_circle(bulb,r*0.74,glass,true,-1,true)
	draw_circle(bulb,r*0.61,Color("526e44"),true,-1,true)
	draw_rect(Rect2(c-Vector2(0.17,0.61)*r,Vector2(0.34,0.6)*r),Color("314033"))
	draw_line(c-Vector2(0.43,0.71)*r,c+Vector2(0.43,-0.71)*r,glass,r*0.18,true)
	draw_line(c+Vector2(-0.56,0.11)*r,c+Vector2(0.56,0.02)*r,Color("b1c987"),r*0.12,true)
	draw_circle(bulb+Vector2(-0.27,0.03)*r,r*0.13,TEXT)
	draw_circle(bulb+Vector2(0.12,0.29)*r,r*0.082,glass)

func symbol(kind,c,r,ink):
	match kind:
		"Гибель","Павшие":
			draw_circle(c-Vector2(0,r*0.16),r*0.81,ink)
			draw_rect(Rect2(c+Vector2(-0.49,0.28)*r,Vector2(0.98,0.56)*r),ink)
			for k in [-1,1]:
				draw_circle(c+Vector2(k*0.33,-0.05)*r,r*0.21,INK)
				draw_line(c+Vector2(k*0.16,0.6)*r,c+Vector2(k*0.16,0.88)*r,INK,r*0.09)
		"Лечение","Жизнь":
			for k in [-1,1]: draw_circle(c+Vector2(k*0.39,-0.28)*r,r*0.52,ink)
			draw_colored_polygon(PackedVector2Array([c+Vector2(-0.85,-0.02)*r,c+Vector2(0.85,-0.02)*r,c+Vector2(0,0.92)*r]),ink)
		"Жертва","Жертвы":
			draw_circle(c+Vector2.DOWN*r*0.31,r*0.59,ink)
			draw_colored_polygon(PackedVector2Array([c+Vector2(-0.55,0.1)*r,c+Vector2(0.55,0.1)*r,c+Vector2.UP*r]),ink)
			draw_circle(c+Vector2(-0.25,0.38)*r,0.12*r,TEXT)
		"Защита","Броня","Стойкость":
			var pts = PackedVector2Array()
			for v in [Vector2(0,-1),Vector2(0.79,-0.65),Vector2(0.65,0.35),Vector2(0,1),Vector2(-0.65,0.35),Vector2(-0.79,-0.65)]:
				pts.append(c+v*r)
			draw_colored_polygon(pts,ink)
			draw_line(c-Vector2.UP*r*0.53,c+Vector2.UP*r*0.67,INK,r*0.18)
		"Стая","Союзники":
			for k in [-1,1]:
				draw_circle(c+Vector2(k*0.63,-0.2)*r,0.31*r,ink)
				draw_circle(c+Vector2(k*0.56,0.46)*r,0.42*r,ink)
			draw_circle(c-Vector2.DOWN*r*0.49,r*0.51,INK)
			draw_circle(c-Vector2.DOWN*r*0.49,r*0.37,ink)
			draw_circle(c+Vector2.DOWN*r*0.44,r*0.6,INK)
			draw_circle(c+Vector2.DOWN*r*0.44,r*0.46,ink)
		"Яд ×2","Яд":
			draw_circle(c+Vector2.DOWN*r*0.28,r*0.68,ink)
			draw_rect(Rect2(c-Vector2(0.28,0.86)*r,Vector2(0.56,0.87)*r),ink)
			draw_line(c-Vector2(0.49,0.82)*r,c+Vector2(0.49,-0.82)*r,ink,r*0.23)
			draw_circle(c+Vector2(-0.21,0.16)*r,r*0.18,INK)
		"Сила","Урон":
			var pts = PackedVector2Array()
			for v in [Vector2(0.92,-0.92),Vector2(0.71,-0.31),Vector2(-0.26,0.54),Vector2(-0.52,0.25),Vector2(0.33,-0.74)]:
				pts.append(c+v*r)
			draw_colored_polygon(pts,ink)
			draw_line(c+Vector2(-0.92,0.02)*r,c+Vector2(-0.02,0.92)*r,ink,r*0.21,true)
			draw_line(c+Vector2(-0.33,0.33)*r,c+Vector2(-0.89,0.89)*r,ink,r*0.27,true)
		_:
			star(c,r,ink)
			draw_arc(c,r*0.65,0,TAU,24,ink,1.3,true)

func oval(c,rx,ry):
	var pts = PackedVector2Array()
	for i in 48:
		pts.append(c+Vector2.from_angle(i*TAU/48)*Vector2(rx,ry))
	return pts

func token(tex,id,c,r,border):
	var pts = oval(c,r,r)
	var uv = PackedVector2Array()
	for v in pts:
		uv.append((Vector2(id%4,id/4)+Vector2(0.5,0.5)+(v-c)*0.475/r)/4.0)
	draw_circle(c,r+5,Color("10090a"))
	draw_colored_polygon(pts,Color.WHITE,uv,tex)
	rim(pts,border,2.4)
	draw_arc(c,r+5,0,TAU,64,border,1,true)

func altar(c,r,col,lit):
	var ry = r*0.36
	draw_colored_polygon(oval(c+Vector2.DOWN*5,r,ry),Color("0a0505d0"))
	draw_colored_polygon(oval(c,r,ry),Color(col,0.22 if lit else 0.08))
	for f in [0.72,0.89,1.0]:
		rim(oval(c,r*f,ry*f),Color(col,0.95 if lit else 0.57),2 if f==1 else 1)
	for i in 16:
		var u = Vector2.from_angle(i*TAU/16)*Vector2(r,ry)
		draw_line(c+u*0.73,c+u*0.9,col,1.4,true)
		if i%4==0: star(c+u,r*0.095,col)

const EMBLEMS = preload("res://art/emblems.png")
# Emblems of the three later cults (20-22) and the deck mark (23).
const EMBLEMS2 = preload("res://art/emblems2.png")
const CHAPTER_ART = preload("res://art/chapters.png")

func badge(id,c,r):
	if id>=20:
		var disk = oval(c,r,r)
		var map = PackedVector2Array()
		for v in disk:
			map.append((Vector2((id-20)%2,(id-20)/2)+Vector2(0.5,0.5)+(v-c)*0.42/r)/2.0)
		draw_circle(c,r+2,Color("100a09"))
		draw_colored_polygon(disk,Color.WHITE,map,EMBLEMS2)
		rim(disk,LINE,1.3)
		return
	if id>=16:
		draw_circle(c,r,Color.BLACK)
		draw_arc(c,r,0,TAU,32,LINE,1.3,true)
		if id>=18:
			var ink = GOLD if id==18 else LINE
			for k in [-0.36,0.34]:
				draw_circle(c+Vector2(k,0.36)*r,r*0.19,ink)
				draw_line(c+Vector2(k+0.14,0.36)*r,c+Vector2(k+0.14,-0.46)*r,ink,r*0.1,true)
			draw_line(c+Vector2(-0.27,-0.44)*r,c+Vector2(0.53,-0.44)*r,ink,r*0.2,true)
			if id==19: draw_line(c+Vector2(-0.6,0.62)*r,c+Vector2(0.62,-0.62)*r,RED,r*0.14,true)
			return
		var points = PackedVector2Array()
		for q in [Vector2(-0.67,-0.23),Vector2(-0.39,-0.23),Vector2(0,-0.63),Vector2(0,0.63),Vector2(-0.39,0.23),Vector2(-0.67,0.23)]: points.append(c+r*q)
		draw_colored_polygon(points,GOLD)
		if id==16:
			for f in [0.35,0.63]: draw_arc(c,r*f,-0.88,0.88,14,GOLD,r*0.11,true)
		else:
			for k in [-1,1]: draw_line(c+Vector2(0.13,k*0.23)*r,c+Vector2(0.65,-k*0.23)*r,RED,r*0.13,true)
		return
	var pts = oval(c,r,r)
	var uv = PackedVector2Array()
	for v in pts:
		uv.append((Vector2(id%4,id/4)+Vector2(0.5,0.5)+(v-c)*0.49/r)/4.0)
	draw_circle(c,r+2,Color("100a09"))
	draw_colored_polygon(pts,Color.WHITE,uv,EMBLEMS)
	rim(pts,LINE,1.3)

func panorama(index,r):
	var pts = cut(r, minf(21,r.size.y*0.2))
	var uv = PackedVector2Array()
	var crop = minf(1.0,r.size.x/(r.size.y*6.0))
	for v in pts:
		var q = (v-r.position)/r.size
		uv.append(Vector2(0.5+(q.x-0.5)*crop,(index+0.026+q.y*0.94)/4.0))
	draw_colored_polygon(pts,Color.WHITE,uv,CHAPTER_ART)
	rim(pts,LINE,1.5)

func rule(x,y,w):
	for k in [-1,1]:
		var a = Vector2(x+k*12,y)
		var b = Vector2(x+k*w*0.5,y)
		draw_line(a,b,LINE,1.35,true)
		gem(b.x,b.y,3,GOLD)
	star(Vector2(x,y),10,GOLD)

func band(r,col):
	var c = r.get_center()
	var x = r.size.x/2
	var y = r.size.y/2
	var points = PackedVector2Array()
	for v in [Vector2(-x,0),Vector2(-x+14,-y),Vector2(x-14,-y),Vector2(x,0),Vector2(x-14,y),Vector2(-x+14,y)]:
		points.append(c+v)
	stain(points,col)
	draw_line(c+Vector2(-x+24,-y),c+Vector2(x-24,-y),LINE,1,true)
	draw_line(c+Vector2(-x+24,y),c+Vector2(x-24,y),LINE,1,true)
