#Requires -Version 5.1
<#
  gokatku/0x80a40401 - диагностика домашней сети для Xbox (0x80a40401)
  Лицензия: MIT. Права администратора не нужны. Ваш домашний IP никуда не отправляется.
  Методика: https://github.com/gokatku/0x80a40401/blob/main/METHODOLOGY.md
#>

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"

$TargetHost = "xsts.auth.xboxlive.com"
$ApiUrl     = "https://gokatku.com/api/dns-board"
$MsAsns     = @("8075","8068","8069","12076","20940","16625","16509","13335")

$Servers = @(
  @{ Id = "xbox-dns-ru"; Name = "XBox DNS (xbox-dns.ru)";    Ip = "111.88.96.54";   Ref = $false },
  @{ Id = "geohide";     Name = "GeoHide DNS (geohide.ru)";  Ip = "159.194.200.33"; Ref = $false },
  @{ Id = "comss";       Name = "Comss.one DNS (comss.ru)";  Ip = "83.220.169.155"; Ref = $false },
  @{ Id = "google";      Name = "Google Public DNS (эталон)"; Ip = "8.8.8.8";       Ref = $true  }
)

function Resolve-IPv4 {
  param([string]$Name, [string]$Server)
  try {
    $res = Resolve-DnsName -Name $Name -Type A -Server $Server -DnsOnly -NoHostsFile -QuickTimeout -ErrorAction Stop
    return @($res | Where-Object { $_.QueryType -eq "A" -and $_.IPAddress } | ForEach-Object { $_.IPAddress })
  } catch {
    return @()
  }
}

function Get-Asn {
  param([string]$Ip)
  $parts = $Ip.Split(".")
  if ($parts.Length -ne 4) { return $null }
  [array]::Reverse($parts)
  $q = ($parts -join ".") + ".origin.asn.cymru.com"
  foreach ($ns in @("77.88.8.8", "8.8.8.8")) {
    try {
      $txt = Resolve-DnsName -Name $q -Type TXT -Server $ns -DnsOnly -NoHostsFile -QuickTimeout -ErrorAction Stop |
             Where-Object { $_.Strings } | Select-Object -First 1
      if ($txt) {
        $raw = ($txt.Strings -join "")
        $asn = ($raw.Split("|")[0]).Trim().Split(" ")[0]
        if ($asn -match '^\d+$') { return $asn }
      }
    } catch {}
  }
  return $null
}

