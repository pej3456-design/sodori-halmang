/**
 * 소도리할망 사용자 설문지 – 시험용 응답 50개 자동 제출
 *
 * ⚠ 진짜 응답이 아니라 '설문이 잘 모이는지, 결과 화면이 어떻게 보이는지' 시험하는 가짜 응답이에요.
 *   진짜 설문을 받기 전에는 구글폼 '응답' 탭 → ⋮ → '응답 모두 삭제'로 꼭 지워 주세요.
 *
 * 쓰는 방법: 구글폼 ⋮ → Apps Script → 이 내용을 붙여 넣고 저장 → 함수 'submitTestResponses' 실행
 *
 * 부모님 50명: 1~2학년 17명, 3~4학년 16명, 5~6학년 17명 (순서는 섞어서 제출)
 * 학년에 따라 답이 조금씩 다르게 나오도록 했어요. (예: 저학년은 짧은 시간·소리로 듣기, 고학년은 퀴즈·조금 긴 시간)
 */

const 응답수 = { '1~2학년': 17, '3~4학년': 16, '5~6학년': 17 };

/** 질문 제목에 들어 있는 낱말로 문항을 찾아요. (문항 순서가 바뀌어도 괜찮게) */
const 문항찾기 = {
  학년: '몇 학년',
  빈도: '얼마나 자주',
  하영: '하영',
  이유: '좋겠다고',
  이야기: '듣고 싶어',
  방식: '배울 때',
  시간: '몇 분',
  기능: '기능',
  걱정: '걱정',
  바람: '바라는 점',
};

function submitTestResponses() {
  const form = FormApp.getActiveForm();
  const 문항 = 문항모으기(form);

  // 1) 50명 분 답을 먼저 모두 만들고, 보기가 폼에 정말 있는지 확인해요. (하나라도 이상하면 아무것도 제출하지 않아요)
  const rand = 난수(20261215);
  const 사람들 = [];
  Object.keys(응답수).forEach(function (학년) {
    for (let i = 0; i < 응답수[학년]; i++) 사람들.push(한사람(학년, rand));
  });
  섞기(사람들, rand);
  사람들.forEach(function (p) { 확인(문항, p); });

  // 2) 제출해요.
  if (!form.isAcceptingResponses()) {
    throw new Error('이 설문이 지금 응답을 받지 않고 있어요. 구글폼 위쪽 \'게시\' 또는 응답 탭에서 \'응답 받기\'를 켜 주세요.');
  }
  사람들.forEach(function (p, n) {
    const r = form.createResponse();
    r.withItemResponse(문항.학년.asMultipleChoiceItem().createResponse(p.학년));
    r.withItemResponse(문항.빈도.asMultipleChoiceItem().createResponse(p.빈도));
    r.withItemResponse(문항.하영.asMultipleChoiceItem().createResponse(p.하영));
    r.withItemResponse(문항.이유.asCheckboxItem().createResponse(p.이유));
    r.withItemResponse(문항.이야기.asMultipleChoiceItem().createResponse(p.이야기));
    r.withItemResponse(문항.방식.asCheckboxItem().createResponse(p.방식));
    r.withItemResponse(문항.시간.asMultipleChoiceItem().createResponse(p.시간));
    r.withItemResponse(문항.기능.asCheckboxItem().createResponse(p.기능));
    r.withItemResponse(문항.걱정.asMultipleChoiceItem().createResponse(p.걱정));
    if (p.바람) r.withItemResponse(문항.바람.asParagraphTextItem().createResponse(p.바람));
    r.submit();
    if ((n + 1) % 10 === 0) Logger.log((n + 1) + '명 제출했어요.');
    Utilities.sleep(200);
  });

  const 학년별 = {};
  사람들.forEach(function (p) { 학년별[p.학년] = (학년별[p.학년] || 0) + 1; });
  Logger.log('끝! 시험용 응답 ' + 사람들.length + '개를 제출했어요. ' + JSON.stringify(학년별));
}

