-- ====================================================================
-- UZHAVAN360 Normalized Database Schema (Migration 00001)
-- Zero inbuilt business data. Supports Trader, Owner, and Worker roles.
-- Authentication: Gmail (Google Sign-In / Email OTP). Phone collected in profile.
-- ====================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 0. UPGRADE GUARD: Remove legacy v1 prototype tables (Panchayat / old schema)
-- safely without touching data once the clean v2 13-table schema is in place.
DO $$
BEGIN
    DROP TABLE IF EXISTS public.official_verification_requests CASCADE;
    DROP TABLE IF EXISTS public.assistance_requests CASCADE;
    DROP TABLE IF EXISTS public.adviser_profiles CASCADE;
    DROP TABLE IF EXISTS public.village_complaints CASCADE;
    DROP TABLE IF EXISTS public.public_fund_records CASCADE;
    DROP TABLE IF EXISTS public.gram_sabha_meetings CASCADE;
    DROP TABLE IF EXISTS public.village_announcements CASCADE;
    DROP TABLE IF EXISTS public.scheme_bookmarks CASCADE;
    DROP TABLE IF EXISTS public.government_schemes CASCADE;
    DROP TABLE IF EXISTS public.crop_transactions CASCADE;
    DROP TABLE IF EXISTS public.crop_price_listings CASCADE;
    DROP TABLE IF EXISTS public.crops CASCADE;

    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'locations'
    ) AND NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'locations' AND column_name = 'country'
    ) THEN
        DROP TABLE public.locations CASCADE;
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'jobs'
    ) AND NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'jobs' AND column_name = 'owner_id'
    ) THEN
        DROP TABLE IF EXISTS public.job_applications CASCADE;
        DROP TABLE public.jobs CASCADE;
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'job_applications'
    ) AND NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'job_applications' AND column_name = 'application_type'
    ) THEN
        DROP TABLE public.job_applications CASCADE;
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'user_roles'
    ) AND NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'user_roles' AND column_name = 'is_active'
    ) THEN
        DROP TABLE public.user_roles CASCADE;
    END IF;

    DROP TABLE IF EXISTS public.profiles CASCADE;
END $$;

-- 1. USERS TABLE
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    age INT CHECK (age IS NULL OR (age >= 14 AND age <= 110)),
    phone_number TEXT,
    email TEXT UNIQUE,
    country TEXT NOT NULL DEFAULT 'India',
    state TEXT NOT NULL DEFAULT 'Tamil Nadu',
    district TEXT NOT NULL DEFAULT '',
    taluk TEXT NOT NULL DEFAULT '',
    panchayat TEXT NOT NULL DEFAULT '',
    preferred_language TEXT NOT NULL DEFAULT 'ta',
    fcm_token TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. USER ROLES TABLE (Multi-role citizen accounts without re-login)
CREATE TABLE IF NOT EXISTS public.user_roles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    role TEXT NOT NULL CHECK (role IN ('trader', 'owner', 'worker')),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(user_id, role)
);

-- 3. OFFICIAL LGD LOCATIONS MASTER (Only permitted preloaded data)
CREATE TABLE IF NOT EXISTS public.locations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    lgd_code TEXT UNIQUE,
    country TEXT NOT NULL DEFAULT 'India',
    state TEXT NOT NULL DEFAULT 'Tamil Nadu',
    district TEXT NOT NULL,
    taluk TEXT NOT NULL,
    panchayat_village TEXT NOT NULL,
    pincode TEXT,
    is_verified_lgd BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(country, state, district, taluk, panchayat_village)
);

