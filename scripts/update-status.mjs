#!/usr/bin/env node
// Обновляет status.json, docs/status.json и блок живой таблицы в README.md
// на основе московских проверок https://gokatku.com/api/dns-board (zero npm deps, Node 20+).

import { readFileSync, writeFileSync } from "node:fs"
import path from "node:path"
import { fileURLToPath } from "node:url"

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..")
const API_URL = process.env.DNS_BOARD_URL || "https://gokatku.com/api/dns-board"
const START = "<!-- STATUS_START -->"
const END = "<!-- STATUS_END -->"

const STATE_LABEL = {
  ok: "`ok` (работает)",
  plain: "`plain` (не уводит вход)",
  down: "`down` (не отвечает)",
  unknown: "`unknown` (нет ответа ASN)",
}

function fmtMsk(iso) {
  if (!iso) return "нет данных"
  const d = new Date(iso)
  if (Number.isNaN(d.getTime())) return "нет данных"
  return (
    d.toLocaleString("ru-RU", {
      timeZone: "Europe/Moscow",
      day: "2-digit",
      month: "2-digit",
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    }) + " МСК"
  )
}

function renderTable(data) {
  const rows = [
    `> Последняя проверка из Москвы: **${fmtMsk(data.at)}** · работает **${data.ok} из ${data.checked}** · цель \`${data.target}\` ([методика](./METHODOLOGY.md)).`,
    "",
    "| DNS-сервис | Адреса IPv4 | Статус (МСК) | Задержка | Аптайм 24ч |",
    "|---|---|---|---|---|",
  ]
  for (const p of data.providers) {
    const label = p.site ? `[${p.name}](https://${p.site})` : p.name
    const ips = p.us
      ? "выдаются в кабинете"
      : p.ips.length
        ? p.ips.map((ip) => `\`${ip}\``).join(" · ")
        : "-"
    const state = p.reference
      ? "`reference` (обычный DNS, 0x80a40401 не снимает)"
      : p.state
        ? STATE_LABEL[p.state] || `\`${p.state}\``
        : "`pending`"
    const ms = typeof p.ms === "number" ? `${p.ms} мс` : "-"
    const up = p.reference ? "-" : typeof p.uptime24h === "number" ? `${p.uptime24h}%` : "-"
    rows.push(`| ${label} | ${ips} | ${state} | ${ms} | ${up} |`)
  }
  return rows.join("\n")
}

async function main() {
  const res = await fetch(API_URL, { headers: { Accept: "application/json", "User-Agent": "gokatku-0x80a40401-sync/1.0" } })
  if (!res.ok) throw new Error(`HTTP ${res.status} from ${API_URL}`)
  const data = await res.json()
  if (!data || !Array.isArray(data.providers) || !data.providers.length) {
    throw new Error("Invalid payload from dns-board API")
  }
  if (data.stale) {
    console.log("Snapshot is stale, skipping update to keep last fresh state.")
    return
  }

  const jsonOut = JSON.stringify(data, null, 2) + "\n"
  writeFileSync(path.join(ROOT, "status.json"), jsonOut)
  writeFileSync(path.join(ROOT, "docs", "status.json"), jsonOut)

  const readmePath = path.join(ROOT, "README.md")
  const readme = readFileSync(readmePath, "utf8")
  const i = readme.indexOf(START)
  const j = readme.indexOf(END)
  if (i < 0 || j < 0 || j <= i) {
    throw new Error("STATUS markers not found in README.md")
  }
  const updated = `${readme.slice(0, i + START.length)}\n${renderTable(data)}\n${readme.slice(j)}`
  writeFileSync(readmePath, updated)
  console.log(`Updated status.json, docs/status.json, and README.md (${data.ok}/${data.checked} ok at ${data.at})`)
}

main().catch((err) => {
  console.error(err instanceof Error ? err.message : String(err))
  process.exit(1)
})
