-- Emberkeep sync table — runs in the SHARED Supabase project (one project,
-- all apps, one sign-in — the 2026-07-10 consolidation decision). The ek_
-- prefix keeps it clear of the other apps' tables (rl_, mu_, Marginalia's).
--
-- One generic table: entries live under collection 'entries'; the
-- collection column is headroom for future synced state (anchor ember,
-- time-locked embers). updated_at is CLIENT-stamped — it's the sync
-- engine's last-write-wins clock, so no server touch trigger.
--
-- Idempotent: safe to run twice.

create table if not exists public.ek_sync (
  user_id    uuid not null references auth.users (id) on delete cascade,
  collection text not null,
  id         text not null,
  data       jsonb,
  deleted    boolean not null default false,
  updated_at timestamptz not null,
  primary key (user_id, collection, id)
);

alter table public.ek_sync enable row level security;

drop policy if exists "own rows only" on public.ek_sync;
create policy "own rows only"
  on public.ek_sync
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- ── Photo shelf (added build 6) ─────────────────────────────────────────
-- Private bucket for the scrapbook rooms' photos (Junk Journal + Vision
-- Board). Photos are compressed on-device before upload; each user can
-- only touch their own folder (<user id>/...). Idempotent, standalone-
-- pasteable. If a policy line errors with "must be owner of table
-- objects", create the same four policies in Dashboard → Storage →
-- ek-scrapbook → Policies instead (same USING/CHECK expressions).

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('ek-scrapbook', 'ek-scrapbook', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists "ek scrapbook read own" on storage.objects;
create policy "ek scrapbook read own"
  on storage.objects for select
  using (bucket_id = 'ek-scrapbook'
         and auth.uid()::text = (storage.foldername(name))[1]);

drop policy if exists "ek scrapbook insert own" on storage.objects;
create policy "ek scrapbook insert own"
  on storage.objects for insert
  with check (bucket_id = 'ek-scrapbook'
              and auth.uid()::text = (storage.foldername(name))[1]);

drop policy if exists "ek scrapbook update own" on storage.objects;
create policy "ek scrapbook update own"
  on storage.objects for update
  using (bucket_id = 'ek-scrapbook'
         and auth.uid()::text = (storage.foldername(name))[1]);

drop policy if exists "ek scrapbook delete own" on storage.objects;
create policy "ek scrapbook delete own"
  on storage.objects for delete
  using (bucket_id = 'ek-scrapbook'
         and auth.uid()::text = (storage.foldername(name))[1]);
