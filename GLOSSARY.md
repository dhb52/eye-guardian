# Eye Guardian

Eye Guardian is a macOS break reminder that tracks computer use as fatigue and reminds the user to rest.

## Usage Detection

**Smart Mode** (智能模式):
The default usage mode. Mouse, keyboard or enabled screen-change activity within 60 seconds counts as usage; 60 seconds without activity counts as rest. When all three activity detectors are off, Smart Mode falls back to Dumb Mode behavior and the Detection settings show a hint.
_Avoid_: 智能检测模式, detection mode (unqualified)

**Dumb Mode** (愚钝模式):
The simple usage mode in which all unlocked, awake time counts as usage. Video Pause is ignored in Dumb Mode.
_Avoid_: 无检测模式, movie mode (the legacy `movieMode` key belongs to Video Pause, not Dumb Mode)

**Video Pause** (观影暂停):
An opt-in Smart Mode option, off by default, that pauses fatigue accumulation and break reminders while input has been idle for 60 seconds and the frontmost app is in native full screen or covers the screen with a changing picture. While active, fatigue neither rises nor falls and a distinct paused state is shown instead of "Resting"; snooze, lock screen, sleep and Break Popup take priority over it. It cannot distinguish full-screen video from other full-screen apps.
_Avoid_: 观影模式, movie mode, full-screen pause mode
_Note_: Older builds stored this option under the legacy key `movieMode`; it now reads as Video Pause and is unrelated to Dumb Mode.

**Screen Change Detection** (屏幕变化检测):
An opt-in Smart Mode detector, off by default, that compares low-dimensional color signatures across all displays to recognize local, color-only and display-layout changes. It captures only after 60 seconds without input, then about every 30 seconds, and stops while input is active, reminders are snoozed, Dumb Mode is selected, the detector is off or Screen Recording permission is missing. Signatures stay in memory only; full screenshots are never saved or uploaded, and macOS shows the Screen Recording indicator while it runs.
_Avoid_: screen fingerprint, 屏幕指纹, screenshot monitoring

## Break UI

**Break Popup** (休息弹窗):
The app-drawn reminder shown at break start, either full-screen or mini; its countdown is the break time remaining.
_Avoid_: 锁屏界面, lock screen

**Skip Challenge** (跳过解题界面):
The arithmetic prompt shown after Skip when skipping requires an answer; answering correctly ends the break early.
_Avoid_: 解锁界面

**System Lock Screen** (系统锁屏):
The macOS login lock screen entered when "lock screen at break end" is enabled. Eye Guardian controls only the trigger, not its UI.
_Avoid_: 锁屏 (unqualified)
