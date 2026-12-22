-- AN Pharma PostgreSQL foundation (review before production)
create extension if not exists pgcrypto;

create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name_ar text not null,
  name_en text,
  company_type text not null check (company_type in ('manufacturer','marketing_holder','importer','distributor')),
  country_code char(2),
  address text,
  website text,
  verified boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.ingredients (
  id uuid primary key default gen_random_uuid(),
  name_en text not null,
  name_ar text,
  synonyms jsonb not null default '[]'::jsonb,
  atc_code text,
  created_at timestamptz not null default now()
);

create table if not exists public.drug_products (
  id uuid primary key default gen_random_uuid(),
  product_name_ar text,
  product_name_en text not null,
  manufacturer_id uuid references public.companies(id),
  marketing_holder_id uuid references public.companies(id),
  registration_number text,
  dosage_form text,
  route text,
  strength text,
  pack_description text,
  status text not null default 'draft'
    check (status in ('draft','pending','approved','archived','unverified')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.product_ingredients (
  product_id uuid not null references public.drug_products(id) on delete cascade,
  ingredient_id uuid not null references public.ingredients(id),
  strength_value numeric,
  strength_unit text,
  primary key (product_id, ingredient_id)
);

create table if not exists public.drug_brands (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.drug_products(id) on delete cascade,
  brand_name text not null,
  language_code text not null default 'en'
);

create table if not exists public.indications (
  id uuid primary key default gen_random_uuid(),
  name_en text not null,
  name_ar text,
  icd_code text
);

create table if not exists public.drug_references (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  publisher text,
  source_url text,
  edition text,
  publication_date date,
  access_date date,
  reference_type text
);

create table if not exists public.dosage_regimens (
  id uuid primary key default gen_random_uuid(),
  ingredient_id uuid not null references public.ingredients(id),
  indication_id uuid references public.indications(id),
  age_min_months numeric,
  age_max_months numeric,
  weight_min_kg numeric,
  weight_max_kg numeric,
  calculation_method text not null,
  dose_value numeric,
  dose_unit text,
  frequency text,
  duration text,
  max_single_dose numeric,
  max_daily_dose numeric,
  renal_adjustment text,
  hepatic_adjustment text,
  reference_id uuid references public.drug_references(id),
  review_status text not null default 'pending'
    check (review_status in ('pending','approved','rejected')),
  reviewed_at timestamptz
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid,
  table_name text not null,
  record_id uuid,
  action text not null,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_drug_products_name_en
  on public.drug_products (lower(product_name_en));
create index if not exists idx_ingredients_name_en
  on public.ingredients (lower(name_en));
create index if not exists idx_products_manufacturer
  on public.drug_products (manufacturer_id);

-- Production security note:
-- Enable RLS and create explicit owner/admin policies before exposing
-- any table through the Supabase API. Never place service_role keys in the app.
