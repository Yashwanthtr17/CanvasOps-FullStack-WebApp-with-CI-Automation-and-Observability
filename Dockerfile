FROM php:8.2-apache

# Install the PostgreSQL client library and curl (for the healthcheck),
# build the PDO PostgreSQL extension, then remove the compiler headers.
# Doing this in one layer keeps the final image smaller and avoids extra layers.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libpq-dev libpq5 curl \
    && docker-php-ext-install pdo pdo_pgsql \
    && apt-get purge -y --auto-remove libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Add basic security headers and hide the PHP/Apache version banners.
COPY apache/security.conf /etc/apache2/conf-available/security.conf
RUN a2enmod headers \
    && a2enconf security \
    && echo 'expose_php=Off' > /usr/local/etc/php/conf.d/security.ini

# The official image already uses /var/www/html as Apache's document root.
COPY src/ /var/www/html/

EXPOSE 80
