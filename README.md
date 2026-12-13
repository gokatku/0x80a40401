<p align="center">
  <img src="./assets/hero-0x80a40401.png" width="100%" alt="0x80a40401: диагностика ошибки входа в Xbox и живой статус DNS из Москвы">
</p>

<p align="center">
  <a href="#живой-статус-dns-из-москвы"><img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fgokatku.com%2Fapi%2Fdns-board%3Fbadge%3D1" alt="Статус DNS из Москвы"></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-orange" alt="MIT"></a>
  <a href="https://gokatku.github.io/0x80a40401/"><img src="https://img.shields.io/badge/web-gokatku.github.io%2F0x80a40401-blue" alt="GitHub Pages"></a>
</p>

<h1 align="center">0x80a40401</h1>

<p align="center">
  <b>Xbox пишет 0x80a40401 и не пускает в сеть?</b><br>
  Здесь можно узнать, какие публичные DNS работают из Москвы прямо сейчас,<br>
  и за 15 секунд проверить, не мешает ли твоя домашняя сеть.
</p>

---

## Что тут есть

| | |
|---|---|
| **Живой статус DNS** | Таблица ниже обновляется каждые 6 часов с московского стенда. Проверка идет до `xsts.auth.xboxlive.com`, на этом адресе и спотыкается вход. |
| **Веб-проверка сети** | [gokatku.com/proverka-seti](https://gokatku.com/proverka-seti): бесплатная диагностика в браузере без регистрации (провайдер, мобильный IP, IPv6 на устройстве, отклик и расширенный шаг для порта 53 и роутера). |
| **Скрипт проверки сети** | `probe.ps1` и `probe.sh`: ловят перехват DNS провайдером, IPv6 в обход DNS и подмену сертификата. Ставить ничего не надо, права админа не нужны. |
| **Реестр провайдеров** | [`providers.md`](./providers.md): у каких провайдеров и в каких городах перехватывают DNS. Собираем по обезличенным отчетам. |
| **Бейдж для форума** | Одна строка Markdown, и в твоей теме на форуме всегда свежий статус. |

## Откуда берется 0x80a40401

С мая 2023 года Xbox Live не пускает вход с российских IP-адресов. Консоль включается, игры запускаются, а при входе в сеть появляется 0x80a40401.

Помогает DNS, который отправляет запросы на проверку региона через сервер за пределами России. Сами игры и загрузки при этом идут напрямую. Таких DNS несколько, и бывает, что они падают. Поэтому ниже живая таблица, а не список из статьи двухлетней давности.

## Живой статус DNS из Москвы

<!-- STATUS_START -->
> Последняя проверка из Москвы: **14.12.2026, 00:37 МСК** · работает **2 из 4** · цель `xsts.auth.xboxlive.com` ([методика](./METHODOLOGY.md)).

| DNS-сервис | Адреса IPv4 | Статус (МСК) | Задержка | Аптайм 24ч |
|---|---|---|---|---|
| [Го катку?](https://gokatku.com) | выдаются в кабинете | `ok` (работает) | - | 95.5% |
| [XBox DNS](https://xbox-dns.ru) | `111.88.96.54` · `111.88.96.55` | `down` (не отвечает) | - | 99.3% |
| [GeoHide DNS](https://geohide.ru) | `159.194.200.33` · `193.233.112.67` | `down` (не отвечает) | - | 0% |
| [Comss.one DNS](https://comss.ru) | `83.220.169.155` · `212.109.195.93` | `ok` (работает) | 7932 мс | 97.9% |
| [Google Public DNS](https://dns.google) | `8.8.8.8` · `8.8.4.4` | `reference` (обычный DNS, 0x80a40401 не снимает) | 7395 мс | - |
| [Cloudflare DNS](https://1.1.1.1) | `1.1.1.1` · `1.0.0.1` | `reference` (обычный DNS, 0x80a40401 не снимает) | 211 мс | - |
| [Яндекс DNS](https://dns.yandex.ru) | `77.88.8.8` · `77.88.8.1` | `reference` (обычный DNS, 0x80a40401 не снимает) | 210 мс | - |
| [Quad9 DNS](https://quad9.net) | `9.9.9.9` · `149.112.112.112` | `reference` (обычный DNS, 0x80a40401 не снимает) | 7407 мс | - |
<!-- STATUS_END -->

<details>
<summary><b>Что значат статусы</b></summary>

<br>

| Статус | Что произошло при проверке |
|---|---|
| `ok` | DNS ответил, адрес ведет на релей, TLS-сертификат Microsoft на месте. С таким статусом вход в Xbox проходит. |
| `plain` | DNS ответил, но вернул обычный адрес Microsoft. Значит, с российского IP ошибка останется. |
| `down` | Ответа нет или он пришел позже таймаута. |
| `unknown` | Справочник ASN не ответил вовремя, статус не определен. О сервисе это ничего не говорит. |
| `reference` | Обычный публичный DNS. Стоит в таблице для сравнения. |

Задержка - время ответа DNS-проверки из Москвы в миллисекундах. Аптайм - доля проверок со статусом `ok` за последние 24 часа (пропуски `unknown` в знаменатель не идут). Вся методика лежит в [METHODOLOGY.md](./METHODOLOGY.md).

</details>

### Как вписать DNS на Xbox

1. **Настройки** -> **Общие** -> **Параметры сети** -> **Дополнительные настройки**.
2. **Параметры DNS** -> **Вручную**.
3. Основной и дополнительный адрес берешь из любой строки со статусом `ok`.
4. Перезапусти консоль: удержи кнопку Xbox -> **Перезапустить консоль**.

Если после этого ошибка осталась, читай раздел [ниже](#почему-вбил-dns-а-ошибка-осталась).

---

## Проверка домашней сети за 15 секунд (без .exe)

> **Не хочешь запускать в терминале?** Открой [веб-проверку сети на gokatku.com/proverka-seti](https://gokatku.com/proverka-seti) с телефона по домашнему Wi-Fi или с ПК без регистрации: браузер покажет провайдера, мобильный IP, IPv6 на устройстве и отклик, а при необходимости выдаст read-only команду на ПК или промпт для ИИ-агента, чтобы проверить порт 53 и роутер.

Для прямого запуска из терминала используй скрипты ниже на компьютере, подключенном к тому же роутеру, что и консоль.

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/gokatku/0x80a40401/main/probe.ps1 | iex
```

Если хочешь сначала прочитать скрипт глазами:

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/gokatku/0x80a40401/main/probe.ps1 -OutFile probe.ps1; .\probe.ps1
```

### macOS / Linux

```bash
curl -fsSL https://raw.githubusercontent.com/gokatku/0x80a40401/main/probe.sh | bash
```

Тот же скрипт, но со скачиванием:

```bash
curl -fsSL https://raw.githubusercontent.com/gokatku/0x80a40401/main/probe.sh -o probe.sh
less probe.sh
bash probe.sh
```

### Что делает скрипт

- **Ищет перехват UDP/53.** Шлет DNS-запрос на `203.0.113.53`. Это тестовый адрес из документации (TEST-NET-3), DNS-сервера там нет и быть не может. Если ответ все-таки пришел, значит, кто-то по дороге (роутер или провайдер) перехватывает DNS и отвечает сам.
- **Сверяется с Москвой.** Сравнивает ответы выбранных DNS у тебя дома с ответами, которые видит московский стенд. Если не совпадают, твои запросы подменяют.
- **Проверяет IPv6.** Смотрит, есть ли у сети IPv6 и какие DNS раздает по нему роутер.
- **Проверяет TLS на релее.** Открывает соединение с адресом, который вернул DNS, и проверяет, что сертификат выдан на домен Microsoft.

Права администратора скрипту не нужны. Он ничего не ставит, не меняет настройки и никуда не отправляет твой домашний IP. Результат выводится только тебе в консоль.

---

## Почему вбил DNS, а ошибка осталась

Обычно дело в одной из трех причин.

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="./assets/router-vs-console.webp" width="100%" alt="Роутер или провайдер перехватывает DNS">
    </td>
    <td width="50%" valign="top">
      <h3>1. Провайдер перехватывает DNS</h3>
      <p>Консоль отправляет запрос на адрес, который ты вписал, но по дороге его перехватывает провайдер или роутер и отвечает своим DNS. Проверка региона снова идет с российского IP.</p>
      <p><b>Как понять:</b> скрипт пишет <code>UDP/53 hijack: YES</code>.</p>
      <p><b>Что делать:</b> здесь любой бесплатный DNS на порту 53 бессилен, запросы до него не доходят. Выход - OpenWrt / зашифрованный DNS на роутере (если прошивка умеет) или локальный клиент через ПК/телефон, который ходит в обход порта 53. Один из таких вариантов - <a href="https://gokatku.com/app">приложение Го катку?</a> (48ч бесплатно).</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="./assets/ipv6-off.webp" width="100%" alt="IPv6 на роутере обходит IPv4 DNS">
    </td>
    <td width="50%" valign="top">
      <h3>2. Роутер раздает IPv6</h3>
      <p>Ты вписал DNS для IPv4, а роутер раздает по IPv6 DNS провайдера. Консоль идет к нему, и вписанный адрес не работает.</p>
      <p><b>Как понять:</b> скрипт пишет <code>IPv6 present: YES</code>.</p>
      <p><b>Что делать:</b> выключи IPv6 в настройках роутера (обычно это раздел WAN или IPv6) и перезапусти консоль. Пошагово для популярных роутеров: <a href="https://gokatku.com/ipv6">gokatku.com/ipv6</a>.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="./assets/console-settings.webp" width="100%" alt="Проверка с консоли или телефона">
    </td>
    <td width="50%" valign="top">
      <h3>3. Компьютера рядом нет</h3>
      <p>Скрипт запускается на ПК, но проверить сеть, живые адреса и статус самого Xbox Live можно прямо с телефона по Wi-Fi или из браузера Edge на Xbox.</p>
      <p><b>Как:</b> запусти <a href="https://gokatku.com/proverka-seti">веб-проверку домашней сети</a> (без регистрации), открой <a href="https://gokatku.com/kakoy-dns-dlya-xbox-rabotaet">таблицу живых DNS</a> и <a href="https://gokatku.com/status">живой статус Xbox Live и PSN</a>.</p>
      <p>Если DNS из таблицы со статусом <code>ok</code> на консоли все равно выдает <code>0x80a40401</code> - почти наверняка сработал пункт 1 или 2.</p>
    </td>
  </tr>
</table>

> [!NOTE]
> DNS чинит только проверку региона. Если аккаунт Microsoft зарегистрирован в России, покупки в Microsoft Store с ним все равно не пройдут. DNS это не исправит.

---

## Реестр провайдеров (providers.md)

В [`providers.md`](./providers.md) собираем, у каких провайдеров и в каких городах перехватывают DNS или раздают IPv6 по умолчанию. Чем больше отчетов, тем быстрее следующий человек поймет, что дело не в консоли.

<p align="center">
  <a href="https://github.com/gokatku/0x80a40401/issues/new?template=provider-report.yml">
    <img src="https://img.shields.io/badge/%D0%9E%D1%82%D0%BF%D1%80%D0%B0%D0%B2%D0%B8%D1%82%D1%8C%20%D0%BE%D1%82%D1%87%D0%B5%D1%82-provider--report-2ea44f?style=for-the-badge" alt="Отправить отчет">
  </a>
</p>

**Как помочь:**

1. Запусти скрипт.
2. Открой [форму отчета](https://github.com/gokatku/0x80a40401/issues/new?template=provider-report.yml).
3. Вставь вывод, впиши провайдера и город.

Скрипт не выводит твой IP, но перед отправкой все равно пробеги вывод глазами. Если заметишь что-то личное (имя сети, адрес, логин), сотри.

---

## Живой бейдж для форума, сайта или README

Бейдж берет данные с того же стенда, что и таблица выше, и обновляется сам.

**Markdown** (GitHub, Habr, 4PDA с поддержкой Markdown):

```markdown
[![Статус DNS из Москвы](https://img.shields.io/endpoint?url=https%3A%2F%2Fgokatku.com%2Fapi%2Fdns-board%3Fbadge%3D1)](https://github.com/gokatku/0x80a40401)
```

**HTML:**

```html
<a href="https://github.com/gokatku/0x80a40401">
  <img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fgokatku.com%2Fapi%2Fdns-board%3Fbadge%3D1" alt="Статус DNS из Москвы">
</a>
```

**BBCode** (классические форумы):

```text
[url=https://github.com/gokatku/0x80a40401][img]https://img.shields.io/endpoint?url=https%3A%2F%2Fgokatku.com%2Fapi%2Fdns-board%3Fbadge%3D1[/img][/url]
```

---

## Методика и кто поддерживает

Как устроены проверки: откуда, как часто, какие таймауты и что считается `ok`. Все это в [METHODOLOGY.md](./METHODOLOGY.md). Нашел ошибку в методике или хочешь добавить DNS в таблицу? Открывай Issue или PR. В таблицу попадает любой публичный DNS с открытыми адресами, правила для всех одни.

<img src="./assets/mascot-ok-448.webp" width="56" align="left" alt="">

Репозиторий поддерживает команда [Го катку?](https://gokatku.com). Код открыт по лицензии [MIT](./LICENSE).<br>
Веб-проверка сети без терминала и регистрации: [gokatku.com/proverka-seti](https://gokatku.com/proverka-seti). Если провайдер перехватывает DNS и бесплатные адреса не доходят, есть [приложение-шлюз для консоли](https://gokatku.com/app).

<br clear="left">

---

## English Summary

**0x80a40401** is an open diagnostic toolkit for the Xbox Live sign-in error 0x80a40401 that players in Russia hit.
It publishes a live status board of public DNS resolvers, checked from Moscow every 5 minutes (synced here every 6 hours) against `xsts.auth.xboxlive.com`.
`probe.ps1` / `probe.sh` detect ISP interception of UDP/53 (via TEST-NET address 203.0.113.53), IPv6 DNS leaks and TLS certificate mismatches.
A no-signup web check is also available at [gokatku.com/proverka-seti](https://gokatku.com/proverka-seti) (detects ISP/mobile IP, IPv6, latency, and offers a read-only UDP/TCP 53 and router check).
The scripts need no admin rights, install nothing and never send your home IP anywhere.
Anonymized reports build a crowd-sourced map of ISPs in [`providers.md`](./providers.md); methodology is in [`METHODOLOGY.md`](./METHODOLOGY.md).
MIT licensed, maintained by [gokatku.com](https://gokatku.com).
