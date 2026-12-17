// ─────────────────────────────────────────────────────────────
// 소도리할망 AI 연결 설정 견본 (config.example.js)
//
// 이 파일은 GitHub에 올라가는 빈 견본이에요. 쓰려면 복사해서 config.js로 이름을 바꾸세요.
// config.js는 .gitignore에 있어서 GitHub에 올라가지 않아요. 키·서버 주소는 config.js에만 적으세요.
// config.js가 없으면 시제품은 저절로 "연결 안 함"으로 동작해요.
//
//
// mode (연결 방법)
//   'off'    : 연결 안 함. AI를 부르지 않고, 준비해 둔 고정 문구와 기본 화면을 보여 줘요. (지금 상태)
//   'claude' : claude.ai 안에서 열었을 때 Claude를 불러요. (claude.ai 밖에서는 저절로 'off'처럼 동작해요)
//   'server' : 내 서버(server.url)로 요청을 보내요. API 키는 절대 이 파일에 적지 말고 서버에만 두세요.
// ─────────────────────────────────────────────────────────────
window.HALMANG_AI_CONFIG = {
  mode: 'off',

  // 'server'일 때만 써요. 서버는 { system, prompt, task } 를 받아 { text } 를 돌려주면 돼요.
  server: {
    url: ''
  },

  // AI에게 매번 똑같이 보내는 고정 지시(시스템 프롬프트) 파일
  systemPromptFile: 'prompts/system-prompt.md',

  // AI가 맡는 자리마다 켜고 끌 수 있어요. false면 그 자리는 늘 고정 문구를 써요.
  tasks: {
    explain: true,   // 🙋 "할망, 이게 무슨 말이야?" 단추 → 장면에 맞춘 풀이
    quiz: true,      // 할망 퀴즈 → 장면으로 만든 문제·보기·해설
    answer: true,    // 글로 할망한테 물어보기 → 두 문장 답
    story: true      // 이야기 고르고 할망 말투로 다시 쓰기 ('claude'에서만, 도구를 써요)
  },

  // 이 시간 안에 답이 없으면 고정 문구로 바꿔요. (밀리초, 1000 = 1초)
  timeoutMs: {
    explain: 5000,
    quiz: 8000,
    answer: 8000,
    story: 25000
  },

  // 'claude'에서 쓸 모델 크기: 'quick'(빠름) 또는 'default'(꼼꼼함)
  modelTier: {
    explain: 'quick',
    quiz: 'quick',
    answer: 'quick',
    story: 'default'
  }
};
