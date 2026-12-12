-- ====================================================================
-- UZHAVAN360 Profile Avatar & Trader Crops Migration (Migration 00004)
-- 1. Adds avatar_url column to users and trader_avatar_url to crop_prices.
-- 2. Creates normalized trader_crops table (zero preloaded crops).
-- 3. Creates Supabase Storage bucket 'avatars' with safe RLS policies.
-- ====================================================================

ALTER TABLE public.users
    ADD COLUMN IF NOT EXISTS avatar_url TEXT;

ALTER TABLE public.crop_prices
    ADD COLUMN IF NOT EXISTS trader_avatar_url TEXT;

-- Normalized Trader Traded Crops (entered exclusively by each Trader)
CREATE TABLE IF NOT EXISTS public.trader_crops (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trader_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    crop_name TEXT NOT NULL,
    default_unit TEXT NOT NULL DEFAULT 'kg' CHECK (default_unit IN ('kg', 'quintal', 'ton', 'bag')),
    icon_key TEXT NOT NULL DEFAULT 'eco',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(trader_id, crop_name)
);

CREATE INDEX IF NOT EXISTS idx_trader_crops_trader ON public.trader_crops(trader_id);

ALTER TABLE public.trader_crops ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read trader crops" ON public.trader_crops;
CREATE POLICY "Authenticated users can read trader crops"
ON public.trader_crops FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Traders manage own traded crops" ON public.trader_crops;
CREATE POLICY "Traders manage own traded crops"
ON public.trader_crops FOR ALL
TO authenticated
USING (auth.uid() = trader_id)
WITH CHECK (
    auth.uid() = trader_id AND
    EXISTS (
        SELECT 1 FROM public.user_roles
        WHERE user_id = auth.uid() AND role = 'trader' AND is_active = TRUE
    )
);

-- Public Storage bucket for user profile avatars
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Public avatar read access" ON storage.objects;
CREATE POLICY "Public avatar read access"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'avatars');

DROP POLICY IF EXISTS "Authenticated users upload own avatar" ON storage.objects;
CREATE POLICY "Authenticated users upload own avatar"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS "Authenticated users update own avatar" ON storage.objects;
CREATE POLICY "Authenticated users update own avatar"
ON storage.objects FOR UPDATE
TO authenticated
USING (
    bucket_id = 'avatars' AND
    (storage.foldername(name))[1] = auth.uid()::text
);
