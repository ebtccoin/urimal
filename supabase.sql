-- 우리말 낱말 탐험 순위표 (Supabase SQL Editor에 붙여 넣고 Run)
create table if not exists public.rank (
  id uuid primary key,
  secret text not null,
  nick text not null,
  score int not null default 0 check (score >= 0),
  look jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.rank enable row level security;
-- 표에는 직접 접근할 수 없고, 아래 보기(view)와 함수로만 읽고 써요.
create or replace view public.rank_public as
  select id, nick, score, look, updated_at from public.rank;
grant select on public.rank_public to anon;

create or replace function public.submit_score(p_id uuid, p_secret text, p_nick text, p_score int, p_look jsonb)
returns void language plpgsql security definer set search_path = public as $$
declare r public.rank;
begin
  if p_nick !~ '^[가-힣a-zA-Z0-9 ]{2,8}$' or p_score < 0 or char_length(p_secret) < 16 then
    raise exception 'invalid';
  end if;
  select * into r from public.rank where id = p_id;
  if not found then
    insert into public.rank(id, secret, nick, score, look)
    values (p_id, p_secret, p_nick, least(p_score, 3000), coalesce(p_look, '{}'::jsonb));
  elsif r.secret = p_secret then
    update public.rank
       set nick = p_nick,
           score = greatest(r.score, least(p_score, r.score + 3000)),
           look = coalesce(p_look, '{}'::jsonb),
           updated_at = now()
     where id = p_id;
  end if;
end $$;
revoke all on function public.submit_score(uuid, text, text, int, jsonb) from public;
grant execute on function public.submit_score(uuid, text, text, int, jsonb) to anon;
