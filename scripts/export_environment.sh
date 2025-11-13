#!/usr/bin/env bash
# export_environment.sh
#
# Ejecutar en el EQUIPO ANTIGUO.
# Crea una copia completa del entorno: inventario del sistema,
# configuraciones, ajustes de aplicaciones y volcado de bases de datos.
#
# Uso:
#   ./export_environment.sh
#     -> exporta en $HOME
#
#   ./export_environment.sh /ruta/al/destino
#     -> exporta en /ruta/al/destino (por ejemplo una unidad externa)
#
#   ./export_environment.sh --dry-run
#   ./export_environment.sh -n
#     -> solo calcula el espacio necesario y comprueba si hay espacio, sin exportar nada
#
#   ./export_environment.sh --dry-run /ruta/al/destino
#   ./export_environment.sh -n /ruta/al/destino
#     -> lo mismo, pero usando otra ruta de destino

########################################
# 0. PARÁMETROS: DESTINO + DRY-RUN
########################################

DRY_RUN=false
DEST_ROOT="$HOME"

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n)
      DRY_RUN=true
      ;;
    *)
      DEST_ROOT="$arg"
      ;;
  esac
done

if [ ! -d "$DEST_ROOT" ]; then
  echo "ERROR: El directorio de destino no existe: $DEST_ROOT"
  echo "       Créalo primero (por ejemplo, monta la unidad externa) y vuelve a ejecutar el script."
  exit 1
fi

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
HOST=$(hostname)
BASE_DIR="$DEST_ROOT/environment_backup_${HOST}_${TIMESTAMP}"

echo "Destino previsto del backup: $BASE_DIR"

########################################
# 1. CÁLCULO Y COMPROBACIÓN DE ESPACIO
########################################
# Estimamos el tamaño de varios directorios clave y aplicamos
# un factor de seguridad. Si no hay espacio suficiente, abortamos.

echo
echo "Calculando estimación de espacio necesario..."

estimate_kb=0

add_dir_size_if_exists() {
  local dir="$1"
  if [ -d "$dir" ]; then
    local size
    size=$(du -sk "$dir" 2>/dev/null | awk '{print $1}')
    estimate_kb=$((estimate_kb + size))
  fi
}

# Directorios de configuración y datos relevantes
add_dir_size_if_exists "/etc/apache2"
add_dir_size_if_exists "/etc/php"
add_dir_size_if_exists "/etc/mysql"
add_dir_size_if_exists "/etc/letsencrypt"
add_dir_size_if_exists "/var/lib/mysql"      # aproximación del tamaño del dump
add_dir_size_if_exists "/usr/local/crashplan"
add_dir_size_if_exists "/var/lib/crashplan"
add_dir_size_if_exists "$HOME/.config"
add_dir_size_if_exists "$HOME/.local/share"
add_dir_size_if_exists "$HOME/.ssh"

# Factor de seguridad x2 (por si acaso: archivos extra, logs, etc.)
SAFETY_FACTOR=2
required_kb=$((estimate_kb * SAFETY_FACTOR))

# Espacio disponible en la partición del destino (en KB)
avail_kb=$(df -Pk "$DEST_ROOT" | awk 'NR==2 {print $4}')

echo "Tamaño estimado (sin comprimir) de datos relevantes : ${estimate_kb} KB"
echo "Espacio requerido con factor de seguridad (x${SAFETY_FACTOR}): ${required_kb} KB"
echo "Espacio disponible en la partición de destino       : ${avail_kb} KB"

if [ "$avail_kb" -lt "$required_kb" ]; then
  echo
  echo "ERROR: No hay espacio suficiente en la partición de destino."
  echo "       Requerido (aprox.): ${required_kb} KB"
  echo "       Disponible        : ${avail_kb} KB"
  echo "       Libera espacio o elige otra unidad (por ejemplo, una unidad externa) y vuelve a intentarlo."
  exit 1
fi

echo
echo "OK: Parece haber espacio suficiente."

if $DRY_RUN; then
  echo
  echo "Modo dry-run activado: no se creará ningún backup."
  echo "Puedes ejecutar de nuevo SIN --dry-run para hacer la exportación real."
  exit 0
fi

########################################
# 2. CREAR DIRECTORIO BASE DEL BACKUP
########################################

mkdir -p "$BASE_DIR"
echo
echo "Exportando inventario completo a $BASE_DIR"

########################################
# 3. INFORMACIÓN DEL SISTEMA
########################################

{
  echo "=== lsb_release ==="
  lsb_release -a 2>/dev/null || true
  echo
  echo "=== uname ==="
  uname -a
} > "$BASE_DIR/system_info.txt"

