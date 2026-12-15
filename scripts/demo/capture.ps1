# Records the phone screen and copies the video to this folder.
# Needs adb on PATH and one phone connected with USB debugging on.
$ErrorActionPreference = "Stop"
$devices = (adb devices) -split "`n" | Select-String "`tdevice$"
if ($devices.Count -ne 1) { throw "Connect exactly one phone with USB debugging on." }
Write-Host "Recording for up to 3 minutes. Press Ctrl+C here to stop early."
try {
  adb shell screenrecord --time-limit 180 --bit-rate 8000000 /sdcard/mindmate-demo.mp4
} finally {
  Start-Sleep -Seconds 2
  adb pull /sdcard/mindmate-demo.mp4 "$PSScriptRoot/mindmate-demo.mp4"
  adb shell rm /sdcard/mindmate-demo.mp4
  Write-Host "Saved scripts/demo/mindmate-demo.mp4"
}
