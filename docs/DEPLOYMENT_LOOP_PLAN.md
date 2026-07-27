# Deploy + Monitor Loop Plan

เป้าหมายของระบบนี้คือให้ `deploy-system` เป็นศูนย์กลางแทน GitHub Actions สำหรับงาน deploy ที่ต้องไว้ใจได้กว่า คุมเองได้ และแจ้งเตือนครบวงจรใน Discord

## Flow หลัก

1. คนกด deploy จาก dashboard หรือ GitHub ส่ง webhook เข้ามา
2. ระบบเข้าคิวงาน deploy เพื่อไม่ให้ deploy ซ้อนกัน
3. ระบบ clone/pull repo, build image, push registry
4. ระบบ update Docker Swarm service หรือ deploy stack
5. ระบบตรวจ health check หลัง deploy
6. ระบบส่ง Discord notification ทุกจุดสำคัญ: queued, running, success, failed
7. ระบบ monitor ภายนอกตรวจเว็บ/บริการต่อเนื่อง และแจ้ง down/recovered ใน Discord

## เฟส 1: Deploy Runner Core

- ใช้ dashboard/API เดิมสำหรับ manual deploy
- ใช้ GitHub webhook เฉพาะเป็น trigger ไม่ใช้ GitHub Actions deploy
- เก็บ log ต่อ job ที่ `data/logs`
- จำกัด deploy ทีละงานด้วย single-job queue

## เฟส 2: Discord Deploy Notification

เพิ่มแล้วในรอบนี้:

- `DISCORD_WEBHOOK_URL` สำหรับส่ง Discord webhook
- `DISCORD_DEPLOY_NOTIFICATIONS=true|false` สำหรับเปิด/ปิดทั้งระบบ
- `DEPLOY_BASE_URL` สำหรับลิงก์กลับ dashboard
- `discordNotifications` ใน project config สำหรับเปิด/ปิดรายโปรเจค

Event ที่ส่ง:

- queued: มีงานเข้า queue
- running: เริ่ม deploy จริง
- success: deploy สำเร็จ พร้อม duration
- failed: deploy ล้มเหลว พร้อม error

## เฟส 3: Onboard โปรเจคจริง

เริ่มจากโปรเจคที่เคย deploy แยก:

- `bbbattery`
- `ngn-network`

สิ่งที่ต้องกรอกต่อโปรเจค:

- git repo URL
- branch ที่ deploy
- image registry เช่น `ghcr.io/system-you/bbbattery`
- Dockerfile/context
- Swarm service หรือ stack name
- health check URL หลัง deploy

## เฟส 4: Monitor Loop

ต่อยอดจากระบบแจ้งเว็บล่มเดิมใน Discord:

- รวม config monitor ไว้ใกล้กับ deploy config
- monitor service/domain หลัง deploy และตามรอบเวลา
- แจ้ง Discord เมื่อ down
- แจ้ง Discord เมื่อ recovered
- ผูกเหตุการณ์ deploy ล่าสุดกับเหตุการณ์เว็บล่ม เพื่อดูว่าเว็บล่มหลัง deploy หรือไม่

## เฟส 5: Dashboard และ Operations

สิ่งที่ควรเพิ่มต่อ:

- ปุ่ม redeploy งานล่าสุด
- ปุ่มดู log ล่าสุดแบบ realtime
- สถานะ health check ต่อโปรเจค
- ประวัติ deploy แยกตาม project
- rollback ด้วย image tag ล่าสุดที่สำเร็จ
- role/token แยก read-only กับ deploy-admin

## Definition of Done

ระบบจะถือว่าครบ loop เมื่อแต่ละโปรเจคมี:

- deploy ผ่าน dashboard/API ได้
- deploy จาก GitHub webhook ได้
- Discord แจ้งเริ่ม/สำเร็จ/ล้มเหลว
- health check หลัง deploy
- monitor down/recovered ต่อเนื่อง
- log ตรวจย้อนหลังได้
- rollback plan ชัดเจน
