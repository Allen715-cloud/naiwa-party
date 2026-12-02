from pathlib import Path
import sys,subprocess
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools/audio_deps'))
import imageio_ffmpeg
subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-y','-i',str(R/'tools/audio_sources/water_wade_Breviceps.mp3'),'-ac','1','-ar','44100','-af','highpass=f=90,lowpass=f=6500,afade=t=in:d=0.005,afade=t=out:st=0.12:d=0.027,alimiter=limit=0.7:level=0',str(R/'assets/audio/water_step.wav')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
