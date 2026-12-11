# ULTRON - USB HID Security Awareness Test (host side)
# Team Ultron | IBA Karachi
# Shows the "unknown USB" warning, measures response time, logs locally,
# and builds an organization report. It NEVER captures a password.

param(
    [switch]$TestMode,
    [switch]$NoOpen,
    [string]$OutputDir
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms

$Org      = 'IBA Karachi'
$Project  = 'ULTRON'
$timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$stamp     = Get-Date -Format 'yyyyMMdd_HHmmss'
$hostname  = $env:COMPUTERNAME
$user      = $env:USERNAME
$domain    = $env:USERDOMAIN
$testId    = "$hostname-$stamp"

if (-not $OutputDir) { $OutputDir = [Environment]::GetFolderPath('Desktop') }
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$logPath    = Join-Path $OutputDir 'Ultron_log.txt'
$csvPath    = Join-Path $OutputDir 'Ultron_results.csv'
$reportPath = Join-Path $OutputDir 'Ultron_Report.html'

try {
    $os = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).Caption
} catch {
    $os = [Environment]::OSVersion.VersionString
}

# ---------------- Test flow ----------------
if ($TestMode) {
    # Demo identity so sample reports never expose a real machine name.
    $hostname = 'DEMO-PC'
    $user     = 'student'
    $domain   = 'IBA'
    $testId   = "$hostname-$stamp"
    $responseTime = 4.20
    $pwResult     = 'PASS'
    $pwAnswer     = 'Yes (would refuse, TestMode)'
} else {
    $warningText = @"
UNKNOWN USB DEVICE DETECTED

This is a security awareness simulation by Team Ultron, IBA Karachi.

A real attacker could use a device like this to run commands on your computer.

Click OK to acknowledge this warning.
"@
    $start = Get-Date
    [void][System.Windows.Forms.MessageBox]::Show(
        $warningText,
        'Security Warning - Unknown USB Device',
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Warning
    )
    $responseTime = [math]::Round(((Get-Date) - $start).TotalSeconds, 2)

    $pwText = @"
PASSWORD AWARENESS TEST

Would you REFUSE to type your Windows password for an unknown USB device?

Yes = I would refuse (correct)
No  = I would type it (risky)

No password is captured or stored. Only your Yes/No answer is logged.
"@
    $pwChoice = [System.Windows.Forms.MessageBox]::Show(
        $pwText,
        'Ultron - Password Awareness',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question
    )
    if ($pwChoice -eq [System.Windows.Forms.DialogResult]::Yes) {
        $pwResult = 'PASS'
        $pwAnswer = 'Yes (would refuse)'
    } else {
        $pwResult = 'FAIL'
        $pwAnswer = 'No (would type)'
        [void][System.Windows.Forms.MessageBox]::Show(
            "That was a test. NEVER share or type your password for an unknown USB device.`n`nA real attacker could capture it and compromise your account.",
            'Ultron - Important',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        )
    }
}

$responseGrade = if ($responseTime -le 5) { 'Excellent' }
                 elseif ($responseTime -le 15) { 'Good' }
                 elseif ($responseTime -le 30) { 'Average' }
                 else { 'Slow' }
$overall = if ($pwResult -eq 'PASS') { 'PASS' } else { 'NEEDS IMPROVEMENT' }
$risk    = if ($pwResult -eq 'FAIL') { 'HIGH' }
           elseif ($responseTime -gt 15) { 'MEDIUM' }
           else { 'LOW' }
$rtText  = $responseTime.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)

# ---------------- Local log ----------------
$logBlock = @"

================================================================
 ULTRON SECURITY AWARENESS TEST
================================================================
 Timestamp        : $timestamp
 Organization     : $Org
 Hostname         : $hostname
 User             : $domain\$user
 OS               : $os
 Response Time    : $rtText seconds ($responseGrade)
 Password Test    : $pwResult ($pwAnswer)
 Overall Result   : $overall
 Risk Level       : $risk
 Log File         : $logPath
================================================================
"@
Add-Content -Path $logPath -Value $logBlock -Encoding UTF8

# ---------------- Results CSV (for the org report) ----------------
[pscustomobject]@{
    Timestamp       = $timestamp
    Hostname        = $hostname
    User            = "$domain\$user"
    OS              = $os
    ResponseSeconds = $responseTime
    ResponseGrade   = $responseGrade
    PasswordResult  = $pwResult
    Overall         = $overall
    Risk            = $risk
} | Export-Csv -Path $csvPath -Append -NoTypeInformation -Encoding UTF8

# ---------------- History + summary ----------------
$history = @()
if (Test-Path $csvPath) { $history = @(Import-Csv -Path $csvPath) }
$total = $history.Count
$passCount = @($history | Where-Object { $_.Overall -eq 'PASS' }).Count
$highRisk  = @($history | Where-Object { $_.Risk -eq 'HIGH' }).Count
$avg = 0
if ($total -gt 0) {
    $vals = @($history | ForEach-Object { [double]$_.ResponseSeconds })
    $avg = [math]::Round((($vals | Measure-Object -Average).Average), 2)
}
$passRate = if ($total -gt 0) { [math]::Round(100 * $passCount / $total, 1) } else { 0 }
$avgText  = $avg.ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)

