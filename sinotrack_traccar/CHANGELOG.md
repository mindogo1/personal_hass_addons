# Changelog

## 1.2.1
- Fix the odometer starting over whenever SinoTrack returned two points for the same second

This version imports history again, so follow the steps under 1.2.0.

## 1.2.0
- Fix wrong trip distances: SinoTrack's odometer jumps up and down, so distance is now added
  up from the GPS points
- Import slowly enough not to flood the system log
- Stop cleanly when Home Assistant stops the app

This version imports history again. To avoid duplicates, stop the app **before** updating, then
delete the device in Traccar and add it again with the same identifier. Then update and start.

## 1.1.0
- Import past tracks from SinoTrack, 30 days by default (`history_days`)
- Copy every point SinoTrack recorded between checks, not just the latest one
- Fill in what was missed while the app was stopped

## 1.0.0
- First version
