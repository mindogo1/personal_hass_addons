# Pi-hole add-on

## 2026.12.0

The version number now follows Pi-hole's official image. This one contains Core 6.7, Web 6.6.2 and FTL 6.9.1.

**Make a backup before you update.** DNS stops for a moment while the app restarts.

### Fixed
- Pi-hole now starts the way its official image does. Before, the weekly blocklist update, the log clean-up and the clean shutdown never ran, and the app looked as if it was running even if Pi-hole had crashed.
- Wildcard addresses work again. If you have some saved, they take effect with this update.
- **Open Web UI** follows the port you set.

### Changed
- Your password, DNS servers, blocklists and other settings stay as they are on Pi-hole's web page.
- The old options had no effect in Pi-hole 6, so they are gone. **Password** and **DNS servers** are new options that work. The rest is on Pi-hole's web page.

### Security
- Pi-hole's DNS server no longer runs as root.
- A custom AppArmor profile limits what the app can write and do.
- The app runs exactly the release shown, so an update can't bring in something else.

[View on GitHub](https://github.com/pi-hole/docker-pi-hole/releases/tag/2026.12.0)
