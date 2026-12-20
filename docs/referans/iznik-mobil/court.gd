extends Control
const UI=preload("res://scripts/ui/ui_theme.gd")
const gold=Color("ebbe70")
const white=Color("fff0cf")
const jade=Color("77ede0")
const navy=Color("081929")
func art(k):
	if not tex.has(k):tex[k]=load("res://assets/ui/"+k+".webp")
	return tex[k]
func icon(k,p,d,shade=Color.WHITE):
	draw_texture_rect(art(k),Rect2(p-Vector2.ONE*d/2,Vector2.ONE*d),false,shade)
func label(s,p,fs,col=white,title=false):
	var f=UI.title_font() if title else UI.bold_font()
	var at=(p+Vector2(-f.get_string_size(s,0,-1,fs).x/2,(f.get_ascent(fs)-f.get_descent(fs))/2)).round()
	draw_string_outline(f,at,s,0,-1,fs,5,Color("081522"))
	draw_string(f,at,s,0,-1,fs,col)
func jewel(p,r,col):
	var a=PackedVector2Array()
	for i in 4:a.append(p+Vector2.RIGHT.rotated(i*PI/2)*r)
	draw_colored_polygon(a,col)
var tex={}
var page="profile"
var pick=0
func unit(id,p,d,shade=Color.WHITE):
	if not tex.has(id):tex[id]=load("res://assets/units/"+id+".webp")
	draw_texture_rect(tex[id],Rect2(p-Vector2.ONE*d/2,Vector2.ONE*d),false,shade)
func bar(x,y,w):
	draw_line(Vector2(x,y),Vector2(x+w,y),Color("aa8344"),1.3,true)
	jewel(Vector2(x+w/2,y),5,gold)
func btn(text,x,y,w=300,h=68,hot=true):
	draw_texture_rect(art("iznik/eylem" if hot else "iznik/unvan"),Rect2(x-w/2,y-h/2,w,h),false)
	label(text,Vector2(x,y-1),26,white)
func insignia(x,y):
	var c=GameState.flag_color()
	var pts=PackedVector2Array()
	for a in [Vector2(-125,0),Vector2(125,0),Vector2(125,257),Vector2(0,333),Vector2(-125,257),Vector2(-125,0)]:
		pts.append(a+Vector2(x,y))
	draw_colored_polygon(pts,c)
	for i in 125:
		var u=i*2-124
		draw_line(Vector2(x+u,y),Vector2(x+u,y+332-abs(u)*0.608),Color(0.01,0.03,0.1,0.20+0.1*cos(u*0.13)+0.12*cos(u*0.06)),2.1)
	draw_polyline(pts,gold,5,true)
	var inner=PackedVector2Array()
	for v in pts:inner.append((v-Vector2(x,y+135))*0.91+Vector2(x,y+135))
	draw_polyline(inner,Color("d0ac6a"),2,true)
	for j in range(-1,2):
		var p=Vector2(x+125*j,y+332-75*abs(j))
		draw_line(p,p+Vector2(0,28),gold,3)
		jewel(p+Vector2(0,32),10,gold)
	for j in [-1,1]:
		var p=Vector2(x+162*j,y)
		jewel(p,13,gold)
		draw_line(p,Vector2(x,y),gold,8)
	icon("emblems/"+GameState.profile.emblem,Vector2(x,y+152),183)
func sky(id):
	var r=Rect2(0,0,1280,576)
	draw_texture_rect_region(art("iznik/zemin"),r,Rect2(50,115,1180,624))
	if id!="":
		var panorama=art(id)
		var h=502.0
		var w=panorama.get_width()*h/panorama.get_height()
		draw_texture_rect(panorama,Rect2(0,74,w,h),false)
		for i in 320:
			var a=smoothstep(235,625,i*4)
			draw_rect(Rect2(4*i,74,4.01,h),Color(0.025,0.08,0.145,0.14+0.86*a))
		draw_texture_rect_region(art("iznik/zemin"),Rect2(0,74,1280,502),Rect2(50,115,1180,624),Color(1,1,1,0.24))
