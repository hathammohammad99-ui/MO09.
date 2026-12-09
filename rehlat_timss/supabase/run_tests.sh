#!/usr/bin/env bash
# يشغل فحص قاعدة البيانات محليا على PostgreSQL (يتطلب مستخدم postgres).
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
su postgres -c "dropdb --if-exists timss_test && createdb timss_test"
su postgres -c "psql -v ON_ERROR_STOP=1 -q -d timss_test -f $DIR/tests/00_auth_stub.sql -f $DIR/sql/01_schema.sql -f $DIR/sql/02_content.sql" 2>&1 | grep -v NOTICE || true
su postgres -c "psql -v ON_ERROR_STOP=1 -q -d timss_test -f $DIR/tests/10_behaviour.sql" 2>&1 | grep -E "ERROR|NOTICE:  (النتيجة|أخطاء)|كل الفحوصات" || true
