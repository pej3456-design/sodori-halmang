-- ─────────────────────────────────────────────────────────────
-- 소도리할망 Supabase 데이터베이스 (2026-12-18)
--
-- 가입·로그인은 Supabase Auth가 맡아요. 비밀번호는 auth.users 안에 bcrypt 해시로만 저장돼요.
-- 여기서는 우리 표 3개와 접근 규칙(RLS)을 만들어요.
--   profiles       : 아이디 (한 사람에 한 줄)
--   learning_state : 지금 상태 — 제주어 비율, 들은 이야기, 배운 단어, 이어 듣기 (한 사람에 한 줄)
--   records        : 지난 기록 — 들은 이야기(story), 퀴즈 결과(quiz) (기록마다 한 줄)
--
-- 접근 규칙: 로그인한 사람(authenticated)만, 자기 줄(user_id = auth.uid())만 읽고 쓸 수 있어요.
-- 로그인하지 않은 사람(anon)은 아무것도 못 해요. 화면에는 공개 키만 쓰고, 비밀 키는 쓰지 않아요.
-- Supabase 대시보드 → SQL Editor에서 한 번 실행해요.
-- ─────────────────────────────────────────────────────────────

-- ① 아이디
create table public.profiles (
  user_id    uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  login_id   text not null unique check (login_id ~ '^[a-z0-9]{4,20}$'),
  created_at timestamptz not null default now()
);

-- ② 지금 상태
create table public.learning_state (
  user_id    uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  level      int  not null default 20 check (level in (20, 40, 60, 80)),
  heard      text[] not null default '{}',
  learned    text[] not null default '{}',
  review     text[] not null default '{}',
  wrong      jsonb not null default '{}'::jsonb check (jsonb_typeof(wrong) = 'object'),
  resume     jsonb check (resume is null or jsonb_typeof(resume) = 'object'),
  updated_at timestamptz not null default now()
);

-- ③ 지난 기록
create table public.records (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind         text not null check (kind in ('story', 'quiz')),
  created_at   timestamptz not null default now(),
  tale_id      text not null check (char_length(tale_id) <= 40),
  title        text not null check (char_length(title) <= 60),
  -- 이야기 기록(story)
  level        int  check (level in (20, 40, 60, 80)),
  jeju         text[],
  heard_scenes int  check (heard_scenes between 0 and 20),
  total_scenes int  check (total_scenes between 0 and 20),
  done         boolean,
  next         text check (char_length(next) <= 60),
  -- 퀴즈 기록(quiz)
  total        int  check (total between 0 and 20),
  correct      int  check (correct between 0 and 20),
  items        jsonb check (items is null or jsonb_typeof(items) = 'array'),
  level_before int  check (level_before in (20, 40, 60, 80)),
  level_after  int  check (level_after in (20, 40, 60, 80))
);
create index records_user_created on public.records (user_id, created_at desc);

-- 접근 규칙(RLS) 켜기
alter table public.profiles       enable row level security;
alter table public.learning_state enable row level security;
alter table public.records        enable row level security;

-- profiles: 내 줄만 읽고 만들기
create policy "내 아이디 읽기"   on public.profiles for select to authenticated using ((select auth.uid()) = user_id);
create policy "내 아이디 만들기" on public.profiles for insert to authenticated with check ((select auth.uid()) = user_id);

-- learning_state: 내 줄만 읽고 만들고 고치기
create policy "내 상태 읽기"   on public.learning_state for select to authenticated using ((select auth.uid()) = user_id);
create policy "내 상태 만들기" on public.learning_state for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "내 상태 고치기" on public.learning_state for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- records: 내 기록만 읽고 만들고 지우기 (고치기는 없음)
create policy "내 기록 읽기"   on public.records for select to authenticated using ((select auth.uid()) = user_id);
create policy "내 기록 만들기" on public.records for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "내 기록 지우기" on public.records for delete to authenticated using ((select auth.uid()) = user_id);

-- 화면(Data API)에서 쓸 수 있는 일만 열어 주기. 로그인하지 않은 사람(anon)은 막기.
revoke all on public.profiles, public.learning_state, public.records from anon, authenticated;
grant select, insert         on public.profiles       to authenticated;
grant select, insert, update on public.learning_state to authenticated;
grant select, insert, delete on public.records        to authenticated;
