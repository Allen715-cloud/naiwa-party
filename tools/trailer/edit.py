"""Cut the recorded shots into the 咪哈游 V46 trailer.

python -I edit.py <scratch trailer dir> <output mp4>
Each EDL row: shot, in, out, title, subtitle. Segments get short fades, lower-third captions,
then are concatenated; the music bed is ducked under the game audio and faded out at the end.
"""
import json, os, subprocess, sys

D = sys.argv[1]
OUT = sys.argv[2]
FF = r"ffmpeg"
BOLD = "C\\:/Windows/Fonts/msyhbd.ttc"
REG = "C\\:/Windows/Fonts/msyh.ttc"
SEG = os.path.join(D, "seg")
os.makedirs(SEG, exist_ok=True)

EDL = json.load(open(os.path.join(D, "edl.json"), encoding="utf-8"))


def text_file(name, text):
    path = os.path.join(SEG, name)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    return path.replace("\\", "/").replace(":", "\\:")


def run(args):
    r = subprocess.run([FF, "-v", "error", "-y"] + args, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode:
        print(r.stderr)
        raise SystemExit("ffmpeg failed")


def caption_filters(i, row, dur):
    """Lower-third caption: gold accent bar, bold title, light subtitle; slides in with alpha."""
    f = []
    title, sub = row.get("title", ""), row.get("sub", "")
    style = row.get("style", "lower")
    t0 = row.get("text_at", 0.35)
    t1 = dur - 0.35
    alpha = f"if(lt(t,{t0}),0,if(lt(t,{t0}+0.35),(t-{t0})/0.35,if(gt(t,{t1}),max(0,({dur}-t)/0.35),1)))"
    if style == "title":
        tf = text_file(f"t{i}.txt", title)
        f.append(f"drawtext=fontfile='{BOLD}':textfile='{tf}':fontsize=170:fontcolor=white:borderw=6:bordercolor=0x1a1208@0.55:"
                 f"shadowx=0:shadowy=8:shadowcolor=black@0.45:x=(w-text_w)/2:y=(h-text_h)/2-70:alpha='{alpha}'")
        if sub:
            sf = text_file(f"s{i}.txt", sub)
            f.append(f"drawtext=fontfile='{REG}':textfile='{sf}':fontsize=46:fontcolor=0xf6e6c8:borderw=3:bordercolor=black@0.5:"
                     f"x=(w-text_w)/2:y=(h/2)+80:alpha='{alpha}'")
        return f
    if not title:
        return f
    # Soft dark plate so captions read over bright sea and sky; taller when a kicker line sits on top.
    has_kicker = bool(row.get("kicker"))
    top = 352 if has_kicker else 292
    f.append(f"drawbox=x=72:y=ih-{top}:w=1080:h={top-124}:color=black@0.32:t=fill:enable='between(t,{t0},{t1})'")
    f.append(f"drawbox=x=96:y=ih-262:w=10:h=112:color=0xedb765@1:t=fill:enable='between(t,{t0},{t1})'")
    if has_kicker:
        mf = text_file(f"m{i}.txt", row["kicker"])
        f.append(f"drawtext=fontfile='{REG}':textfile='{mf}':fontsize=34:fontcolor=0xedb765:borderw=2:bordercolor=black@0.5:"
                 f"x=100:y=h-330:alpha='{alpha}'")
    tf = text_file(f"t{i}.txt", title)
    f.append(f"drawtext=fontfile='{BOLD}':textfile='{tf}':fontsize=78:fontcolor=white:borderw=4:bordercolor=black@0.55:"
             f"x=132:y=h-272:alpha='{alpha}'")
    if sub:
        sf = text_file(f"s{i}.txt", sub)
        f.append(f"drawtext=fontfile='{REG}':textfile='{sf}':fontsize=40:fontcolor=0xf6e6c8:borderw=3:bordercolor=black@0.55:"
                 f"x=134:y=h-178:alpha='{alpha}'")
    return f


parts = []
for i, row in enumerate(EDL):
    out = os.path.join(SEG, f"{i:02d}.mp4")
    if row["shot"] == "card":
        dur = row["dur"]
        lines = row["lines"]
        vf = []
        for k, (txt, size, y, font, color) in enumerate(lines):
            tf = text_file(f"c{i}_{k}.txt", txt)
            fnt = BOLD if font == "bold" else REG
            a0 = 0.2 + k * 0.35
            vf.append(f"drawtext=fontfile='{fnt}':textfile='{tf}':fontsize={size}:fontcolor={color}:x=(w-text_w)/2:y={y}:"
                      f"alpha='min(1,max(0,(t-{a0})/0.5))'")
        vf.append(f"fade=t=out:st={dur-0.6}:d=0.6")
        run(["-f", "lavfi", "-i", f"color=c=0x0e2425:s=1920x1080:r=30:d={dur}", "-f", "lavfi", "-i", f"anullsrc=r=48000:cl=stereo",
             "-t", str(dur), "-vf", ",".join(vf), "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p",
             "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2", out])
        parts.append(out)
        continue
    src = os.path.join(D, "shots", row["shot"] + ".avi")
    a, b = row["in"], row["out"]
    dur = round(b - a, 3)
    fi, fo = row.get("fade_in", 0.12), row.get("fade_out", 0.12)
    vf = ["scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,setsar=1"]
    vf += caption_filters(i, row, dur)
    if fi:
        vf.append(f"fade=t=in:st=0:d={fi}")
    if fo:
        vf.append(f"fade=t=out:st={dur-fo}:d={fo}")
    gain = row.get("gain_db", 0)
    # "mute": keep the picture, drop the game sound (the music bed still plays).
    af = ["volume=0" if row.get("mute") else f"volume={gain}dB", f"afade=t=in:st=0:d={max(fi,0.05)}", f"afade=t=out:st={dur-max(fo,0.05)}:d={max(fo,0.05)}"]
    run(["-ss", str(a), "-i", src, "-t", str(dur), "-vf", ",".join(vf), "-af", ",".join(af), "-r", "30",
         "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2", out])
    parts.append(out)
    print("segment", i, row["shot"], dur)

lst = os.path.join(SEG, "list.txt")
with open(lst, "w", encoding="utf-8") as f:
    for p in parts:
        f.write("file '" + p.replace("\\", "/") + "'\n")
joined = os.path.join(SEG, "joined.mp4")
run(["-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", joined])
# Total length for the music fade.
probe = subprocess.run([FF, "-i", joined], capture_output=True, text=True, encoding="utf-8", errors="replace").stderr
hms = probe.split("Duration: ")[1].split(",")[0].split(":")
total = int(hms[0]) * 3600 + int(hms[1]) * 60 + float(hms[2])
music = os.environ.get("MUSIC") or os.path.join(D, "music.wav")
mv = float(os.environ.get("MUSIC_DB", "-15"))
fc = (f"[1:a]aresample=48000,pan=stereo|c0=c0|c1=c0,volume={mv}dB,afade=t=in:st=0:d=1.5,afade=t=out:st={total-2.5}:d=2.5,atrim=0:{total}[m];"
      f"[0:a]volume={os.environ.get('GAME_DB', '6')}dB,asplit=2[g][sc];[m][sc]sidechaincompress=threshold=0.05:ratio=4:attack=20:release=400[md];"
      f"[g][md]amix=inputs=2:normalize=0[a]")
# Two passes: mix, then one static gain to -15 LUFS. A dynamic loudnorm would pull quiet,
# music-only stretches back up and undo the chosen music/game balance.
mix = os.path.join(SEG, "mix.wav")
run(["-i", joined, "-i", music, "-filter_complex", fc, "-map", "[a]", "-c:a", "pcm_s16le", mix])
meter = subprocess.run([FF, "-hide_banner", "-i", mix, "-af", "ebur128", "-f", "null", "NUL"], capture_output=True, text=True, encoding="utf-8", errors="replace").stderr
lufs = float(meter.split("Integrated loudness:")[1].split("I:")[1].split("LUFS")[0])
gain = float(os.environ["MIX_GAIN"]) if os.environ.get("MIX_GAIN") else -15.0 - lufs
run(["-i", joined, "-i", mix, "-map", "0:v", "-map", "1:a", "-af", f"volume={gain:.2f}dB,alimiter=limit=0.84:level=false",
     "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", OUT])
print("mix loudness", lufs, "gain", round(gain, 2))
print("trailer", OUT, round(total, 2), "s")
