"""Static rendering of actual Godot Control rectangles; no engine screenshot claimed."""
import sys, json, base64, html, subprocess
from pathlib import Path
src, photo, output = map(Path, sys.argv[1:4])
data=json.loads(src.read_text())
picture=base64.b64encode(photo.read_bytes()).decode()
output.mkdir(parents=True,exist_ok=True)
def color(value):
    return '#' + value[:6], int(value[6:8],16)/255 if len(value)==8 else 1
def render(key,items):
    out=['<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1440" height="900" viewBox="0 0 1440 900">',
         '<defs><linearGradient id="veil"><stop offset="0" stop-color="#111b29"/><stop offset=".26" stop-color="#111b29"/><stop offset=".39" stop-color="#111b29" stop-opacity=".937"/><stop offset=".61" stop-color="#111b29" stop-opacity=".22"/><stop offset="1" stop-color="#111b29" stop-opacity=".16"/></linearGradient></defs>']
    def rect(x,y,w,h,c,opacity=1,rx=0):
        out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{c}" fill-opacity="{opacity}"/>')
    for item in items:
        x,y,w,h=item["rect"];kind=item["kind"]
        if kind=="rect":
            c,o=color(item["color"]);rect(x,y,w,h,c,o)
        elif kind=="photo":
            # Clip to the actual right-side TextureRect (aspect covered).
            out.append(f'<svg x="{x}" y="{y}" width="{w}" height="{h}" overflow="hidden"><image width="{w}" height="{h}" preserveAspectRatio="xMidYMid slice" xlink:href="data:image/jpeg;base64,{picture}"/></svg>')
        elif kind=="gradient":
            rect(x,y,w,h,"url(#veil)")
        elif kind=="panel":
            rect(x+3,y+8,w,h,"#0c1929",.38,6)
            rect(x,y,w,h,"#"+item["color"][:6],1,6)
            rect(x,y,w,5,"#9c3e55")
        elif kind=="rule":
            rect(x,y+h/2,w,1,"#b8b2a9",.7)
        elif kind=="slider":
            rect(x,y+h/2-3,w,6,"#d3c9be",1,3)
            rect(x,y+h/2-3,w*item["value"],6,"#84334b",1,3)
            out.append(f'<circle cx="{x+w*item["value"]}" cy="{y+h/2}" r="9" fill="#f3eee7" stroke="#84334b" stroke-width="2"/><circle cx="{x+w*item["value"]}" cy="{y+h/2}" r="5.5" fill="#84334b"/>')
        elif kind in ("button","label"):
            if kind=="button":
                c,o=color(item["bg"]);rect(x,y,w,h,c,o)
            align=item["align"];fs=item["font_size"]
            weight="700" if item["bold"] else "400"
            anchor="middle" if align==1 else ("end" if align==2 else "start")
            xx=x+w/2 if align==1 else (x+w-2 if align==2 else x+(item.get("left",0) if kind=="button" else 0))
            c,o=color(item["color"]);lines=item["text"].split("\n")
            dy=h/len(lines)
            for i,line in enumerate(lines):
                yy=y+dy*(i+.50)+fs*.34
                out.append(f'<text x="{xx}" y="{yy}" text-anchor="{anchor}" font-family="Manrope" font-size="{fs}" font-weight="{weight}" fill="{c}" fill-opacity="{o}">{html.escape(line)}</text>')
    out.append("</svg>")
    svg=output/f"menu-{key}.svg";svg.write_text("".join(out))
    subprocess.run(["inkscape",str(svg),"--export-type=png",f"--export-filename={output/f'menu-{key}.png'}"],check=True)
for key,items in data.items():render(key,items)
