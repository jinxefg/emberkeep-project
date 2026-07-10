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
