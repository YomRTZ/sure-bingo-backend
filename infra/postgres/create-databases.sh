#!/bin/bash
set -e
set -u

for service in $(echo $POSTGRES_MULTIPLE_DATABASES | tr ',' ' '); do
    db_name="${service}_db"
    db_user="${service}_user"
    db_pass="${service}_pass_2026"

    echo "Creating isolated DB: $db_name for user: $db_user"
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
        CREATE USER $db_user WITH PASSWORD '$db_pass';
        CREATE DATABASE $db_name OWNER $db_user;
        REVOKE ALL ON DATABASE $db_name FROM PUBLIC;
        GRANT ALL PRIVILEGES ON DATABASE $db_name TO $db_user;
EOSQL

    # Grant schema privileges inside the newly created database
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$db_name" <<-EOSQL
        GRANT ALL ON SCHEMA public TO $db_user;
        ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO $db_user;
        ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO $db_user;
EOSQL
done
