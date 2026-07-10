/// The `ek_sync` DDL, embedded so the Account screen can hand it over when
/// the shared project hasn't run it yet. Mirror of supabase/schema.sql —
/// keep the two in step.
const emberkeepSchemaSql = '''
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
''';
