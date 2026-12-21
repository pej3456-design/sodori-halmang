# 영상_녹화.py가 찍은 화면과 문장 시각으로 1920×1080 MP4를 만들어요.
# 음성은 발표\음성\선희의 MP3를 문장이 시작된 시각에 맞춰 넣어요.
# 실행: python 영상_만들기.py <작업 폴더> <ffmpeg 경로>
import json, pathlib, subprocess, sys

here = pathlib.Path(__file__).resolve().parent
work = pathlib.Path(sys.argv[1]); ffmpeg = sys.argv[2]
tl = json.loads((work / 'timeline.json').read_text(encoding='utf-8'))
t0, end, shots = tl['t0'], tl['end'], tl['frames']
voice = here.parent / '음성' / '선희'
out = here.parent / '소도리할망_발표.mp4'

# 화면: 장면마다 다음 장면까지 보여 줄 시간 (녹화 시작 전 장면은 마지막 한 장만 처음에)
start = max(k for k, t in enumerate(shots) if t <= t0) if shots[0] <= t0 else 0
lines = []
for k in range(start, len(shots)):
    a = max(shots[k], t0); b = shots[k + 1] if k + 1 < len(shots) else end
    if b <= a: continue
    lines += [f"file 'frames/{k:06d}.jpg'", f'duration {b - a:.4f}']
lines.append(f"file 'frames/{len(shots) - 1:06d}.jpg'")
(work / 'frames.txt').write_text('\n'.join(lines) + '\n', encoding='utf-8')

# 음성: 문장마다 시작 시각만큼 늦춰서 하나로 섞기
plays = [(t, tl['ids'][i]) for t, i in tl['plays'] if i >= 0]
inputs, filt = [], []
for n, (t, rid) in enumerate(plays):
    f = next(voice.glob(f'*_{rid}.mp3'))
    inputs += ['-i', str(f)]
    ms = int(round((t - t0) * 1000))
    filt.append(f'[{n + 1}:a]adelay={ms}|{ms}[a{n}]')
filt.append(''.join(f'[a{n}]' for n in range(len(plays))) + f'amix=inputs={len(plays)}:normalize=0,apad[aout]')
length = end - t0
cmd = [ffmpeg, '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', str(work / 'frames.txt'), *inputs,
       '-filter_complex', ';'.join(filt) + ';[0:v]scale=1920:1080,fps=30,format=yuv420p[v]',
       '-map', '[v]', '-map', '[aout]', '-t', f'{length:.3f}',
       '-c:v', 'libx264', '-preset', 'medium', '-crf', '20', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', str(out)]
subprocess.run(cmd, check=True, cwd=work)
print(f'문장 {len(plays)}개, 길이 {length:.1f}초 -> {out}')
for t, rid in plays:
    print(f'  {rid:>5}  {t - t0:6.2f}초')
