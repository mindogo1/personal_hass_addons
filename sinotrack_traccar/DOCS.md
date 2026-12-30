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
- `traccar_url`: Traccar's OsmAnd port. The default suits the Traccar app on the same machine.

## Good to know

- Only the latest position is read at each check, so tracks are coarser than SinoTrack's own.
- Positions reported while this app is stopped are not filled in later.
- Fixes that SinoTrack marks as invalid are skipped.
- This uses the website's own unofficial interface, so a change to the site can break it.
- SinoTrack devices ship with a well-known default password. Change it if you haven't.

## Troubleshooting

- `Traccar doesn't know device ...`: the identifier in Traccar doesn't match the device ID.
- `No server accepted this user and password`: check the login on sinotrack.com.
