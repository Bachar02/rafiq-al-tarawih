# Writes test/golden/hijri.json: the Gregorian day each Hijri month begins,
# 1318-1500 AH, by two independent calendars built into Windows (.NET):
#   - "tabular": System.Globalization.HijriCalendar, the arithmetic calendar
#     with the astronomical (Thursday) epoch, HijriAdjustment 0;
#   - "ummAlQura": System.Globalization.UmAlQuraCalendar, Saudi Arabia's
#     official calendar (its table covers 1318-1500 AH).
# Checked by test/core/hijri_test.dart (PLAN.md §42, Phase C part 2).
# Run from mobile/: powershell -File tool/hijri_reference.ps1
$ErrorActionPreference = 'Stop'
$tab = New-Object System.Globalization.HijriCalendar
if ($tab.HijriAdjustment -ne 0) { throw "HijriAdjustment is $($tab.HijriAdjustment) on this machine (registry AddHijriDate): set it to 0" }
$uq = New-Object System.Globalization.UmAlQuraCalendar
function Starts($cal) {
  $rows = @()
  for ($y = 1318; $y -le 1500; $y++) {
    for ($m = 1; $m -le 12; $m++) {
      $d = $cal.ToDateTime($y, $m, 1, 0, 0, 0, 0)
      $rows += '"' + $d.ToString('yyyy-MM-dd') + '"'
    }
  }
  return ($rows -join ',')
}
$json = '{"firstYear":1318,"lastYear":1500,' +
  '"tabular":[' + (Starts $tab) + '],' +
  '"ummAlQura":[' + (Starts $uq) + ']}'
[System.IO.File]::WriteAllText((Join-Path (Get-Location) 'test/golden/hijri.json'), $json + "`n")