func head(title,k):
	draw_rect(Rect2(0,0,1280,81),Color("091c30"))
	draw_texture_rect_region(art("iznik/lale"),Rect2(0,0,1280,6),Rect2(0,320,1500,14),Color("ffffff90"))
	draw_line(Vector2(0,81),Vector2(1280,81),Color("b7894a"),1.6)
	icon("frames/medallion_dark",Vector2(57,43),68)
	icon(k,Vector2(57,43),52)
	label(title,Vector2(111+UI.title_font().get_string_size(title,0,-1,34).x/2,40),34,white,true)
	icon("iznik/kapat_iznik",Vector2(1225,42),63)
	draw_texture_rect_region(art("iznik/lale"),Rect2(0,571,1280,5),Rect2(0,322,1500,13),Color("ffffff88"))
func profile():
	sky("iznik_08/safak")
	head("Profil","icons/sancak")
	icon("icons/ayarlar",Vector2(1010,42),49)
	label("Ayarlar",Vector2(1100,42),26)
	insignia(300,109)
	btn("Sancağı Düzenle",300,514,316,67,false)
	var lv=GameState.player_level()
	label(GameState.profile.name,Vector2(875,141),44,white,true)
	icon("icons/kalem",Vector2(1015,140),44)
	label("%s    ·    Seviye %d"%[GameState.cities[0].name,lv.level],Vector2(875,194),27,gold)
	bar(589,229,572)
	for i in 3:
		var x=660+i*216
		icon(["icons/kupa","iznik_07/muhur","icons/sehir"][i],Vector2(x,288),79)
		label([str(lv.have)+" puan",str(GameState.tugra())+" Tuğra",str(GameState.cities.size())+" şehir"][i],Vector2(x,356),27)
	bar(589,392,572)
	label("Sonraki seviyeye %d puan kaldı."%(lv.need-lv.have),Vector2(875,433),25,jade)
	btn("Ödülü Al  ·  %d Tuğra"%GameState.pending_tugra(),875,509,403,76)
func crest():
	sky("iznik_08/safak")
	head("Sancak","icons/sancak")
	label("Profilime dön",Vector2(1064,41),26,gold)
	insignia(300,109)
	btn(GameState.EMBLEM_NAMES[GameState.profile.emblem],300,513,265,65,false)
	label("Armanı seç",Vector2(880,122),29,white,true)
	for i in 10:
		var p=Vector2(636+(i%5)*122,208+int(i/5)*110)
		var id=GameState.EMBLEMS[i]
		icon("frames/medallion_dark",p,100)
		if id==GameState.profile.emblem:
			draw_circle(p,41,GameState.flag_color())
			draw_arc(p,49,0,TAU,64,jade,3,true)
		icon("emblems/"+id,p,70)
	bar(587,390,586)
	label("Sancak rengi",Vector2(880,425),28,white,true)
	for i in 6:
		var p=Vector2(619+i*104,503)
		draw_circle(p,34,Color(GameState.FLAG_COLORS[i]))
		draw_arc(p,35,0,TAU,64,gold,2,true)
		if i==GameState.profile.flag:icon("icons/onay",p,44)
func settings():
	sky("")
	head("Ayarlar","icons/ayarlar")
	label("Payitaht    ·    0.18.0",Vector2(1030,42),23,gold)
	for i in 4:
		var p=Vector2(92,160+i*105)
		if i==0:draw_texture_rect(art("iznik/eylem"),Rect2(31,p.y-42,341,84),false)
		icon(["iznik_07/ud","icons/bildirim","icons/kalem","icons/bilgi"][i],p,56)
		label(["Ses","Bildirimler","Oyun kaydı","Yardım"][i],p+Vector2(135,0),28)
	draw_line(Vector2(398,118),Vector2(398,531),Color("9a7951"),2)
	icon("iznik_07/ud",Vector2(815,184),147)
	label("Ses ve müzik",Vector2(815,284),32,white,true)
	bar(488,330,657)
	for i in 2:
		var y=393+i*99
		var on=[Audio.music_on,Audio.sfx_on][i]
		icon(["iznik_07/ud","icons/ses"][i],Vector2(539,y),60)
		label(["Müzik ve liman sesi","Ses efektleri"][i],Vector2(741,y),27)
		btn("Açık" if on else "Kapalı",1041,y,188,62,on)
