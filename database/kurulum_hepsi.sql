-- Tüm veritabanı kurulumunu tek seferde çalıştırır (psql ile):
--   psql -U postgres -d sinema_arsiv -f kurulum_hepsi.sql
\encoding UTF8
\i 01_schema.sql
\i 02_procedures_functions.sql
\i 03_triggers.sql
\i 04_seed_data.sql
