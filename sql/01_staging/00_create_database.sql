-- =====================================================================
-- University Campus Alliance - create the integration database
-- Owner: Guilherme
-- Run in pgAdmin connected to the default 'postgres' database
-- (CREATE DATABASE cannot run inside alliance_db itself).
-- =====================================================================

CREATE DATABASE alliance_db
    WITH ENCODING = 'UTF8'
    TEMPLATE = template0;

COMMENT ON DATABASE alliance_db IS
    'University Alliance: staging, integration, data warehouse and security layers';
