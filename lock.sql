-- Mexiko 2027 – Datenbank nur noch mit Gruppenpasswort (eingeloggt) erreichbar
-- In Supabase: SQL Editor → New query → einfügen → Run

do $$
declare t text;
begin
  foreach t in array array['plan','files','roles','packliste','todos','settings'] loop
    execute format('drop policy if exists "alle" on %I', t);
    execute format('drop policy if exists "gruppe" on %I', t);
    execute format('create policy "gruppe" on %I for all to authenticated using (true) with check (true)', t);
    execute format('revoke all on %I from anon', t);
  end loop;
end $$;
