"""Combine the Blender review frame with exported Godot HUD layout for art review."""
import sys,json,math,base64,html,subprocess,tempfile
from pathlib import Path
src,layout,dest=map(Path,sys.argv[1:])
labels,angle,mx,my,visible,px,py=json.loads(layout.read_text())
picture=base64.b64encode(src.read_bytes()).decode()
out=['<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1440" height="900">',f'<image width="1440" height="900" xlink:href="data:image/jpeg;base64,{picture}"/>']
for x,y,w,h,body,fs,bold,align in labels:
    out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="#111e30" opacity=".96"/>')
    if bold:out.append(f'<rect x="{x}" y="{y+3}" width="5" height="{h-6}" rx="2" fill="#cc5877"/>')
    lines=body.splitlines()
    for i,line in enumerate(lines):
        anchor='middle' if align else 'start'
        tx=x+w/2 if align else x+19
        ty=y+h/2+fs*.35+(i-(len(lines)-1)/2)*(h-24)/len(lines)
        out.append(f'<text x="{tx}" y="{ty}" text-anchor="{anchor}" font-family="Manrope" font-weight="{700 if bold else 400}" font-size="{fs}" fill="#fff6e6">{html.escape(line)}</text>')
out.append(f'<g transform="translate({mx} {my}) rotate({math.degrees(angle)})"><circle r="20" fill="#111e30" stroke="#ce607b" stroke-width="2"/><path d="M0 -12 L10 9 L0 5 L-10 9 Z" fill="#fff3dc"/></g>')
if visible:out.append(f'<g transform="translate({px} {py})"><circle r="10" fill="#111e30" stroke="#fff3dc" stroke-width="2"/><circle r="4" fill="#d75375"/></g>')
out.append('<circle cx="720" cy="450" r="3" fill="white" stroke="#242424"/></svg>')
with tempfile.TemporaryDirectory() as tmp:
    svg=Path(tmp)/'shift.svg';svg.write_text(''.join(out))
    png=svg.with_suffix('.png')
    subprocess.run(['inkscape',str(svg),'--export-filename='+str(png)],check=True)
    subprocess.run(['convert',str(png),'-quality','90',str(dest)],check=True)
