param([string]$Gateway = '', [int]$Port = 5555, [int]$TimeoutMs = 450)
# 并发探测本网段 5555 端口，输出可用 IP，一行一个
$ErrorActionPreference = 'SilentlyContinue'
if (-not $Gateway) {
  $Gateway = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
}
if (-not $Gateway) { exit 1 }
$parts = $Gateway.Split('.')
if ($parts.Count -ne 4) { exit 1 }
$prefix = "$($parts[0]).$($parts[1]).$($parts[2])"
$self = @()
$self += (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like "$prefix.*" }).IPAddress

$jobs = New-Object System.Collections.ArrayList
foreach ($i in 1..254) {
  $ip = "$prefix.$i"
  if ($self -contains $ip) { continue }
  $client = New-Object System.Net.Sockets.TcpClient
  $client.NoDelay = $true
  try {
    $t = $client.ConnectAsync($ip, $Port)
    [void]$jobs.Add([pscustomobject]@{ Ip = $ip; Client = $client; Task = $t })
  } catch {
    $client.Dispose()
  }
}
Start-Sleep -Milliseconds $TimeoutMs
foreach ($j in $jobs) {
  $done = $j.Task.IsCompleted -and -not $j.Task.IsFaulted -and $j.Client.Connected
  if ($done) { $j.Ip }
  $j.Client.Dispose()
}