/** 한 사람(부모님 한 명)의 답을 만들어요. */
function 한사람(학년, rand) {
  const 저 = 학년 === '1~2학년', 고 = 학년 === '5~6학년';
  const p = { 학년: 학년 };

  p.빈도 = 고르기(rand, {
    '거의 매일 (할머니·할아버지와 함께 살거나 자주 만나요)': 15,
    '일주일에 한두 번': 25,
    '명절이나 가끔 만날 때만': 35,
    '거의 듣지 않아요': 25,
  });

  // 제주어를 자주 듣고 학년이 높을수록 '하영'을 더 잘 알아요.
  let 맞힐확률 = 저 ? 0.3 : 고 ? 0.6 : 0.45;
  if (p.빈도.indexOf('거의 매일') === 0) 맞힐확률 += 0.3;
  else if (p.빈도 === '일주일에 한두 번') 맞힐확률 += 0.15;
  else if (p.빈도 === '거의 듣지 않아요') 맞힐확률 -= 0.15;
  p.하영 = rand() < 맞힐확률 ? '많이 먹어' : (rand() < 0.35 ? '다른 뜻으로 답했어요' : '모르겠다고 했어요');

  p.이유 = 여러개(rand, {
    '할머니·할아버지와 이야기를 더 많이 나눌 수 있어서': 35,
    '제주 사람으로서 우리 지역 말과 문화를 알았으면 해서': 30,
    '학교 지역 문화 수업에 도움이 돼서': 15,
    '사라져 가는 제주어를 지키고 싶어서': 20,
    '기타': 3,
  });

  p.이야기 = 고르기(rand, 저 ? {
    '거인이 섬을 만드는 이야기 (설문대할망)': 30, '바다와 바람 이야기 (영등할망)': 20,
    '용감한 아이의 모험 이야기 (자청비)': 12, '동물이 나오는 이야기 (백록담 흰 사슴)': 35, '기타': 3,
  } : 고 ? {
    '거인이 섬을 만드는 이야기 (설문대할망)': 25, '바다와 바람 이야기 (영등할망)': 20,
    '용감한 아이의 모험 이야기 (자청비)': 35, '동물이 나오는 이야기 (백록담 흰 사슴)': 15, '기타': 5,
  } : {
    '거인이 섬을 만드는 이야기 (설문대할망)': 30, '바다와 바람 이야기 (영등할망)': 20,
    '용감한 아이의 모험 이야기 (자청비)': 25, '동물이 나오는 이야기 (백록담 흰 사슴)': 22, '기타': 3,
  });

  p.방식 = 여러개(rand, 저 ? {
    '소리로 듣기 (누가 읽어 주기)': 35, '그림이나 영상 보기': 35, '퀴즈나 게임으로 맞히기': 20, '글로 직접 읽기': 3, '직접 말해 보기': 7,
  } : 고 ? {
    '소리로 듣기 (누가 읽어 주기)': 15, '그림이나 영상 보기': 25, '퀴즈나 게임으로 맞히기': 35, '글로 직접 읽기': 15, '직접 말해 보기': 10,
  } : {
    '소리로 듣기 (누가 읽어 주기)': 25, '그림이나 영상 보기': 30, '퀴즈나 게임으로 맞히기': 30, '글로 직접 읽기': 7, '직접 말해 보기': 8,
  });

  p.시간 = 고르기(rand, 저 ? { '5분 이하': 45, '10분 정도': 40, '15분 정도': 12, '20분 이상도 괜찮아요': 3 }
    : 고 ? { '5분 이하': 15, '10분 정도': 45, '15분 정도': 30, '20분 이상도 괜찮아요': 10 }
    : { '5분 이하': 25, '10분 정도': 50, '15분 정도': 20, '20분 이상도 괜찮아요': 5 });

  p.기능 = 여러개(rand, {
    '아이가 아는 만큼 제주어를 조금씩 늘려 주기': 30,
    '진짜 제주 어르신 목소리로 들려주기': 20,
    '장면마다 그림책처럼 그림 보여 주기': 저 ? 30 : 18,
    '아이가 배운 단어를 모아 보는 단어장': 고 ? 25 : 12,
    '아이가 들은 이야기와 배운 단어를 부모님께 알려 주기': 15,
  });

  p.걱정 = 고르기(rand, {
    '틀린 제주어를 알려 줄까 봐': 30, '아이에게 맞지 않는 내용이 나올까 봐': 20, '화면을 너무 오래 볼까 봐': 25,
    '아이 정보가 밖으로 나갈까 봐': 15, '특별히 걱정되지 않아요': 8, '기타': 2,
  });

  // 자유 의견은 10명 중 4명 정도만 적어요.
  if (rand() < 0.4) {
    const 공통 = [
      '할머니 댁에 갈 때마다 아이가 제주어를 못 알아들어서 아쉬웠어요. 기대됩니다.',
      '제주어 발음을 실제 어르신 목소리로 들을 수 있으면 좋겠어요.',
      '화면 보는 시간이 길어지지 않게 하루 한 편 정도로 정해 주면 좋겠어요.',
      '아이가 배운 단어를 집에서 같이 써 볼 수 있게 알려 주시면 좋겠어요.',
      '제주어가 정확한지 꼭 확인해 주세요.',
      '학교 수업 시간에도 쓸 수 있으면 좋겠어요.',
    ];
    const 저학년 = [
      '아직 글을 잘 못 읽어서 소리로 들려주는 기능이 꼭 있었으면 해요.',
      '그림이 많으면 아이가 더 좋아할 것 같아요.',
      '이야기가 너무 길지 않았으면 좋겠어요.',
    ];
    const 고학년 = [
      '퀴즈 점수를 모으거나 친구와 겨룰 수 있으면 더 열심히 할 것 같아요.',
      '조금 더 긴 이야기나 다른 제주 신화도 들려주면 좋겠어요.',
      '배운 단어를 다시 확인하는 복습 기능이 있으면 좋겠어요.',
    ];
    const 모음 = 공통.concat(저 ? 저학년 : 고 ? 고학년 : 저학년.concat(고학년));
    p.바람 = 모음[Math.floor(rand() * 모음.length)];
  }
  return p;
}