function Test-XboxTls {
  param([string]$Ip, [int]$TimeoutMs = 4500)
  $tcp = $null
  $ssl = $null
  try {
    $tcp = New-Object System.Net.Sockets.TcpClient
    $ar = $tcp.BeginConnect($Ip, 443, $null, $null)
    if (-not $ar.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { return $false }
    $tcp.EndConnect($ar)
    $tcp.ReceiveTimeout = $TimeoutMs
    $tcp.SendTimeout = $TimeoutMs
    $ssl = New-Object System.Net.Security.SslStream($tcp.GetStream(), $false)
    $ssl.AuthenticateAsClient($TargetHost)
    return $ssl.IsAuthenticated
  } catch {
    return $false
  } finally {
    if ($ssl) { $ssl.Dispose() }
    if ($tcp) { $tcp.Dispose() }
  }
}

Write-Host ""
Write-Host "=== Диагностика Xbox DNS (0x80a40401) ===" -ForegroundColor Cyan
Write-Host "Цель: $TargetHost | Запускать в той же Wi-Fi/LAN-сети, что и консоль"
Write-Host ""

# 1. Проверка IPv6 и IPv6-DNS в локальной сети
$ipv6Global = @()
$ipv6Dns    = @()
try {
  $ipv6Global = @(Get-NetIPAddress -AddressFamily IPv6 -ErrorAction SilentlyContinue |
    Where-Object { $_.PrefixOrigin -ne "WellKnown" -and $_.IPAddress -notmatch '^(fe80|::1|fc|fd)' })
  $ipv6Dns = @(Get-DnsClientServerAddress -AddressFamily IPv6 -ErrorAction SilentlyContinue |
    ForEach-Object { $_.ServerAddresses } | Where-Object { $_ -and $_ -notmatch '^fec0' } | Select-Object -Unique)
} catch {}

$hasIpv6 = ($ipv6Global.Count -gt 0 -or $ipv6Dns.Count -gt 0)
if ($hasIpv6) {
  Write-Host "[!] IPv6: обнаружен глобальный IPv6 или IPv6-DNS ($($ipv6Dns.Count) серверов)" -ForegroundColor Yellow
  Write-Host "    Сам по себе IPv6 не доказывает сбой, но если роутер отдает IPv6-DNS провайдера,"
  Write-Host "    Xbox может игнорировать введенные вручную IPv4 DNS."
} else {
  Write-Host "[OK] IPv6: глобальные IPv6-DNS не обнаружены" -ForegroundColor Green
}

# 2. Прямой тест прозрачного перехвата UDP/53 (RFC 5737 TEST-NET-3 не должен отвечать)
$trapAnswers = Resolve-IPv4 -Name "example.com" -Server "203.0.113.53"
$hijackDirect = ($trapAnswers.Count -gt 0)
if ($hijackDirect) {
  Write-Host "[!] Перехват UDP/53 (прямой тест): ДА! Адрес 203.0.113.53:53 вернул $($trapAnswers -join ', ')" -ForegroundColor Red
} else {
  Write-Host "[OK] Перехват UDP/53 (прямой тест 203.0.113.53): таймаут как в норме" -ForegroundColor Green
}

# 3. Загружаем эталонный статус из Москвы (опционально, для сверки)
$moscowMap = @{}
try {
  $remote = Invoke-RestMethod -Uri $ApiUrl -TimeoutSec 4 -ErrorAction Stop
  foreach ($p in $remote.providers) { $moscowMap[$p.id] = $p.state }
} catch {}

Write-Host ""
Write-Host "Проверка публичных DNS из вашей сети:" -ForegroundColor Cyan

$results = @()
$hijackByCompare = $false
$workingFree = @()

foreach ($s in $Servers) {
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $ips = Resolve-IPv4 -Name $TargetHost -Server $s.Ip
  $sw.Stop()
  $dnsMs = $sw.ElapsedMilliseconds
  $state = "down"
  $asnFound = "-"

  if ($ips.Count -gt 0) {
    $asns = @($ips | ForEach-Object { Get-Asn $_ })
    if ($asns -contains $null) {
      $state = "unknown"
    } else {
      $relayIdx = -1
      for ($i = 0; $i -lt $asns.Count; $i++) {
        if ($MsAsns -notcontains $asns[$i]) { $relayIdx = $i; break }
      }
      if ($relayIdx -lt 0) {
        $state = "plain"
        $asnFound = "AS$($asns[0]) (Microsoft)"
      } else {
        $asnFound = "AS$($asns[$relayIdx])"
        if (Test-XboxTls -Ip $ips[$relayIdx]) {
          $state = "ok"
        } else {
          $state = "down"
        }
      }
    }
  }
  $ms = if ($state -eq "down" -or $state -eq "unknown") { "-" } else { "$dnsMs ms" }

  if (-not $s.Ref -and $state -eq "plain" -and $moscowMap[$s.Id] -eq "ok") {
    $hijackByCompare = $true
  }
  if (-not $s.Ref -and $state -eq "ok") {
    $workingFree += $s
  }

  $moscowTag = if ($moscowMap.ContainsKey($s.Id)) { " | Москва: $($moscowMap[$s.Id])" } else { "" }
  $color = switch ($state) { "ok" { "Green" } "plain" { "Yellow" } "unknown" { "Gray" } default { "Red" } }
  Write-Host ("  - {0,-28} {1,-15} -> {2,-7} ({3}, {4}{5})" -f $s.Name, $s.Ip, $state, $ms, $asnFound, $moscowTag) -ForegroundColor $color
  $results += [pscustomobject]@{ Id = $s.Id; Ip = $s.Ip; State = $state; Ms = $ms }
}

$hijackDetected = ($hijackDirect -or $hijackByCompare)

Write-Host ""
Write-Host "=== Диагноз и следующий шаг ===" -ForegroundColor Cyan

if ($hijackDetected) {
  Write-Host "Обнаружен перехват DNS на порту UDP/53 (провайдер или роутер подменяет ответы)." -ForegroundColor Red
  Write-Host "В этой сети ручной ввод любого публичного DNS на Xbox будет игнорироваться."
  Write-Host "Что помогает:"
  Write-Host "  1) Проверить на роутере настройки переадресации DNS / отключить IPv6-DNS."
  Write-Host "  2) Использовать роутер с OpenWrt или локальный клиент через ПК/телефон,"
  Write-Host "     который не зависит от порта 53 провайдера (например, https://gokatku.com/app - 48ч тест)."
} elseif ($workingFree.Count -gt 0) {
  $best = $workingFree[0]
  Write-Host "Перехвата UDP/53 не найдено. Из вашей сети прямо сейчас работает бесплатный DNS:" -ForegroundColor Green
  Write-Host "  Основной DNS: $($best.Ip) ($($best.Name))" -ForegroundColor Green
  Write-Host "Шаги на Xbox: Параметры -> Общие -> Параметры сети -> Дополнительные -> Параметры DNS -> Вручную."
  if ($hasIpv6) {
    Write-Host "Если после ввода ошибка 0x80a40401 осталась - отключите IPv6 на роутере и перезагрузите консоль (https://gokatku.com/ipv6)." -ForegroundColor Yellow
  }
} else {
  Write-Host "Ни один из проверенных публичных DNS сейчас не прошел тест из вашей сети." -ForegroundColor Yellow
  Write-Host "  1) Проверьте живую таблицу из Москвы: https://gokatku.com/kakoy-dns-dlya-xbox-rabotaet"
  Write-Host "  2) Если в Москве они 'ok', а у вас 'down' - провайдер/роутер режет UDP/53 или маршруты."
  Write-Host "     Альтернатива без зависимости от публичных DNS: OpenWrt или клиент (https://gokatku.com/app - 48ч тест)."
}

# 4. Обезличенный блок для GitHub Issue (providers.md)
Write-Host ""
Write-Host "=== Отчет для GitHub Issue (обезличенный, без вашего IP) ===" -ForegroundColor DarkCyan
Write-Host "```text"
Write-Host "OS: Windows PowerShell $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"
Write-Host "Date (UTC): $((Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm'))"
Write-Host "IPv6 present: $(if ($hasIpv6) { 'YES' } else { 'NO' })"
Write-Host "UDP/53 hijack: $(if ($hijackDetected) { 'YES' } else { 'NO' }) (direct=$hijackDirect, compare=$hijackByCompare)"
foreach ($r in $results) {
  Write-Host "DNS $($r.Id) ($($r.Ip)): $($r.State) ($($r.Ms))"
}
Write-Host "```"
Write-Host "Добавить свой провайдер в реестр: https://github.com/gokatku/0x80a40401/issues/new?template=provider-report.yml"
