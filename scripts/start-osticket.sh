#!/bin/sh
set -eu

OST_DBPASS=$(cat /run/secrets/osticket_db)
OST_ADMIN_PASSWD=$(cat /run/secrets/osticket_admin)
OST_SECRET_SALT=$(cat /run/secrets/osticket_salt)
export OST_DBPASS OST_ADMIN_PASSWD OST_SECRET_SALT

touch /etc/environment
chmod 600 /etc/environment

exec /docker-entrypoint.sh
