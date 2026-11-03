-- قاعدة بيانات مخزني الشخصي
-- شغّل هذا الملف كاملًا داخل Supabase > SQL Editor مرة واحدة.
create extension if not exists pgcrypto;

create table if not exists public.inventory_items (
  id text primary key,
  name text not null,
  category text not null default 'أخرى',
  unit text not null,
  qty numeric not null default 0,
  min_qty numeric not null default 0,
  location text not null default '',
  image text not null default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.withdrawal_logs (
  id text primary key,
  item_id text,
  person text not null,
  item_name text not null,
  unit text not null,
  qty numeric not null,
  created_at timestamptz not null default now(),
  notes text not null default ''
);

alter table public.inventory_items add column if not exists image text not null default '';

create table if not exists public.stock_movements (
  id text primary key, item_id text, item_name text not null, type text not null,
  qty numeric not null default 0, before_qty numeric not null default 0, after_qty numeric not null default 0,
  person text not null default '', notes text not null default '', created_at timestamptz not null default now()
);
create table if not exists public.inventory_backups (
  id text primary key, created_at timestamptz not null default now(), payload jsonb not null
);

alter table public.inventory_items enable row level security;
alter table public.withdrawal_logs enable row level security;
alter table public.stock_movements enable row level security;
alter table public.inventory_backups enable row level security;

-- لا يتطلب الموقع تسجيل دخول. لذلك تسمح السياسات بالقراءة والكتابة العامة لأي شخص يصل إلى رابط المشروع.
-- لا تخزن بيانات سرية أو حساسة في هذا المخزن ما دام الدخول العام مفعّلًا.
drop policy if exists "public inventory read" on public.inventory_items;
drop policy if exists "public inventory write" on public.inventory_items;
drop policy if exists "public logs read" on public.withdrawal_logs;
drop policy if exists "public logs write" on public.withdrawal_logs;
drop policy if exists "public movements access" on public.stock_movements;
drop policy if exists "public backups access" on public.inventory_backups;

create policy "public inventory read" on public.inventory_items for select to anon, authenticated using (true);
create policy "public inventory write" on public.inventory_items for all to anon, authenticated using (true) with check (true);
create policy "public logs read" on public.withdrawal_logs for select to anon, authenticated using (true);
create policy "public logs write" on public.withdrawal_logs for all to anon, authenticated using (true) with check (true);
create policy "public movements access" on public.stock_movements for all to anon, authenticated using (true) with check (true);
create policy "public backups access" on public.inventory_backups for all to anon, authenticated using (true) with check (true);

-- ملاحظة: صور المنتجات محفوظة كبيانات مضغوطة داخل عمود image.
-- النسخ الاحتياطي السحابي يُنشأ مرة يوميًا عند فتح الموقع/حدوث حفظ، وليس أثناء إغلاق المتصفح.

-- بيانات تجريبية اختيارية: إذا كانت الجداول فارغة، يمكنك تشغيل الجزء التالي.
insert into public.inventory_items (id,name,category,unit,qty,min_qty,location)
select * from (values
('seed-1','جبس بورد ممتاز','الجبس والأسمنت','شكارة',50,10,'القطاع أ - الأرضية'),
('seed-2','أسمنت بورتلاندي ممتاز','الجبس والأسمنت','شكارة',30,10,'القطاع أ - الأرضية'),
('seed-3','مسامير خشب 5سم','المسامير والتثبيت','علبة (1 كجم)',15,5,'القطاع ب - الرف 1'),
('seed-4','مسامير صلب 7سم','المسامير والتثبيت','علبة (1 كجم)',4,5,'القطاع ب - الرف 1'),
('seed-5','دهان بلاستيك أبيض مط','الدهانات ومواد العزل','بستلة كبيرة',8,3,'القطاع ج - خزانة الدهانات'),
('seed-6','معجون تشطيب ممتاز','الدهانات ومواد العزل','جالون',12,4,'القطاع ج - الخزانة'),
('seed-7','صاروخ تقطيع 7 بوصة','العدد والمعدات','جهاز',2,1,'القطاع د - رف المعدات')
) as v(id,name,category,unit,qty,min_qty,location)
where not exists (select 1 from public.inventory_items);




-- تفعيل بث التغييرات الفورية (Realtime) للأجهزة المتصلة.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='inventory_items') then
      alter publication supabase_realtime add table public.inventory_items;
    end if;
    if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='withdrawal_logs') then
      alter publication supabase_realtime add table public.withdrawal_logs;
    end if;
    if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='stock_movements') then
      alter publication supabase_realtime add table public.stock_movements;
    end if;
  end if;
end $$;