func army(sea):
	var ids=["kadirga","ates_kayigi","cektiri","levazim","bastarda","mavna","kalyon"] if sea else ["azap","kemankes","lagimci","yeniceri","humbaraci","sipahi","cerrah","topcu"]
	var id=ids[pick]
	var n=2 if sea else 10
	var u=GameData.unit(id)
	sky("iznik_10/deniz" if sea else "iznik_10/meydan")
	head("Tersane" if sea else "Kışla","icons/gemi" if sea else "icons/harp")
	label("Seviye 1",Vector2(325,43),25,gold)
	icon("population",Vector2(978,41),47)
	label("%d boşta"%GameState.citizens(),Vector2(1086,42),25)
	var pt=Vector2(293,260)
	icon("frames/medallion_dark",pt,340)
	unit(id,pt,288)
	label(u.name,Vector2(848,132),41,white,true)
	label(("Donanma" if sea else "Ön saf")+"    ·    %d saldırı    ·    %d zırh    ·    %d can"%[u.attack,u.armor,u.hp],Vector2(847,187),25,gold)
	bar(502,226,691)
	var row=[]
	for key in u.cost:row.append([{"kereste":"wood","akce":"gold","guherchile":"guherchile"}[key],str(int(u.cost[key]*n))])
	row.append(["population",str(int(n*u.people))])
	row.append(["icons/sure",str(int(GameState.train_seconds(id,n)/60))+" dk"])
	for i in row.size():
		var x=504+(i+0.5)*690/row.size()
		icon(row[i][0],Vector2(x-32,277),50)
		label(row[i][1],Vector2(x+28,277),25)
	btn("−",548,372,87,72,false)
	label(str(n),Vector2(644,370),35)
	btn("+",742,372,87,72,false)
	btn(("%d Kadırga İnşa Et" if sea else "%d Azap Yetiştir")%n,1009,372,365,80)
	draw_rect(Rect2(0,445,1280,126),Color("091c30f7"))
	bar(0,445,1280)
	for i in 6:
		var p=Vector2(126+i*203,500)
		var locked=GameData.unit(ids[i]).min_level>1
		if i==pick:draw_circle(p,47,Color("225657"))
		icon("frames/medallion_teal" if i==pick else "frames/medallion_dark",p,96)
		unit(ids[i],p,75,Color("999999") if locked else Color.WHITE)
		if locked:icon("icons/kilit",p+Vector2(34,20),39)
		label(GameData.unit_name(ids[i]),p+Vector2(0,54),21,gold if i==pick else white)
	label("›",Vector2(1235,502),53,gold)
func _draw():
	match page:
		"profile":profile()
		"crest":crest()
		"settings":settings()
		"army":army(false)
		"sea":army(true)
		"berat":berat()
func berat():
	sky("iznik_08/safak")
	head("Hazine","iznik_07/hazine")
	icon("iznik_07/muhur",Vector2(973,42),54)
	label("%d Tuğra"%GameState.tugra(),Vector2(1080,42),26,gold)
	icon("frames/medallion_dark",Vector2(290,263),320)
	icon("iznik_07/muhur",Vector2(290,260),224)
	btn("Tüm Ayrıcalıklar",290,487,315,68,false)
	label("Hünkâr Beratı",Vector2(865,147),42,white,true)
	label("Her şehirde aynı anda iki inşaat",Vector2(865,205),27,gold)
	bar(552,248,626)
	for i in 3:
		var x=657+i*212
		icon(["icons/sure","icons/kaynaklar","gold"][i],Vector2(x,307),76)
		label(["Süre −%10","Üretim +%10","Vergi +%10"][i],Vector2(x,374),24)
	bar(552,411,626)
	for i in 2:
		var option=GameState.SHOP[["berat_7","berat_30"][i]]
		btn("%d gün  ·  %d Tuğra"%[option.days,option.cost],698+i*335,477,311,74,i==0)
	label("Deneme bakiyesi   ·   Gerçek ödeme kapalı",Vector2(865,539),20,jade)
