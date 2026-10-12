-- ==============================================================================
-- 🏛️ LÜGAT: BULMACA DESTE KARTLARI & SEVİYELER SUPABASE VERİTABANI ŞEMASI
-- ==============================================================================
-- Bu SQL dosyasını Supabase Dashboard > SQL Editor alanına yapıştırıp "Run" diyerek
-- tüm tabloları, RLS güvenlik politikalarını, indeksleri ve başlangıç verilerini
-- tek seferde oluşturabilirsiniz.
-- ==============================================================================

-- 1. KATEGORİ DESTE KARTLARI TABLOSU (puzzle_categories)
CREATE TABLE IF NOT EXISTS public.puzzle_categories (
    id VARCHAR(50) PRIMARY KEY,                       -- Örn: 'turk_atasozleri', 'tarih_felsefe'
    title VARCHAR(100) NOT NULL,                      -- Kart Başlığı (Örn: 'Türk Atasözleri')
    icon VARCHAR(20) NOT NULL DEFAULT '📜',           -- Emoji/İkon (Örn: '📜', '🏛️', '🌿')
    description TEXT NOT NULL,                        -- Kategori Açıklaması
    gradient_start VARCHAR(10) NOT NULL DEFAULT '#10B981', -- Gradient Başlangıç Hex (#10B981)
    gradient_end VARCHAR(10) NOT NULL DEFAULT '#059669',   -- Gradient Bitiş Hex (#059669)
    mascot VARCHAR(50) NOT NULL DEFAULT 'Sokrates',   -- Maskot / Rehber Bilge
    sort_order INT NOT NULL DEFAULT 0,                -- Listeleme Sırası
    is_active BOOLEAN NOT NULL DEFAULT TRUE,          -- Yayında mı?
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. KELİME BULMACA SEVİYELERİ TABLOSU (puzzle_levels)
CREATE TABLE IF NOT EXISTS public.puzzle_levels (
    id BIGINT PRIMARY KEY,                            -- Benzersiz Seviye ID (1, 2, 3...)
    category_id VARCHAR(50) REFERENCES public.puzzle_categories(id) ON DELETE CASCADE,
    category_name VARCHAR(100) NOT NULL,              -- Hızlı erişim için kategori adı
    level_number INT NOT NULL DEFAULT 1,              -- Kategori içi seviye sırası (1, 2, 3...)
    full_sentence TEXT NOT NULL,                      -- Tam atasözü / vecize cümlesi
    sentence_words JSONB NOT NULL,                    -- [{"word": "DAMLA", "type": "main"}, {"word": "ve", "type": "auxiliary"}]
    knowledge JSONB NOT NULL,                         -- Bilgi kartı: {"title": "...", "description": "...", "reward_coins": 100, "reward_gems": 5, "mascot_id": "sokrates"}
    grid_matrix JSONB NULL,                           -- Özel harf matrisi (Opsiyonel: [["N","A",...],...])
    is_active BOOLEAN NOT NULL DEFAULT TRUE,          -- Seviye aktif mi?
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. KULLANICI BULMACA İLERLEMESİ (user_puzzle_progress)
CREATE TABLE IF NOT EXISTS public.user_puzzle_progress (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,                            -- auth.users(id) veya misafir UUID
    level_id BIGINT NOT NULL REFERENCES public.puzzle_levels(id) ON DELETE CASCADE,
    category_id VARCHAR(50) REFERENCES public.puzzle_categories(id) ON DELETE SET NULL,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    solved_word_ids INT[] NOT NULL DEFAULT '{}',       -- Seviye içinde çözülmüş kelime ID'leri
    time_spent_seconds INT NOT NULL DEFAULT 0,        -- Harcanan süre
    coins_earned INT NOT NULL DEFAULT 0,
    gems_earned INT NOT NULL DEFAULT 0,
    completed_at TIMESTAMPTZ NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_user_level UNIQUE(user_id, level_id)
);

-- ==============================================================================
-- 🚀 İNDEKSLER (PERFORMANS VE HIZLI SORGULAMA İÇİN)
-- ==============================================================================
CREATE INDEX IF NOT EXISTS idx_puzzle_categories_sort ON public.puzzle_categories(sort_order, is_active);
CREATE INDEX IF NOT EXISTS idx_puzzle_levels_category ON public.puzzle_levels(category_id, level_number);
CREATE INDEX IF NOT EXISTS idx_user_progress_user ON public.user_puzzle_progress(user_id);
CREATE INDEX IF NOT EXISTS idx_user_progress_completed ON public.user_puzzle_progress(user_id, is_completed);

-- ==============================================================================
-- 🔒 ROW LEVEL SECURITY (RLS) POLİTİKALARI
-- ==============================================================================
ALTER TABLE public.puzzle_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.puzzle_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_puzzle_progress ENABLE ROW LEVEL SECURITY;

-- Kategori Kartları: Herkes (Misafir & Giriş Yapmış) Okuyabilir
DROP POLICY IF EXISTS "Public can view active categories" ON public.puzzle_categories;
CREATE POLICY "Public can view active categories"
ON public.puzzle_categories FOR SELECT
USING (is_active = true);

-- Bulmaca Seviyeleri: Herkes Aktif Seviyeleri Okuyabilir
DROP POLICY IF EXISTS "Public can view active puzzle levels" ON public.puzzle_levels;
CREATE POLICY "Public can view active puzzle levels"
ON public.puzzle_levels FOR SELECT
USING (is_active = true);

-- Kullanıcı İlerlemesi: Kullanıcı Sadece Kendi Verisini Okuyup Yazabilir
DROP POLICY IF EXISTS "Users can view their own puzzle progress" ON public.user_puzzle_progress;
CREATE POLICY "Users can view their own puzzle progress"
ON public.user_puzzle_progress FOR SELECT
USING (auth.uid() = user_id OR user_id = auth.uid());

DROP POLICY IF EXISTS "Users can insert their own puzzle progress" ON public.user_puzzle_progress;
CREATE POLICY "Users can insert their own puzzle progress"
ON public.user_puzzle_progress FOR INSERT
WITH CHECK (auth.uid() = user_id OR user_id = auth.uid());

DROP POLICY IF EXISTS "Users can update their own puzzle progress" ON public.user_puzzle_progress;
CREATE POLICY "Users can update their own puzzle progress"
ON public.user_puzzle_progress FOR UPDATE
USING (auth.uid() = user_id OR user_id = auth.uid());

-- ==============================================================================
-- 📦 BAŞLANGIÇ VERİLERİ (SEED DATA)
-- ==============================================================================

-- 1. KATEGORİ DESTE KARTLARI
INSERT INTO public.puzzle_categories (id, title, icon, description, gradient_start, gradient_end, mascot, sort_order, is_active)
VALUES
('turk_atasozleri', 'Türk Atasözleri', '📜', 'Kadim Türk kültürünün asırlık bilgelik ve öğüt dolu atasözleri.', '#10B981', '#059669', 'Sokrates', 1, true),
('tarih_felsefe', 'Tarih & Felsefe', '🏛️', 'Dünya tarihini ve felsefi düşünce ekollerini şekillendiren efsanevi sözler.', '#F59E0B', '#D97706', 'İbn-i Sina', 2, true),
('saglik_tip', 'Sağlık & Tıp', '🌿', 'İbn-i Sina ve kadim şifahanelerin şifalı tıp öğretileri.', '#06B6D4', '#0891B2', 'İbn-i Sina', 3, true),
('uzay_fizik', 'Uzay & Fizik', '🔭', 'Evrenin sırları, astronomi rasathaneleri ve kuantum teorileri.', '#8B5CF6', '#6D28D9', 'Albert Einstein', 4, true),
('bilgelik_hikmet', 'Bilgelik & Hikmet', '🦉', 'Zihin açan derin vecizeler ve zamansız hayat tecrübeleri.', '#EC4899', '#BE185D', 'Sokrates', 5, true)
ON CONFLICT (id) DO UPDATE SET
    title = EXCLUDED.title,
    icon = EXCLUDED.icon,
    description = EXCLUDED.description,
    gradient_start = EXCLUDED.gradient_start,
    gradient_end = EXCLUDED.gradient_end,
    mascot = EXCLUDED.mascot,
    sort_order = EXCLUDED.sort_order;

-- 2. BAŞLANGIÇ BULMACA SEVİYELERİ
INSERT INTO public.puzzle_levels (id, category_id, category_name, level_number, full_sentence, sentence_words, knowledge, is_active)
VALUES
(
    1,
    'turk_atasozleri',
    'Türk Atasözleri',
    1,
    'Damla damla göl olur ve emek zayi olmaz.',
    '[{"word": "DAMLA", "type": "main"}, {"word": "GÖL", "type": "main"}, {"word": "OLUR", "type": "main"}, {"word": "ve", "type": "auxiliary"}, {"word": "EMEK", "type": "main"}, {"word": "ZAYİ", "type": "main"}, {"word": "OLMAZ", "type": "main"}]'::jsonb,
    '{"title": "Sabır & Birikim #1", "description": "Küçük ve sürekli gayretler büyük birikimlerin kaynağıdır.", "mascot_id": "sokrates", "category": "Türk Atasözleri", "reward_coins": 100, "reward_gems": 5}'::jsonb,
    true
),
(
    2,
    'turk_atasozleri',
    'Türk Atasözleri',
    2,
    'Sabır ile koruk helva olur ve azim dağı deler.',
    '[{"word": "SABIR", "type": "main"}, {"word": "ile", "type": "auxiliary"}, {"word": "KORUK", "type": "main"}, {"word": "HELVA", "type": "main"}, {"word": "OLUR", "type": "main"}, {"word": "ve", "type": "auxiliary"}, {"word": "AZİM", "type": "main"}, {"word": "DAĞI", "type": "main"}, {"word": "DELER", "type": "main"}]'::jsonb,
    '{"title": "Sabır & Birikim #2", "description": "Sabır ve kararlılık en zor işlerin bile üstesinden gelmeyi sağlar.", "mascot_id": "ibn_sina", "category": "Türk Atasözleri", "reward_coins": 110, "reward_gems": 6}'::jsonb,
    true
),
(
    3,
    'turk_atasozleri',
    'Türk Atasözleri',
    3,
    'Akıl akıldan üstündür ve danışan dağları aşar.',
    '[{"word": "AKIL", "type": "main"}, {"word": "AKILDAN", "type": "main"}, {"word": "ÜSTÜNDÜR", "type": "main"}, {"word": "ve", "type": "auxiliary"}, {"word": "DANIŞAN", "type": "main"}, {"word": "DAĞLARI", "type": "main"}, {"word": "AŞAR", "type": "main"}]'::jsonb,
    '{"title": "Akıl & Danışma #3", "description": "Ortak akıl ve başkalarının tecrübesinden faydalanmak engelleri aşmayı kolaylaştırır.", "mascot_id": "einstein", "category": "Türk Atasözleri", "reward_coins": 120, "reward_gems": 7}'::jsonb,
    true
),
(
    4,
    'turk_atasozleri',
    'Türk Atasözleri',
    4,
    'Tatlı dil yılanı deliğinden çıkarır ve dost kazandırır.',
    '[{"word": "TATLI", "type": "main"}, {"word": "DİL", "type": "main"}, {"word": "YILANI", "type": "main"}, {"word": "ÇIKARIR", "type": "main"}, {"word": "ve", "type": "auxiliary"}, {"word": "DOST", "type": "main"}]'::jsonb,
    '{"title": "İletişim & Nezaket #4", "description": "Güzel ve nazik konuşma en katı kalpleri bile yumuşatır.", "mascot_id": "sokrates", "category": "Türk Atasözleri", "reward_coins": 130, "reward_gems": 8}'::jsonb,
    true
),
(
    5,
    'turk_atasozleri',
    'Türk Atasözleri',
    5,
    'Ağaç yaş iken eğilir ve bilgi gençken işlenir.',
    '[{"word": "AĞAÇ", "type": "main"}, {"word": "YAŞ", "type": "main"}, {"word": "İKEN", "type": "main"}, {"word": "EĞİLİR", "type": "main"}, {"word": "ve", "type": "auxiliary"}, {"word": "BİLGİ", "type": "main"}, {"word": "GENÇKEN", "type": "main"}]'::jsonb,
    '{"title": "Eğitim & Öğrenme #5", "description": "İnsanlar küçük yaşlarda eğitilmeye ve biçimlendirilmeye daha elverişlidir.", "mascot_id": "ibn_sina", "category": "Türk Atasözleri", "reward_coins": 140, "reward_gems": 9}'::jsonb,
    true
),
(
    6,
    'tarih_felsefe',
    'Tarih & Felsefe',
    1,
    'İşleyen demir ışıldar ve emek karşılıksız kalmaz.',
    '[{"word": "İŞLEYEN", "type": "main"}, {"word": "DEMİR", "type": "main"}, {"word": "IŞILDAR", "type": "main"}, {"word": "ve", "type": "auxiliary"}, {"word": "EMEK", "type": "main"}, {"word": "KALMAZ", "type": "main"}]'::jsonb,
    '{"title": "Çalışkanlık #6", "description": "Sürekli çalışan ve hareket halinde olan zihin ve beden zindeliğini korur.", "mascot_id": "einstein", "category": "Tarih & Felsefe", "reward_coins": 150, "reward_gems": 10}'::jsonb,
    true
),
(
    7,
    'turk_atasozleri',
    'Türk Atasözleri',
    6,
    'Güneş girmeyen eve doktor girer ve sağlık esastır.',
    '[{"word": "GÜNEŞ", "type": "main"}, {"word": "GİRMEYEN", "type": "main"}, {"word": "EVE", "type": "main"}, {"word": "DOKTOR", "type": "main"}, {"word": "GİRER", "type": "main"}, {"word": "ve", "type": "auxiliary"}, {"word": "SAĞLIK", "type": "main"}]'::jsonb,
    '{"title": "Sağlık & Yaşam #7", "description": "Güneş ve temiz hava hastalıklardan korunmanın temel şartıdır.", "mascot_id": "sokrates", "category": "Türk Atasözleri", "reward_coins": 160, "reward_gems": 11}'::jsonb,
    true
)
ON CONFLICT (id) DO UPDATE SET
    category_id = EXCLUDED.category_id,
    category_name = EXCLUDED.category_name,
    level_number = EXCLUDED.level_number,
    full_sentence = EXCLUDED.full_sentence,
    sentence_words = EXCLUDED.sentence_words,
    knowledge = EXCLUDED.knowledge;

-- ==============================================================================
-- 📊 YARDIMCI GÖRÜNÜM (VIEW: Kategori İlerleme İstatistiği)
-- ==============================================================================
CREATE OR REPLACE VIEW public.view_deck_categories_summary AS
SELECT 
    c.id,
    c.title,
    c.icon,
    c.description,
    c.gradient_start,
    c.gradient_end,
    c.mascot,
    c.sort_order,
    COUNT(l.id) AS total_levels
FROM public.puzzle_categories c
LEFT JOIN public.puzzle_levels l ON l.category_id = c.id AND l.is_active = true
WHERE c.is_active = true
GROUP BY c.id, c.title, c.icon, c.description, c.gradient_start, c.gradient_end, c.mascot, c.sort_order
ORDER BY c.sort_order ASC;
