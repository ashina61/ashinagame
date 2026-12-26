extends RefCounted
## What may stand in a name (player, town, alliance): Latin letters with all those of Turkish,
## digits, spaces and - ' . , with at least one letter. Signs that are not seen, and letters of other
## scripts that only look alike, are no part of it. The server holds to the same (0026_names.sql).

## Letters a keyboard sends in two pieces: the letter, then its mark.
const PIECES := {"g\u0306": "ğ", "G\u0306": "Ğ", "s\u0327": "ş", "S\u0327": "Ş", "c\u0327": "ç", "C\u0327": "Ç", "o\u0308": "ö", "O\u0308": "Ö",
	"u\u0308": "ü", "U\u0308": "Ü", "I\u0307": "İ", "i\u0307": "i", "a\u0302": "â", "A\u0302": "Â", "i\u0302": "î", "I\u0302": "Î", "u\u0302": "û", "U\u0302": "Û",
	"\u2019": "'", "\u2018": "'", "\u00a0": " "}

static func _letter(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return c >= 65 and c <= 90 or c >= 97 and c <= 122 or c >= 0xC0 and c <= 0x17F and c != 0xD7 and c != 0xF7

static func _tidy(text: String) -> String:
	for two in PIECES:
		text = text.replace(two, PIECES[two])
	return " ".join(text.strip_edges().split(" ", false))

## The name as it is kept, "" when it is not allowed.
static func clean(text: String, least: int, most: int) -> String:
	var t := _tidy(text)
	if t.length() < least or t.length() > most:
		return ""
	var letters := 0
	for ch in t:
		if _letter(ch):
			letters += 1
		elif not ch in " -'.0123456789":
			return ""
	return t if letters > 0 else ""

## What can be read of an old name, `other` when nothing is left of it.
static func mend(text: String, least: int, most: int, other: String) -> String:
	var t := ""
	for ch in _tidy(text):
		if _letter(ch) or ch in " -'.0123456789":
			t += ch
	t = clean(t.left(most), least, most)
	return t if t != "" else other

## Two names with the same key look the same to a player: great or small letters, dotted i or not.
static func key(name: String) -> String:
	return _tidy(name).replace("İ", "i").replace("I", "i").to_lower().replace("ı", "i")
