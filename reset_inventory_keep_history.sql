-- تصفير أصناف المخزون فقط مع الحفاظ على سجل السحوبات وحركة المنتجات والنسخ الاحتياطية.
-- نفّذ هذا الملف مرة واحدة من Supabase Dashboard > SQL Editor.
begin;

delete from public.inventory_items;

commit;

-- تحقق: يجب أن تكون النتيجة 0.
select count(*) as remaining_inventory_items
from public.inventory_items;

-- هذه الجداول لم يتم حذف أي بيانات منها:
-- public.withdrawal_logs
-- public.stock_movements
-- public.inventory_backups