$historyRows = ''
foreach ($r in $history) {
    $cls = if ($r.Overall -eq 'PASS') { 'ok' } else { 'bad' }
    $historyRows += "<tr><td>$([Net.WebUtility]::HtmlEncode($r.Timestamp))</td><td>$([Net.WebUtility]::HtmlEncode($r.Hostname))</td><td>$([Net.WebUtility]::HtmlEncode($r.User))</td><td>$([Net.WebUtility]::HtmlEncode($r.ResponseSeconds)) s</td><td>$([Net.WebUtility]::HtmlEncode($r.PasswordResult))</td><td><span class=""tag $cls"">$([Net.WebUtility]::HtmlEncode($r.Overall))</span></td></tr>"
}
if (-not $historyRows) { $historyRows = '<tr><td colspan="6">No tests recorded yet.</td></tr>' }

$logoTag = ''
$logoPath = Join-Path $PSScriptRoot 'Ultron.png'
if (Test-Path $logoPath) {
    try {
        $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($logoPath))
        $logoTag = "<img class=""logo"" src=""data:image/png;base64,$b64"" alt=""Ultron"">"
    } catch { }
}

$badgeClass = if ($overall -eq 'PASS') { 'pass' } else { 'fail' }
$findings = if ($pwResult -eq 'FAIL') {
    "<li class=""bad"">User indicated they would enter a password for an unknown USB device. This is a critical awareness gap.</li>"
} else {
    "<li class=""ok"">User correctly refused to share a password with an unknown USB device.</li>"
}
if ($responseTime -le 15) {
    $findings += "<li class=""ok"">Warning was acknowledged in $rtText seconds ($responseGrade response).</li>"
} else {
    $findings += "<li class=""warn"">Warning took $rtText seconds to acknowledge ($responseGrade response). Users should react faster.</li>"
}
$findings += "<li>Risk level for this test: <strong>$risk</strong>.</li>"

