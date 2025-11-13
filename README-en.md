# DevMigrate

![Status](https://img.shields.io/badge/status-active-brightgreen)
![License](https://img.shields.io/badge/license-MIT-blue)
![Shell](https://img.shields.io/badge/shell-bash-4EAA25?logo=gnu-bash&logoColor=white)
![Ubuntu](https://img.shields.io/badge/ubuntu-22.04-E95420?logo=ubuntu&logoColor=white)
![Made with Love](https://img.shields.io/badge/made%20with-love-ff69b4)

```
 _____            __  ___       _       
|  __ \          / _|/ _ \     | |      
| |  | | _____  | |_| | | | ___| |_ ___ 
| |  | |/ _ \ \ / / | | | |/ _ \ __/ _ \
| |__| |  __/\ V /| | |_| |  __/ ||  __/
|_____/ \___| \_/ |_|\___/ \___|\__\___|

             DevMigrate
```

**DevMigrate** is a toolkit for exporting and restoring a full Ubuntu 22.04 development environment.  
It includes LAMP, Docker, programming languages, desktop apps, dotfiles, SSH, crontabs, and user settings.

Its purpose is to make setting up a new machine **fast**, **reproducible**, and **stress‑free**.

## ✨ Features

- Full Ubuntu development environment backup
- System configuration export
- Desktop applications (Chrome, KeePassXC, Slack, Warp, Postman, etc.)
- Dotfiles, SSH keys, crontabs
- *Dry‑run* mode and automatic space checking
- Separate scripts for export and restore
- Makefile automation

---

## Files

- `export_environment.sh`  
  Runs on the **OLD** machine. Creates a full backup directory
  `environment_backup_HOST_TIMESTAMP` and a compressed tarball `*.tar.gz`.  
  Supports:
  - optional **destination path** (e.g. external drive)
  - **dry‑run** mode to estimate space before exporting.

- `setup_system_root.sh`  
  Runs as **root** on the **NEW** machine.  
  Installs base packages, LAMP, Docker, common desktop apps (Slack, DBeaver, Postman, KeePassXC, Thunderbird),
  and restores `/etc` configs and MySQL from the backup.

- `restore_user_config.sh`  
  Runs as **normal user** on the **NEW** machine.  
  Restores user‑level configuration (dotfiles, SSH, Chrome, KeePassXC, PHPStorm, Warp, Slack, DBeaver, Postman, Thunderbird, CrashPlan, crontab).

---

## 1. On the OLD machine (export)

You can use the scripts directly or via the provided `Makefile`.

### 1.1. Basic usage (scripts)

#### 1.1.1. Estimate required space (dry run)

By default, the script uses `$HOME` as destination.

```bash
./export_environment.sh --dry-run
# or shorthand:
./export_environment.sh -n
```

To estimate for another destination (e.g. external disk):

```bash
./export_environment.sh --dry-run /media/usb/MY_DISK
```

The script will:

- Estimate the size of relevant directories (configs, DBs, etc.).
- Apply a safety factor (x2).
- Check available disk space on the destination partition.
- Abort if there is not enough space.

No backup is created in `--dry-run` mode.

#### 1.1.2. Create the backup

Export to your home directory:

```bash
chmod +x export_environment.sh
./export_environment.sh
```

Export to an external drive or another path:

```bash
./export_environment.sh /media/usb/MY_DISK
```

The script will create:

- A directory (inside the chosen destination):

  - `environment_backup_HOST_YYYYMMDD_HHMMSS/`

- A tarball:

  - `environment_backup_HOST_YYYYMMDD_HHMMSS.tar.gz`

The directory contains:

- System inventory (`system_info.txt`, `packages_all.txt`, etc.)
- LAMP configs and MySQL dump (`mysql_all_databases.sql` if successful)
- App configs (Chrome, KeePassXC, PHPStorm, Slack, Warp, DBeaver, Postman, Thunderbird, CrashPlan…)
- Dotfiles and SSH keys
- Cron configuration

### 1.2. Optional: export `/var/www`

If you have projects under `/var/www`, it is recommended to create a **separate**
tarball (to keep the main backup smaller and more generic):

```bash
sudo tar -czf /path/to/backup/projects_www.tar.gz /var/www
```

Copy this file along with the main backup.

---

## 2. On the NEW machine (restore)

Assume you copied:

- `environment_backup_HOST_YYYYMMDD_HHMMSS.tar.gz`
- optionally `projects_www.tar.gz`
- your `.kdbx` files (KeePassXC)
- any `.deb` installers (Chrome, Warp, CrashPlan PRO, PHPStorm / JetBrains Toolbox)

into, for example, `/mnt/backup`.

### 2.1. Prepare backup directory

```bash
sudo mkdir -p /mnt/backup
sudo cp /path/from/old/environment_backup_*.tar.gz /mnt/backup/
cd /mnt/backup
tar -xzf environment_backup_*.tar.gz
```

After this, you should have something like:

- `/mnt/backup/environment_backup_HOST_YYYYMMDD_HHMMSS/`

And optionally:

- `/mnt/backup/projects_www.tar.gz`

---

## 3. Running the root‑level restore

You can either run the script manually or via the `Makefile`.

### 3.1. Using the script directly

`setup_system_root.sh` uses a **base path** and optionally a specific backup directory:

- `sudo ./setup_system_root.sh /mnt/backup`  
  → looks for a single `environment_backup_*` directory inside `/mnt/backup`.

- `sudo ./setup_system_root.sh /mnt/backup environment_backup_HOST_YYYYMMDD_HHMMSS`  
  → uses that specific directory.

Example:

```bash
chmod +x setup_system_root.sh
sudo ./setup_system_root.sh /mnt/backup
```

This script will:

- `apt-get update && apt-get upgrade`
- Install:
  - `build-essential`, `git`, `curl`, `ca-certificates`, etc.
  - Apache, PHP, MySQL (LAMP)
  - Docker + Docker Compose plugin
  - KeePassXC and Thunderbird via APT
  - Slack, DBeaver CE, Postman via Snap (if Snap is available)
- Restore configs from the backup:
  - `/etc/apache2`
  - `/etc/php`
  - `/etc/mysql`
  - `/etc/letsencrypt`
- Restore all MySQL databases from `mysql_all_databases.sql` (if present)
- Remind you to:
  - Install `.deb` apps manually (Chrome, Warp, CrashPlan PRO, PHPStorm)
  - Restore `/var/www` if you exported it (`projects_www.tar.gz`)

Example for `/var/www`:

```bash
sudo tar -xzf /mnt/backup/projects_www.tar.gz -C /
```

---

## 4. Restoring user‑level configuration

`restore_user_config.sh` has the same base‑path logic:

- `./restore_user_config.sh /mnt/backup`  
  → looks for a single `environment_backup_*` directory inside `/mnt/backup`.

- `./restore_user_config.sh /mnt/backup environment_backup_HOST_YYYYMMDD_HHMMSS`  
  → uses that specific directory.

Example:

```bash
chmod +x restore_user_config.sh
./restore_user_config.sh /mnt/backup
```

The script will restore:

- Dotfiles:
  - `.bashrc`, `.bash_aliases` (if present)
  - `.zshrc` (if present)
  - `.gitconfig`
- SSH:
  - `~/.ssh` directory (with proper permissions)
- App configs in `$HOME`:
  - Chrome → `~/.config/google-chrome`
  - KeePassXC → `~/.config/keepassxc`, `~/.local/share/keepassxc`
  - PHPStorm 2025.x → `~/.config/JetBrains/PhpStorm2025.*`, `~/.local/share/JetBrains/PhpStorm2025.*`
  - Slack → `~/.config/Slack`
  - Warp → `~/.warp`, `~/.config/warp`
  - DBeaver → `~/.local/share/DBeaverData`
  - Postman → `~/.config/Postman`, `~/.local/share/Postman`
  - Thunderbird → `~/.thunderbird`, `~/.mozilla/thunderbird`
  - CrashPlan PRO → `~/.config/CrashPlan`
- User crontab:
  - From `cron/crontab_user.txt`

After running it, log out and back in, or open a new shell, so your shell config is applied.

---

## 5. Makefile usage

A `Makefile` is provided to simplify typical flows.

### 5.1. On the OLD machine

From the directory where the scripts live:

- **Space estimation only (home):**

  ```bash
  make dry-run
  ```

- **Space estimation using external drive:**

  ```bash
  make dry-run DEST_ROOT=/media/usb/MY_DISK
  ```

- **Create backup in `$HOME`:**

  ```bash
  make backup
  ```

- **Create backup directly on external drive (recommended):**

  ```bash
  make backup DEST_ROOT=/media/usb/MY_DISK
  ```

### 5.2. On the NEW machine

Assuming `/mnt/backup` contains the extracted backup directory:

- **Root‑level restore (system packages, LAMP, Docker, etc.):**

  ```bash
  sudo make restore-root BASE_PATH=/mnt/backup
  ```

- **User‑level restore (dotfiles, SSH, app configs, crontab):**

  ```bash
  make restore-user BASE_PATH=/mnt/backup
  ```

If there are multiple `environment_backup_*` directories in `BASE_PATH`, the scripts will
ask you to specify the directory explicitly in the command (instead of auto‑detecting).

---

## 6. Manual checks after migration

After finishing all steps, verify:

### Desktop apps

- Chrome:
  - Profiles, bookmarks, extensions
- KeePassXC:
  - Can open your `.kdbx` file(s)
- PHPStorm:
  - Settings, plugins, and projects open correctly
- Slack:
  - Starts and logs in (if needed)
- Warp:
  - Themes, keybindings, settings
- DBeaver:
  - DB connections restored
- Postman:
  - Collections and requests restored
- Thunderbird:
  - Accounts and mailboxes present
- CrashPlan PRO:
  - Recognizes your account and device (re‑link if needed)

### System & development stack

- Apache:
  - Service is running
  - VirtualHosts work and point to the correct directories
  - SSL certificates are valid
- PHP:
  - Correct version and required modules enabled
- MySQL/MariaDB:
  - All databases restored
- Docker:
  - `docker ps` and `docker compose up -d` work as expected
- Cron:
  - `crontab -l` shows the expected user jobs

---

## 7. Security notes

The backups contain sensitive data:

- SSH keys  
- Browser/mail/client configs  
- Possibly active login sessions for Slack, Postman, etc.

Recommendations:

- Store backups only in **trusted, preferably encrypted** locations.
- Delete them once the migration is confirmed.
- If storing long‑term, use encrypted disks or containers.

---

## 8. Quick reference

- OLD machine:
  - `./export_environment.sh --dry-run [DEST_ROOT]`
  - `./export_environment.sh [DEST_ROOT]`
- NEW machine (root):
  - `sudo ./setup_system_root.sh BASE_PATH [BACKUP_DIR_NAME]`
- NEW machine (user):
  - `./restore_user_config.sh BASE_PATH [BACKUP_DIR_NAME]`

- With `Makefile`:
  - `make dry-run [DEST_ROOT=...]`
  - `make backup [DEST_ROOT=...]`
  - `sudo make restore-root BASE_PATH=/mnt/backup`
  - `make restore-user BASE_PATH=/mnt/backup`
