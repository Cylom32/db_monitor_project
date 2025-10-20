#!/usr/bin/env bash
set -euo pipefail

ORACLE_IMAGE="container-registry.oracle.com/database/express:21.3.0-xe"
CONTAINER_NAME="oracle-xe-21c"
ORACLE_PWD="password"                       
PDB_NAME="XEPDB1"
HOST_PORT_SQL=1521
HOST_PORT_OEM=5500

# paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
GRANTS_SQL_HOST="${PROJECT_ROOT}/sql/grants/00_create_role_and_grants.sql"
ENV_FILE="${PROJECT_ROOT}/.env"

echo "Pulling Oracle XE 21c image..."
docker pull "${ORACLE_IMAGE}"

# start container if not exists
if ! docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}\$"; then
  echo "Starting Oracle XE 21c container..."
  docker run -d \
    --name "${CONTAINER_NAME}" \
    -p ${HOST_PORT_SQL}:1521 -p ${HOST_PORT_OEM}:5500 \
    -e ORACLE_PWD="${ORACLE_PWD}" \
    "${ORACLE_IMAGE}"
else
  echo "Container ${CONTAINER_NAME} already exists; ensuring it is running..."
  docker start "${CONTAINER_NAME}" >/dev/null
fi

# wait until DB is ready
echo "Waiting for Oracle to be ready (this can take a few minutes the first time)..."
set +e
for i in {1..60}; do
  # set READY=1 and break if ready, sending output to /dev/null and grepping logs for db
  if docker logs "${CONTAINER_NAME}" 2>&1 | grep -q "DATABASE IS READY TO USE!"; then
    echo "Oracle reports: DATABASE IS READY TO USE!"
    READY=1
    break
  fi
  sleep 5
done
set -e
if [[ "${READY:-0}" -ne 1 ]]; then
  echo "Timed out waiting for the database to be ready. Recent logs:"
  docker logs --tail 100 "${CONTAINER_NAME}" || true
  exit 1
fi

# copy 00_create_role_and_grants.sql into the container
echo "Copying grants SQL script into the container..."
docker cp "${GRANTS_SQL_HOST}" "${CONTAINER_NAME}:/tmp/00_create_role_and_grants.sql"

echo "Running grants script with sqlplus..."
docker exec -i "${CONTAINER_NAME}" bash -lc "
  echo 'Connecting with sqlplus...'
  sqlplus -s sys/${ORACLE_PWD}@${PDB_NAME} as sysdba @/tmp/00_create_role_and_grants.sql
"

# create backups directory inside container
docker exec -it oracle-xe-21c bash -lc 'mkdir -p /opt/oracle/backups && chown oracle:oinstall /opt/oracle/backups && ls -ld /opt/oracle/backups'

docker exec -it oracle-xe-21c bash -lc "sqlplus -s / as sysdba <<'SQL'
shutdown immediate;
startup mount;
alter database archivelog;
alter database open;
archive log list;
exit
SQL"

docker exec -it oracle-xe-21c bash -lc "rman target / <<'RMAN'
set echo on;
CONFIGURE CONTROLFILE AUTOBACKUP ON;
BACKUP AS COMPRESSED BACKUPSET
  DATABASE
  PLUS ARCHIVELOG
  FORMAT '/opt/oracle/backups/%d_%T_%U.bkp'
  TAG 'MANUAL_FULL';
LIST BACKUP SUMMARY;
EXIT
RMAN"

docker exec -it oracle-xe-21c bash -lc 'ls -lh /opt/oracle/backups'

# create/update .env on the HOST (not inside container)
echo "Creating .env file with Oracle connection details at ${ENV_FILE} ..."
cat <<'EOF' > "${ENV_FILE}"
ORACLE_USER=MONITOR_USER
ORACLE_PASSWORD=MoniLab_2025!
ORACLE_DSN=localhost:1521/XEPDB1
ORACLE_USER_CDB=C##MONITOR_USER
ORACLE_PASSWORD_CDB=MoniLab_2025!
ORACLE_DSN_CDB=localhost:1521/XE
EOF

# set up Python venv + requirements (on host)
echo "Setting up Python virtual environment and installing dependencies..."
cd "${PROJECT_ROOT}"
python3 -m venv .venv
# shellcheck disable=SC1091
source .venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt

echo "Running Streamlit application..."
python -m streamlit run app/streamlit_app.py
