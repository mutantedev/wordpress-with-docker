FROM wordpress:php8.3-fpm-alpine

# OPcache para performance
COPY opcache.ini /usr/local/etc/php/conf.d/opcache.ini

# Segurança PHP
COPY security.ini /usr/local/etc/php/conf.d/security.ini

USER www-data