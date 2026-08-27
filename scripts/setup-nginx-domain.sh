#!/usr/bin/env bash
# ==============================================================================
# Helper script to set up Nginx reverse proxy + SSL (Certbot) for a new domain
# Usage: ./scripts/setup-nginx-domain.sh <domain_name> <target_port>
# Example: ./scripts/setup-nginx-domain.sh bbbattery-ai-backoffice.appsystemyou.com 3100
# ==============================================================================

set -e

DOMAIN=$1
PORT=$2

if [ -z "$DOMAIN" ] || [ -z "$PORT" ]; then
  echo "Usage: $0 <domain_name> <target_port>"
  echo "Example: $0 bbbattery-ai-backoffice.appsystemyou.com 3100"
  exit 1
fi

CONF_FILE="/etc/nginx/sites-available/${DOMAIN}.conf"
ENABLED_LINK="/etc/nginx/sites-enabled/${DOMAIN}.conf"

echo "==> Creating Nginx configuration for ${DOMAIN} pointing to port ${PORT}..."

cat <<EOF | sudo tee "${CONF_FILE}" > /dev/null
server {
    listen 80;
    server_name ${DOMAIN};

    client_max_body_size 50m;

    location / {
        proxy_pass http://127.0.0.1:${PORT};
        proxy_http_version 1.1;

        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;

        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
EOF

echo "==> Enabling site symlink..."
if [ ! -f "${ENABLED_LINK}" ]; then
    sudo ln -s "${CONF_FILE}" "${ENABLED_LINK}"
fi

echo "==> Testing Nginx configuration..."
sudo nginx -t

echo "==> Reloading Nginx..."
sudo systemctl reload nginx

echo "==> Requesting SSL Certificate via Certbot..."
sudo certbot --nginx -d "${DOMAIN}" --non-interactive --agree-tos --redirect -m admin@appsystemyou.com || {
    echo "Certbot failed or requires manual interaction. You can run:"
    echo "sudo certbot --nginx -d ${DOMAIN}"
}

echo "==> Successfully configured ${DOMAIN}!"
