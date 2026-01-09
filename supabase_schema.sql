-- UpdaterX / Xiaomi Updater - Supabase Database Schema
-- Run this SQL in your Supabase SQL Editor

-- ============================================
-- STEP 1: Enable UUID extension
-- ============================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- STEP 2: Drop existing tables (if recreating)
-- ============================================
-- DROP TABLE IF EXISTS commands;
-- DROP TABLE IF EXISTS devices;

-- ============================================
-- STEP 3: Create DEVICES table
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
-- STEP 4: Create COMMANDS table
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
-- STEP 5: Enable RLS (Row Level Security)
-- ============================================
ALTER TABLE devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE commands ENABLE ROW LEVEL SECURITY;

-- ============================================
-- STEP 6: Create PERMISSIVE policies for anon
-- (This allows devices to register themselves)
-- ============================================

-- Allow anyone to SELECT devices
CREATE POLICY "Allow all to read devices" ON devices
    FOR SELECT USING (true);

-- Allow anyone to INSERT devices (for device registration)
CREATE POLICY "Allow all to insert devices" ON devices
    FOR INSERT WITH CHECK (true);

-- Allow anyone to UPDATE devices (for heartbeat)
CREATE POLICY "Allow all to update devices" ON devices
    FOR UPDATE USING (true);

-- Allow anyone to SELECT commands
CREATE POLICY "Allow all to read commands" ON commands
    FOR SELECT USING (true);

-- Allow anyone to INSERT commands
CREATE POLICY "Allow all to insert commands" ON commands
    FOR INSERT WITH CHECK (true);

-- Allow anyone to UPDATE commands
CREATE POLICY "Allow all to update commands" ON commands
    FOR UPDATE USING (true);

-- ============================================
-- STEP 7: Enable Real-time subscriptions
-- ============================================
ALTER PUBLICATION supabase_realtime ADD TABLE devices;
ALTER PUBLICATION supabase_realtime ADD TABLE commands;

-- ============================================
-- DONE! 
-- Now create storage buckets in Supabase Dashboard:
-- 1. screenshots (public)
-- 2. audio-recordings (public)
-- 3. screen-recordings (public)
-- ============================================
