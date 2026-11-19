# คู่มือ deploy หลังบ้าน 3 บริษัท

สถานะรอบ 15 ตุลาคม 2026: deploy แบบ standalone สำเร็จทั้งสามบริษัท ตรวจเสร็จหลัง 21:31 น. เวลาไทย

## ขอบเขตและการแยกบริษัท

| บริษัท | Branch | Comp_Id | Deployment ID | URL | Service | Port |
|---|---|---:|---|---|---|---:|
| Aero B | aero-b | 2 | aero-b-frontend-prod | https://aerob.appsystemyou.com | aero-b-frontend_frontend | 3192 |
| Option Bangsaen | option-bangsaen | 3 | option-bangsaen-frontend-prod | https://option-bangsaen.appsystemyou.com | option-bangsaen-frontend_frontend | 3193 |
| U Apichart Farm | u-apichart-farm | 4 | u-apichart-farm-frontend-prod | https://apichartfarm.appsystemyou.com | u-apichart-farm-frontend_frontend | 3194 |

OwnLy เดิมใช้ `main`, Comp_Id=1, service `ownlyyou_frontend`, https://ownlyyou.appsystemyou.com อย่ารวม OwnLy ในคิว deploy สามบริษัท เว้นแต่ผู้ใช้ระบุโดยตรง การ deploy รอบนี้ไม่เปลี่ยน backend, ฐานข้อมูล, RLS หรือ secrets

## สาเหตุที่รอบเดิมช้า

Dockerfile เดิมใช้ `COPY --from=builder /app ./` จึงขนทั้ง source, node_modules สำหรับพัฒนา และ Electron ลง runtime image ขนาดที่ Docker Desktop รายงานประมาณ 3.13 GB โดย node_modules ภายใน container ประมาณ 2 GB และ Electron ประมาณ 278 MB

รอบ Aero B เดิมเริ่ม 21:00 และบริการใหม่พร้อมประมาณ 21:14 เวลาไทย ส่วนใหญ่เสียกับ push และ pull/extract image ไม่ใช่ฐานข้อมูลหรือพื้นที่เซิร์ฟเวอร์เต็ม

อีกจุด: deps stage เคย COPY ทั้ง scripts ก่อน npm ci ทำให้แก้ test script ก็ทำลาย cache ของ dependencies

## รูปแบบที่แก้แล้ว — ต้องรักษาไว้

- next.config.ts ใช้ `output: 'standalone'`
- เพิ่ม outputFileTracingIncludes สำหรับ ffmpeg-static/ffmpeg และ ffprobe-static/bin/linux/x64/ffprobe; deployment ปัจจุบันเป็น Linux x64 หากเปลี่ยน architecture ต้องเปลี่ยนและทดสอบ binary ให้ตรง
- runner COPY เฉพาะ `.next/standalone`, `.next/static`, `public`
- ใช้ `node server.js`, `PORT=3090`, `HOSTNAME=0.0.0.0` เพราะ published ports 3192/3193/3194 ส่งเข้า port3090
- deps stage COPY เฉพาะ scripts/patch-next-runtime.mjs ที่ postinstall ใช้ และตั้ง ELECTRON_SKIP_BINARY_DOWNLOAD=1 ขณะ npm ci
- ไม่ใช้ `npm ci --omit=dev` ใน builder เพราะ build ยังต้องใช้ TypeScript และ build tooling
- ห้ามลบ ffmpeg/ffprobe/sharp เพื่อบีบขนาด เพราะจำเป็นกับ banner video/image
- อย่า copy node_modules จาก Windows ไป Linux image
- runtime image ที่ทดสอบรายงานประมาณ 637 MB ใน docker image ls ลดประมาณ80% จาก3.13GB; เปรียบเทียบด้วยคำสั่งเดียวกัน เพราะ inspect.Size กับ Docker Desktop disk usage อาจเป็นคนละ metric

## ก่อน deploy ทุกครั้ง

