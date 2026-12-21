# 슬라이드_원본.html에 그림(그림/xxx.jpg)과 음성(발표\음성\선희\*.mp3)을 넣어서
# 다른 파일 없이도 열리는 발표\소도리할망_발표.html 하나로 만들어요.
# 실행: python -I 합치기.py
import base64, json, pathlib, re

here = pathlib.Path(__file__).resolve().parent
voice = here.parent / '음성'
src = (here / '슬라이드_원본.html').read_text(encoding='utf-8')

def b64(path):
    return base64.b64encode(path.read_bytes()).decode()

# 그림
out, n_img = re.subn(r'src="(그림/[^"]+\.jpg)"', lambda m: f'src="data:image/jpeg;base64,{b64(here / m.group(1))}"', src)

# 음성: 대본.tsv 순서대로, 장(슬라이드)마다 1, 2, 3… 번째 문장
items, steps = [], {}
for line in (voice / '대본.tsv').read_text(encoding='utf-8').splitlines():
    if not line.strip():
        continue
    cols = line.split('\t')
    rid, part, text = cols[:3]
    text = cols[3] if len(cols) > 3 and cols[3].strip() else text  # 자막 칸이 있으면 자막은 그 문장으로
    slide = int(rid.split('-')[0])
    steps[slide] = steps.get(slide, 0) + 1
    mp3 = next((voice / '선희').glob(f'*_{rid}.mp3'))
    items.append('{' + f'id:{json.dumps(rid)},slide:{slide},step:{steps[slide]},text:{json.dumps(text, ensure_ascii=False)},'
                 f'src:"data:audio/mpeg;base64,{b64(mp3)}"' + '}')
assert '/*NARR*/' in out
out = out.replace('/*NARR*/', ','.join(items))

dest = here.parent / '소도리할망_발표.html'
dest.write_text(out, encoding='utf-8')
print(f'그림 {n_img}개, 음성 {len(items)}개를 넣었어요 -> {dest.name} ({dest.stat().st_size // 1024} KB)')
