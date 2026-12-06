-- ====================================================================
-- UZHAVAN360 Official LGD Location Master (Migration 00003)
-- ONLY permitted preloaded data: Official Indian LGD administrative hierarchy.
-- Country -> State -> District -> Taluk -> Panchayat / Village.
-- Zero business data (no crops, no prices, no traders, no jobs).
-- ====================================================================

INSERT INTO public.locations (
    lgd_code,
    country,
    state,
    district,
    taluk,
    panchayat_village,
    pincode,
    is_verified_lgd
) VALUES
-- Thoothukkudi District (LGD District Code: 548) -> Kovilpatti Taluk (LGD Sub-District: 05862)
('231882', 'India', 'Tamil Nadu', 'Thoothukkudi', 'Kovilpatti', 'Idaiseval', '628716', TRUE),
('231913', 'India', 'Tamil Nadu', 'Thoothukkudi', 'Kovilpatti', 'Villiseri', '628716', TRUE),

-- Other verified LGD Taluk entries under Thoothukkudi District (LGD: 548)
('05863-HQ', 'India', 'Tamil Nadu', 'Thoothukkudi', 'Ettayapuram', 'Ettayapuram', '628902', TRUE),
('05864-HQ', 'India', 'Tamil Nadu', 'Thoothukkudi', 'Vilathikulam', 'Vilathikulam', '628907', TRUE),
('05865-HQ', 'India', 'Tamil Nadu', 'Thoothukkudi', 'Ottapidaram', 'Ottapidaram', '628401', TRUE)
ON CONFLICT (country, state, district, taluk, panchayat_village)
DO UPDATE SET
    lgd_code = EXCLUDED.lgd_code,
    pincode = EXCLUDED.pincode,
    is_verified_lgd = TRUE;