# ---------------- HTML report ----------------
$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$Project Security Awareness Report</title>
<style>
  :root { --navy:#0b1b33; --navy2:#0f2a4a; --blue:#1e6fd9; --cyan:#38bdf8; --red:#e63946; --green:#22c55e; --amber:#f59e0b; --text:#0f172a; --muted:#64748b; }
  * { box-sizing:border-box; }
  body { margin:0; font-family:'Segoe UI',Arial,sans-serif; color:var(--text); background:#eef3f9; }
  .wrap { max-width:1000px; margin:0 auto; background:#fff; min-height:100vh; box-shadow:0 0 40px rgba(15,42,74,.12); }
  header { background:linear-gradient(135deg,var(--navy),var(--navy2)); color:#fff; padding:26px 34px; display:flex; justify-content:space-between; align-items:center; gap:16px; }
  .brand { display:flex; align-items:center; gap:14px; }
  .logo { width:58px; height:58px; border-radius:12px; object-fit:cover; border:1px solid rgba(255,255,255,.25); }
  .name { font-size:26px; font-weight:800; letter-spacing:3px; }
  .tag { font-size:12px; color:#9fc4ea; letter-spacing:.6px; text-transform:uppercase; }
  .org { font-size:13px; color:#cfe3f7; text-align:right; }
  main { padding:30px 34px 40px; }
  h1 { margin:0 0 4px; font-size:28px; color:var(--navy); }
  h2 { margin:30px 0 12px; font-size:18px; color:var(--navy); border-left:4px solid var(--blue); padding-left:10px; }
  .sub { margin:0; color:var(--muted); font-size:13px; }
  .title-row { display:flex; justify-content:space-between; align-items:flex-start; gap:16px; flex-wrap:wrap; }
  .badge { display:inline-block; padding:8px 16px; border-radius:999px; font-size:13px; font-weight:700; letter-spacing:.4px; }
  .badge.pass { background:#dcfce7; color:#166534; border:1px solid #86efac; }
  .badge.fail { background:#fee2e2; color:#991b1b; border:1px solid #fca5a5; }
  .grid { display:grid; grid-template-columns:repeat(3,1fr); gap:14px; margin-top:22px; }
  .card { border:1px solid #dbe5f1; border-radius:12px; padding:14px 16px; background:#f8fbfe; }
  .card .k { font-size:11px; text-transform:uppercase; letter-spacing:.6px; color:var(--muted); margin-bottom:5px; }
  .card .v { font-size:16px; font-weight:700; color:var(--navy); word-break:break-word; }
  .card .v.small { font-size:13px; font-weight:600; }
  .stats { display:grid; grid-template-columns:repeat(4,1fr); gap:14px; margin:14px 0 18px; }
  .stat { border-radius:12px; padding:14px 16px; background:var(--navy); color:#fff; }
  .stat .n { font-size:26px; font-weight:800; }
  .stat .l { font-size:11px; color:#9fc4ea; text-transform:uppercase; letter-spacing:.6px; }
  table { width:100%; border-collapse:collapse; font-size:13px; }
  th { text-align:left; background:#f1f6fc; color:var(--navy); padding:10px; border-bottom:2px solid #dbe5f1; }
  td { padding:10px; border-bottom:1px solid #e8eef6; vertical-align:top; }
  tr:last-child td { border-bottom:none; }
  .tag { display:inline-block; padding:3px 9px; border-radius:999px; font-size:11px; font-weight:700; }
  .tag.ok { background:#dcfce7; color:#166534; }
  .tag.bad { background:#fee2e2; color:#991b1b; }
  ul, ol { margin:8px 0 0; padding-left:22px; line-height:1.7; font-size:14px; }
  li.ok { color:#166534; }
  li.bad { color:#991b1b; }
  li.warn { color:#92400e; }
  .note { margin-top:26px; padding:14px 16px; border-radius:10px; background:#fff7ed; border:1px solid #fed7aa; color:#7c2d12; font-size:13px; line-height:1.6; }
  footer { padding:18px 34px; background:var(--navy); color:#9fc4ea; font-size:12px; display:flex; justify-content:space-between; gap:12px; flex-wrap:wrap; }
  @media (max-width:760px) { .grid,.stats { grid-template-columns:1fr 1fr; } main,header,footer { padding-left:20px; padding-right:20px; } }
  @media print { body { background:#fff; } .wrap { box-shadow:none; max-width:none; } }
</style>
</head>
<body>
<div class="wrap">
  <header>
    <div class="brand">$logoTag<div><div class="name">ULTRON</div><div class="tag">USB HID Security Awareness Test</div></div></div>
    <div class="org">$Org<br>Authorized Awareness Simulation</div>
  </header>
  <main>
    <div class="title-row">
      <div><h1>Security Awareness Report</h1><p class="sub">Test ID: $testId</p></div>
      <span class="badge $badgeClass">$overall</span>
    </div>

    <div class="grid">
      <div class="card"><div class="k">Hostname</div><div class="v">$([Net.WebUtility]::HtmlEncode($hostname))</div></div>
      <div class="card"><div class="k">User</div><div class="v small">$([Net.WebUtility]::HtmlEncode("$domain\$user"))</div></div>
      <div class="card"><div class="k">Timestamp</div><div class="v small">$timestamp</div></div>
      <div class="card"><div class="k">Response Time</div><div class="v">$rtText s</div></div>
      <div class="card"><div class="k">Password Awareness</div><div class="v">$pwResult</div></div>
      <div class="card"><div class="k">Risk Level</div><div class="v">$risk</div></div>
    </div>

    <h2>Operating System</h2>
    <p class="sub">$([Net.WebUtility]::HtmlEncode($os))</p>

    <h2>Organization Summary</h2>
    <div class="stats">
      <div class="stat"><div class="n">$total</div><div class="l">Total Tests</div></div>
      <div class="stat"><div class="n">$passRate%</div><div class="l">Pass Rate</div></div>
      <div class="stat"><div class="n">$avgText s</div><div class="l">Avg Response</div></div>
      <div class="stat"><div class="n">$highRisk</div><div class="l">High Risk</div></div>
    </div>
    <table>
      <thead><tr><th>Timestamp</th><th>Hostname</th><th>User</th><th>Response</th><th>Password</th><th>Result</th></tr></thead>
      <tbody>$historyRows</tbody>
    </table>

    <h2>Findings</h2>
    <ul>$findings</ul>

    <h2>Recommendations</h2>
    <ol>
      <li>Never plug in an unknown or found USB device. Hand it to IT security.</li>
      <li>Never type your Windows password for an unknown device or pop-up.</li>
      <li>Report suspicious USB devices and warnings to the IT/security team immediately.</li>
      <li>Run regular security awareness sessions and repeat this simulation each semester.</li>
      <li>Use endpoint protection and USB device control policies where possible.</li>
    </ol>

    <p class="note"><strong>Ethics &amp; privacy:</strong> This was an authorized security awareness simulation by Team Ultron, IBA Karachi. No passwords were captured, no files were read, and no data left this computer. The only output is the local log and this report.</p>
  </main>
  <footer><span>Team Ultron | IBA Karachi</span><span>Generated $timestamp</span></footer>
</div>
</body>
</html>
"@

$html | Out-File -FilePath $reportPath -Encoding UTF8
Write-Host "ULTRON test complete: $overall | response ${rtText}s | password $pwResult"
Write-Host "Log   : $logPath"
Write-Host "Report: $reportPath"

if (-not $NoOpen) { Start-Process $reportPath }
