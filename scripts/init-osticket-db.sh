#!/bin/sh
set -eu

osticket_password=$(cat /run/secrets/osticket_db)
MYSQL_PWD=$(cat /run/secrets/db_root)
export MYSQL_PWD

mariadb --host=db --user=root <<SQL
CREATE DATABASE IF NOT EXISTS osticket;
CREATE USER IF NOT EXISTS 'osticket'@'%' IDENTIFIED BY '$osticket_password';
GRANT ALL PRIVILEGES ON osticket.* TO 'osticket'@'%';
SQL
