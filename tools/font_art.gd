extends RefCounted
## The one pixel font used for all text: 5x7 glyphs, baked to a PNG and a BMFont file.
## Each glyph is five columns, lowest bit at the top; bit 8 is the descender row.

const GLYPHS := [
	"0000000000", "00005F0000", "0007000700", "147F147F14", "242A7F2A12", "2313086462",
	"3649562050", "0000070000", "001C224100", "0041221C00", "2A1C7F1C2A", "08083E0808",
	"0080603000", "0808080808", "0000606000", "2010080402", "3E5149453E", "00427F4000",
	"4261514946", "2141454B31", "1814127F10", "2745454539", "3C4A494930", "0171090503",
	"3649494936", "064949291E", "0000363600", "0080563600", "0008142241", "1414141414",
	"4122140800", "0201510906", "324979413E", "7E1111117E", "7F49494936", "3E41414122",
	"7F4141221C", "7F49494941", "7F09090901", "3E4149497A", "7F0808087F", "00417F4100",
	"2040413F01", "7F08142241", "7F40404040", "7F020C027F", "7F0408107F", "3E4141413E",
	"7F09090906", "3E4151215E", "7F09192946", "4649494931", "01017F0101", "3F4040403F",
	"1F2040201F", "3F4038403F", "6314081463", "0708700807", "6151494543", "007F414100",
	"0204081020", "0041417F00", "0402010204", "4040404040", "0001020400", "2054545478",
	"7F48444438", "3844444420", "384444487F", "3854545418", "087E090102", "18A4A4A47C",
	"7F08040478", "00447D4000", "4080847D00", "7F10284400", "00417F4000", "7C04180478",
	"7C08040478", "3844444438", "FC24242418", "18242418FC", "7C08040408", "4854545420",
	"043F444020", "3C4040207C", "1C2040201C", "3C4030403C", "4428102844", "1CA0A0A07C",
	"4464544C44", "0008364100", "00007F0000", "0041360800", "0804080804",
]


static func build(png_path: String, fnt_path: String) -> void:
	var img := Image.create_empty(16 * 8, 6 * 10, false, Image.FORMAT_RGBA8)
	var lines := PackedStringArray()
	for i in GLYPHS.size():
		var code := 32 + i
		var cell := Vector2i((i % 16) * 8, (i / 16) * 10)
		var cols: Array[int] = []
		for c in 5:
			cols.append((GLYPHS[i] as String).substr(c * 2, 2).hex_to_int())
		var is_digit := code >= 48 and code <= 57
		var first := 0
		var last := 4
		if not is_digit:
			while first < 4 and cols[first] == 0:
				first += 1
			while last > first and cols[last] == 0:
				last -= 1
		var width := last - first + 1
		if code == 32:
			width = 2
		for c in width:
			for r in 8:
				if code != 32 and cols[first + c] & (1 << r):
					img.set_pixel(cell.x + c, cell.y + r, Color.WHITE)
		lines.append("char id=%d x=%d y=%d width=%d height=8 xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15" % [code, cell.x, cell.y, width, width + 1])
	img.save_png(png_path)
	var head := "info face=\"HackerShop\" size=8 bold=0 italic=0 charset=\"\" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=0,0 outline=0\n"
	head += "common lineHeight=10 base=7 scaleW=%d scaleH=%d pages=1 packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0\n" % [img.get_width(), img.get_height()]
	head += "page id=0 file=\"%s\"\nchars count=%d\n" % [png_path.get_file(), GLYPHS.size()]
	var f := FileAccess.open(fnt_path, FileAccess.WRITE)
	f.store_string(head + "\n".join(lines) + "\n")
