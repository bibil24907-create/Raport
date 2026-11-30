FROM node:20 AS assets
WORKDIR /app
RUN corepack enable
COPY . .
RUN pnpm install --frozen-lockfile && pnpm build

FROM php:8.2-apache
RUN apt-get update && apt-get install -y libpq-dev libzip-dev unzip git \
 && docker-php-ext-install pdo_pgsql zip bcmath \
 && a2enmod rewrite
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
 && sed -ri 's/80/10000/g' /etc/apache2/ports.conf /etc/apache2/sites-available/000-default.conf
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
WORKDIR /var/www/html
COPY . .
COPY --from=assets /app/public/build ./public/build
RUN composer install --no-dev --optimize-autoloader --no-interaction \
 && chown -R www-data:www-data storage bootstrap/cache
EXPOSE 10000
CMD ["sh","-c","[ -z \"$APP_KEY\" ] && export APP_KEY=$(php artisan key:generate --show); php artisan migrate --force; apache2-foreground"]
