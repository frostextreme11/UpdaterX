-- UpdaterX - Database Migration: Add Camera Command Types
-- Run this SQL in your Supabase SQL Editor

-- ============================================
-- Drop the old check constraint and add new one with camera types
-- ============================================
ALTER TABLE commands DROP CONSTRAINT IF EXISTS commands_command_type_check;

ALTER TABLE commands ADD CONSTRAINT commands_command_type_check 
    CHECK (command_type IN ('screenshot', 'audio', 'screen_record', 'location', 'front_camera', 'rear_camera'));

-- Done! Camera commands should now work.