-- 4. TRADER PROFILES
CREATE TABLE IF NOT EXISTS public.trader_profiles (
    user_id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
    shop_name TEXT,
    district TEXT NOT NULL,
    taluk TEXT NOT NULL,
    panchayat TEXT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. CROP PRICES (Shared database-driven price records; written by Traders, read-only for Owner/Worker)
CREATE TABLE IF NOT EXISTS public.crop_prices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trader_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    trader_name TEXT NOT NULL,
    crop_name TEXT NOT NULL,
    unit TEXT NOT NULL CHECK (unit IN ('kg', 'quintal', 'ton', 'bag')),
    quality_1_price NUMERIC(12, 2) NOT NULL CHECK (quality_1_price > 0),
    quality_2_price NUMERIC(12, 2) NOT NULL CHECK (quality_2_price > 0),
    quality_3_price NUMERIC(12, 2) NOT NULL CHECK (quality_3_price > 0),
    district TEXT NOT NULL,
    taluk TEXT NOT NULL,
    panchayat TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. PRICE HISTORY (7-day & 30-day crop-wise tracking)
CREATE TABLE IF NOT EXISTS public.price_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    crop_price_id UUID NOT NULL REFERENCES public.crop_prices(id) ON DELETE CASCADE,
    trader_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    crop_name TEXT NOT NULL,
    unit TEXT NOT NULL CHECK (unit IN ('kg', 'quintal', 'ton', 'bag')),
    quality_1_price NUMERIC(12, 2) NOT NULL,
    quality_2_price NUMERIC(12, 2) NOT NULL,
    quality_3_price NUMERIC(12, 2) NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. AGRICULTURAL JOBS (Posted by Land Owners)
CREATE TABLE IF NOT EXISTS public.jobs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    work_type TEXT NOT NULL,
    workers_needed INT NOT NULL CHECK (workers_needed > 0),
    workers_hired INT NOT NULL DEFAULT 0 CHECK (workers_hired >= 0),
    days_count INT NOT NULL CHECK (days_count > 0),
    start_date DATE NOT NULL,
    daily_wage NUMERIC(10, 2) NOT NULL CHECK (daily_wage > 0),
    working_hours TEXT NOT NULL,
    food_available BOOLEAN NOT NULL DEFAULT FALSE,
    transport_available BOOLEAN NOT NULL DEFAULT FALSE,
    district TEXT NOT NULL,
    taluk TEXT NOT NULL,
    panchayat_location TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'partially_filled', 'full', 'closed')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. WORKER GROUPS
CREATE TABLE IF NOT EXISTS public.groups (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    leader_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    leader_name TEXT NOT NULL,
    group_size INT NOT NULL CHECK (group_size >= 2),
    member_details TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. JOB APPLICATIONS (Individual or Group)
CREATE TABLE IF NOT EXISTS public.job_applications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    job_id UUID NOT NULL REFERENCES public.jobs(id) ON DELETE CASCADE,
    worker_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    application_type TEXT NOT NULL CHECK (application_type IN ('individual', 'group')),
    group_id UUID REFERENCES public.groups(id) ON DELETE SET NULL,
    group_leader_name TEXT,
    group_size INT NOT NULL DEFAULT 1 CHECK (group_size >= 1),
    member_details TEXT,
    share_contact_consent BOOLEAN NOT NULL DEFAULT FALSE,
    contact_phone TEXT,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'rejected')),
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(job_id, worker_id)
);

-- 10. WORKER AVAILABILITY ("I'm Free / Need Work" -> Free Workers Board)
CREATE TABLE IF NOT EXISTS public.worker_availability (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    worker_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    worker_name TEXT NOT NULL,
    available_from DATE NOT NULL,
    available_to DATE NOT NULL,
    work_type TEXT NOT NULL,
    is_group BOOLEAN NOT NULL DEFAULT FALSE,
    group_size INT NOT NULL DEFAULT 1 CHECK (group_size >= 1),
    district TEXT NOT NULL,
    taluk TEXT NOT NULL,
    panchayat TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 11. RATINGS
CREATE TABLE IF NOT EXISTS public.ratings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    reviewer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    target_user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    score INT NOT NULL CHECK (score BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 12. NOTIFICATIONS
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    type TEXT NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 13. REPORTS
CREATE TABLE IF NOT EXISTS public.reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    reporter_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    target_type TEXT NOT NULL,
    target_id UUID NOT NULL,
    reason TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- INDEXES FOR LOCATION-SCOPED & PERFORMANCE QUERIES
CREATE INDEX IF NOT EXISTS idx_locations_hierarchy ON public.locations(country, state, district, taluk, panchayat_village);
CREATE INDEX IF NOT EXISTS idx_crop_prices_location ON public.crop_prices(taluk, panchayat, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_crop_prices_trader ON public.crop_prices(trader_id);
CREATE INDEX IF NOT EXISTS idx_price_history_crop ON public.price_history(crop_price_id, recorded_at DESC);
CREATE INDEX IF NOT EXISTS idx_jobs_location ON public.jobs(district, taluk, panchayat_location, status);
CREATE INDEX IF NOT EXISTS idx_job_apps_job ON public.job_applications(job_id);
CREATE INDEX IF NOT EXISTS idx_job_apps_worker ON public.job_applications(worker_id);
CREATE INDEX IF NOT EXISTS idx_worker_avail_location ON public.worker_availability(taluk, panchayat, available_from);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id, is_read, created_at DESC);
