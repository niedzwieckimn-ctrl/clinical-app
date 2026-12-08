-- Dodaje rozliczanie kupionych produktów na masę albo na sztuki.
-- Migracja nie usuwa ani nie przelicza istniejących danych.
begin;

alter table public.cosmetics
  add column if not exists package_unit text;

alter table public.cosmetics
  add column if not exists package_count integer;

-- Wszystkie dotychczasowe produkty były zapisywane w gramach.
update public.cosmetics
set package_unit = 'mass'
where package_unit is null;

alter table public.cosmetics
  alter column package_unit set default 'mass';

alter table public.cosmetics
  alter column package_unit set not null;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.cosmetics'::regclass
      and conname = 'cosmetics_package_unit_check'
  ) then
    alter table public.cosmetics
      add constraint cosmetics_package_unit_check
      check (package_unit in ('mass', 'piece'));
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.cosmetics'::regclass
      and conname = 'cosmetics_package_count_check'
  ) then
    alter table public.cosmetics
      add constraint cosmetics_package_count_check
      check (package_count is null or package_count > 0);
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.cosmetics'::regclass
      and conname = 'cosmetics_package_measurement_check'
  ) then
    alter table public.cosmetics
      add constraint cosmetics_package_measurement_check
      check (
        kind <> 'bought'
        or (
          package_unit = 'mass'
          and package_mass_g is not null
          and package_mass_g > 0
          and package_count is null
        )
        or (
          package_unit = 'piece'
          and package_count is not null
          and package_count > 0
          and package_mass_g is null
        )
      ) not valid;
  end if;
end
$$;

comment on column public.cosmetics.package_unit is
  'Sposob rozliczania kupionego produktu: mass (gramy) albo piece (sztuki).';

comment on column public.cosmetics.package_count is
  'Liczba sztuk w opakowaniu dla produktu rozliczanego na sztuki.';

commit;
