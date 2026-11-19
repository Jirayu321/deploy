# Backup Upload API (MinIO)

เอกสารนี้อธิบายวิธีขอ token และส่งไฟล์ backup เข้า MinIO ผ่าน API ของ `console.appsystemyou.com` API รับข้อมูลไฟล์เป็น request body แล้ว stream ไปยัง MinIO โดยตรง

## ปลายทางและข้อจำกัด

| รายการ | ค่า |
| --- | --- |
| Login | `POST https://console.appsystemyou.com/api/backups/login` |
| Upload | `PUT https://console.appsystemyou.com/api/backups?filename=...` |
| Bucket | `systemyou` |
| Prefix | `Backup Data /` |
| ขนาดสูงสุด | 10,000,000,000 bytes (10 GB) |
| อายุ token | 30 นาที |

ตัวอย่าง object key: `Backup Data /Backup_2026_09/SUS01_04WidenInventory_FULL_20260930_130733.bak.gz`

## 1. ขอ access token

ส่ง MinIO access key และ secret key ใน HTTPS request body (ห้ามใส่ใน URL):

```bash
curl --fail-with-body \
  -X POST "https://console.appsystemyou.com/api/backups/login" \
  -H "Content-Type: application/json" \
  -d '{"accessKey":"<MINIO_ACCESS_KEY>","secretKey":"<MINIO_SECRET_KEY>"}'
```

เมื่อสำเร็จจะได้ `200 OK`:

```json
{
  "tokenType": "Bearer",
  "accessToken": "<short-lived-token>",
  "expiresIn": 1800
}
```

นำ `accessToken` ไปใช้ในคำขอ upload ต่อไป Token หมดอายุใน 30 นาที หรือเมื่อ API service restart แล้วต้อง login ใหม่

## 2. Upload ไฟล์

ใส่ path สัมพัทธ์ใน `filename` และ URL encode เครื่องหมาย `/` เป็น `%2F`:

```bash
curl --fail-with-body \
  -X PUT "https://console.appsystemyou.com/api/backups?filename=Backup_2026_09%2FSUS01_04WidenInventory_FULL_20260930_130733.bak.gz" \
  -H "Authorization: Bearer <short-lived-token>" \
  -H "Content-Type: application/gzip" \
  --data-binary "@SUS01_04WidenInventory_FULL_20260930_130733.bak.gz"
```

`--data-binary` ส่ง bytes ของไฟล์โดยตรง ไม่ใช่ multipart form ส่วน `/` ใน `filename` ใช้ระบุโฟลเดอร์ปลายทาง ชื่อไฟล์ข้างต้นจะถูกเก็บเป็น `Backup Data /Backup_2026_09/SUS01_04WidenInventory_FULL_20260930_130733.bak.gz`

สามารถส่งชื่อผ่าน `X-Filename` header แทน query parameter ได้ หากไม่ได้ระบุ `filename` ใน URL

### กฎของ filename

- อนุญาตเฉพาะ `A-Z`, `a-z`, `0-9`, `_`, `-`, `.`, `/`
- ต้องเป็น relative path; ห้าม `/` นำหน้าหรือต่อท้าย
- ห้าม `..`, backslash (`\\`) และ path segment ว่าง
- จำกัดไม่เกิน 3 segments รวมชื่อไฟล์ เช่น `folder/file.bak.gz` หรือ `year/month/file.bak.gz`
- แต่ละ segment ไม่เกิน 255 ตัวอักษร; path ทั้งหมดไม่เกิน 1024 ตัวอักษร

Path ที่ผิดรูปแบบจะได้ `400 Bad Request` และไม่ได้ส่งไป MinIO

## ตัวอย่าง PowerShell

```powershell
$login = Invoke-RestMethod `
  -Method Post `
  -Uri "https://console.appsystemyou.com/api/backups/login" `
  -ContentType "application/json" `
  -Body (@{
    accessKey = "<MINIO_ACCESS_KEY>"
    secretKey = "<MINIO_SECRET_KEY>"
  } | ConvertTo-Json)

Invoke-WebRequest `
  -Method Put `
  -Uri "https://console.appsystemyou.com/api/backups?filename=Backup_2026_09%2FSUS01_04WidenInventory_FULL_20260930_130733.bak.gz" `
  -Headers @{ Authorization = "Bearer $($login.accessToken)" } `
  -ContentType "application/gzip" `
  -InFile ".\SUS01_04WidenInventory_FULL_20260930_130733.bak.gz"
```

## ผลลัพธ์เมื่อสำเร็จ

API ตอบ `201 Created` พร้อมข้อมูล object ที่บันทึก:

```json
{
  "ok": true,
  "bucket": "systemyou",
  "key": "Backup Data /Backup_2026_09/SUS01_04WidenInventory_FULL_20260930_130733.bak.gz",
  "filename": "Backup_2026_09/SUS01_04WidenInventory_FULL_20260930_130733.bak.gz",
  "size": 123456,
  "etag": "..."
}
```

## HTTP errors

| HTTP | ความหมาย |
| --- | --- |
| `400` | filename หรือ login body ไม่ถูกต้อง |
| `401` | MinIO credentials ไม่มีสิทธิ์ หรือ token ไม่ถูกต้อง/หมดอายุ |
| `413` | ไฟล์เกินขนาดสูงสุดที่ตั้งไว้ |
| `429` | IP เดียวกัน login เกิน 10 ครั้งใน 5 นาที |
| `502` | เชื่อมต่อหรือ upload ไป MinIO ไม่สำเร็จ |
| `503` | API ยังไม่ได้ตั้งค่า MinIO หรือ session เต็ม |

## พฤติกรรมและการเก็บรักษา

- หาก object key ซ้ำ การ `PUT` จะเขียนทับไฟล์เดิม (overwrite) ไม่มีการตอบ 409 เพื่อป้องกันชื่อซ้ำ ควรใช้ชื่อที่มีวันเวลาไม่ซ้ำกัน
- API ไม่มี retention/lifecycle และไม่ลบไฟล์อัตโนมัติ การตั้งอายุไฟล์ต้องทำแยกใน MinIO bucket policy
- API ส่งไฟล์เป็น single streamed `PUT`; ยังไม่รองรับ S3 multipart upload หรือ resume หากการเชื่อมต่อขาดต้องเริ่มส่งไฟล์ใหม่
- Login ตรวจสิทธิ์เข้าถึง bucket และ upload ใช้ credentials จาก login session ซึ่ง API เก็บไว้ใน process memory จน token หมดอายุ

## ความปลอดภัย

- ใช้ HTTPS เท่านั้น ส่ง `accessKey` และ `secretKey` ใน JSON body ห้ามใส่ใน URL, source code หรือ log
- ใช้ MinIO service account สำหรับ backup โดยให้สิทธิ์เท่าที่จำเป็นกับ bucket/prefix นี้
- จำกัด token ให้ผู้รับที่เชื่อถือได้ และ login ใหม่เมื่อ token หมดอายุ
