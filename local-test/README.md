# 내 컴퓨터에서 AI 할망 시험하기

진짜 AI 대신 **Claude Code의 하위 에이전트**가 AI 역할을 맡아 답해 주는 시험 장치예요.

```
 아이가 🙋 / 글로 묻기 / 퀴즈
          │
          ▼
 시제품 화면 (http://127.0.0.1:8780/)   ← 로딩 표시(점 세 개 + 기다린 초)
          │  ai.js가 POST /ai  {task, system, prompt}
          ▼
 server.ps1 ── 요청을 파일로 ──▶ queue/requests/<번호>.json
          ▲                              │
          │                              ▼  wait-request.sh로 꺼내 감
          │                     하위 에이전트 (AI 역할)
          │                       · prompts/system-prompt.md를 지시로 받음
          │                       · 재료(사전 52개·이야기·배경 지식) 안에서만 답
          │                              │
          └── 답을 화면에 돌려줌 ◀── queue/answers/<번호>.json
          │
          ▼
 ai.js가 답을 확인 → 통과하면 화면에, 아니면 고정 문구
```

## 켜기
1. 서버 켜기: 아래 명령을 실행해요. 새 창에 요청이 들어오고 나가는 기록이 보여요.
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File ".\local-test\server.ps1"
   ```
2. Claude Code에게 "AI 역할 하위 에이전트를 띄워 줘"라고 부탁해요.
3. 브라우저에서 http://127.0.0.1:8780/ 을 열어요.

## 알아 둘 것
- 이 주소에서만 AI 설정이 '테스트 서버로 보내기'가 돼요. `시제품/config.js`와 GitHub 웹 시제품은 그대로 '연결 안 함'이에요.
- 하위 에이전트가 답을 쓰는 데 10~40초쯤 걸려요. 170초 안에 답이 없으면 고정 문구로 대신해요. 그래서 하위 에이전트는 wait-request.sh를 150초 이하로 불러야 해요.
- 할망 목소리(기기 읽기)는 Claude 앱 안의 브라우저 창에서는 나지 않아요. 크롬이나 엣지에서 여세요.
- 이야기 고르기(④)는 Claude 안에서만 되는 자리라서, 여기서는 정해 둔 이야기로 나와요.
- 주고받은 요청과 답은 `queue/done/`에 남아요. 이 폴더는 GitHub에 올라가지 않아요.

## 끄기
브라우저에서 http://127.0.0.1:8780/__stop 을 열면 서버가 꺼지고, 하위 에이전트도 알아서 멈춰요.