########################################
# 4. PAQUETES INSTALADOS (APT, SNAP, FLATPAK)
########################################

dpkg-query -W -f='${binary:Package}\t${Version}\n' > "$BASE_DIR/packages_all.txt"
apt-mark showmanual > "$BASE_DIR/packages_manual.txt" || true

mkdir -p "$BASE_DIR/apps"

if command -v snap &>/dev/null; then
  snap list > "$BASE_DIR/apps/snaps_list.txt"
fi

if command -v flatpak &>/dev/null; then
  flatpak list --app > "$BASE_DIR/apps/flatpak_list.txt"
fi

find "$HOME" -maxdepth 4 -type f -iname "*.AppImage" > "$BASE_DIR/apps/appimages.txt" 2>/dev/null || true

ls -R /opt > "$BASE_DIR/apps/opt_tree.txt" 2>/dev/null || true
ls -R /usr/local/bin > "$BASE_DIR/apps/usr_local_bin_tree.txt" 2>/dev/null || true
ls -R /usr/local/share > "$BASE_DIR/apps/usr_local_share_tree.txt" 2>/dev/null || true

cp /var/log/apt/history.log "$BASE_DIR/apps/apt_history.log" 2>/dev/null || true

########################################
# 5. LAMP (APACHE, PHP, MYSQL/MARIADB)
########################################

mkdir -p "$BASE_DIR/lamp"

if command -v apache2ctl &>/dev/null; then
  apache2ctl -V > "$BASE_DIR/lamp/apache_version.txt" 2>/dev/null || true
  apache2ctl -M > "$BASE_DIR/lamp/apache_modules.txt" 2>/dev/null || true
  ls -R /etc/apache2 > "$BASE_DIR/lamp/apache_tree.txt" 2>/dev/null || true
  echo "Creando backup de /etc/apache2..."
  tar -czf "$BASE_DIR/etc_apache2.tar.gz" /etc/apache2 2>/dev/null || echo "No se pudo empaquetar /etc/apache2"
fi

if command -v php &>/dev/null; then
  php -v > "$BASE_DIR/lamp/php_version.txt"
  php -m > "$BASE_DIR/lamp/php_modules.txt"
  php -i > "$BASE_DIR/lamp/php_info.txt" 2>/dev/null || true
  echo "Creando backup de /etc/php..."
  tar -czf "$BASE_DIR/etc_php.tar.gz" /etc/php 2>/dev/null || echo "No se pudo empaquetar /etc/php"
fi

if command -v mysql &>/dev/null; then
  mysql --version > "$BASE_DIR/lamp/mysql_version.txt" 2>/dev/null || true
  mysql -e "SHOW DATABASES;" > "$BASE_DIR/lamp/mysql_databases.txt" 2>/dev/null || true

  echo "Volcando TODAS las bases de datos MySQL (te pedirá la contraseña de root si aplica)..."
  mysqldump -u root -p --all-databases > "$BASE_DIR/mysql_all_databases.sql" 2>/dev/null || echo "No se pudo crear el volcado de MySQL"

  echo "Creando backup de /etc/mysql..."
  tar -czf "$BASE_DIR/etc_mysql.tar.gz" /etc/mysql 2>/dev/null || echo "No se pudo empaquetar /etc/mysql"
fi

if [ -d /etc/letsencrypt ]; then
  echo "Creando backup de /etc/letsencrypt..."
  tar -czf "$BASE_DIR/etc_letsencrypt.tar.gz" /etc/letsencrypt 2>/dev/null || echo "No se pudo empaquetar /etc/letsencrypt"
fi

########################################
# 6. PYTHON, NODE, NVM
########################################

mkdir -p "$BASE_DIR/python"

if command -v python3 &>/dev/null; then
  python3 --version > "$BASE_DIR/python/version.txt"
  python3 -m pip freeze > "$BASE_DIR/python/pip_global.txt" 2>/dev/null || true
fi

mkdir -p "$BASE_DIR/node"

if command -v node &>/dev/null; then
  node -v > "$BASE_DIR/node/node_version.txt"
fi

if command -v npm &>/dev/null; then
  npm -v > "$BASE_DIR/node/npm_version.txt"
  npm -g list --depth=0 > "$BASE_DIR/node/npm_global.txt" 2>/dev/null || true
fi

if command -v nvm &>/dev/null; then
  nvm ls > "$BASE_DIR/node/nvm_ls.txt" 2>/dev/null || true
fi

########################################
# 7. DOCKER
########################################

mkdir -p "$BASE_DIR/docker"

