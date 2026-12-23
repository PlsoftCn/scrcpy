# 输出本机所有默认网关（去重），一行一个
$ErrorActionPreference = 'SilentlyContinue'
$seen = @{}
foreach ($r in @(Get-NetRoute -DestinationPrefix '0.0.0.0/0')) {
  $h = $r.NextHop
  if ($h -and $h -ne '0.0.0.0' -and -not $seen.ContainsKey($h)) {
    $seen[$h] = $true
    $h
  }
}
if ($seen.Count -eq 0) { exit 1 }