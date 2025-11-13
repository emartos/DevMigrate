#!/usr/bin/env bash
# restore_user_config.sh
#
# Ejecutar como USUARIO NORMAL en el EQUIPO NUEVO.
#
# Uso:
#   ./restore_user_config.sh /ruta/base
#     -> busca dentro de /ruta/base un único directorio environment_backup_*
#
#   ./restore_user_config.sh /ruta/base nombre_directorio_backup
#     -> usa /ruta/base/nombre_directorio_backup como BACKUP_DIR
#
# Ejemplo:
#   ./restore_user_config.sh /mnt/backup
#   ./restore_user_config.sh /mnt/backup environment_backup_HOST_20250101_120000

set -euo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Uso:"
  echo "  $0 /ruta/base"
  echo "  $0 /ruta/base nombre_directorio_backup"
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
    echo "  $0 /ruta/base nombre_directorio_backup"
    exit 1
  else
    BACKUP_DIR="${matches[0]}"
  fi
fi

echo "Usando directorio de backup: $BACKUP_DIR"

copy_if_exists() { [ -e "$1" ] && cp -rf "$1" "$2"; }

########################################
# 1. DOTFILES Y SSH
########################################

copy_if_exists "$BACKUP_DIR/dotfiles/.bashrc" "$HOME/"
copy_if_exists "$BACKUP_DIR/dotfiles/.bash_aliases" "$HOME/"
copy_if_exists "$BACKUP_DIR/dotfiles/.zshrc" "$HOME/"
copy_if_exists "$BACKUP_DIR/dotfiles/.gitconfig" "$HOME/"

if [ -d "$BACKUP_DIR/security/ssh" ]; then
  echo "Restaurando ~/.ssh..."
  mkdir -p "$HOME/.ssh"
  cp -rf "$BACKUP_DIR/security/ssh/"* "$HOME/.ssh/" 2>/dev/null || true
  chmod 700 "$HOME/.ssh"
  chmod 600 "$HOME/.ssh"/* 2>/dev/null || true
fi


########################################
# 2. CONFIGURACIÓN DE APLICACIONES
########################################

mkdir -p "$HOME/.config" "$HOME/.local/share"

copy_if_exists "$BACKUP_DIR/configs/google-chrome" "$HOME/.config/"
copy_if_exists "$BACKUP_DIR/configs/keepassxc" "$HOME/.config/"
copy_if_exists "$BACKUP_DIR/configs/keepassxc_share" "$HOME/.local/share/keepassxc"
copy_if_exists "$BACKUP_DIR/configs/Slack" "$HOME/.config/Slack"
copy_if_exists "$BACKUP_DIR/configs/warp" "$HOME/"
copy_if_exists "$BACKUP_DIR/configs/warp_config" "$HOME/.config/warp"
copy_if_exists "$BACKUP_DIR/configs/DBeaverData" "$HOME/.local/share/"
copy_if_exists "$BACKUP_DIR/configs/Postman" "$HOME/.config/"
copy_if_exists "$BACKUP_DIR/configs/Postman_share" "$HOME/.local/share/Postman"
copy_if_exists "$BACKUP_DIR/configs/thunderbird" "$HOME/"
copy_if_exists "$BACKUP_DIR/configs/thunderbird_mozilla" "$HOME/.mozilla/thunderbird"
copy_if_exists "$BACKUP_DIR/configs/CrashPlan_home" "$HOME/.config/CrashPlan"

# PHPStorm 2025.x
for d in "$BACKUP_DIR"/configs/PhpStorm2025.*; do
  if [ -d "$d" ]; then
    echo "Restaurando configuración de PHPStorm desde $d..."
    mkdir -p "$HOME/.config/JetBrains" "$HOME/.local/share/JetBrains"
    cp -r "$d" "$HOME/.config/JetBrains/"
    cp -r "$d" "$HOME/.local/share/JetBrains/" 2>/dev/null || true
  fi
done


########################################
# 3. CRONTAB DE USUARIO
########################################

if [ -f "$BACKUP_DIR/cron/crontab_user.txt" ]; then
  echo "Restaurando crontab de usuario..."
  crontab "$BACKUP_DIR/cron/crontab_user.txt"
fi


########################################
# 4. FINAL
########################################

echo
echo "Restauración de configuración de usuario completada."
echo "Abre una nueva sesión de terminal o cierra sesión para aplicar los dotfiles."

