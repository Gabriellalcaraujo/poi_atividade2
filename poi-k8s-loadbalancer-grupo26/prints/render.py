"""Renderiza a saída capturada de um terminal (.txt) como imagem PNG estilo terminal."""
import sys
from PIL import Image, ImageDraw, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
SIZE, PAD, LINE = 26, 32, 36
BG, BAR, FG, PROMPT, OK = (30, 30, 36), (52, 52, 60), (220, 220, 220), (120, 200, 255), (130, 220, 130)


def render(src, dst, title):
    lines = open(src, encoding="utf-8").read().rstrip("\n").split("\n")
    font, bold = ImageFont.truetype(FONT, SIZE), ImageFont.truetype(FONT_BOLD, SIZE)
    width = max(int(font.getlength(l)) for l in lines) + 2 * PAD
    width = max(width, 900)
    bar_h = 52
    height = bar_h + PAD + LINE * len(lines) + PAD
    img = Image.new("RGB", (width, height), BG)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, width, bar_h], fill=BAR)
    for i, c in enumerate([(255, 95, 86), (255, 189, 46), (39, 201, 63)]):
        d.ellipse([20 + i * 30, 17, 38 + i * 30, 35], fill=c)
    d.text((width // 2, bar_h // 2), title, font=ImageFont.truetype(FONT, 22), fill=(200, 200, 200), anchor="mm")
    y = bar_h + PAD
    for l in lines:
        if "$ " in l and (l.startswith("ana-ramos@") or l.startswith("ubuntu@")):
            p, cmd = l.split("$ ", 1)
            d.text((PAD, y), p + "$ ", font=bold, fill=PROMPT)
            d.text((PAD + font.getlength(p + "$ "), y), cmd, font=font, fill=FG)
        elif l.startswith("HTTP 200") or l.strip() == "active":
            d.text((PAD, y), l, font=bold, fill=OK)
        else:
            d.text((PAD, y), l, font=font, fill=FG)
        y += LINE
    img.save(dst)


if __name__ == "__main__":
    render(sys.argv[1], sys.argv[2], sys.argv[3])
