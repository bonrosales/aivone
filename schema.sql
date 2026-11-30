-- Run once in Supabase: SQL Editor > New query > paste > Run
create extension if not exists pgcrypto;

create table profiles(id uuid primary key references auth.users on delete cascade, name text, avatar text,
  role text not null default 'user' check (role in ('user','admin')), created_at timestamptz default now());
create table settings(key text primary key, value jsonb not null default '{}');
create table sections(id uuid primary key default gen_random_uuid(), slug text unique not null, title text default '', subtitle text default '',
  type text not null default 'cards', position int default 0, visible boolean default true, content jsonb default '{}');
create table items(id uuid primary key default gen_random_uuid(), section_id uuid references sections on delete cascade,
  icon text, title text, body text, image_url text, link text, category text, position int default 0, created_at timestamptz default now());
create table posts(id uuid primary key default gen_random_uuid(), title text, body text, image_url text, published boolean default true, created_at timestamptz default now());
create table likes(post_id uuid references posts on delete cascade, user_id uuid references auth.users on delete cascade, primary key(post_id,user_id));
create table comments(id uuid primary key default gen_random_uuid(), post_id uuid references posts on delete cascade,
  user_id uuid references auth.users on delete cascade, author_name text, body text not null check (char_length(body)<=500), created_at timestamptz default now());
create table messages(id uuid primary key default gen_random_uuid(), name text, email text, subject text, message text, created_at timestamptz default now());

create function is_admin() returns boolean language sql security definer set search_path=public stable
as $$ select exists(select 1 from profiles where id=auth.uid() and role='admin') $$;

create function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into profiles(id,name,avatar) values(new.id,
  coalesce(new.raw_user_meta_data->>'full_name',new.raw_user_meta_data->>'name',split_part(new.email,'@',1)),
  new.raw_user_meta_data->>'avatar_url'); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

alter table profiles enable row level security; alter table settings enable row level security; alter table sections enable row level security;
alter table items enable row level security; alter table posts enable row level security; alter table likes enable row level security;
alter table comments enable row level security; alter table messages enable row level security;

create policy "profiles read" on profiles for select using (true);
create policy "settings read" on settings for select using (true);
create policy "settings admin" on settings for all using (is_admin()) with check (is_admin());
create policy "sections read" on sections for select using (visible or is_admin());
create policy "sections admin" on sections for all using (is_admin()) with check (is_admin());
create policy "items read" on items for select using (true);
create policy "items admin" on items for all using (is_admin()) with check (is_admin());
create policy "posts read" on posts for select using (published or is_admin());
create policy "posts admin" on posts for all using (is_admin()) with check (is_admin());
create policy "likes read" on likes for select using (true);
create policy "likes add" on likes for insert with check (auth.uid()=user_id);
create policy "likes remove" on likes for delete using (auth.uid()=user_id);
create policy "comments read" on comments for select using (true);
create policy "comments add" on comments for insert with check (auth.uid()=user_id);
create policy "comments remove" on comments for delete using (auth.uid()=user_id or is_admin());
create policy "messages send" on messages for insert with check (true);
create policy "messages admin" on messages for select using (is_admin());
create policy "messages admin del" on messages for delete using (is_admin());

insert into storage.buckets(id,name,public) values('media','media',true) on conflict do nothing;
create policy "media read" on storage.objects for select using (bucket_id='media');
create policy "media write" on storage.objects for insert with check (bucket_id='media' and is_admin());
create policy "media update" on storage.objects for update using (bucket_id='media' and is_admin());
create policy "media delete" on storage.objects for delete using (bucket_id='media' and is_admin());

-- Sample content (all editable in the site's builder mode)
insert into settings values('site','{"name":"Bon Rosales","logo":"BR","brand":"Bon Rosales","roles":"Web Developer|IT Enthusiast|Digital Creator","intro":"I build modern and user-friendly digital solutions with passion, creativity, and dedication.","tagline":"Create. Innovate. Inspire.","btn1":"works","footer":"© 2026 Bon Rosales. All rights reserved.","footer2":"Turning Ideas into Reality","social":["YouTube|https://youtube.com","Facebook|https://facebook.com","TikTok|https://tiktok.com","Email|mailto:you@example.com"]}');
insert into sections(slug,title,subtitle,type,position,content) values
('home','','','hero',0,'{}'),
('services','What I Do','','cards',1,'{"categories":[]}'),
('works','My Works','Selected projects and outputs','gallery',2,'{"categories":["Web","Design","IT"]}'),
('certificates','Certificates & Trainings','','gallery',3,'{"categories":["Seminars","Certifications"]}'),
('about','About Me','','text',4,'{"body":"Write about yourself here."}'),
('updates','Updates','Latest posts','posts',5,'{}'),
('contact','Contact','Let''s work together','contact',6,'{}');
insert into items(section_id,icon,title,body,position)
select id,v.i,v.t,v.b,v.p from sections,(values('</>','Web Development','Modern & responsive web solutions',0),('✒️','Graphic Design','Creative & eye-catching designs',1),('💻','IT Support','Reliable tech support & solutions',2),('📷','Photography','Capturing life''s best moments',3)) v(i,t,b,p) where slug='services';
-- Make yourself admin AFTER your first sign-in:
-- update profiles set role='admin' where id=(select id from auth.users where email='YOUR_EMAIL');

-- ===== UPDATE 1: comment protection (existing installs that lack it: run this block once) =====
alter table comments add column if not exists hidden boolean not null default false;
create table if not exists comment_reports(comment_id uuid references comments on delete cascade, user_id uuid references auth.users on delete cascade, created_at timestamptz default now(), primary key(comment_id,user_id));
alter table comment_reports enable row level security;
create policy "reports add" on comment_reports for insert with check (auth.uid()=user_id);
create policy "reports admin" on comment_reports for select using (is_admin());
create policy "reports admin del" on comment_reports for delete using (is_admin());
drop policy if exists "comments read" on comments;
create policy "comments read" on comments for select using (not hidden or is_admin() or user_id=auth.uid());
create policy "comments admin update" on comments for update using (is_admin()) with check (is_admin());
create or replace function comments_rate_limit() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if (select count(*) from comments where user_id=new.user_id and created_at>now()-interval '1 minute')>=3 then raise exception 'Slow down: max 3 comments per minute'; end if;
 if (select count(*) from comments where user_id=new.user_id and created_at>now()-interval '1 hour')>=30 then raise exception 'Hourly comment limit reached'; end if;
 return new; end $$;
drop trigger if exists comments_rl on comments;
create trigger comments_rl before insert on comments for each row execute function comments_rate_limit();
create or replace function auto_hide_reported() returns trigger language plpgsql security definer set search_path=public as $$
begin if (select count(*) from comment_reports where comment_id=new.comment_id)>=3 then update comments set hidden=true where id=new.comment_id; end if; return new; end $$;
drop trigger if exists reports_hide on comment_reports;
create trigger reports_hide after insert on comment_reports for each row execute function auto_hide_reported();

-- ===== UPDATE 2: links, featured, click counts (existing installs: run ONLY this block; it is safe to re-run) =====
alter table items add column if not exists featured boolean not null default false;
alter table items add column if not exists btn text;
alter table items add column if not exists clicks int not null default 0;
create or replace function bump_click(item_id uuid) returns void language sql security definer set search_path=public as $$ update items set clicks=clicks+1 where id=item_id $$;
grant execute on function bump_click(uuid) to anon, authenticated;
