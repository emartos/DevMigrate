# Migración completa de entorno Ubuntu (LAMP + Desarrollo)

Este repositorio contiene los scripts necesarios para **exportar** y **restaurar**
un entorno completo de trabajo basado en Ubuntu 22.04, incluyendo:

- LAMP (Apache, PHP, MySQL/MariaDB)  
- Python, Node.js, Docker  
- Aplicaciones de escritorio: Chrome, KeePassXC, CrashPlan PRO, PHPStorm, Slack (snap), Warp, DBeaver, Postman, Thunderbird  
- Configuración de usuario: dotfiles, claves SSH, crontab, configuraciones de aplicaciones  

El objetivo es que migrar a un nuevo equipo deje de ser un proceso de 2 días y
pase a ser algo **totalmente scriptado y automatizado**.

---

## 📁 Ficheros incluidos

### `export_environment.sh`
Ejecutar en el **EQUIPO ANTIGUO**.  
Crea el directorio:

```
environment_backup_HOST_TIMESTAMP/
```

Y un tarball:

```
environment_backup_HOST_TIMESTAMP.tar.gz
```

Características:

- Permite indicar **ruta de destino** (por ejemplo, un disco externo).
- Tiene modo **dry-run** (`--dry-run` / `-n`) para estimar el espacio necesario.
- Aborta automáticamente si no hay espacio suficiente.

---

### `setup_system_root.sh`
Ejecutar como **root** en el **EQUIPO NUEVO**.  
Restaura:

- Configuración de `/etc` (Apache, PHP, MySQL, Let's Encrypt)
- Todas las bases de datos MySQL
- Instala paquetes base de desarrollo
- Instala LAMP, Docker y aplicaciones APT/Snap

Funciona indicando solo la **ruta base** donde está el backup (`/mnt/backup`), o
indicando un directorio concreto.

---

### `restore_user_config.sh`
Ejecutar como **usuario normal** en el **EQUIPO NUEVO**.  
Restaura:

- Dotfiles (`.bashrc`, `.zshrc`, `.gitconfig`, etc.)
- `~/.ssh`
- Configuraciones de Chrome, KeePassXC, PHPStorm, Slack, Warp, DBeaver, Postman, Thunderbird, CrashPlan PRO
- Crontab de usuario

Funciona igual que el script de root: con ruta base o nombre de directorio concreto.

---

## 🖥️ 1. En el EQUIPO ANTIGUO (exportación)

### 1.1. Estimar espacio necesario (`--dry-run`)
Destino por defecto: `$HOME`

```bash
./export_environment.sh --dry-run
# o
./export_environment.sh -n
```

Destino diferente (ej. disco externo):

```bash
./export_environment.sh --dry-run /media/usb/MiDisco
```

El script:

- Calcula el tamaño estimado de todo lo que se va a exportar
- Aplica factor de seguridad x2
- Comprueba espacio en disco
- Aborta si no hay suficiente

---

### 1.2. Crear backup

En `$HOME`:

```bash
./export_environment.sh
```

En un disco externo:

```bash
./export_environment.sh /media/usb/MiDisco
```

---

### 1.3. Exportar `/var/www` (opcional pero recomendado)

```bash
sudo tar -czf /ruta/backup/proyectos_www.tar.gz /var/www
```

---

## 🖥️ 2. En el EQUIPO NUEVO (restauración)

Copia los ficheros:

- `environment_backup_*.tar.gz`
- `proyectos_www.tar.gz` (si lo usas)
- `.kdbx` de KeePassXC
- Instaladores `.deb` (Chrome, Warp, CrashPlan PRO, PHPStorm / Toolbox)

Montar punto de trabajo:

```bash
sudo mkdir -p /mnt/backup
sudo cp environment_backup_*.tar.gz /mnt/backup/
cd /mnt/backup
tar -xzf environment_backup_*.tar.gz
```

---

## ⚙️ 3. Restauración como root

```bash
sudo ./setup_system_root.sh /mnt/backup
```

O indicando un backup concreto:

```bash
sudo ./setup_system_root.sh /mnt/backup environment_backup_HOST_FECHA
```

Este script:

- Instala dependencias
- Instala LAMP y Docker
- Restaura `/etc`
- Restaura MySQL
- Instala Slack/DBeaver/Postman via Snap (si disponible)
- Te recuerda instalar manualmente Chrome, Warp, CrashPlan PRO, PHPStorm

Restaurar `/var/www`:

```bash
sudo tar -xzf /mnt/backup/proyectos_www.tar.gz -C /
```

---

## 👤 4. Restauración como usuario

```bash
./restore_user_config.sh /mnt/backup
```

O indicando un backup concreto.

Este script restaura:

- Dotfiles
- SSH
- Configuraciones de apps
- Crontab de usuario

Después de ejecutarlo, **cierra sesión y vuelve a entrar**.

---

## 🔍 5. Comprobaciones post-migración

### Aplicaciones de escritorio
- Chrome: perfiles, extensiones
- KeePassXC: abre tus `.kdbx`
- PHPStorm: settings, plugins
- Slack: inicia correctamente
- Warp: settings y temas
- DBeaver: conexiones
- Postman: colecciones
- Thunderbird: buzones
- CrashPlan: enlaza el dispositivo

### Sistema y stack de desarrollo
- Apache activo y VHosts funcionando
- PHP con módulos correctos
- MySQL restaurado
- Docker funcional (`docker ps`)
- Cron funcionando (`crontab -l`)

---

## 🛡 Seguridad

Este backup contiene información sensible:

- Claves SSH  
- Configuración de apps con sesiones abiertas  
- Correos, perfiles, tokens  

Recomendado:

- Guardar el backup solo en soportes **de confianza**
- Usar discos **cifrados**
- Eliminar el backup cuando completes la migración

---

## ⚡ Makefile (atajos)

En el equipo antiguo:

```bash
make dry-run
make dry-run DEST_ROOT=/media/usb/MiDisco
make backup
make backup DEST_ROOT=/media/usb/MiDisco
```

En el equipo nuevo:

```bash
sudo make restore-root BASE_PATH=/mnt/backup
make restore-user BASE_PATH=/mnt/backup
```

---

## 🧾 Resumen rápido

**Antiguo:**

- `./export_environment.sh --dry-run`
- `./export_environment.sh [DEST_ROOT]`

**Nuevo (root):**

- `sudo ./setup_system_root.sh BASE_PATH`

**Nuevo (usuario):**

- `./restore_user_config.sh BASE_PATH`

---

Ya tienes un sistema completo de migración de entorno súper robusto 😎
