"""Import original recordings named <actor>/<hash>.wav or .mp3 into Godot.
No network or synth calls. Existing files are not changed without --replace.
See manifest.json for exact text and voice direction.
"""
import argparse, array, json, math, subprocess
from pathlib import Path
root = Path(__file__).resolve().parents[1] / 'game/assets/voices'
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('source', type=Path)
p.add_argument('--replace', action='store_true')
args = p.parse_args()
manifest = json.loads((root/'manifest.json').read_text())
count = 0
for row in manifest:
    dest = root/row['path']
    src = next((f for ext in ('.wav','.mp3','.flac','.ogg') if (f:=args.source/Path(row['path']).with_suffix(ext)).is_file()),None)
    if src is None or (dest.exists() and not args.replace):
        continue
    dest.parent.mkdir(parents=True,exist_ok=True)
    # Normalize and obtain the shared waveform for a 50 Hz mouth envelope.
    pcm = subprocess.check_output(['ffmpeg','-v','error','-i',str(src),'-af','highpass=f=75,loudnorm=I=-19:TP=-2:LRA=7','-ac','1','-ar','24000','-f','s16le','-'])
    samples = array.array('h'); samples.frombytes(pcm)
    if len(samples) < 2400:
        raise ValueError(f'Too-short recording: {src}')
    rms = [math.sqrt(sum((v/32768)**2 for v in samples[i:i+480])/len(samples[i:i+480])) for i in range(0,len(samples),480)]
    if max(rms) < .008:
        raise ValueError(f'Silent recording: {src}')
    envelope = [round(min(.85,max(0.,(v-.008)*5.8)),3) for v in rms]
    env = {'rate':50,'values':envelope}
    tmp = dest.with_suffix('.tmp.ogg')
    subprocess.run(['ffmpeg','-y','-v','error','-f','s16le','-ac','1','-ar','24000','-i','-','-c:a','libvorbis','-q:a','5',str(tmp)],input=pcm,check=True)
    tmp.replace(dest)
    dest.with_suffix('.json').write_text(json.dumps(env),encoding='utf-8')
    count += 1
print(f'Imported {count} original recordings, {sum((root/r["path"]).is_file() for r in manifest)}/{len(manifest)} present.')
