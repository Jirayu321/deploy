# คู่มือเริ่มต้น Deploy System

โปรเจคนี้ทำหน้าที่แทน GitHub Actions สำหรับงาน deploy ขึ้น Docker Swarm โดยให้ server เป็นคน build image, push ไป GHCR, แล้วสั่ง `docker service update` เอง

## ภาพรวม

เวลามีงาน deploy:

1. กด deploy ผ่านหน้าเว็บ หรือให้ GitHub ส่ง webhook ตอน push
2. ระบบ clone/pull repo ลงบน server
3. สร้าง Docker image เช่น `ghcr.io/system-you/intouch-backend:prod-<hash>`
4. push image ไปที่ GHCR
5. สั่ง Docker Swarm update service เช่น `intouch_intouch-backend`

แบบนี้จะไม่กินโควตา GitHub Actions เพราะ GitHub ทำแค่ยิง webhook มาเท่านั้น

## ติดตั้งบน server

บนเครื่อง Docker Swarm manager:

```bash
git clone <repo ของ deploy-system> deploy-system
cd deploy-system
sh scripts/install-server.sh
```

แก้ไฟล์ `.env`:

```bash
ADMIN_TOKEN=ตั้งเป็นรหัสยาวๆ
WEBHOOK_SECRET=ตั้งเป็นรหัสยาวๆอีกตัว
PORT=7010
```

แก้ไฟล์ `config/deployments.json` ให้ตรงกับ repo และ service จริง

จากนั้น login GHCR:

```bash
echo "$GHCR_TOKEN" | docker login ghcr.io -u system-you --password-stdin
```

รัน:

```bash
docker stack deploy -c docker-stack.yml deploy-system
```

เปิด:

```text
http://SERVER_IP:7010
```

## ตัวอย่าง config

```json
{
  "id": "intouch-backend-prod",
  "name": "Intouch Backend PROD",
  "repo": "git@github.com:system-you/intouch-backend.git",
  "branch": "main",
  "image": "ghcr.io/system-you/intouch-backend",
  "tagPrefix": "prod",
  "context": ".",
  "dockerfile": "Dockerfile",
  "service": "intouch_intouch-backend",
  "healthCheckUrl": "http://127.0.0.1:3025/health"
}
```

ถ้า repo เป็น private ให้ตั้ง SSH key บน server และใช้ repo แบบ `git@github.com:...`

## ตั้ง GitHub Webhook

ไปที่ GitHub repo > Settings > Webhooks > Add webhook

- Payload URL: `http://SERVER_IP:7010/webhooks/github`
- Content type: `application/json`
- Secret: ค่าเดียวกับ `WEBHOOK_SECRET`
- Event: Push

เมื่อ push เข้า branch ที่ตรงกับ `config/deployments.json` ระบบจะ deploy ให้เอง

## ข้อควรระวัง

- อย่าเปิด port นี้ public แบบไม่มี firewall หรือ reverse proxy
- ใช้ token ยาวๆ ทั้ง `ADMIN_TOKEN` และ `WEBHOOK_SECRET`
- container นี้ mount `/var/run/docker.sock` จึงมีสิทธิ์ควบคุม Docker host
- เริ่มทดสอบกับ UAT ก่อน เช่น `*-uat` แล้วค่อยย้าย production
