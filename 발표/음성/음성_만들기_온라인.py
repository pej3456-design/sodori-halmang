# 대본.tsv의 문장마다 마이크로소프트 온라인 목소리(선희, 인준)로 MP3를 만들고 길이(초)를 재요.
# 문장 글자가 마이크로소프트 음성 서버로 보내져요. (edge-tts 필요: pip install edge-tts)
# 실행: python 음성_만들기_온라인.py
import asyncio, csv, pathlib
import edge_tts

here = pathlib.Path(__file__).resolve().parent
VOICES = {'선희': 'ko-KR-SunHiNeural', '인준': 'ko-KR-InJoonNeural'}
BYTES_PER_SEC = 48000 / 8  # 기본 형식: 24kHz, 48kbps, 모노 MP3

rows = [l.split('\t')[:3] for l in (here / '대본.tsv').read_text(encoding='utf-8').splitlines() if l.strip()]

async def main():
    table = []
    for name, voice in VOICES.items():
        d = here / name
        d.mkdir(exist_ok=True)
        for n, (rid, part, text) in enumerate(rows, 1):
            f = d / f'{n:02d}_{rid}.mp3'
            await edge_tts.Communicate(text, voice).save(str(f))
            sec = round(f.stat().st_size / BYTES_PER_SEC, 1)
            table.append([name, rid, part, sec, f.name, text])
            print(name, rid, sec, flush=True)
    with open(here / '길이_온라인.csv', 'w', encoding='utf-8-sig', newline='') as fh:
        w = csv.writer(fh); w.writerow(['목소리', '번호', '부분', '초', '파일', '문장']); w.writerows(table)
    for name in VOICES:
        print(name, '합계', round(sum(r[3] for r in table if r[0] == name), 1))

asyncio.run(main())
