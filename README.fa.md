# netswitch — سوئیچ میرور apt و داکر بین ایران و بقیهٔ دنیا

**فارسی** · [English](README.md)

یک اسکریپت bash، ۱۸۵ خط، که با root اجرا می‌شود و در یک قدم `/etc/apt/sources.list` و بخش
`registry-mirrors` در `/etc/docker/daemon.json` را بازنویسی می‌کند. `ir` سریع‌ترین میرور ایرانی apt
و داکر را با زمان اتصال انتخاب می‌کند، `global` آدرس `archive.ubuntu.com` و Docker Hub را برمی‌گرداند
و `status` می‌گوید الان چه چیزی تنظیم است. دلیل وجودش: عوض کردن دستیِ لپ‌تاپ یا VPS بین میرورهای
ایرانی (سریع، ولی فقط داخل کشور) و مخزن‌های جهانی (کند یا بلاک‌شده داخل کشور) چهار ویرایش در دو
قالب بود که یکی‌شان هر بار از حافظه نوشته می‌شد.

## در یک نگاه

| | |
|---|---|
| چیست | فهرست منبع apt و میرورهای رجیستری داکر را می‌نویسد و اگر داکر بالا باشد ری‌استارتش می‌کند |
| کجا اجرا می‌شود | هر میزبان دبیان/اوبونتو با `bash`، `curl`، `bc`، `python3`، `lsb_release`؛ برای `ir`/`global` به root نیاز دارد |
| وضعیت | تک‌کامیت `a6af0ea` (۱۸ مه ۲۰۲۶)، بدون تگ نسخه؛ `status` در ۲۷ نوامبر ۲۰۲۶ روی Ubuntu 24.04.5 بررسی شد |
| مالک / دسترسی | mmallaki / عمومی — `github.com/mmallaki/netswitch`، شاخهٔ `master` |

## چطور سرهم می‌شود

```mermaid
flowchart TD
    user["sudo netswitch ir|global|status"] --> case{کدام فرمان}
    case -->|ir| probe["curl زمان اتصال به ۲ میرور apt و ۲ میرور داکر"]
    probe --> pick["سریع‌ترین اول، بقیه به‌عنوان جایگزین"]
    pick --> aptfile["/etc/apt/sources.list"]
    pick --> daemon["/etc/docker/daemon.json — registry-mirrors"]
    case -->|global| gapt["archive.ubuntu.com → sources.list"]
    case -->|global| gdocker["حذف registry-mirrors"]
    case -->|status| read["چاپ اولین خط deb + میرورهای فعلی"]
    gapt --> aptfile
    gdocker --> daemon
    aptfile --> done["خلاصهٔ چاپ‌شده"]
    daemon --> reload{"داکر فعال است؟"}
    reload -->|بله| restart["systemctl restart docker"]
    reload -->|نه| saved["تغییرات ذخیره شد، سرویس دست‌نخورده"]
```

## نقشهٔ مخزن

| مسیر | نقش |
|---|---|
| `netswitch.sh` | کل ابزار: فهرست میرورها، `fastest_mirror`، `apt_set`، `docker_set_mirrors`، `show_status`، `case` |
| `README.md`، `README.fa.md` | همین صفحه و همزاد انگلیسی‌اش |
| `AGENTS.md` | نقشهٔ فایل‌ها و قاعده‌های سخت برای ایجنت |
| `HANDOFF.md` | کار کجا متوقف شده |
| `docs/` | کارهای باز، تصمیم‌ها با گزینه‌های ردشده، معماری |

نه build دارد، نه تست، و نه کاری در CI که به سیستم دست بزند: اسکریپت فایل‌های زیر `/etc` را
می‌نویسد و هیچ کانتینری نمی‌تواند آن را برایت تأیید کند.

## اجرا

```bash
# یک‌بار
git clone https://github.com/mmallaki/netswitch.git ~/projects/netswitch
sudo cp ~/projects/netswitch/netswitch.sh /usr/local/bin/netswitch
sudo chmod +x /usr/local/bin/netswitch

# استفادهٔ روزمره
sudo netswitch ir       # میرورهای ایران؛ سریع‌ترین apt و داکر با زمان اتصال انتخاب می‌شود
sudo netswitch global   # archive.ubuntu.com + Docker Hub
netswitch status        # فقط خواندن، بدون sudo
```

`ir` این‌ها را می‌نویسد:

| فایل | محتوا |
|---|---|
| `/etc/apt/sources.list` | چهار خط `deb` برای `$CODENAME` — `main restricted universe multiverse`، `-updates`، `-backports`، `-security` |
| `/etc/docker/daemon.json` | `registry-mirrors: [سریع‌ترین، بعدی]`؛ اگر فایل نبود می‌سازد و کلیدهای دیگر را نگه می‌دارد |
| `/etc/apt/sources.list.bak` | فهرست اصلی، فقط یک‌بار، اولین بار اجرا |

