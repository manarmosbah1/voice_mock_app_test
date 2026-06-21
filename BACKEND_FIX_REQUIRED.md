# مطلوب من فريق الباك إند — إصلاح بدء المكالمات الصوتية

**التاريخ:** 10 يونيو 2026  
**السيرفر:** `https://omni-backend.mohamed-rabiee.tech`  
**التطبيق:** Flutter Voice Agent App (APK للعملاء)

---

## 1. ملخص المشكلة

تطبيق الموبايل يتصل بالسيرفر المرفوع بنجاح، لكن عند الضغط على **Start Call** يظهر الخطأ:

> **Server error (500). The backend failed to start the call.**

السبب: endpoint بدء المكالمة يرجع **500 Internal Server Error** بدل ما يرجع بيانات المكالمة.

---

## 2. إعادة إنتاج المشكلة (Reproduce)

يمكن إعادة المشكلة **بدون التطبيق**:

### الطلب

```http
POST https://omni-backend.mohamed-rabiee.tech/v1/interactions
Content-Type: application/json

{"interaction_type": "voice"}
```

### النتيجة الحالية

```
HTTP 500 Internal Server Error
```

### النتيجة المطلوبة

```
HTTP 201 Created
```

```json
{
  "interaction_id": "uuid-here",
  "agent": {
    "id": "...",
    "name": "...",
    "agent_type": "voice",
    "status": "in_call"
  },
  "livekit_token": "eyJ...",
  "livekit_url": "wss://your-public-livekit-server.com"
}
```

### أوامر الاختبار

**PowerShell (Windows):**
```powershell
Invoke-RestMethod -Uri "https://omni-backend.mohamed-rabiee.tech/v1/interactions" `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"interaction_type":"voice"}'
```

**curl:**
```bash
curl -X POST "https://omni-backend.mohamed-rabiee.tech/v1/interactions" \
  -H "Content-Type: application/json" \
  -d '{"interaction_type":"voice"}'
```

**التحقق من صحة السيرفر:**
```bash
curl https://omni-backend.mohamed-rabiee.tech/health
# المتوقع: {"status":"healthy"}
```

---

## 3. ماذا يفعل هذا الـ Endpoint؟ (حسب OpenAPI)

حسب توثيق الـ API على:  
`https://omni-backend.mohamed-rabiee.tech/openapi.json`

عند استدعاء `POST /v1/interactions` يجب أن يقوم الباك إند بـ:

1. البحث عن **voice agent** بحالة `idle`
2. التأكد أن **supervisor** الخاص به **نشط ويراقب** (آخر استدعاء لـ `GET /v1/supervisors/me/dashboard` كان حديثاً)
3. إنشاء **LiveKit room**
4. توليد **LiveKit token** للعميل
5. إرجاع `interaction_id` + `agent` + `livekit_token` + `livekit_url`

> **ملاحظة:** هذا endpoint **لا يحتاج Authentication** من العميل (customer-facing, no auth).

---

## 4. الأسباب المحتملة للخطأ 500

| الأولوية | السبب | الوصف |
|----------|--------|--------|
| 🔴 عالية | **LiveKit غير مضبوط على Production** | `LIVEKIT_URL` / `LIVEKIT_API_KEY` / `LIVEKIT_API_SECRET` ناقصة أو خاطئة |
| 🔴 عالية | **LIVEKIT_URL = localhost** | الموبايل لا يستطيع الوصول لـ localhost على سيرفر الباك إند |
| 🟠 متوسطة | **لا يوجد supervisor نشط** | لا أحد فاتح الـ supervisor dashboard |
| 🟠 متوسطة | **لا يوجد voice agent بحالة idle** | كل الـ agents مشغولة أو غير موجودة |
| 🟠 متوسطة | **Voice Worker غير شغال** | الخدمة اللي بتدخل الـ agent على LiveKit room مش deployed |
| 🟡 منخفضة | **مشكلة Database / Redis** | فشل في حفظ الـ interaction أو قراءة الـ agents |
| 🟡 منخفضة | **Exception غير معالج** | خطأ في الكود يرجع 500 بدل رسالة واضحة 4xx |

---

## 5. checklist الإصلاح المطلوب

### أ) فحص الـ Logs

```bash
# مثال لو Docker
docker logs <backend-container-name> --tail 200

# أو حسب طريقة الـ deployment
journalctl -u <service-name> -n 200
```

**المطلوب:** مشاركة الـ stack trace الكامل عند تنفيذ `POST /v1/interactions`.

---

### ب) ضبط متغيرات LiveKit على السيرفر

تأكدوا من وجود هذه المتغيرات في بيئة **Production**:

| المتغير | المطلوب | مثال صحيح | مثال خاطئ |
|---------|---------|-----------|-----------|
| `LIVEKIT_URL` | عنوان عام يبدأ بـ `wss://` | `wss://your-project.livekit.cloud` | `ws://localhost:7880` |
| `LIVEKIT_API_KEY` | API Key من LiveKit | `APIxxxxx` | فارغ |
| `LIVEKIT_API_SECRET` | API Secret من LiveKit | `secret...` | فارغ |

**اختبار الاتصال بـ LiveKit من السيرفر:**
- السيرفر يجب أن يقدر يوصل لـ LiveKit Cloud أو LiveKit self-hosted
- الـ URL اللي بيرجع في `livekit_url` لازم يكون **public** ويوصل من أي موبايل على الإنترنت

