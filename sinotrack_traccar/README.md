# SinoTrack to Traccar

See your SinoTrack GPS tracker in [Traccar](https://www.traccar.org), on your own Home Assistant.

SinoTrack trackers normally report to SinoTrack's servers. This app signs in to your SinoTrack
account, reads the positions from there and passes them on to Traccar. The tracker itself stays
as it is: no SMS commands, no open ports on your router and no public address needed.

## What you get

- **Live position**, checked every 30 seconds by default
- **Past trips**: up to 180 days are imported the first time, if SinoTrack still has them
- **No gaps**: points recorded while Home Assistant was off are filled in afterwards
- **Usable distances**: added up from the GPS points, because SinoTrack's own odometer can jump about
- **Ignition, speed, direction and battery**, when your tracker reports them

## What you need

- A SinoTrack account, or the tracker's device ID and password
- Traccar, for example the Traccar app on this Home Assistant

## Security

- Runs on its own network, with no open ports and no access to Home Assistant
- A custom AppArmor profile lets it write one file: its own import progress
- Your password goes only to SinoTrack, over an encrypted connection

Setup takes a few minutes. The steps are on the **Documentation** tab.

This is an unofficial project, not connected to SinoTrack or Traccar.
