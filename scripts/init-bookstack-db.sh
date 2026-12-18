#!/bin/sh
set -eu

bookstack_password=$(cat /run/secrets/bookstack_db)
MYSQL_PWD=$(cat /run/secrets/db_root)
export MYSQL_PWD

mariadb --host=db --user=root <<SQL
CREATE DATABASE IF NOT EXISTS bookstack;
CREATE USER IF NOT EXISTS 'bookstack'@'%' IDENTIFIED BY '$bookstack_password';
GRANT ALL PRIVILEGES ON bookstack.* TO 'bookstack'@'%';
SQL
