create table teams (id uuid primary key default gen_random_uuid(), name text not null check (length(name) between 1 and 30),
  invite uuid not null unique default gen_random_uuid(), owner uuid not null, tz text not null);
create table members (user_id uuid primary key references auth.users on delete cascade, team_id uuid not null references teams on delete cascade,
  nickname text not null check (length(nickname) between 1 and 20), joined_at timestamptz not null default now());
create table checkins (user_id uuid references members on delete cascade, day date, primary key (user_id, day));
-- No policies: tables are reachable only through the functions below.
alter table teams enable row level security;
alter table members enable row level security;
alter table checkins enable row level security;

create function create_team(team_name text, nick text, tz text) returns void language plpgsql security definer set search_path = public as $$
declare t uuid;
begin
  if auth.uid() is null then raise exception 'Sign in is required'; end if;
  perform now() at time zone tz;
  insert into teams(name, owner, tz) values (trim(team_name), auth.uid(), create_team.tz) returning id into t;
  insert into members(user_id, team_id, nickname) values (auth.uid(), t, trim(nick));
end $$;

create function join_team(invite uuid, nick text) returns void language plpgsql security definer set search_path = public as $$
declare t uuid;
begin
  if auth.uid() is null then raise exception 'Sign in is required'; end if;
  select id into t from teams where teams.invite = join_team.invite for update;
  if t is null then raise exception 'This invite link is no longer valid'; end if;
  if exists (select 1 from members where user_id = auth.uid()) then
    raise exception 'You are already in a team. Leave it before joining another.';
  end if;
  if (select count(*) from members where team_id = t) >= 8 then raise exception 'This team is full'; end if;
  insert into members(user_id, team_id, nickname) values (auth.uid(), t, trim(nick));
end $$;

create function get_team() returns json language sql security definer set search_path = public as $$
  select json_build_object('name', t.name, 'invite', t.invite, 'is_owner', t.owner = auth.uid(), 'today', d.today,
    'target', (select ceil(count(*) * 7 * 0.7) from members where team_id = t.id),
    'total', (select count(*) from checkins c join members m using (user_id) where m.team_id = t.id and c.day >= date_trunc('week', d.today)::date),
    'done_today', exists (select 1 from checkins where user_id = auth.uid() and day = d.today),
    'members', (select json_agg(json_build_object('id', user_id, 'nickname', nickname, 'me', user_id = auth.uid()) order by joined_at) from members where team_id = t.id))
  from members me join teams t on t.id = me.team_id,
  lateral (select (now() at time zone t.tz)::date as today) d
  where me.user_id = auth.uid() $$;

create function check_in() returns void language sql security definer set search_path = public as $$
  insert into checkins select m.user_id, (now() at time zone t.tz)::date from members m join teams t on t.id = m.team_id
  where m.user_id = auth.uid() on conflict do nothing $$;

-- Switch teams in one transaction. Lock both team rows in a stable order so
-- an invalid/expired invite never strands the member outside their current team.
create function switch_team(invite uuid, nick text) returns void language plpgsql security definer set search_path = public as $
declare old_team uuid; new_team uuid; heir uuid;
begin
  if auth.uid() is null then raise exception 'Sign in is required'; end if;
  select team_id into old_team from members where user_id = auth.uid();
  if old_team is null then raise exception 'You are not currently in a team'; end if;
  select id into new_team from teams where teams.invite = switch_team.invite;
  if new_team is null then raise exception 'This invite link is no longer valid'; end if;
  if old_team = new_team then return; end if;
  perform 1 from teams where id in (old_team, new_team) order by id for update;
  -- Re-check after obtaining the locks in case the invite was rotated meanwhile.
  if not exists (select 1 from teams where id = new_team and teams.invite = switch_team.invite) then
    raise exception 'This invite link is no longer valid';
  end if;
  if (select count(*) from members where team_id = new_team) >= 8 then raise exception 'This team is full'; end if;
  delete from members where user_id = auth.uid() and team_id = old_team;
  insert into members(user_id, team_id, nickname) values (auth.uid(), new_team, trim(nick));
  select user_id into heir from members where team_id = old_team order by joined_at limit 1;
  if heir is null then delete from teams where id = old_team;
  else update teams set owner = heir where id = old_team and owner = auth.uid(); end if;
end $;

-- Lock the team row before changing membership. This serializes a leave against joins
-- and other leaves for the same team.
create function leave_team() returns void language plpgsql security definer set search_path = public as $$
declare t uuid; heir uuid;
begin
  select team_id into t from members where user_id = auth.uid();
  if t is null then return; end if;
  perform 1 from teams where id = t for update;
  delete from members where user_id = auth.uid();
  select user_id into heir from members where team_id = t order by joined_at limit 1;
  if heir is null then delete from teams where id = t;
  else update teams set owner = heir where id = t and owner = auth.uid(); end if;
end $$;

-- Removing a member also rotates the invite, preventing the removed member's old
-- invite URL from being used to re-enter.
create function remove_member(target uuid) returns void language plpgsql security definer set search_path = public as $$
declare t uuid;
begin
  select team_id into t from members
  where user_id = target and target <> auth.uid()
    and team_id in (select id from teams where owner = auth.uid());
  if t is null then return; end if;
  perform 1 from teams where id = t for update;
  delete from members where user_id = target and team_id = t;
  if found then update teams set invite = gen_random_uuid() where id = t; end if;
end $$;

create function reset_link() returns void language sql security definer set search_path = public as $$
  update teams set invite = gen_random_uuid() where owner = auth.uid() $$;

create function delete_me() returns void language plpgsql security definer set search_path = public as $$
begin
  perform leave_team();
  delete from auth.users where id = auth.uid();
end $$;

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated;
