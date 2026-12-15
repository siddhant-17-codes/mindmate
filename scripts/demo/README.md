# Recording the demo (optional)

MindMate is a multi-feature mobile app, so its documentation uses screenshots
rather than a video. This guide is for making a short recording later, if one
is wanted.

The README's hero image and screenshots are rendered by CI from the real
screens. The walkthrough video and GIF are recorded on a real phone, then cut
and compressed. This page is the shot list and the commands.

## What you need
- An Android phone with USB debugging on, and `adb` (Android SDK platform-tools).
- A signed-in demo account with about five weeks of sample check-ins, so Pattern
  and Early Signal have something to show. Use a throwaway account, not a real one.
- Do Not Disturb on, battery above 50%, Night theme, notifications cleared.

## Record
Windows PowerShell:
```powershell
./scripts/demo/capture.ps1                 # records up to 3 minutes, pulls the file
```
Or by hand:
```bash
adb shell screenrecord --time-limit 180 --bit-rate 8000000 /sdcard/mindmate-demo.mp4
adb pull /sdcard/mindmate-demo.mp4 .
```
`screenrecord` stops at 3 minutes. Record the scenes below as separate takes if
you want fewer mistakes.

## Shot list (about 70 seconds)
| Seconds | Scene | What to show |
| --- | --- | --- |
| 0 to 6 | Opening | The moonrise splash, then Welcome |
| 6 to 16 | Check-in | Tap a mood, pick energy and sleep, save: 15 seconds, the card updates |
| 16 to 26 | Early Signal | The Early Signal card on Today, tap **See why** and read the numbers |
| 26 to 38 | Pattern | Open Pattern: the thirty days, typical mood, what you tag most |
| 38 to 56 | Irene | Type "I have an exam tomorrow and I'm so stressed": the reply streams in. Then show the help card by typing a crisis phrase |
| 56 to 64 | Practices | Open one practice and start it |
| 64 to 70 | Theme | Switch Night to Day on Me |

Keep the crisis scene short and respectful. Do not show real names, phone
numbers or the Circle contents.

## Cut and compress (done on a computer with ffmpeg)
```bash
# MP4 for the README (GitHub plays an uploaded .mp4)
ffmpeg -i mindmate-demo.mp4 -vf "scale=540:-2,fps=30" -c:v libx264 -crf 26 -preset slow -an demo.mp4

# a short looping GIF (10 fps, 360 px wide)
ffmpeg -i mindmate-demo.mp4 -t 12 -vf "fps=10,scale=360:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" docs/assets/mindmate-demo.gif
```
Upload `demo.mp4` by dragging it into a GitHub issue or pull request comment and
copy the `user-attachments` link into the README; commit the GIF as
`docs/assets/mindmate-demo.gif`.
