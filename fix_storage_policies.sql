-- UpdaterX - Complete Storage Policies Fix
-- Run this SQL in your Supabase SQL Editor

-- ============================================
-- SCREENSHOTS BUCKET - Full access for anon
-- ============================================
CREATE POLICY "screenshots_insert" ON storage.objects
    FOR INSERT TO anon WITH CHECK (bucket_id = 'screenshots');

CREATE POLICY "screenshots_select" ON storage.objects
    FOR SELECT TO anon USING (bucket_id = 'screenshots');

CREATE POLICY "screenshots_update" ON storage.objects
    FOR UPDATE TO anon USING (bucket_id = 'screenshots');

CREATE POLICY "screenshots_delete" ON storage.objects
    FOR DELETE TO anon USING (bucket_id = 'screenshots');

-- ============================================
-- AUDIO-RECORDINGS BUCKET - Full access for anon
-- ============================================
CREATE POLICY "audio_insert" ON storage.objects
    FOR INSERT TO anon WITH CHECK (bucket_id = 'audio-recordings');

CREATE POLICY "audio_select" ON storage.objects
    FOR SELECT TO anon USING (bucket_id = 'audio-recordings');

CREATE POLICY "audio_update" ON storage.objects
    FOR UPDATE TO anon USING (bucket_id = 'audio-recordings');

CREATE POLICY "audio_delete" ON storage.objects
    FOR DELETE TO anon USING (bucket_id = 'audio-recordings');

-- ============================================
-- SCREEN-RECORDINGS BUCKET - Full access for anon
-- ============================================
CREATE POLICY "screen_insert" ON storage.objects
    FOR INSERT TO anon WITH CHECK (bucket_id = 'screen-recordings');

CREATE POLICY "screen_select" ON storage.objects
    FOR SELECT TO anon USING (bucket_id = 'screen-recordings');

CREATE POLICY "screen_update" ON storage.objects
    FOR UPDATE TO anon USING (bucket_id = 'screen-recordings');

CREATE POLICY "screen_delete" ON storage.objects
    FOR DELETE TO anon USING (bucket_id = 'screen-recordings');

-- Done! All storage operations should now work.
