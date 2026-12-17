class_name UiColors
extends RefCounted
# ART-12, GOP-33: paleta de papel creme, madeira e tintas legíveis (>= 4,5:1) sobre o papel.

const PAPER := Color("F7F1E3")
const WOOD := Color("6E4B2E")
const INK := Color("3A281A")
const INK_SOFT := Color("6B533E")

# Cores indexadas por Event.Severity: informação em marrom, aviso em ocre escuro,
# perda em vermelho tijolo.
const SEVERITY: Array[Color] = [
	Color("4E3624"),
	Color("8A530B"),
	Color("9E3223"),
]
