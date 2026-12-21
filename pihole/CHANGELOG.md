# Pi-hole add-on

## v6.7

## Security

This release fixes the following security advisories (credit to the reporters named):

**High**
- **Core: `pihole -up` running git as root in a path the `pihole` user controls** ([GHSA-w7rx-qw93-3qff](https://github.com/pi-hole/pi-hole/security/advisories/GHSA-w7rx-qw93-3qff), CVSS 7.3): `pihole -up`, `-r` and uninstall ran git as root in the web interface directory named in `pihole.toml`, so a planted repository could run a command as root. Core now requires a root-owned web interface checkout first. Reported by [@fizzbeom](https://github.com/fizzbeom).
- **Core: command execution through a Teleporter `gravity.db`** ([GHSA-f93f-5q2v-8j5p](https://github.com/pi-hole/pi-hole/security/advisories/GHSA-f93f-5q2v-8j5p), CVSS 7.2): an imported list type that was not a number was evaluated by bash arithmetic in `gravity.sh`, which ran commands as `pihole` for anyone with an admin session or a restored backup. `gravity.sh` now skips lists with a non-numeric ID or type. Reported by [@DogukanK](https://github.com/DogukanK).
- **Core: the `files.gravity` fix in v6.6 was incomplete** ([GHSA-vr2p-4hp8-g79m](https://github.com/pi-hole/pi-hole/security/advisories/GHSA-vr2p-4hp8-g79m), CVSS 7.2): a path derived from `files.gravity` was still put unescaped into two `sed` scripts, which could run a command as `pihole`. The paths are now replaced as plain text. Reported by [@pmagayon](https://github.com/pmagayon).

**Medium**
- **Core: `pihole -r` and `-up` resetting the web directory named in `pihole.toml`** ([GHSA-v533-5hm8-mf45](https://github.com/pi-hole/pi-hole/security/advisories/GHSA-v533-5hm8-mf45), CVSS 6.7): both ran `git reset --hard` and `chmod -R` as root in that directory without checking it was the web interface. Core now checks first. Reported by [@pmagayon](https://github.com/pmagayon).
- **Core: `pihole -d` still reading configured log paths as root** ([GHSA-x2mh-9q5v-9x64](https://github.com/pi-hole/pi-hole/security/advisories/GHSA-x2mh-9q5v-9x64), CVSS 5.0): the v6.6 fix for GHSA-jvg9 missed log paths outside `/var/log/pihole`. They are now read as `pihole`. Reported by [@pmagayon](https://github.com/pmagayon).
- **Core: the SysV init script giving FTL's capabilities to every local user** ([GHSA-83v3-2gr8-2982](https://github.com/pi-hole/pi-hole/security/advisories/GHSA-83v3-2gr8-2982), CVSS 4.4): on hosts without systemd or OpenRC, the capabilities were set as file capabilities on a world-executable binary. FTL is now started through `setpriv` with ambient capabilities instead. Reported by [@setiabudhi21](https://github.com/setiabudhi21).

## What's Changed

Use this release with FTL v6.9.1.

### Behaviour changes to be aware of

- On SysV installs (no systemd or OpenRC), FTL is no longer started if a capability it needs cannot be granted. The service names the missing ones.

### Fixes and improvements

- `pihole -g`: concurrent runs are prevented and the backup restore is fixed (#6771).
- `pihole -g`: list changes made while gravity runs are kept (#6734).
- `pihole -g`: a custom database path is escaped in the resync step, which now stops at the first error (#6772).
- `pihole -g`: gravity and antigravity are skipped in the foreign key checks (#6714).
- `pihole -g`: the check for HTTPS list URLs no longer uses `awk` (#6775).
- `pihole status` asks FTL for the blocking status, so it is correct during a timed disable (#6784).
- Cron jobs of the `pihole` user run on cronie, by setting `HOME=/` in the cron file (#6729).
- `pihole tail` handles log file paths containing spaces (#6787).
- The upstream lookup for blocked list domains is checked (#6782).
- Pi-hole's scripts are installed owned by root (#6767).
- Faster `updatecheck.sh`, domain listing and debug log resolution check (#6790, #6793, #6794).
- Remove the pre-v5 gravity migration code (#6592).
- Code style and CI updates (#6762, #6764, #6789).

**Full Changelog**: https://github.com/pi-hole/pi-hole/compare/v6.6...v6.7

[View on GitHub](https://github.com/pi-hole/pi-hole/releases/tag/v6.7)
