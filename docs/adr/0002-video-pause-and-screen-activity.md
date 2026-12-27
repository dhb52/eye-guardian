# Video playback counts as normal usage, Video Pause is opt-in, and screen changes are a Smart Mode activity signal

## Context

Eye Guardian's previous default treated full-screen video specially: a setting later renamed to Video Pause was on by default, short-circuited Smart Mode to "unlocked means using", and paused fatigue and reminders for idle full-screen apps or full-screen video players with a changing picture. That name also collided with Eye Monitor's internal `movieMode`, which means Dumb Mode rather than video pausing. Screen-change detection looked only at the primary display with a coarse grayscale signature captured on a fixed timer while input was active, missing secondary displays, small windows, subtitles, color-only changes and display-layout changes while adding unnecessary capture cost and privacy exposure. When all Smart Mode detectors were switched off, the app could report both "using" and "resting".

## Decision

- **Video playback counts as normal usage, not an automatic pause.** With Video Pause off, nothing special pauses fatigue or reminders for video; when the active detectors observe it—such as a changing picture with screen change detection enabled—it counts as usage and fatigue rises. With no observed activity, the normal Smart Mode rule applies and 60 seconds without input counts as rest.
- **Video Pause（观影暂停） is an explicit opt-in option, off by default.** It applies only in Smart Mode and pauses fatigue and reminders only when input has been idle for 60 seconds and the frontmost app is in native full screen, or covers the screen with a changing picture. While active, fatigue neither rises nor falls and a distinct paused state is shown instead of "Resting". Snooze, lock screen, sleep and Break Popup take priority; Dumb Mode ignores it.
- **Screen changes are a Smart Mode activity signal.** Local changes, color-only changes, subtitles, small windows, secondary displays and display-layout changes count as activity within the 60-second activity window.
- **Screen change detection stays off by default with a strict privacy boundary.** When enabled and permitted, it captures only after 60 seconds of input idle (first immediately, then about every 30 seconds) and stops while input is active, reminders are snoozed, Dumb Mode is selected, the feature is off or Screen Recording permission is missing. Only low-dimensional color signatures are processed and compared in memory; full screenshots are never saved or uploaded, and macOS shows the Screen Recording indicator while it runs.
- **New installs default to Smart Mode with Video Pause and screen change detection off**; mouse and keyboard detection stay on. Existing saved choices are preserved, and the legacy `movieMode` key reads as Video Pause. If all three Smart Mode detectors are off, Smart Mode falls back to Dumb Mode semantics and the Detection settings show a hint.

## Considered Options

- **Keep the default-on movie-mode video pause**: rejected because it silently suppressed fatigue and reminders for every full-screen app, made Smart Mode inactive by default, hid real screen use, and kept a misleading name that conflicts with Eye Monitor's Dumb Mode `movieMode`.
- **Treat full-screen video as rest or pause automatically**: rejected because watching a video is still screen use; an explicit option lets users choose to suppress counting without making that the default assumption.
- **Make Video Pause a separate usage mode**: rejected because it would duplicate Smart Mode and Dumb Mode semantics; scoping it as an option inside Smart Mode keeps Dumb Mode predictable.
- **Enable screen change detection by default or capture continuously**: rejected because of battery cost, the system Screen Recording indicator and privacy expectations. Capturing only when explicitly enabled, permitted and input-idle keeps the signal available without always-on observation.
- **Use a single-display grayscale fingerprint or full screenshots**: rejected because it misses secondary displays, local changes and color-only changes, and full screenshots carry a higher privacy risk than low-dimensional signatures.

## Consequences

- New users accumulate fatigue during video playback only when screen change detection is enabled or they interact with the computer; automatic pausing requires opting into Video Pause. Existing users keep their saved choice.
- Enabling Video Pause can pause counting for any native full-screen app, including reading or games, because screen content alone cannot distinguish video from other full-screen apps.
- Screen change detection recognizes more forms of visual activity across all displays, but requires Screen Recording permission and shows the system indicator while running; leaving it off preserves the stricter default privacy posture.
- Switching all detectors off no longer produces conflicting using and resting states; the settings hint explains the Dumb Mode fallback.
- Snooze, lock screen, sleep and Break Popup remain authoritative over usage detection and Video Pause, and lock/sleep time is settled once on unlock or wake.
