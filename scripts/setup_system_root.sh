#!/usr/bin/env bash
# setup_system_root.sh
#
# Ejecutar como ROOT en el EQUIPO NUEVO.
#
# Uso:
#   sudo ./setup_system_root.sh /ruta/base
#     -> busca dentro de /ruta/base un único directorio environment_backup_*
#
#   sudo ./setup_system_root.sh /ruta/base nombre_directorio_backup
#     -> usa /ruta/base/nombre_directorio_backup como BACKUP_DIR
#
# Ejemplo:
#   sudo ./setup_system_root.sh /mnt/backup
#   sudo ./setup_system_root.sh /mnt/backup environment_backup_HOST_20250101_120000

set -euo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Uso:"
  echo "  sudo $0 /ruta/base"
  echo "  sudo $0 /ruta/base nombre_directorio_backup"
  exit 1
fi

BASE_PATH="$1"
BACKUP_DIR=""

if [ ! -d "$BASE_PATH" ]; then
  echo "ERROR: La ruta base no existe: $BASE_PATH"
  exit 1
fi

if [ "$#" -eq 2 ]; then
  BACKUP_DIR="$BASE_PATH/$2"
  if [ ! -d "$BACKUP_DIR" ]; then
    echo "ERROR: El directorio de backup no existe: $BACKUP_DIR"
    exit 1
  fi
else
  # Buscar un único directorio environment_backup_* dentro de BASE_PATH
  mapfile -t matches < <(find "$BASE_PATH" -maxdepth 1 -type d -name "environment_backup_*" 2>/dev/null)

  if [ "${#matches[@]}" -eq 0 ]; then
    echo "ERROR: No se encontró ningún directorio 'environment_backup_*' en $BASE_PATH"
    exit 1
  elif [ "${#matches[@]}" -gt 1 ]; then
    echo "ERROR: Se encontraron varios directorios 'environment_backup_*' en $BASE_PATH:"
    for d in "${matches[@]}"; do
      echo "  - $d"
    done
    echo "Por favor, indica uno explícitamente:"
    echo "  sudo $0 /ruta/base nombre_directorio_backup"
    exit 1
  else
    BACKUP_DIR="${matches[0]}"
  fi
fi

echo "Usando directorio de backup: $BACKUP_DIR"


########################################
# 1. ACTUALIZAR SISTEMA
########################################

apt-get update
apt-get upgrade -y


########################################
# 2. PAQUETES BASE DE DESARROLLO
########################################

apt-get install -y build-essential curl git ca-certificates software-properties-common


########################################
# 3. INSTALAR LAMP (APACHE, PHP, MYSQL)
########################################

apt-get install -y apache2 mysql-server php libapache2-mod-php \
  php-mysql php-xml php-mbstring php-curl php-gd php-zip

a2enmod rewrite ssl headers proxy proxy_http proxy_fcgi setenvif

systemctl enable apache2
systemctl restart apache2


########################################
# 4. RESTAURAR CONFIGURACIONES DE SISTEMA
########################################

restore_if_exists() {
  [ -f "$1" ] && tar -xzf "$1" -C /
}

restore_if_exists "$BACKUP_DIR/etc_apache2.tar.gz"
restore_if_exists "$BACKUP_DIR/etc_php.tar.gz"
restore_if_exists "$BACKUP_DIR/etc_mysql.tar.gz"
restore_if_exists "$BACKUP_DIR/etc_letsencrypt.tar.gz"

systemctl restart apache2
systemctl restart mysql || true


########################################
# 5. RESTAURAR BASES DE DATOS MYSQL
########################################

if [ -f "$BACKUP_DIR/mysql_all_databases.sql" ]; then
  echo "Restaurando todas las bases de datos desde mysql_all_databases.sql..."
  mysql < "$BACKUP_DIR/mysql_all_databases.sql"
else
  echo "No se ha encontrado mysql_all_databases.sql en $BACKUP_DIR (se omite la importación)."
fi


########################################
# 6. INSTALAR DOCKER
########################################

apt-get install -y docker.io docker-compose-plugin
systemctl enable docker
systemctl start docker


########################################
# 7. INSTALAR APLICACIONES DE ESCRITORIO (APT / SNAP)
########################################

apt-get install -y keepassxc thunderbird

if command -v snap &>/dev/null; then
  snap install slack --classic
  snap install dbeaver-ce
  snap install postman
else
  echo "Snap no está disponible. Instala Slack, DBeaver y Postman manualmente."
fi


########################################
# 8. RECORDATORIO DE INSTALACIÓN MANUAL
########################################

cat <<EOF

============================================================
PASOS MANUALES PENDIENTES:

1) Instalar paquetes .deb (si los tienes guardados), por ejemplo:

   dpkg -i /ruta/a/google-chrome-stable_*.deb || apt-get -f install
   dpkg -i /ruta/a/warp-terminal_*.deb || apt-get -f install
   dpkg -i /ruta/a/crashplan-pro_*.deb || apt-get -f install

2) Si exportaste /var/www en proyectos_www.tar.gz:

   sudo tar -xzf /mnt/backup/proyectos_www.tar.gz -C /

3) A continuación, como TU USUARIO NORMAL, ejecuta:

   ./restore_user_config.sh $BASE_PATH

   (el script de usuario buscará también el directorio environment_backup_* en $BASE_PATH)
============================================================
EOF

