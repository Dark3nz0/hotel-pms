#!/bin/sh
# Runs once, on first start of an empty data volume (docker-entrypoint-initdb.d).
# Creates one login role per component so each gets its own connection limit and timeouts (bulkhead).
# Table privileges are granted by the migrations that create the tables (not here).
set -eu

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<SQL
-- schema owner, used only by Flyway. Owners bypass row-level security, so applications must never use it.
create role pms_migrator login password '${PMS_MIGRATOR_PASSWORD}' connection limit 5;
grant create on database ${POSTGRES_DB} to pms_migrator;

-- component roles: non-owner, so row-level security applies
create role pms_api            login password '${PMS_API_PASSWORD}'           connection limit 30;
create role pms_outbox         login password '${PMS_OUTBOX_PASSWORD}'        connection limit 5;
create role pms_cfdi           login password '${PMS_CFDI_PASSWORD}'          connection limit 8;
create role pms_channels       login password '${PMS_CHANNELS_PASSWORD}'      connection limit 8;
create role pms_notifications  login password '${PMS_NOTIFICATIONS_PASSWORD}' connection limit 5;
create role pms_night_audit    login password '${PMS_NIGHT_AUDIT_PASSWORD}'   connection limit 5;

-- per-role timeouts so one slow component cannot hold locks or connections forever
alter role pms_api           set statement_timeout = '15s';
alter role pms_api           set idle_in_transaction_session_timeout = '30s';
alter role pms_outbox        set statement_timeout = '10s';
alter role pms_cfdi          set statement_timeout = '30s';
alter role pms_channels      set statement_timeout = '30s';
alter role pms_notifications set statement_timeout = '15s';
alter role pms_night_audit   set statement_timeout = '10min';
alter role pms_night_audit   set idle_in_transaction_session_timeout = '5min';
SQL
