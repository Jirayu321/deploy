#!/usr/bin/env bash
# ==============================================================================
# Helper script to update bbbattery domain in config/deployments.json on server
# Domain: https://bbbattery-ai-backoffice.appsystemyou.com/
# ==============================================================================

set -e

CONFIG_FILE="config/deployments.json"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "Error: $CONFIG_FILE not found! Run this script from deploy-system directory."
    exit 1
fi

echo "==> Updating bbbattery domain in $CONFIG_FILE to https://bbbattery-ai-backoffice.appsystemyou.com/..."

# Use node to cleanly update JSON config on the server
node -e "
const fs = require('fs');
const file = '$CONFIG_FILE';
const content = fs.readFileSync(file, 'utf8');
const json = JSON.parse(content);

let updated = false;
for (const p of json.projects) {
    if (p.id === 'bbbattery-frontend-prod' || p.id === 'bbbattery-bigdata-prod' || p.group === 'bbbattery') {
        if (p.domainHealthCheckUrls && p.domainHealthCheckUrls.length > 0) {
            p.domainHealthCheckUrls = ['https://bbbattery-ai-backoffice.appsystemyou.com/'];
            updated = true;
        }
    }
}

if (!json.projects.some(p => p.id === 'bbbattery-bigdata-prod')) {
    json.projects.push({
        id: 'bbbattery-bigdata-prod',
        group: 'bbbattery-bigdata',
        environment: 'prod',
        name: 'BBBattery BigData PROD',
        localPath: '/home/nine/app/bb-battery-frontend',
        repo: 'https://github.com/System-you/bbbattery-bigdata.git',
        branch: 'main',
        domainHealthCheckUrls: ['https://bbbattery-ai-backoffice.appsystemyou.com/'],
        remoteHealthCheckUrls: []
    });
    updated = true;
}

if (updated) {
    fs.writeFileSync(file, JSON.stringify(json, null, 4), 'utf8');
    console.log('Successfully updated ' + file);
} else {
    console.log('No changes needed.');
}
"

echo "==> Testing deployments.json syntax..."
node -e "JSON.parse(fs.readFileSync('$CONFIG_FILE'))"

echo "==> Restarting deploy-system service..."
if command -v docker &> /dev/null && docker stack ls &> /dev/null; then
    docker stack deploy -c docker-stack.yml deploy-system || true
elif command -v pm2 &> /dev/null; then
    pm2 restart deploy-system || true
fi

echo "==> Done! Notifications for old domains will stop now."
