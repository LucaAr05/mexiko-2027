-- Mexiko 2027 – Datenbank einrichten
-- In Supabase: SQL Editor → New query → alles einfügen → Run

create table if not exists plan (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz default now(),
  typ text default 'Aktivität',
  titel text not null,
  start text, ende text,           -- "2027-03-10T14:20" (Ortszeit, ohne Zeitzone)
  von text, nach text, ort text,
  buchungsnr text, link text, notiz text,
  lat double precision, lng double precision
);

create table if not exists files (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz default now(),
  name text not null, link text, kategorie text, notiz text
);

create table if not exists roles (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz default now(),
  titel text not null, beschreibung text,
  personen text[] default '{}'
);

create table if not exists packliste (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz default now(),
  item text not null, kategorie text default 'Sonstiges', hinweis text
);

create table if not exists todos (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz default now(),
  text text not null, wer text, faellig text,
  erledigt boolean default false
);

create table if not exists settings (
  id text primary key,
  value text
);

-- Zugriff: kein Login gewünscht, also darf jeder mit dem Link lesen und schreiben.
do $$
declare t text;
begin
  foreach t in array array['plan','files','roles','packliste','todos','settings'] loop
    execute format('alter table %I enable row level security', t);
    execute format('drop policy if exists "alle" on %I', t);
    execute format('create policy "alle" on %I for all to anon, authenticated using (true) with check (true)', t);
    begin
      execute format('alter publication supabase_realtime add table %I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- Startinhalt für die Packliste (kann auf der Seite bearbeitet werden)
insert into packliste (item, kategorie, hinweis)
select * from (values
  ('Reisepass', 'Dokumente', 'Gültigkeit für die ganze Reise prüfen, besser noch 6 Monate darüber'),
  ('Personalausweis', 'Dokumente', 'Als Backup, getrennt vom Pass aufbewahren'),
  ('Flugtickets / Bordkarten', 'Dokumente', 'Auch offline aufs Handy'),
  ('Auslandskrankenversicherung', 'Dokumente', 'Nachweis + Notfallnummer dabeihaben'),
  ('Kopien aller Dokumente', 'Dokumente', 'Digital in der Cloud und einmal auf Papier'),
  ('Führerschein (+ internationaler)', 'Dokumente', 'Nur falls jemand Auto fährt'),
  ('Kreditkarte (2 Stück)', 'Geld', 'Gebührenfrei im Ausland, getrennt aufbewahren'),
  ('Etwas Bargeld in Pesos', 'Geld', 'Für Taxi, Märkte, Trinkgeld'),
  ('Reiseadapter Typ A/B', 'Technik', 'Mexiko nutzt US-Stecker, 127 V'),
  ('Powerbank', 'Technik', 'Ins Handgepäck'),
  ('Handy + Ladekabel', 'Technik', null),
  ('Sonnencreme (riffreundlich)', 'Gesundheit', 'In Cenoten und manchen Parks nur biologisch abbaubar erlaubt'),
  ('Mückenschutz', 'Gesundheit', null),
  ('Reiseapotheke', 'Gesundheit', 'Durchfallmittel, Schmerzmittel, Pflaster, eigene Medikamente'),
  ('Sonnenbrille + Kappe', 'Kleidung', null),
  ('Badesachen', 'Kleidung', null),
  ('Leichte Regenjacke', 'Kleidung', null),
  ('Bequeme Schuhe', 'Kleidung', 'Für Ruinen und Städte'),
  ('Wasserflasche', 'Sonstiges', 'Leitungswasser nicht trinken, Flasche auffüllen')
) v(item, kategorie, hinweis)
where not exists (select 1 from packliste);

insert into settings (id, value) values ('onedrive', '') on conflict do nothing;

-- Neue Supabase-Projekte geben Tabellen nicht mehr automatisch für die Webseite frei:
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on plan, files, roles, packliste, todos, settings to anon, authenticated;
