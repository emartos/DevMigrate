# Makefile para migración de entorno Ubuntu (LAMP + desarrollo)
#
# Variables:
#   DEST_ROOT  -> ruta de destino del backup en el equipo ANTIGUO
#   BASE_PATH  -> ruta base donde está el backup en el equipo NUEVO
#
# Ejemplos:
#   # En el equipo antiguo:
#   make dry-run
#   make dry-run DEST_ROOT=/media/usb/MY_DISK
#   make backup
#   make backup DEST_ROOT=/media/usb/MY_DISK
#
#   # En el equipo nuevo:
#   sudo make restore-root BASE_PATH=/mnt/backup
#   make restore-user BASE_PATH=/mnt/backup

DEST_ROOT ?= $(HOME)
BASE_PATH ?= /mnt/backup

.PHONY: help dry-run backup restore-root restore-user

help:
	@echo "Targets disponibles:"
	@echo "  make dry-run [DEST_ROOT=/ruta]     - Estimar espacio necesario para el backup"
	@echo "  make backup [DEST_ROOT=/ruta]      - Ejecutar export_environment.sh y crear el backup"
	@echo "  sudo make restore-root BASE_PATH=/mnt/backup"
	@echo "                                    - Restaurar como root (LAMP, Docker, etc.)"
	@echo "  make restore-user BASE_PATH=/mnt/backup"
	@echo "                                    - Restaurar configuración de usuario"
	@echo
	@echo "Valores por defecto:"
	@echo "  DEST_ROOT = $(DEST_ROOT)"
	@echo "  BASE_PATH = $(BASE_PATH)"

dry-run:
	@echo "Ejecutando dry-run de export_environment.sh en DEST_ROOT=$(DEST_ROOT)"
	chmod +x ./export_environment.sh
	./export_environment.sh --dry-run "$(DEST_ROOT)"

backup:
	@echo "Creando backup completo en DEST_ROOT=$(DEST_ROOT)"
	chmod +x ./export_environment.sh
	./export_environment.sh "$(DEST_ROOT)"

restore-root:
	@if [ "$$(id -u)" -ne 0 ]; then \
		echo "ERROR: restore-root debe ejecutarse con sudo (como root)."; \
		exit 1; \
	fi
	@echo "Restaurando entorno de sistema desde BASE_PATH=$(BASE_PATH)"
	chmod +x ./setup_system_root.sh
	./setup_system_root.sh "$(BASE_PATH)"

restore-user:
	@echo "Restaurando configuración de usuario desde BASE_PATH=$(BASE_PATH)"
	chmod +x ./restore_user_config.sh
	./restore_user_config.sh "$(BASE_PATH)"