if command -v docker &>/dev/null; then
  docker --version > "$BASE_DIR/docker/version.txt"
  docker info > "$BASE_DIR/docker/info.txt" 2>/dev/null || true
  docker ps -a > "$BASE_DIR/docker/containers.txt" 2>/dev/null || true
  docker images > "$BASE_DIR/docker/images.txt" 2>/dev/null || true
  docker volume ls > "$BASE_DIR/docker/volumes.txt" 2>/dev/null || true
  docker network ls > "$BASE_DIR/docker/networks.txt" 2>/dev/null || true
fi

########################################
# 8. CRON
########################################

mkdir -p "$BASE_DIR/cron"

crontab -l > "$BASE_DIR/cron/crontab_user.txt" 2>/dev/null || true
cat /etc/crontab > "$BASE_DIR/cron/crontab_system.txt" 2>/dev/null || true
ls -R /etc/cron* > "$BASE_DIR/cron/cron_tree.txt" 2>/dev/null || true

########################################
# 9. SSH Y SEGURIDAD BÁSICA
########################################

mkdir -p "$BASE_DIR/security"
cp -rf "$HOME/.ssh" "$BASE_DIR/security/ssh" 2>/dev/null || true

########################################
# 10. FUNCIÓN copy_if_exists (¡ANTES DE USARLA!)
########################################

copy_if_exists() {
  # $1: origen (directorio), $2: destino
  if [ -d "$1" ]; then
    cp -r "$1" "$2"
  fi
}

########################################
# 11. CONFIGURACIÓN DE APLICACIONES
########################################

mkdir -p "$BASE_DIR/configs"

copy_if_exists "$HOME/.config/google-chrome" "$BASE_DIR/configs/google-chrome"
copy_if_exists "$HOME/.config/keepassxc" "$BASE_DIR/configs/keepassxc"
copy_if_exists "$HOME/.local/share/keepassxc" "$BASE_DIR/configs/keepassxc_share"

# PHPStorm 2025.x
for d in "$HOME"/.config/JetBrains/PhpStorm2025.*; do
  [ -d "$d" ] && cp -r "$d" "$BASE_DIR/configs/"
done
for d in "$HOME"/.local/share/JetBrains/PhpStorm2025.*; do
  [ -d "$d" ] && cp -r "$d" "$BASE_DIR/configs/"
done

copy_if_exists "$HOME/.config/Slack" "$BASE_DIR/configs/Slack"
copy_if_exists "$HOME/.warp" "$BASE_DIR/configs/warp"
copy_if_exists "$HOME/.config/warp" "$BASE_DIR/configs/warp_config"
copy_if_exists "$HOME/.local/share/DBeaverData" "$BASE_DIR/configs/DBeaverData"
copy_if_exists "$HOME/.config/Postman" "$BASE_DIR/configs/Postman"
copy_if_exists "$HOME/.local/share/Postman" "$BASE_DIR/configs/Postman_share"
copy_if_exists "$HOME/.thunderbird" "$BASE_DIR/configs/thunderbird"
copy_if_exists "$HOME/.mozilla/thunderbird" "$BASE_DIR/configs/thunderbird_mozilla"

if [ -d "/usr/local/crashplan" ]; then
  tar -czf "$BASE_DIR/crashplan_usr_local.tar.gz" /usr/local/crashplan 2>/dev/null || echo "No se pudo empaquetar /usr/local/crashplan"
fi
if [ -d "/var/lib/crashplan" ]; then
  tar -czf "$BASE_DIR/crashplan_var_lib.tar.gz" /var/lib/crashplan 2>/dev/null || echo "No se pudo empaquetar /var/lib/crashplan"
fi
copy_if_exists "$HOME/.config/CrashPlan" "$BASE_DIR/configs/CrashPlan_home"

########################################
# 12. DOTFILES
########################################

mkdir -p "$BASE_DIR/dotfiles"
cp -f "$HOME"/.bash* "$BASE_DIR/dotfiles/" 2>/dev/null || true
cp -f "$HOME/.zshrc" "$BASE_DIR/dotfiles/" 2>/dev/null || true
cp -f "$HOME/.gitconfig" "$BASE_DIR/dotfiles/" 2>/dev/null || true

########################################
# 13. TARBALL FINAL
########################################

tar -czf "${BASE_DIR}.tar.gz" -C "$DEST_ROOT" "$(basename "$BASE_DIR")"

echo "===================================================="
echo "Backup creado:"
echo "  ${BASE_DIR}.tar.gz"
echo "Copia este archivo al equipo nuevo o a una unidad segura."
echo "===================================================="

