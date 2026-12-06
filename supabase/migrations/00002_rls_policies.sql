-- ====================================================================
-- UZHAVAN360 Row Level Security (RLS) Policies (Migration 00002)
-- ====================================================================

-- 1. USERS RLS
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view authenticated profiles without exposing unconsented phone" ON public.users;
DROP POLICY IF EXISTS "Users can view authenticated profiles" ON public.users;
CREATE POLICY "Users can view authenticated profiles"
ON public.users FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;
CREATE POLICY "Users can insert own profile"
ON public.users FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update own profile" ON public.users;
CREATE POLICY "Users can update own profile"
ON public.users FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- 2. USER ROLES RLS
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own roles" ON public.user_roles;
CREATE POLICY "Users can view own roles"
ON public.user_roles FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can manage own roles" ON public.user_roles;
CREATE POLICY "Users can manage own roles"
ON public.user_roles FOR ALL
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id AND role IN ('trader', 'owner', 'worker'));

-- 3. LOCATIONS MASTER RLS (Read-only for everyone)
ALTER TABLE public.locations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Locations are readable by authenticated and anon users" ON public.locations;
DROP POLICY IF EXISTS "Locations are readable by all users" ON public.locations;
CREATE POLICY "Locations are readable by all users"
ON public.locations FOR SELECT
TO anon, authenticated
USING (true);

-- 4. TRADER PROFILES RLS
ALTER TABLE public.trader_profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Trader profiles readable by authenticated users" ON public.trader_profiles;
CREATE POLICY "Trader profiles readable by authenticated users"
ON public.trader_profiles FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Traders manage own trader profile" ON public.trader_profiles;
CREATE POLICY "Traders manage own trader profile"
ON public.trader_profiles FOR ALL
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- 5. CROP PRICES RLS (Only Traders insert/update/delete; Owner & Worker read-only)
ALTER TABLE public.crop_prices ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read crop prices" ON public.crop_prices;
CREATE POLICY "Authenticated users can read crop prices"
ON public.crop_prices FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Only Traders can insert crop prices" ON public.crop_prices;
CREATE POLICY "Only Traders can insert crop prices"
ON public.crop_prices FOR INSERT
TO authenticated
WITH CHECK (
    auth.uid() = trader_id AND
    EXISTS (
        SELECT 1 FROM public.user_roles
        WHERE user_id = auth.uid() AND role = 'trader' AND is_active = TRUE
    )
);

DROP POLICY IF EXISTS "Only Traders can update own crop prices" ON public.crop_prices;
CREATE POLICY "Only Traders can update own crop prices"
ON public.crop_prices FOR UPDATE
TO authenticated
USING (auth.uid() = trader_id)
WITH CHECK (auth.uid() = trader_id);

DROP POLICY IF EXISTS "Only Traders can delete own crop prices" ON public.crop_prices;
CREATE POLICY "Only Traders can delete own crop prices"
ON public.crop_prices FOR DELETE
TO authenticated
USING (auth.uid() = trader_id);

-- 6. PRICE HISTORY RLS
ALTER TABLE public.price_history ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read price history" ON public.price_history;
CREATE POLICY "Authenticated users can read price history"
ON public.price_history FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Traders insert own price history" ON public.price_history;
CREATE POLICY "Traders insert own price history"
ON public.price_history FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = trader_id);

-- 7. JOBS RLS
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can view jobs" ON public.jobs;
CREATE POLICY "Authenticated users can view jobs"
ON public.jobs FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Owners can create jobs" ON public.jobs;
CREATE POLICY "Owners can create jobs"
ON public.jobs FOR INSERT
TO authenticated
WITH CHECK (
    auth.uid() = owner_id AND
    EXISTS (
        SELECT 1 FROM public.user_roles
        WHERE user_id = auth.uid() AND role = 'owner' AND is_active = TRUE
    )
);

DROP POLICY IF EXISTS "Owners can update own jobs" ON public.jobs;
CREATE POLICY "Owners can update own jobs"
ON public.jobs FOR UPDATE
TO authenticated
USING (auth.uid() = owner_id);

DROP POLICY IF EXISTS "Owners can delete own jobs" ON public.jobs;
CREATE POLICY "Owners can delete own jobs"
ON public.jobs FOR DELETE
TO authenticated
USING (auth.uid() = owner_id);

-- 8. GROUPS & JOB APPLICATIONS RLS
ALTER TABLE public.groups ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can view groups" ON public.groups;
CREATE POLICY "Authenticated users can view groups"
ON public.groups FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Workers can create own groups" ON public.groups;
CREATE POLICY "Workers can create own groups"
ON public.groups FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = leader_id);

ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Workers and job owners can view applications" ON public.job_applications;
CREATE POLICY "Workers and job owners can view applications"
ON public.job_applications FOR SELECT
TO authenticated
USING (
    auth.uid() = worker_id OR
    EXISTS (
        SELECT 1 FROM public.jobs
        WHERE jobs.id = job_applications.job_id AND jobs.owner_id = auth.uid()
    )
);

DROP POLICY IF EXISTS "Workers can apply for jobs" ON public.job_applications;
CREATE POLICY "Workers can apply for jobs"
ON public.job_applications FOR INSERT
TO authenticated
WITH CHECK (
    auth.uid() = worker_id AND
    EXISTS (
        SELECT 1 FROM public.user_roles
        WHERE user_id = auth.uid() AND role = 'worker' AND is_active = TRUE
    )
);

DROP POLICY IF EXISTS "Job owners and applicants can update applications" ON public.job_applications;
CREATE POLICY "Job owners and applicants can update applications"
ON public.job_applications FOR UPDATE
TO authenticated
USING (
    auth.uid() = worker_id OR
    EXISTS (
        SELECT 1 FROM public.jobs
        WHERE jobs.id = job_applications.job_id AND jobs.owner_id = auth.uid()
    )
);

-- 9. WORKER AVAILABILITY RLS
ALTER TABLE public.worker_availability ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can view worker availability" ON public.worker_availability;
CREATE POLICY "Authenticated users can view worker availability"
ON public.worker_availability FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Workers can manage own availability" ON public.worker_availability;
CREATE POLICY "Workers can manage own availability"
ON public.worker_availability FOR ALL
TO authenticated
USING (auth.uid() = worker_id)
WITH CHECK (auth.uid() = worker_id);

-- 10. RATINGS, NOTIFICATIONS, REPORTS RLS
ALTER TABLE public.ratings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Authenticated users can view ratings" ON public.ratings;
CREATE POLICY "Authenticated users can view ratings" ON public.ratings FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Users can create own ratings" ON public.ratings;
CREATE POLICY "Users can create own ratings" ON public.ratings FOR INSERT TO authenticated WITH CHECK (auth.uid() = reviewer_id);

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can manage own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can view and update own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Authenticated users can create notifications" ON public.notifications;
CREATE POLICY "Users can view and update own notifications"
ON public.notifications FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can update own notifications"
ON public.notifications FOR UPDATE TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Authenticated users can create notifications"
ON public.notifications FOR INSERT TO authenticated WITH CHECK (true);

ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can create and view own reports" ON public.reports;
CREATE POLICY "Users can create and view own reports" ON public.reports FOR ALL TO authenticated USING (auth.uid() = reporter_id) WITH CHECK (auth.uid() = reporter_id);
