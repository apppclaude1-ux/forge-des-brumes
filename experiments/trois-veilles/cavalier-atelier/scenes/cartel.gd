extends Control
var temps:=0.0
var portable:=false
var no_titles:=false
@onready var f:=ThemeDB.fallback_font
const INK=Color("#162a31")
const RUST=Color("#9b4134")
func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw()->void:
    if no_titles:return
    var w:=size.x
    var h:=size.y
    draw_line(Vector2(28,92),Vector2(w-28,92),Color("#997d65aa"),1)
    draw_string(f,Vector2(28,53),"A T E L I E R   D E S   V E I L L E S",HORIZONTAL_ALIGNMENT_LEFT,-1,12,RUST)
    draw_string(f,Vector2(28,80),"L’Éperon de sel",HORIZONTAL_ALIGNMENT_LEFT,-1,26,INK)
    draw_line(Vector2(28,h-105),Vector2(w-28,h-105),Color("#997d65aa"),1)
    var etat:="01  /  SILHOUETTE"
    if temps>=1.55:etat="02  /  ALLURE"
    if temps>=5.16:etat="03  /  COUPE"
    if temps>=8.28:etat="04  /  ÉCHELLE EN JEU"
    draw_string(f,Vector2(28,h-76),etat,HORIZONTAL_ALIGNMENT_LEFT,-1,13,RUST)
    var desc:="Profil sans couleur ni détail."
    if temps>=1.55:desc="Quatre appuis, crinière et cape."
    if temps>=5.16:desc="Armer • frapper • retrouver l’équilibre"
    if temps>=8.28:desc="Lecture en portrait à petite taille."
    if portable:desc="Appuie ou touche pour rejouer."
    draw_string(f,Vector2(28,h-51),desc,HORIZONTAL_ALIGNMENT_LEFT,w-52,14,INK)
    var progress:=clampf(temps/10.8,0,1)
    draw_line(Vector2(28,h-28),Vector2(w-28,h-28),Color("#c1a68b"),2)
    draw_line(Vector2(28,h-28),Vector2(28+(w-56)*progress,h-28),RUST,2)
