# دليل تشغيل مشروع Deal One محلياً (Local Development Guide)

هذا الملف يحتوي على أوامر التيرمنال المطلوبة لتشغيل المشروع بالكامل محلياً (**Backend + Admin Web + Flutter Mobile App**) وحل أشهر مشاكل التشغيل.

---

## 1. التأكد من قواعد البيانات (PostgreSQL & Redis)

قبل تشغيل الـ Backend، تأكد أن **PostgreSQL** (بورت `5432`) و **Redis** (بورت `6379`) يعملان:

```bash
# فحص البورتات الشغالة
ss -tlnp | grep -E ':(5432|6379|3000|5173)'
```

إذا كنت تستخدم Docker Compose لتشغيلهم:

```bash
docker compose up -d postgres redis
```

---

## 2. تشغيل الـ Backend (NestJS — Port 3000)

افتح تيرمنال في مجلد المشروع الرئيسي ونفّذ:

```bash
cd "/home/ibrahim-elshishtawy/flutter project/deal one/backend"

# 1. تحديث Prisma Client وتطبيق أي Migrations جديدة (عند وجود تعديلات في الداتابيز)
npx prisma generate
npx prisma migrate deploy

# 2. تشغيل السيرفر في وضع التطوير (مع Auto-Reload)
npm run start:dev
```

> **ملاحظة مهمة:** لو ظهر خطأ `EADDRINUSE: address already in use :::3000` أو لو ظهرت رسالة `Cannot GET /api/v1/...` رغم وجود الكود، فهذا يعني أن هناك نسخة قديمة من السيرفر ما زالت تعمل على البورت `3000`. أوقفها أولاً ثم أعد التشغيل:
> ```bash
> fuser -k 3000/tcp
> npm run start:dev
> ```

---

## 3. تشغيل لوحة التحكم Admin Web (React + Vite — Port 5173)

افتح تيرمنال ثاني ونفّذ:

```bash
cd "/home/ibrahim-elshishtawy/flutter project/deal one/admin-web"
npm run dev
```

ستعمل لوحة التحكم على:
- `http://localhost:5173`

---

## 4. تشغيل تطبيق الموبايل Flutter على الـ Emulator

### أ) تشغيل على Android Emulator (الطريقة الأضمن)

افتح تيرمنال ثالث ونفّذ:

```bash
cd "/home/ibrahim-elshishtawy/flutter project/deal one/deal one app"

# عرض الأجهزة / الإيموليتورز المتاحة
flutter devices

# تشغيل التطبيق وربطه مباشرة بالسيرفر المحلي (10.0.2.2 هو localhost الجهاز من داخل Android Emulator)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

### ب) بديل: استخدام `adb reverse` (يعمل مع Emulator أو موبايل حقيقي موصل بـ USB)

```bash
# تحويل بورت 3000 من الموبايل/الإيموليتور إلى جهازك مباشرة
adb reverse tcp:3000 tcp:3000

cd "/home/ibrahim-elshishtawy/flutter project/deal one/deal one app"
flutter run
```

*(في وضع الـ Debug، التطبيق يتصل تلقائياً بـ `http://127.0.0.1:3000/api/v1`)*

### ج) خيار اختياري: تخطي شاشة تسجيل الدخول أثناء التطوير

```bash
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1 \
  --dart-define=ENABLE_DEV_GUEST_AUTH=true
```

---

## 5. أوامر فحص سريعة (Troubleshooting)

### التأكد من أن الـ Backend يستجيب والـ Welcome Screen شغال
```bash
curl -s http://localhost:3000/api/v1/public/welcome-screen | head -c 300
```

### إعادة تشغيل كل الخدمات بسرعة
```bash
# إيقاف البورتات القديمة (Backend + Admin Web)
fuser -k 3000/tcp 5173/tcp
```
ثم أعد تشغيل `npm run start:dev` في `backend/` و `npm run dev` في `admin-web/`.
Ran check git status and welcome module
Ran check running local servers and ports
Ran inspect running backend and frontend processes
Ran check welcome-screen module registration
Ran check mobile app API base URL config
Analyzed app_config.dart:L1-80
Ran check Prisma migration status
Analyzed app_config.dart:L77-107
Created LOCAL_DEV_GUIDE.md

الكود والموديول بتاع **Welcome Screen** معمولين فعلاً والداتابيز محدثة (`37 migrations` — up to date)، لكن سبب ظهور خطأ:
`Cannot GET /api/v1/admin/welcome-screen` وعدم ظهور الداتا في الموبايل هو إن **سيرفر الـ Backend الشغال حالياً على بورت `3000` (PID `103955`) شغال من الساعة `19:09`** — يعني **قبل** ما موديول `welcome-screen` يتضاف (`19:22`–`19:32`)، فالسيرفر لسه محمّل النسخة القديمة في الميموري.

### الحل الفوري (أعد تشغيل الـ Backend):
```bash
fuser -k 3000/tcp
cd "/home/ibrahim-elshishtawy/flutter project/deal one/backend"
npm run start:dev
```
وبعدها اعمل Refresh للـ Admin Web وهتلاقي البيانات ظهرت، وفي الموبايل شغّله بالأمر:
```bash
cd "/home/ibrahim-elshishtawy/flutter project/deal one/deal one app"
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

---

وعملتلك ملف الدليل الكامل بأوامر التيرمنال لتشغيل الـ Backend والـ Admin Web والـ Flutter Emulator وحل مشاكل البورتات هنا:
- [LOCAL_DEV_GUIDE.md](file:///home/ibrahim-elshishtawy/flutter%20project/deal%20one/LOCAL_DEV_GUIDE.md)