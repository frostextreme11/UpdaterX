-- UpdaterX Supabase Database Schema
-- Run this SQL in your Supabase SQL Editor

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- DEVICES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS devices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    device_name TEXT NOT NULL,
    custom_name TEXT,
    battery_level INTEGER DEFAULT 0 CHECK (battery_level >= 0 AND battery_level <= 100),
    last_seen TIMESTAMPTZ DEFAULT NOW(),
    is_online BOOLEAN DEFAULT FALSE,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for faster lookups
CREATE INDEX IF NOT EXISTS idx_devices_last_seen ON devices(last_seen DESC);
CREATE INDEX IF NOT EXISTS idx_devices_is_online ON devices(is_online);

-- ============================================
-- COMMANDS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS commands (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    device_id UUID REFERENCES devices(id) ON DELETE CASCADE,
    command_type TEXT NOT NULL CHECK (command_type IN ('screenshot', 'audio', 'screen_record', 'location')),
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'executing', 'completed', 'failed')),
    result_url TEXT,
    duration INTEGER DEFAULT 10,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

-- Index for efficient command polling
CREATE INDEX IF NOT EXISTS idx_commands_device_status ON commands(device_id, status);
CREATE INDEX IF NOT EXISTS idx_commands_created_at ON commands(created_at DESC);

-- ============================================
-- STORAGE BUCKETS (Create via Supabase Dashboard)
-- ============================================
-- 1. Go to Storage in Supabase Dashboard
-- 2. Create these buckets:
--    - screenshots (public)
--    - audio-recordings (public)
--    - screen-recordings (public)

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================
-- Enable RLS
ALTER TABLE devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE commands ENABLE ROW LEVEL SECURITY;

-- Policy for authenticated users (admins) - full access
CREATE POLICY "Admins can view all devices" ON devices
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "Admins can update devices" ON devices
    FOR UPDATE TO authenticated USING (true);

CREATE POLICY "Admins can insert devices" ON devices
    FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Admins can view all commands" ON commands
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "Admins can insert commands" ON commands
    FOR INSERT TO authenticated WITH CHECK (true);

CREATE POLICY "Admins can update commands" ON commands
    FOR UPDATE TO authenticated USING (true);

-- Policy for anon (device clients) - limited access
CREATE POLICY "Devices can update their own status" ON devices
    FOR UPDATE TO anon USING (true);

CREATE POLICY "Devices can insert themselves" ON devices
    FOR INSERT TO anon WITH CHECK (true);

CREATE POLICY "Devices can view their commands" ON commands
    FOR SELECT TO anon USING (true);

CREATE POLICY "Devices can update command status" ON commands
    FOR UPDATE TO anon USING (true);

-- ============================================
-- ADMIN USER CREATION
-- ============================================
-- Create an admin user via Supabase Auth:
-- 1. Go to Authentication > Users in Supabase Dashboard
-- 2. Click "Add user"
-- 3. Enter email and password
-- 4. This user can log into the UpdaterX app as admin

-- ============================================
-- REAL-TIME SUBSCRIPTIONS
-- ============================================
-- Enable real-time for devices table
ALTER PUBLICATION supabase_realtime ADD TABLE devices;
ALTER PUBLICATION supabase_realtime ADD TABLE commands;
