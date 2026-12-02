from pathlib import Path
import subprocess,sys
R=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(R/'tools/audio_deps'))
import imageio_ffmpeg
ffmpeg=imageio_ffmpeg.get_ffmpeg_exe()
subprocess.run([ffmpeg,'-y','-framerate','20','-i',str(R/'captures/laugh_frames_v15/%04d.png'),'-i',str(R/'assets/audio/naifrog_laugh.wav'),'-t','6','-c:v','libx264','-pix_fmt','yuv420p','-crf','20','-c:a','aac','-b:a','128k','-movflags','+faststart',str(R/'captures/奶蛙大笑动作_V15.mp4')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
print('PREVIEW_VIDEO_V15_OK')