---

### ج) التأكد من الـ Prerequisites قبل الاختبار

قبل ما تجربوا `POST /v1/interactions`، لازم:

- [ ] يوجد **supervisor account** مسجل
- [ ] الـ supervisor **فاتح الـ dashboard** في المتصفح (`GET /v1/supervisors/me/dashboard` اتعمل مؤخراً)
- [ ] يوجد **voice agent** واحد على الأقل
- [ ] الـ agent بحالة **`idle`** (مش `in_call` ولا `paused`)
- [ ] الـ **voice worker** شغال على السيرفر

---

### د) تشغيل Voice Worker

تأكدوا إن خدمة الـ voice agent worker (اللي بتتصل بـ LiveKit وتشغّل الـ AI agent) **deployed وشغالة** على production، مش بس الـ API.

---

### هـ) تحسين معالجة الأخطاء (مهم)

بدل ما يرجع **500**، المفروض يرجع رسائل واضحة:

| الحالة | HTTP Status المقترح | رسالة `detail` |
|--------|---------------------|----------------|
| لا supervisor نشط | `503` أو `409` | `No supervisor is actively monitoring` |
| لا voice agents متاحة | `503` أو `409` | `No idle agents available` |
| LiveKit غير مضبوط | `503` | `LiveKit is not configured` |
| فشل الاتصال بـ LiveKit | `502` | `Failed to connect to LiveKit server` |

ده هيخلي التطبيق يعرض رسالة واضحة للمستخدم بدل "Server error 500".

---

## 6. خطوات التحقق بعد الإصلاح

### الخطوة 1 — Health check
```bash
curl https://omni-backend.mohamed-rabiee.tech/health
```
✅ المتوقع: `{"status":"healthy"}`

### الخطوة 2 — Supervisor dashboard مفتوح
- سجّل دخول كـ supervisor
- افتح الـ dashboard في المتصفح واتركه مفتوح

### الخطوة 3 — تأكد من voice agent idle
```http
GET /v1/supervisors/me/dashboard
Authorization: Bearer <supervisor-jwt-token>
```
✅ المتوقع: agent واحد على الأقل `agent_type: "voice"` و `status: "idle"`

### الخطوة 4 — ابدأ مكالمة
```http
POST /v1/interactions
Content-Type: application/json

{"interaction_type": "voice"}
```
✅ المتوقع: **HTTP 201** مع `livekit_token` و `livekit_url`

### الخطوة 5 — تحقق من livekit_url
- لازم يبدأ بـ `wss://`
- **مش** `localhost` أو `127.0.0.1`

### الخطوة 6 — اختبار من التطبيق
- APK مضبوط على: `https://omni-backend.mohamed-rabiee.tech/v1`
- اضغط Start Call → المفروض تفتح شاشة المكالمة

---

## 7. إعدادات التطبيق (للعلم — لا تحتاج تغيير)

التطبيق مضبوط بالفعل على السيرفر الصحيح:

```
baseUrl = https://omni-backend.mohamed-rabiee.tech/v1
```

| Endpoint في التطبيق | الاستخدام |
|---------------------|-----------|
| `POST /interactions` | بدء المكالمة |
| `GET /supervisors/me/dashboard` | عرض الـ agents |
| `PATCH /interactions/{id}` | إنهاء المكالمة |

**Supabase** (للتسجيل والـ auth):
```
https://wtcgejudonztjtdishft.supabase.co
```

تأكدوا إن الباك إند على production متصل **بنفس مشروع Supabase** ده.

---

## 8. تدفق المكالمة الكامل (Flow)

```
[موبايل العميل]                    [الباك إند]                      [LiveKit]
       |                                 |                               |
       |  POST /v1/interactions          |                               |
       |  {"interaction_type":"voice"}   |                               |
       |-------------------------------->|                               |
       |                                 |  يتحقق: supervisor نشط؟      |
       |                                 |  يتحقق: voice agent idle؟      |
       |                                 |  ينشئ LiveKit room ---------->| 
       |                                 |  يولّد token                  |
       |  201 + token + livekit_url      |                               |
       |<--------------------------------|                               |
       |                                 |                               |
       |  يتصل بـ LiveKit (WebSocket)    |                               |
       |---------------------------------------------------------------->|
       |                                 |  Voice Worker ينضم للـ room   |
       |                                 |<------------------------------|
       |  مكالمة صوتية نشطة              |                               |
```

**المشكلة الحالية:** الخطوة `POST /v1/interactions` تفشل بـ 500 قبل ما يوصل لـ LiveKit.

---

## 9. ملخص سريع للإرسال

> **`POST /v1/interactions` يرجع 500 على production.**  
> محتاجين: فحص logs + ضبط LiveKit env vars + supervisor dashboard مفتوح + voice agent idle + voice worker شغال.  
> لما الـ endpoint يرجع 201 مع `livekit_token` و `livekit_url` عام (`wss://`)، التطبيق هيشتغل تلقائياً.

---

## 10. للتواصل

لو في أي استفسار عن سلوك التطبيق أو الـ endpoints اللي بيستخدمها، راجعوا:
- API Docs: `https://omni-backend.mohamed-rabiee.tech/docs`
- OpenAPI: `https://omni-backend.mohamed-rabiee.tech/openapi.json`