/** 폼에서 문항을 찾아요. 못 찾으면 어떤 문항인지 알려 줘요. */
function 문항모으기(form) {
  const items = form.getItems();
  const 결과 = {};
  Object.keys(문항찾기).forEach(function (키) {
    const 찾은것 = items.filter(function (it) { return it.getTitle().indexOf(문항찾기[키]) >= 0; });
    if (찾은것.length !== 1) {
      throw new Error("제목에 '" + 문항찾기[키] + "'가 들어간 문항을 " + (찾은것.length ? '여러 개' : '찾지 못') + "했어요. 문항 제목을 확인해 주세요.");
    }
    결과[키] = 찾은것[0];
  });
  return 결과;
}

/** 만든 답의 보기가 폼에 정말 있는지 확인해요. */
function 확인(문항, p) {
  ['학년', '빈도', '하영', '이야기', '시간', '걱정'].forEach(function (키) {
    const 보기 = 문항[키].asMultipleChoiceItem().getChoices().map(function (c) { return c.getValue(); });
    if (보기.indexOf(p[키]) < 0) throw new Error("'" + 문항[키].getTitle() + "' 문항에 '" + p[키] + "' 보기가 없어요.");
  });
  ['이유', '방식', '기능'].forEach(function (키) {
    const 보기 = 문항[키].asCheckboxItem().getChoices().map(function (c) { return c.getValue(); });
    p[키].forEach(function (v) {
      if (보기.indexOf(v) < 0) throw new Error("'" + 문항[키].getTitle() + "' 문항에 '" + v + "' 보기가 없어요.");
    });
  });
}

/** 비중(숫자)에 따라 보기 하나를 골라요. */
function 고르기(rand, 비중) {
  const 키들 = Object.keys(비중);
  let 합 = 0; 키들.forEach(function (k) { 합 += 비중[k]; });
  let x = rand() * 합;
  for (let i = 0; i < 키들.length; i++) { x -= 비중[키들[i]]; if (x < 0) return 키들[i]; }
  return 키들[키들.length - 1];
}

/** 체크박스: 10명 중 7명은 2개, 3명은 1개를 골라요. (같은 걸 두 번 고르지 않아요) */
function 여러개(rand, 비중) {
  const 개수 = rand() < 0.7 ? 2 : 1;
  const 남은 = Object.assign({}, 비중);
  const 고른것 = [];
  for (let i = 0; i < 개수; i++) {
    const v = 고르기(rand, 남은);
    고른것.push(v);
    delete 남은[v];
  }
  // 폼에 나온 순서대로 정리
  const 순서 = Object.keys(비중);
  return 고른것.sort(function (a, b) { return 순서.indexOf(a) - 순서.indexOf(b); });
}

function 섞기(arr, rand) {
  for (let i = arr.length - 1; i > 0; i--) {
    const j = Math.floor(rand() * (i + 1));
    const t = arr[i]; arr[i] = arr[j]; arr[j] = t;
  }
}

/** 늘 같은 결과가 나오는 난수 (다시 실행해도 같은 50명이 만들어져요) */
function 난수(seed) {
  let a = seed >>> 0;
  return function () {
    a = (a + 0x6D2B79F5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
