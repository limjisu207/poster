-- ─────────────────────────────────────────────
-- 오름 감귤연구소 앱 「연구 노트」 · Supabase 표와 접근 규칙
--
-- 쓰는 법: Supabase 대시보드 > SQL Editor 에 이 파일 내용을 붙여 넣고 Run.
--          여러 번 실행해도 같은 결과가 나오게 만들었어요.
--
-- 구조
--   auth.users       Supabase가 관리하는 로그인 정보. 비밀번호는 bcrypt 해시로만 저장(되돌릴 수 없음)
--                    아이디 jisu207 → 가짜 메일 jisu207@users.oreum-lab.app 로 바꿔 씀 (메일은 보내지 않음)
--   public.profiles  아이디. 가입하면 DB가 자동으로 만듦. 본인 것만 읽기
--   public.records   내 기록(탐방·걸음·주문). 본인 것만 읽기·쓰기·지우기, 고치기는 안 됨
--
-- 관리자 메뉴와 관리자 데이터는 앱에 없어서 만들지 않았어요.
-- 관리자용 키(service_role)는 앱 어디에도 넣지 않습니다.
-- ─────────────────────────────────────────────

-- 1) 예약 아이디: 관리자·연구소로 오해할 수 있는 이름 (앱 화면과 같은 규칙)
create or replace function public.is_reserved_username(u text)
returns boolean
language sql immutable
set search_path = ''
as $$
  select exists (
           select 1
           from unnest(array['admin','administrator','root','manager','master','operator','sysop','staff','support',
                             'moderator','system','superuser','owner','official','oreum','citrus','citruslab']) as w
           where position(w in regexp_replace(u, '[_0-9]', '', 'g')) > 0
         )
      or regexp_replace(u, '[_0-9]', '', 'g') = 'lab';
$$;

-- 2) 아이디 표
create table if not exists public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  username   text not null unique
             check (username ~ '^[a-z0-9_]{4,20}$' and not public.is_reserved_username(username)),
  created_at timestamptz not null default now()
);

-- 가입하면 아이디 줄을 자동으로 만듦. 앱 형식(…@users.oreum-lab.app)이 아닌 가입은 거절
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  dom constant text := '@users.oreum-lab.app';
  u text;
begin
  if new.email is null or right(lower(new.email), length(dom)) <> dom then
    raise exception 'signup_not_allowed';
  end if;
  u := left(lower(new.email), length(new.email) - length(dom));
  insert into public.profiles (id, username) values (new.id, u);   -- 형식·예약 아이디·중복은 표의 규칙이 막음
  return new;
end;
$$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 3) 기록 표
create table if not exists public.records (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type       text not null check (type in ('visit', 'steps', 'order')),
  data       jsonb not null,
  created_at timestamptz not null default now()
);
create index if not exists records_user_created on public.records (user_id, created_at desc);

-- 저장 전에 거르기: 주인은 항상 로그인한 사람, 정해진 항목만 정해진 길이로 남김
-- (받는 사람 이름·선물 메시지·위치 같은 다른 항목은 여기서 버려짐)
create or replace function public.clean_record()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  d     jsonb := coalesce(new.data, '{}'::jsonb);
  items jsonb := '[]'::jsonb;
  it    jsonb;
begin
  new.user_id    := auth.uid();
  new.created_at := now();
  if new.user_id is null then
    raise exception 'not_logged_in';
  end if;
  if (select count(*) from public.records r where r.user_id = new.user_id) >= 2000 then
    raise exception 'too_many';
  end if;

  if new.type = 'visit' then
    if coalesce(d->>'no', '') !~ '^[0-9]{1,3}$' then raise exception 'bad_data'; end if;
    new.data := jsonb_build_object(
      'no',   d->>'no',
      'date', case when coalesce(d->>'date', '') ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then d->>'date'
                   else to_char(now() at time zone 'Asia/Seoul', 'YYYY-MM-DD') end,
      'memo', left(btrim(regexp_replace(coalesce(d->>'memo', ''), '[[:cntrl:]]', '', 'g')), 40));

  elsif new.type = 'steps' then
    if jsonb_typeof(d->'steps') is distinct from 'number' or jsonb_typeof(d->'stamps') is distinct from 'number'
       or (d->>'steps')::numeric not between 0 and 1500000 or (d->>'stamps')::numeric not between 0 and 50 then
      raise exception 'bad_data';
    end if;
    new.data := jsonb_build_object(
      'steps',  (d->>'steps')::numeric::int,
      'stamps', (d->>'stamps')::numeric::int,
      'badge',  left(coalesce(d->>'badge', ''), 30));

  elsif new.type = 'order' then
    if jsonb_typeof(d->'items') = 'array' then
      for it in select value from jsonb_array_elements(d->'items') limit 10 loop
        if jsonb_typeof(it) = 'object' and jsonb_typeof(it->'qty') = 'number'
           and (it->>'qty')::numeric between 1 and 99 and coalesce(btrim(it->>'name'), '') <> '' then
          items := items || jsonb_build_array(jsonb_build_object(
                     'name', left(btrim(it->>'name'), 40), 'qty', (it->>'qty')::numeric::int));
        end if;
      end loop;
    end if;
    if jsonb_array_length(items) = 0 or jsonb_typeof(d->'total') is distinct from 'number'
       or (d->>'total')::numeric not between 0 and 10000000 then
      raise exception 'bad_data';
    end if;
    new.data := jsonb_build_object(
      'orderId', left(coalesce(d->>'orderId', ''), 12),
      'items',   items,
      'total',   (d->>'total')::numeric::int);
  end if;
  return new;
end;
$$;
revoke execute on function public.clean_record() from public, anon, authenticated;

drop trigger if exists records_clean on public.records;
create trigger records_clean
  before insert on public.records
  for each row execute function public.clean_record();

-- 4) 접근 규칙 (RLS): 줄마다 주인을 확인. 규칙에 없는 일은 모두 막힘
alter table public.profiles enable row level security;
alter table public.records  enable row level security;

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated using ((select auth.uid()) = id);

drop policy if exists records_select_own on public.records;
create policy records_select_own on public.records
  for select to authenticated using ((select auth.uid()) = user_id);

drop policy if exists records_insert_own on public.records;
create policy records_insert_own on public.records
  for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists records_delete_own on public.records;
create policy records_delete_own on public.records
  for delete to authenticated using ((select auth.uid()) = user_id);

-- 권한도 한 번 더 좁힘: 로그인 안 한 요청(anon)은 아무것도 못 함, 기록 고치기(update)는 아무도 못 함
revoke all on public.profiles, public.records from anon;
revoke all on public.profiles, public.records from authenticated;
grant select                 on public.profiles to authenticated;
grant select, insert, delete on public.records  to authenticated;
