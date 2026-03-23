#!/bin/bash
set -e

# Логування
exec > >(tee -a /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1
echo "[INFO] Початок виконання user_data скрипта - $(date)"

# Встановлення Apache, якщо не встановлено
if ! command -v apache2 >/dev/null 2>&1; then
  echo "[INFO] Встановлення Apache2..."
  apt-get update -y
  apt-get install -y apache2
else
  echo "[INFO] Apache2 вже встановлений. Пропуск кроку."
fi

# Зміна порту
echo "[INFO] Зміна порту прослуховування на ${WEB_PORT}..."
sed -i "s/Listen 80/Listen ${WEB_PORT}/" /etc/apache2/ports.conf

# Створення DocumentRoot
echo "[INFO] Створення директорії ${DOC_ROOT}..."
mkdir -p "${DOC_ROOT}"

# Індексна HTML сторінка
cat <<EOF > "${DOC_ROOT}/index.html"
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>Лабораторна робота №3 - IaC Terraform</title>
<style>
body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #e9ecef; color: #495057; text-align: center; padding-top: 10vh; }
.container { background: white; padding: 40px; border-radius: 12px; box-shadow: 0 10px 20px rgba(0,0,0,0.1); display: inline-block; max-width: 600px; width: 100%; }
h1 { color: #5c6bc0; font-size: 24px; margin-bottom: 20px; }
p { font-size: 16px; margin: 10px 0; text-align: left; border-bottom: 1px solid #f1f3f5; padding-bottom: 5px; }
.footer { margin-top: 30px; font-size: 12px; color: #adb5bd; }
</style>
</head>
<body>
<div class="container">
<h1>AWS Інфраструктура успішно розгорнута (Terraform)</h1>
<p><strong>Студент/Префікс:</strong> ${STUDENT}</p>
<p><strong>Server Name:</strong> ${SERVER_NAME}</p>
<p><strong>Document Root:</strong> ${DOC_ROOT}</p>
<p><strong>Web Port:</strong> ${WEB_PORT}</p>
<div class="footer">Час генерації сторінки: $(date)</div>
</div>
</body>
</html>
EOF

# Права доступу
chown -R www-data:www-data "${DOC_ROOT}"
chmod -R 755 "${DOC_ROOT}"

# VirtualHost
VHOST_CONF="/etc/apache2/sites-available/custom-site.conf"
cat <<EOF > "$VHOST_CONF"
<VirtualHost *:${WEB_PORT}>
  ServerName ${SERVER_NAME}
  DocumentRoot ${DOC_ROOT}
  ErrorLog ${APACHE_LOG_DIR}/custom_error.log
  CustomLog ${APACHE_LOG_DIR}/custom_access.log combined
</VirtualHost>
EOF

# Доступ до DocumentRoot у apache2.conf
if ! grep -q "<Directory ${DOC_ROOT}>" /etc/apache2/apache2.conf; then
cat <<EOF >> /etc/apache2/apache2.conf
<Directory ${DOC_ROOT}>
  Options Indexes FollowSymLinks
  AllowOverride None
  Require all granted
</Directory>
EOF
fi

# Активувати сайт і перезапустити Apache
a2dissite 000-default.conf
a2ensite custom-site.conf
systemctl restart apache2
systemctl enable apache2

echo "[INFO] Ініціалізацію завершено - $(date)"