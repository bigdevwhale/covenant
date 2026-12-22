# Google Play – всё для ручной публикации

Тексты лежат в `listing/<язык>/*.txt` (копируйте как есть), графика – в `graphics/`, пост о выходе – в `post/`.
Ниже – что вписать в каждое поле Play Console и в каком порядке.

## 0. Перед стартом

- **Права на музыку и иллюстрации.** Они сделаны нейросетями. Проверьте, что тариф сервиса, в котором созданы семь треков, разрешал коммерческое использование на момент генерации.
- **Нужен AAB, не APK.** Релизный workflow кладёт в GitHub Release `Covenant-v<версия>.aab` рядом с `Covenant.apk`.
  Собрать AAB без релиза: Actions → **Release** → Run workflow, указать версию и снять галочку **publish**. Файл будет в артефактах запуска.
- **Размер.** Базовый модуль около 26 МБ, картины и музыка (около 110 МБ) лежат в install-time asset pack и ставятся вместе с игрой.
- **Target API 36** – требование Play с 31.08.2026. Шаблон Godot 4.5.1 поднимает `tools/android_api36.py`, workflow проверяет результат.
- **Регистрация имени пакета.** Если Play Console пишет «You can't use this package name because it hasn't been registered»
  ([справка Google](https://support.google.com/googleplay/android-developer/answer/16761053)):
  1. Play Console → **Android developer verification** → **Package names** → **Register package name** → `com.covenant.game`.
  2. **Select key** → ключ с SHA-256 `6bbf452062e8367b7b0e366fe7913be03fa89e569e1fbbd948951ebea5aad559`
     (сертификат CN=Covenant, O=bigdevwhale, проверено по `Covenant.apk` из v0.30.0).
  3. **Upload APK** → скопировать сниппет и запустить workflow **Package registration proof**. APK – в артефактах запуска.
  4. Дождаться письма о регистрации, потом создавать приложение.
- **Имя пакета.** 22.12.2026 страницы `com.covenant.game` в Play не было, но имя может быть занято неопубликованным приложением.
  Это выяснится только при регистрации или первой загрузке.
- **Подпись (Play App Signing).** При первой загрузке выберите **«Использовать свой ключ»** и загрузите ключ из того же keystore через PEPK.
  Тогда APK с GitHub и версия из Play обновляют друг друга. Если ключ создаст Google, они друг на друга не встанут.
- **versionCode** – номер запуска workflow, он только растёт. Не загружайте локальную сборку: в `export_presets.cfg` код 42,
  и после него Play не примет сборки из CI, пока их номер не станет больше.
- **Новый личный аккаунт разработчика** (создан после ноября 2023): перед production нужен закрытый тест, минимум 12 тестировщиков 14 дней подряд.
  Если аккаунт уже прошёл это с другими приложениями StillCraft, можно сразу в production.
- **Автозагрузка из CI** (`play.yml`, как в остальных приложениях) пока не подключена: первую версию загружают вручную.

## 1. Создание приложения

| Поле | Значение |
|---|---|
| App name | `Завет: карточный рогалик` |
| Default language | **Russian – ru-RU** (игра только на русском) |
| App or game | **Game** |
| Free or paid | Free |
| Declarations | обе галочки |

## 2. Store listing → Main store listing

| Поле | ru-RU | en-US (Add translations → English) |
|---|---|---|
| App name (≤30) | `listing/ru-RU/title.txt` (24) | `listing/en-US/title.txt` (29) |
| Short description (≤80) | `listing/ru-RU/short_description.txt` (78) | `listing/en-US/short_description.txt` (72) |
| Full description (≤4000) | `listing/ru-RU/full_description.txt` | `listing/en-US/full_description.txt` |
| App icon 512×512 | `graphics/icon-512.png` | та же |
| Feature graphic 1024×500 | `graphics/feature-graphic-ru.png` | `graphics/feature-graphic-en.png` |
| Phone screenshots (2–8) | `graphics/screenshots-ru/1…6.png` | `graphics/screenshots-en/1…6.png` |

Порядок скриншотов: бой, культы, дорога, колода, бог, финал. Пересобрать: команды в начале `tools/play.py`.
В английском описании первой строкой сказано, что игра на русском. Не убирайте её: иначе будут жалобы и низкие оценки.

## 3. Store settings

| Поле | Значение |
|---|---|
| Category | Game → **Card** |
| Tags (до 5) | карточная игра, рогалик, колодостроение, офлайн, для одного игрока (ближайшие из списка Play) |
| Email address | *ваш публичный email*, его увидят все |
| Website | `https://bigdevwhale.github.io/stillcraft/apps/covenant/` |

## 4. App content

- **Privacy policy:** `https://github.com/bigdevwhale/covenant/blob/main/PRIVACY.md`
- **App access:** все функции доступны без ограничений.
- **Ads:** нет.
- **Target audience:** 13–15, 16–17, 18+. Младше 13 не отмечать: это мрачное фэнтези, и включатся правила для семей.
- **Data safety:** приложение не собирает и не передаёт данные. Разрешений нет, интернета нет.
- **Government, financial, health, news:** нет.

**Content rating (IARC)**, категория **Game**. Предлагаемые ответы, сверьте с формулировками анкеты:

- Насилие: **да**, фэнтезийное: существа и враги, часть из них похожа на людей, теряют здоровье и гибнут. Бумажная графика, без расчленёнки. Своих существ можно приносить в жертву.
- Кровь: **да**, немного и рисованная: культ Вампира, «Пир крови», капля крови у губ на портрете.
- Страшное: **да**: скелеты, демоны, мёртвые боги, мрачная атмосфера.
- Религиозные и оккультные мотивы: **есть**, вымышленные культы, жертвы, пробуждение бога, Демонолог и Падший ангел.
- Алкоголь: **упоминается** вино в тексте одной карты, у Вампира в руке бокал. Табак и наркотики: **нет**.
- Азартные игры: на настоящие деньги **нет**, игровой валюты тоже нет. Если анкета спросит об имитации: в одной встрече («Кости палача») игрок платит 5 жизней за бросок костей, и от него зависит размер усиления.
- Сексуальный контент, ненормативная лексика: **нет**.
- Общение игроков, местоположение, покупки: **нет**.

## 5. Релиз

Production (или Closed testing) → Create new release → загрузить AAB → What's new из `listing/<язык>/release_notes.txt` (≤500) → страны → на проверку.

## 6. После публикации

1. Пост из `post/` с картинкой `graphics/post-<язык>.png`.
2. Ссылка на Play в README и на странице сайта.
3. Автозагрузка: `play.yml` из `dearme` с `packageName: com.covenant.game`, окружение `google-play` с подтверждением, репозиторий в списке WIF.
