extends RefCounted
## The picture a ruler with the Hünkâr Beratı puts on his sancak himself. It is
## cut to the size of the painted armas and kept beside the save game.

const ID := "ozel"          # his own, on this phone
const PREFIX := "ozel:"     # another player's, by name (scripts/net/online.gd)
const PATH := "user://sancak_armasi.png"
const SIDE := 128
const MAX_BYTES := 16 * 1024 * 1024

static var _mine: Texture2D

## PNG, JPEG or WebP bytes -> a square picture ready for the cloth, or null.
static func cut(bytes: PackedByteArray) -> Image:
	if bytes.size() < 16 or bytes.size() > MAX_BYTES:
		return null
	var img := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		err = img.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		err = img.load_jpg_from_buffer(bytes)
	elif bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = img.load_webp_from_buffer(bytes)
	if err != OK or img.is_empty():
		return null
	var side := mini(img.get_width(), img.get_height())
	if side < 32:
		return null
	img = img.get_region(Rect2i((img.get_width() - side) / 2, (img.get_height() - side) / 2, side, side))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
	# A drawing without a ground stays as it is; a photo becomes a gilt-edged medallion.
	var clear := 0
	for p in [Vector2i(3, 3), Vector2i(SIDE - 4, 3), Vector2i(3, SIDE - 4), Vector2i(SIDE - 4, SIDE - 4)]:
		if img.get_pixelv(p).a < 0.1:
			clear += 1
	if clear < 3:
		_medallion(img)
	return img

static func _medallion(img: Image) -> void:
	var r := SIDE * 0.5
	for y in SIDE:
		for x in SIDE:
			var from := Vector2(x + 0.5 - r, y + 0.5 - r)
			var d := from.length()
			var c := img.get_pixel(x, y)
			if d > r - 9.0:
				var light := 0.5 + 0.5 * from.normalized().dot(Vector2(-0.6, -0.8))
				var gilt := Color("8a5a18").lerp(Color("ffe08a"), light * (0.55 + 0.45 * sin((d - r + 9.0) / 9.0 * PI)))
				c = c.lerp(gilt, clampf(d - r + 9.0, 0.0, 1.0))
			c.a *= clampf(r - 0.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, c)

static func keep(bytes: PackedByteArray) -> bool:
	var img := cut(bytes)
	if img == null or img.save_png(PATH) != OK:
		return false
	_mine = ImageTexture.create_from_image(img)
	return true

static func texture() -> Texture2D:
	if _mine == null and FileAccess.file_exists(PATH):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(PATH)) == OK:
			_mine = ImageTexture.create_from_image(img)
	return _mine

static func drop() -> void:
	_mine = null
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
