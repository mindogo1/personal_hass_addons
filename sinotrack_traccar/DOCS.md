# SinoTrack to Traccar

Reads your GPS tracker from the SinoTrack web platform and forwards each new position to
Traccar. Use it when you can't point the tracker at your own Traccar server.

## Setup

1. In Traccar, add a device. Set its **Identifier** to the tracker's SinoTrack device ID.
2. On this app's **Configuration** tab, enter your SinoTrack username and password.
3. Start the app and check the **Log** tab. It should say `Logged in to SinoTrack`, then `Sent`.

## Options

- `username`, `password`: your sinotrack.com login.
- `server`: `auto` tries every SinoTrack server, like the website does. Once you know yours
  from the log, choose it so your password only goes to that server.
- `interval`: seconds between checks (30 to 3600).
- `history_days`: how far back to copy past tracks the first time the app sees a tracker
  (0 to 180). Changing it later has no effect on a tracker that was already imported.
- `traccar_url`: Traccar's OsmAnd port. The default is the Traccar app on this Home Assistant. For
  Traccar on another machine, use its address, such as `http://192.168.1.10:5055`.

## Good to know

- The first import takes about 5 minutes for a month. The log shows each day as it is copied.
- The odometer in Traccar is the distance between GPS points since the import started, not the
  car's own reading. Corners between points are cut, so it is slightly low.
- Points recorded between checks, or while this app was stopped, are filled in from
  SinoTrack's history.
- SinoTrack decides how long it keeps tracks, so less than `history_days` may be available.
- Fixes that SinoTrack marks as invalid are skipped.
- This uses the website's own unofficial interface, so a change to the site can break it.
- SinoTrack devices ship with a well-known default password. Change it if you haven't.

## Troubleshooting

- `Traccar doesn't know device ...`: the identifier in Traccar doesn't match the device ID.
- `Traccar at ...: Connection refused` or `Name does not resolve`: check that Traccar is running and that
  `traccar_url` is right.
- `No server accepted this user and password`: check the login on sinotrack.com.
