# Tracktor add-on

## 2.2.0

## Upgrade notes
- **Registration closes after the first account.** Once a user exists, `/api/auth/register` returns 403. Create your account before exposing the instance. To recover an owner account, see `docs/authentication.md`.
- The Docker image now runs on **Node.js 24 LTS** (was Node 22).
- Login throttling is kept in memory, so it resets on restart. Multi-instance setups still need a rate limit at the reverse proxy.

## Security
- Registration is closed once the first user exists (#260)
- Login attempts are throttled per username and per IP, with HTTP 429 and `Retry-After` (#261)
- Session cookies are marked `Secure` behind HTTPS and reverse proxies (#262)
- Docker image moved to Node 24 LTS to pick up Node security fixes (#269)
- Updated dependencies to clear known vulnerabilities

## Bugs fixed
- Updating a compliance entry no longer fails with HTTP 500 (#242)
- Dates like `dd.MM.Y` and `dd/MM/yyyy` are accepted, which fixes "Invalid date" errors (#264, #238)
- App loads behind nginx and Synology reverse proxies again (large `Link` header removed) (#245, #229)
- Fuel CSV import works when optional columns are missing, and recognizes gallons (#177)
- Fuel Used card and charts use your configured units (#241)
- Average fuel consumption is the same in every unit, and the leaderboard converts to the selected unit. Duplicate "Odometer" column renamed to "Distance Driven" (#288)
- Adding a log from the vehicle page no longer fails with "Invalid input" (#256)
- LPG unit saves correctly in Settings (#247)
- Dashboard charts and header are usable on phones (#284)
- Fixed the Proxmox community-script install migrations folder issue (carried over from 2.0.2)
- Calendar input keeps the selected date and its dropdowns follow the theme

## New
- Configurable calendar week start in Settings (defaults to your locale)
- New languages: Czech, Polish, Danish, Azerbaijani

## Thanks
@tobiaswaelde, @Akeeru, @aking618, @thalf, @jamalkamaladdin and everyone who reported issues.

**Full changelog:** https://github.com/javedh-dev/tracktor/compare/2.1.0...2.2.0

[View on GitHub](https://github.com/javedh-dev/tracktor/releases/tag/2.2.0)
