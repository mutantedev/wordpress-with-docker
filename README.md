WordPress with Docker — Example

Overview

This repository contains an example Docker setup for running a WordPress site using:
- Nginx as a front-end webserver
- PHP-FPM (custom image based on wordpress:php8.3-fpm-alpine)
- MySQL as the database

The composition is implemented in docker-compose.yml and a small PHP Dockerfile (php/) plus an Nginx config (nginx/default.conf).

Quick summary of services

- nginx_wp: nginx:1.27-alpine serving files on host port 80 -> container:80
- php_wp: custom image (built from php/Dockerfile) running php-fpm
- db_wp: MySQL database

Prerequisites

- Docker Engine (tested with recent Docker versions)
- Docker Compose V2 (docker compose CLI)
- An external Docker network named "proxy" (the compose file expects a network called `proxy` to exist)
  - Create it with: docker network create proxy
  - If you already have a network proxy with other name, just change on services and networks sections

Important notes (read before running)

1) .env file
- The repository includes a .env.example file with example values. Copy it to .env at the project root and edit the values before launching.
- To create .env from .env.example:

  cp .env.example .env

- This file is required. If .env is missing, MySQL will start without the expected credentials and the database container may become unhealthy.
- Ensure the following variables are set in .env (edit as needed):

  DB_NAME=wordpress
  DB_USER=wpuser
  DB_PASSWORD=changeme
  DB_ROOT_PASSWORD=rootchangeme
  DB_PREFIX=wp_

2) Mounting ./wordpress
- docker-compose mounts a host folder ./wordpress into /var/www/html for both nginx and php.
- If ./wordpress does not exist or is empty, it will mask the WordPress files that come with the base image and the site will not work.
- Options:
  - Remove the host mount to use the WordPress files from the image (recommended for quick testing).
  - OR populate ./wordpress with WordPress code (git clone https://github.com/WordPress/WordPress.git ./wordpress) before bringing up the stack.
  - OR use a named volume instead of a host mount so the image's content remains available.
- Recommended automated setup script:

  ./init-wordpress.sh

  This checks .env, clones WordPress if needed, and verifies local ownership/permissions for the Wordpress mount.

3) php_wp filesystem permissions
- For local development, php_wp is configured to use a writable mount for ./wordpress.
- The container user inside php_wp is www-data (UID 82/GID 82), so files must be writable by that user.
- Example commands to set ownership on the host:

    sudo chown -R 82:82 ./wordpress
    sudo find ./wordpress -type d -exec chmod 755 {} \\;
    sudo find ./wordpress -type f -exec chmod 644 {} \\;

- If you later enable read_only: true for security, then mount only wp-content or specific writable subfolders and ensure correct ownership.

4) MySQL image tag
- The compose file uses image: mysql:8.4. This tag is valid and can be used as provided. If you need a different database image for compatibility reasons, update docker-compose.yml accordingly.

5) External network "proxy"
- The compose file expects a Docker network named "proxy" and marks it as external. Create it first (see prerequisites) or change the compose file to create it locally instead of using external: true.

Usage — Quick start

1. Create the external network (if not already present):

   docker network create proxy

2. Copy and edit environment variables:

   cp .env.example .env
   # edit .env to set DB_NAME, DB_USER, DB_PASSWORD, DB_ROOT_PASSWORD, DB_PREFIX

   Example content for .env (replace passwords with secure values):

   DB_NAME=wordpress
   DB_USER=wpuser
   DB_PASSWORD=changeme
   DB_ROOT_PASSWORD=rootchangeme
   DB_PREFIX=wp_

3. (Optional) Populate ./wordpress if you want to use your local files:

   git clone https://github.com/WordPress/WordPress.git ./wordpress

   or remove the host mount from docker-compose.yml to let the container image provide the files.

   If the folder is missing or empty, you can also use the helper script:

   ./init-wordpress.sh

   This will clone the official WordPress repository into ./wordpress.

4. Start the stack (build php image and run services):

   docker compose up --build -d

5. Open WordPress in a browser at: http://localhost:80

Automated setup

- Run the helper script before starting containers:

  ./init-wordpress.sh

- This script checks:
  - that .env exists
  - that ./wordpress contains WordPress files
  - that ./wordpress is owned by UID/GID 82 (www-data)

- After the script reports OK, run:

  docker compose up --build -d

Troubleshooting

- Blank page / no WordPress files visible:
  - If you mounted an empty ./wordpress you will hide the image's files. Populate or remove the mount.

- Cannot install plugins / uploads fail:
  - Check that php_wp is allowed to write to wp-content/uploads or that read_only: true is removed.
  - Ensure ownership/permissions of mounted directories match the container user (www-data). Example:

    sudo chown -R 33:33 ./wordpress/wp-content

- MySQL service failing to start:
  - Check container logs (docker compose logs db_wp) and verify environment variable values (DB_ROOT_PASSWORD, MYSQL_DATABASE, etc.) and that the database container becomes healthy.

- Environment variables not applied:
  - Make sure .env exists in the project root and values are set. docker compose automatically reads .env in the compose directory.

Files of interest

- docker-compose.yml — main compose configuration
- nginx/default.conf — nginx configuration (rate limiting on login, static file caching, blocking of some sensitive endpoints)
- php/Dockerfile — builds from wordpress:php8.3-fpm-alpine and copies OPcache/security settings
- php/opcache.ini — OPcache configuration
- php/security.ini — minimal PHP security settings

Security & performance notes

- Nginx config includes limits and blocks for common WordPress attack vectors (xmlrpc, direct access to wp-config, uploads PHP execution).
- OPcache is enabled in php/opcache.ini for better performance.
- The PHP configuration disables display_errors and hides PHP exposure in php/security.ini.

Recommended improvements

- Populate .env.example with the variables and example values so users know what to set.
- Replace the host bind mount for the entire WordPress installation with a named Docker volume to avoid accidentally masking image contents.
  Example change (in docker-compose.yml):

    php_wp:
      volumes:
        - wp_files:/var/www/html

    volumes:
      db_data_wp:
      wp_files:

- If uploads and plugin installs are required, mount only wp-content/uploads (or ensure proper write permissions) and keep the rest of the installation read-only.
- Use a stable MySQL/MariaDB image tag and pin versions to avoid unexpected changes.

If you want, I can:
- Populate .env.example with sample values
- Propose an alternative docker-compose.yml that uses a named volume and a writable uploads folder
- Create a small script to initialize ./wordpress from the official WordPress repo

License

This is an example configuration. Use at your own risk.

---

If you want changes made directly in the repository (example: add a filled .env.example or modify docker-compose.yml to use a named volume), tell me which change(s) to make and I'll apply them.
