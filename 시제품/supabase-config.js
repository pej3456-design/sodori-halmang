// 소도리할망 — Supabase 연결 정보 (공개용)
// 여기에는 프로젝트 주소와 "공개용 키(publishable key)"만 있어요. 이 키는 화면에 보여도 괜찮은 키예요.
// 데이터는 Supabase의 접근 규칙(RLS)이 지켜 줘요: 로그인한 사람은 자기 기록만 읽고 쓸 수 있어요.
// 비밀 키(secret / service_role)는 절대 여기에 넣지 마세요.
window.HALMANG_SUPABASE = {
  url: 'https://wggpgatqxunsndzeupsa.supabase.co',
  publishableKey: 'sb_publishable_-DP1AWBSvvgdpu3A-qGgow_AW7lS0R-',
  // Supabase 로그인은 이메일 모양만 받아서, 아이디 뒤에 이 꼬리를 붙여 넘겨요.
  // '.invalid'는 실제로 있을 수 없는 주소라 메일이 가지 않아요.
  idSuffix: '@sodori-halmang.invalid'
};