1. ยืนยันผู้ใช้อนุญาต deploy หากสั่งหยุดให้หยุดคิว ไม่ถือว่า push branch คืออนุญาต deploy
2. อ่าน git status ของ source repo และ deploy checkout ห้ามทับงานที่ยังไม่ commit
3. ตรวจ config/company-deployment.json, TENANT_COMP_ID, frontend/backend URLs และ branch ให้ตรงตาราง
4. Push เฉพาะ3company branches และ fetch/merge เข้าสำเนา `data/repos/<deployment-id>` ตรวจ diff เทียบ origin ว่ามีเพียงความต่างตั้งค่าที่ตั้งใจไว้ อย่า merge main ที่มีงานค้าง
5. ตรวจ `config/deployments.json` localPath ชี้ deploy checkout ที่ถูกต้อง ปัจจุบัน pullBeforeBuild=false จึงไม่อัปเดต source ให้อัตโนมัติ ต้อง fetch/merge เองก่อนกด deploy
6. ตรวจ SHA ด้วย git rev-parse HEAD ใน checkout ที่จะ build จริง ไม่ใช้ SHA จาก working tree อื่นมาคาดเดา
7. รัน TypeScript, product regression tests และตรวจ Comp_Id ตามขอบเขตการเปลี่ยนแปลง การทดสอบฐานข้อมูลต้องเป็น rollback transaction และไม่แก้สินค้าจริงโดยไม่จำเป็น
8. หากเปลี่ยน Dockerfile หรือ tracing ต้อง smoke-test image: /api/version, /login, static assets และ ffmpeg/ffprobe/sharp ก่อนปล่อย
9. ตรวจขนาด image หากเพิ่มมากผิดปกติ โดยเฉพาะเกิน1GB ให้หาสาเหตุก่อน push อย่าแก้ด้วยการเพิ่ม timeout อย่างเดียว
10. จด image/digest เดิมของแต่ละ service และ OwnLy ก่อนเริ่ม เพื่อ rollback และยืนยัน OwnLy ไม่เปลี่ยน

## ขั้นตอน deploy และการตัดสินว่าสำเร็จ

ใช้ deploy-system ที่ localhost:7010 และ deployment ID ตามตาราง ส่งงานเพียงหนึ่งรอบต่อบริษัท ไม่กดซ้ำเมื่อยัง queued/running

ลำดับจริง: build -> push registry -> update Swarm -> รอ task ของ image ใหม่เป็น Running -> ตรวจ /api/version ให้ SHA ตรง -> ตรวจ health URL -> บันทึก success

ตรวจ logs ที่ `data/logs/<job-id>.log` แยกให้ได้ว่าช้าที่ compile, push หรือ Preparing บนเซิร์ฟเวอร์ อย่าเรียกว่าล้มเหลวจาก health retry ระหว่าง pull image เพียงอย่างเดียว และอย่าเรียกว่าสำเร็จจาก build/push เพียงอย่างเดียว

เกณฑ์ผ่าน:

- Swarm service image ตรง tag/digest ที่ต้องการ และ UpdateStatus=completed
- มี task ใหม่ Running ไม่มี rejected/failed/rollback
- https://<company>/api/version รายงาน SHA ตรง source checkout
- /login HTTP200 และไฟล์ /_next/static ที่หน้า login อ้างถึงโหลดสำเร็จ
- /api/product-options เมื่อไม่เข้าสู่ระบบยังต้อง401
- ทดสอบ company binding และข้อมูลสินค้าเพิ่มเติมตามการเปลี่ยนแปลง
- OwnLy service image/digest เท่าเดิม และหน้า login ยังตอบปกติ

## หยุดคิวและ rollback

deploy-system รุ่นนี้ไม่มี cancel endpoint สำหรับคิว การหยุด runner จะยกเลิกเฉพาะคิวในหน่วยความจำ แต่คำสั่ง Docker build หรือ Swarm rollout ที่ส่งไปแล้วอาจยังทำต่อ ต้องตรวจ process และ service จริง ห้ามสรุปว่าหยุดแล้วจากการปิดหน้าเว็บ

หากจำเป็นต้องหยุด runner ให้ตรวจ PID/command line ว่าเป็น node src/server.js ของ deploy-system ก่อน ห้ามฆ่า node.exe ทั้งหมด หลังแก้ไขจึงเปิดใหม่แบบ hidden และ queue เฉพาะบริษัทที่ยังต้องทำ

หาก image ใหม่มีปัญหา ใช้ rollback เฉพาะ service นั้น:

```sh
docker service update --rollback --detach=true <company-service>
docker service inspect <company-service> --format '{{.Spec.TaskTemplate.ContainerSpec.Image}} {{json .UpdateStatus}}'
docker service ps <company-service> --filter desired-state=running
```