میرورهای شناخته‌شده: apt `mirror.arvancloud.ir/ubuntu`، `repo.iut.ac.ir/repo/ubuntu`؛ داکر
`docker.arvancloud.ir`، `registry.docker.ir`؛ apt جهانی `archive.ubuntu.com/ubuntu`.

## بررسی

| بررسی | انتظار | دیده شد |
|---|---|---|
| `bash -n netswitch.sh` | بدون خروجی | بدون خروجی (سینتکس سالم) |
| `./netswitch.sh` بدون آرگومان | متن راهنما، خروج با کد ۱ | متن راهنما، کد ۱ |
| `./netswitch.sh status` | بخش apt + بخش داکر | `apt: (empty)`، `Docker: default (Docker Hub)` روی همین میزبان |
| `grep -c '^deb ' /etc/apt/sources.list` | بعد از `ir` و `global` برابر ۴ | در این پاس اجرا نشد — پایین را ببین |
| `docker info \| grep -A3 'Registry Mirrors'` | فهرست میرور بعد از `ir` | اینجا هیچ خطی نیست (میروری ست نشده) |

`ir` و `global` در این پاسِ مستندسازی عمداً اجرا نشدند: پیکربندی سیستم را بازنویسی می‌کنند و داکر را
ری‌استارت می‌کنند. آن‌ها را روی ماشینی که باید سوئیچ شود اجرا کن و دو ردیف آخر را ببین.

دو نکتهٔ خواندنی:

- `status` روی این میزبان `apt: (empty)` چاپ می‌کند در حالی که apt خودش بسته‌های اوبونتو را دارد. این
  ایراد چاپ اسکریپت نیست: اوبونتو ۲۴٫۰۴ منبع‌ها را در `/etc/apt/sources.list.d/ubuntu.sources`
  (deb822) نگه می‌دارد و `sources.list` را یک توضیح یک‌خطی می‌گذارد — اینجا ۷۰ بایت، که می‌گوید
  منبع‌ها جابه‌جا شده‌اند.
- `fastest_mirror` همهٔ پروب‌ها را به stderr می‌نویسد و فقط آدرس برنده را به stdout، برای همین خروجی
  `ir` زمان‌ها را نشان می‌دهد ولی `$(...)` دقیقاً یک آدرس می‌گیرد.

## تصمیم‌هایی که راحت اشتباه می‌شوند

- **سوئیچ apt روی اوبونتو ۲۴٫۰۴ به بعد بی‌اثر است.** apt تا وقتی `ubuntu.sources` (deb822) هست
  `sources.list` را نمی‌خواند؛ اسکریپت فقط `sources.list` را می‌نویسد. روی ۲۴٫۰۴ باید فایل deb822 را
  هم نوشت (`docs/OPEN-ITEMS.md`) وگرنه فرمان «موفق» چاپ می‌کند و هیچ چیز عوض نمی‌شود.
- **`apt-get update` اجرا نمی‌شود.** ایندکس‌های روی دیسک هنوز مال میرور قبلی‌اند؛ اولین
  `apt-get update` بعد از سوئیچ است که تغییر را عملی می‌کند، و ایندکس کهنه به شکل
  `Hash Sum mismatch` رو می‌شود.
- **بک‌آپ فقط یک‌بار ساخته می‌شود، برای همیشه.** `sources.list.bak` فایل اولین اجراست؛ سوئیچ بعدی
  بازنویسی‌اش نمی‌کند، پس «بازگرداندن» یعنی «برگشت به حالت اولیه»، نه «خنثی‌کردن آخرین تغییر».
- **`global` کلید `registry-mirrors` را حذف می‌کند، نه اینکه به Docker Hub اشاره دهد.** برای رجیستری
  رسمی mirror وجود ندارد؛ فهرست خالی تنها مقدار درست برای حالت جهانی است.
- **داکر ری‌استارت می‌شود، نه reload.** `systemctl restart docker` دیمن را متوقف می‌کند، پس همهٔ
  کانتینرهای روی آن هم متوقف می‌شوند (بدون `live-restore`)؛ کانتینرهایی که restart policy دارند
  برمی‌گردند، `docker run`های یک‌بارمصرف نه، و pull یا build در جریان شکست می‌خورد. وقتی چیزی در
  حال build نیست سوئیچ کن.
- **root برای `ir`/`global`، هیچ‌وقت برای `status`.** `status` فقط می‌خواند، پس اولین فرمان بی‌خطر روی
  یک میزبان ناشناس است.

## وضعیت و بعد

وضعیت فعلی: `HANDOFF.md`. کارهای باز: `docs/OPEN-ITEMS.md` (از ارزان به گران — پشتیبانی deb822 همان
چیزی است که روی ۲۴٫۰۴ مهم است). چرا یک اسکریپت است و نه یک سرویس: `docs/ARCHITECTURE.md`.

## از کجا شروع به خواندن کن

۱. `AGENTS.md` — نقشهٔ فایل‌ها و قاعده‌های سخت
۲. `HANDOFF.md` — کار کجا متوقف شده
۳. `docs/OPEN-ITEMS.md` — قدم بعدی
