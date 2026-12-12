param([string]$OutDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "evidence"))
$ErrorActionPreference = "Continue"
$ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36"
$secUa = "ClawHunt Research research@example.com"
$accessDate = (Get-Date).ToString("yyyy-MM-dd")
$sources = @(
  @{ id="S01"; name="WeWork official homepage"; url="https://www.wework.com/"; ua=$ua },
  @{ id="S02"; name="WeWork help center"; url="https://help.wework.com/"; ua=$ua },
  @{ id="S03"; name="WeWork Inc. FY2022 Form 10-K on SEC EDGAR"; url="https://www.sec.gov/Archives/edgar/data/1813756/000181375623000016/we-20221231.htm"; ua=$secUa },
  @{ id="S04"; name="IWG plc investor relations homepage"; url="https://investors.iwgplc.com/"; ua=$ua },
  @{ id="S05"; name="IWG plc reports and presentations"; url="https://investors.iwgplc.com/reports-and-presentations"; ua=$ua },
  @{ id="S06"; name="IWG plc Annual Report and Accounts 2022 (PDF)"; url="https://investors.iwgplc.com/~/media/Files/I/IWG-IR/reports-and-presentations/2023/2022-iwg-ara.pdf"; ua=$ua },
  @{ id="S07"; name="IWG plc Annual Report and Accounts 2023 (PDF)"; url="https://investors.iwgplc.com/~/media/Files/I/IWG-IR/reports-and-presentations/2024/iwg-ara-31-12-2023.pdf"; ua=$ua },
  @{ id="S08"; name="Industrious official homepage"; url="https://www.industriousoffice.com/"; ua=$ua },
  @{ id="S09"; name="Industrious coworking memberships and day passes"; url="https://www.industriousoffice.com/solutions/coworking-memberships-and-day-passes"; ua=$ua },
  @{ id="S10"; name="Industrious private office product page"; url="https://www.industriousoffice.com/solutions/offices"; ua=$ua },
  @{ id="S11"; name="Spaces (IWG brand) official homepage"; url="https://www.spacesworks.com/en-us/"; ua=$ua },
  @{ id="S12"; name="CNBC report on Industrious expansion"; url="https://www.cnbc.com/2026/01/22/flex-office-firm-industrious-major-growth.html"; ua=$ua }
)
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$pages = Join-Path $OutDir "pages"
New-Item -ItemType Directory -Force -Path $pages | Out-Null
$rows = @()
foreach ($s in $sources) {
  $id = $s.id
  $raw = Join-Path $pages ($id + ".raw")
  $fmt = "%{http_code}|%{content_type}|%{size_download}|%{url_effective}"
  $meta = (& curl.exe -s -L --max-time 45 -A $s.ua -H "Accept: text/html,application/pdf,*/*" -o $raw -w $fmt $s.url 2>&1) -join ""
  $parts = $meta.Split("|")
  $code = $parts[0]; $ctype = $parts[1]; $size = $parts[2]; $final = $parts[3]
  $title = ""
  if (Test-Path $raw) {
    $bytes = [System.IO.File]::ReadAllBytes($raw)
    if ($ctype -match "pdf") {
      $title = "[PDF] " + $s.url.Split("/")[-1]
    } else {
      $html = [System.Text.Encoding]::UTF8.GetString($bytes)
      $m = [regex]::Match($html, "(?is)<title[^>]*>(.*?)</title>")
      if ($m.Success) { $title = ($m.Groups[1].Value -replace "\s+", " ").Trim() }
      $body = $html -replace "(?is)<script[\s\S]*?</script>", " "
      $body = $body -replace "(?is)<style[\s\S]*?</style>", " "
      $body = $body -replace "(?s)<[^>]+>", " "
      $body = $body -replace "&nbsp;", " "
      $body = $body -replace "&amp;", "&"
      $body = $body -replace "\s+", " "
      if ($body.Length -gt 60000) { $body = $body.Substring(0, 60000) }
      Set-Content -Path (Join-Path $pages ($id + ".txt")) -Value $body -Encoding UTF8
    }
    Remove-Item $raw -Force
  }
  $rows += [pscustomobject]@{ id=$id; name=$s.name; url=$s.url; http=$code; content_type=$ctype; bytes=$size; final_url=$final; title=$title; access_date=$accessDate }
  "{0} {1} {2} {3}" -f $id, $code, $size, $s.url
}
$rows | Export-Csv -Path (Join-Path $OutDir "http-status.csv") -NoTypeInformation -Encoding UTF8
"wrote http-status.csv rows=" + $rows.Count