-- EquipShare: політики доступу Supabase Storage.
-- Виконати в Supabase Dashboard -> SQL Editor (після створення публічного bucket "images").
-- УВАГА: завантаження без автентифікації допустиме лише для навчального проєкту.

-- Читання файлів за публічними посиланнями дозволяє сам Public bucket.
-- Дозволяємо завантаження нових файлів у bucket "images" (ключ anon).
create policy "Public upload to images"
on storage.objects for insert
to anon, authenticated
with check (bucket_id = 'images');
