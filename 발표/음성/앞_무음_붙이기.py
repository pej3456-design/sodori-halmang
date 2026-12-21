# 선희 MP3 파일마다 맨 앞에 짧은 무음을 붙여서 첫 글자가 잘려 들리지 않게 해요.
# 원래 파일은 선희\원본 폴더에 그대로 남겨 두고, 원본에서 새로 만들어요(여러 번 실행해도 무음이 쌓이지 않아요).
# 실행: python 앞_무음_붙이기.py [프레임 수, 기본 8 = 약 0.19초]
import pathlib, shutil, sys

here = pathlib.Path(__file__).resolve().parent
src_dir = here / '선희'
orig = src_dir / '원본'
orig.mkdir(exist_ok=True)
frames = int(sys.argv[1]) if len(sys.argv) > 1 else 8

for f in sorted(src_dir.glob('*.mp3')):
    o = orig / f.name
    if not o.exists():
        shutil.copy2(f, o)
    data = o.read_bytes()
    head = data[:4]
    # 24kHz·48kbps·모노 MP3 한 프레임 = 144바이트(약 0.024초). 헤더 뒤를 0으로 채우면 소리 없는 프레임이 돼요.
    assert head[:2] == b'\xff\xf3' and not (head[2] >> 1) & 1, f'{f.name}: 예상과 다른 형식'
    silent = head + bytes(140)
    f.write_bytes(silent * frames + data)
    print(f'{f.name}: 앞에 {frames * 0.024:.2f}초 무음')