ต้องรอ rollback_completed และตรวจ URL/version กลับตรง image เดิม อย่าสั่ง rollback ซ้ำโดยไม่ดูสถานะ และห้าม rollback service OwnLy เมื่อแก้บริษัทอื่น

อย่าเปิด autoDeploy กลับเอง การอนุญาต deploy ครั้งเดียวไม่เท่ากับอนุญาตเปิด autoDeploy ถาวร หากปิด notification ชั่วคราวเพื่อทดสอบ ให้คืนค่าหลังจบ และอย่าบันทึก token/password/private key ลงคู่มือหรือ Git

## หลักฐานทดสอบแพ็กเกจใหม่

- Standalone image เปิด /login200 และ /api/version ที่ SHA ตรง
- ไฟล์ static18รายการบนหน้า login ตอบสำเร็จทั้งหมด
- FFmpeg และ FFprobe รันได้จริง ทดสอบสร้าง H.264 MP4 0.2วินาทีและอ่าน duration กลับ
- Sharp สร้าง JPEG ได้
- TypeScript อาจยังถูก traced โดย Next.js แม้ไม่ใช่ dev build; ไม่ควรลบทิ้งด้วยมือโดยไม่ตรวจผล
- ข้อจำกัดเดิม: ยังไม่ได้ทดสอบ create/edit ผ่าน browser พร้อมอัปโหลดรูปจริงครบทุกบริษัท เนื่องจากสิทธิ์ browser file upload; การทดสอบ SQL create/edit และ company isolation ผ่าน rollback ครบทั้งสามแล้ว

## ผล deployment จริง

| บริษัท | SHA ที่ใช้งานจริง | เวลา job เริ่ม–สำเร็จ (ไทย) | ระยะเวลา |
|---|---|---|---|
| Aero B | 5dea494986bc19d4e3b18f2cc579f9834159ce1c | 21:21:53–21:25:07 | 3นาที14วินาที |
| Option Bangsaen | 820c3b23e276c488342c0abfbb80b072b0766456 | 21:25:07–21:28:05 | 2นาที58วินาที |
| U Apichart Farm | b6ef7b1f92f9fa5a0663b445dd9967d432e92ec7 | 21:28:05–21:30:56 | 2นาที51วินาที |

เวลาเป็นระยะ job จากlog ไม่รวมเวลารอในคิว และไม่ใช่ SLA สำหรับทุกครั้ง รอบนี้ image จริงประมาณ636MBเทียบกับ3.13GBเดิม

ทั้งสาม: Swarm UpdateStatus=completed, taskใหม่Running, HTTPS/api/versionตรงSHA, /login200, static assets18รายการต่อบริษัทโหลดสำเร็จ, anonymous/product-options401 และ sessionจากบริษัทอื่น401

Option/Farm: ล็อกอินด้วยบัญชีบริษัทที่ผู้ใช้ให้ไว้และอ่าน /api/product-options ได้200 โดย Comp_Id ตรง3/4

Aero B: การลองkin2ครั้งแรกตอบ401; ตรวจฐานข้อมูลพบชื่อบัญชีเดิมkinaerob ไม่ใช่kin2 ไม่ได้เปลี่ยนบัญชีหรือรหัสผ่าน จึงยังไม่ยืนยัน authenticated smoke test ด้วยบัญชีจริงAero B ส่วนเว็บ,version,staticและการปฏิเสธforeign sessionผ่านแล้ว อย่าบันทึกรหัสผ่านลงเอกสารนี้

OwnLy เดิมยังเป็น prod-local-2db1d1de01d9 digest183c116dd64d88b609f95f92b6652f13dff43cd522caacb0acf963f6a7d4d6ba และ /login200 ไม่ได้deploy OwnLy/backendในรอบนี้

หลักฐาน: data/company-standalone-verification.json และ logs20261015142153856-aero-b-frontend-prod.log,20261015142153941-option-bangsaen-frontend-prod.log,20261015142153944-u-apichart-farm-frontend-prod.log

Source branch commits ของ standalone: aero-b c2139b5, option-bangsaen b34f2c2, u-apichart-farm9bca729 ถูกpushแล้ว; SHAที่deployเป็นmerge commitในdeploy checkout จึงต่างจากbranch sourceแต่รวมแพตช์เดียวกัน
