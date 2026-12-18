-- ─────────────────────────────────────────────
-- 오름 감귤연구소 앱 「연구 노트」 · 관리자 기능 (schema.sql 다음에 실행)
--
-- 쓰는 법: Supabase 대시보드 > SQL Editor 에 붙여 넣고 Run. 여러 번 실행해도 됩니다.
--
-- 관리자 정하기 (대시보드 SQL Editor에서만. 앱·가입 화면에서는 바꿀 수 없음)
--   update public.profiles set is_admin = true  where username = '내아이디';
--   update public.profiles set is_admin = false where username = '내아이디';   -- 관리자 해제
--
-- 관리자가 하는 일
--   ① 현황 보기     admin_stats() : 숫자만. 개인 기록 내용은 관리자도 못 봄
--   ② 오름 정보 확인 oreum_checks  : '확인 필요' 정보의 확인된 값. 누구나 읽고, 관리자만 쓰기
--   ③ 공지          notices       : 켜진 공지는 누구나 읽고, 관리자만 쓰기·켜고 끄기·지우기
-- 관리자용 키(service_role)는 쓰지 않습니다. 관리자도 공개용 키로 로그인하고, DB가 is_admin으로 권한을 나눕니다.
-- ─────────────────────────────────────────────

-- 1) 관리자 표시
alter table public.profiles add column if not exists is_admin boolean not null default false;

create or replace function public.is_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select coalesce((select p.is_admin from public.profiles p where p.id = auth.uid()), false);
$$;
revoke execute on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;   -- 로그인 안 한 사람에게는 늘 false (공지 읽기 규칙에서 씀)

-- 2) 현황 (관리자만, 숫자만)
create or replace function public.admin_stats()
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'not_admin';
  end if;
  return jsonb_build_object(
    'users',      (select count(*) from public.profiles),
    'admins',     (select count(*) from public.profiles where is_admin),
    'signups7d',  (select count(*) from public.profiles where created_at > now() - interval '7 days'),
    'visit',      (select count(*) from public.records where type = 'visit'),
    'steps',      (select count(*) from public.records where type = 'steps'),
    'order',      (select count(*) from public.records where type = 'order'),
    'records7d',  (select count(*) from public.records where created_at > now() - interval '7 days'));
end;
$$;
revoke execute on function public.admin_stats() from public, anon;
grant execute on function public.admin_stats() to authenticated;

-- 3) 오름 정보 확인
create or replace function public.valid_oreum_check(f text, v jsonb)
returns boolean
language sql immutable
set search_path = ''
as $$
  select case f
    when 'rainOk'     then jsonb_typeof(v) = 'boolean'
    when 'climbMin'   then jsonb_typeof(v) = 'number' and (v #>> '{}')::numeric between 1 and 600
                           and (v #>> '{}')::numeric = trunc((v #>> '{}')::numeric)
    when 'difficulty' then jsonb_typeof(v) = 'string' and (v #>> '{}') in ('쉬움', '보통', '어려움')
    when 'region'     then jsonb_typeof(v) = 'string' and (v #>> '{}') in ('동', '서', '남', '북', '중산간')
    when 'check'      then jsonb_typeof(v) = 'string' and char_length(v #>> '{}') <= 200
    when 'intro'      then jsonb_typeof(v) = 'string' and char_length(btrim(v #>> '{}')) between 1 and 200
    when 'area'       then jsonb_typeof(v) = 'string' and char_length(btrim(v #>> '{}')) between 1 and 60
    else false end;
$$;

create table if not exists public.oreum_checks (
  oreum_no     text not null check (oreum_no ~ '^[0-9]{1,3}$'),
  field        text not null check (field in ('rainOk', 'climbMin', 'difficulty', 'check', 'intro', 'region', 'area')),
  value        jsonb not null,
  confirmed_by uuid references auth.users (id) on delete set null,
  confirmed_at timestamptz not null default now(),
  primary key (oreum_no, field),
  check (public.valid_oreum_check(field, value))
);

-- 누가 언제 확인했는지는 DB가 직접 적음
create or replace function public.stamp_admin_row()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_table_name = 'oreum_checks' then
    new.confirmed_by := auth.uid();
    new.confirmed_at := now();
  elsif tg_op = 'INSERT' then
    new.created_by := auth.uid();
    new.created_at := now();
  else
    new.created_by := old.created_by;
    new.created_at := old.created_at;
  end if;
  return new;
end;
$$;
revoke execute on function public.stamp_admin_row() from public, anon, authenticated;

drop trigger if exists oreum_checks_stamp on public.oreum_checks;
create trigger oreum_checks_stamp
  before insert or update on public.oreum_checks
  for each row execute function public.stamp_admin_row();

-- 4) 공지
create table if not exists public.notices (
  id         uuid primary key default gen_random_uuid(),
  title      text not null check (char_length(btrim(title)) between 1 and 40),
  body       text not null default '' check (char_length(body) <= 200),
  active     boolean not null default true,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);

drop trigger if exists notices_stamp on public.notices;
create trigger notices_stamp
  before insert or update on public.notices
  for each row execute function public.stamp_admin_row();

-- 5) 접근 규칙
alter table public.oreum_checks enable row level security;
alter table public.notices      enable row level security;

drop policy if exists oreum_checks_read on public.oreum_checks;
create policy oreum_checks_read on public.oreum_checks
  for select to anon, authenticated using (true);
drop policy if exists oreum_checks_admin_insert on public.oreum_checks;
create policy oreum_checks_admin_insert on public.oreum_checks
  for insert to authenticated with check ((select public.is_admin()));
drop policy if exists oreum_checks_admin_update on public.oreum_checks;
create policy oreum_checks_admin_update on public.oreum_checks
  for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
drop policy if exists oreum_checks_admin_delete on public.oreum_checks;
create policy oreum_checks_admin_delete on public.oreum_checks
  for delete to authenticated using ((select public.is_admin()));

drop policy if exists notices_read on public.notices;
create policy notices_read on public.notices
  for select to anon, authenticated using (active or (select public.is_admin()));
drop policy if exists notices_admin_insert on public.notices;
create policy notices_admin_insert on public.notices
  for insert to authenticated with check ((select public.is_admin()));
drop policy if exists notices_admin_update on public.notices;
create policy notices_admin_update on public.notices
  for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
drop policy if exists notices_admin_delete on public.notices;
create policy notices_admin_delete on public.notices
  for delete to authenticated using ((select public.is_admin()));

-- 권한: 읽기는 누구나, 쓰기는 로그인한 사람에게만 열고 위 규칙이 관리자만 통과시킴.
-- 쓸 수 있는 칸도 정해 둠(누가·언제는 DB가 적음). profiles.is_admin은 아무도 못 바꿈(대시보드 SQL만)
revoke all on public.oreum_checks, public.notices from anon, authenticated;
grant select on public.oreum_checks, public.notices to anon, authenticated;
grant insert (oreum_no, field, value), update (oreum_no, field, value), delete on public.oreum_checks to authenticated;
grant insert (title, body, active), update (title, body, active), delete on public.notices to authenticated;
