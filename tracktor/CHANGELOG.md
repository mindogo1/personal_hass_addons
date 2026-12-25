# Tracktor add-on

## 2.2.1

## Bugs fixed
- Login no longer stays on the login page after "Login successful" on plain-HTTP installs (#305). 2.2.0 marked the session cookie `Secure`, so the browser dropped it.

## Upgrade notes
- **If you serve Tracktor over HTTPS**, set `HTTP_MODE=https` so the session cookie is marked `Secure`. It is no longer inferred from the request URL.

**Full changelog:** https://github.com/javedh-dev/tracktor/compare/2.2.0...2.2.1

---
**Don't want to self-host?** Run this version on managed hosting (a share of the revenue supports Tracktor):

[![Deploy on Werkstatt](https://werkstatt.site/button.svg)](https://tracktor.werkstatt.site/?ref=tracktor)

[View on GitHub](https://github.com/javedh-dev/tracktor/releases/tag/2.2.1)
