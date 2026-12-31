# TitleCardMaker add-on

## 2.16.5.1

- Fixed: the app didn't start if a series, template or episode used a downloaded card type. SVG logos also failed.
- **Card types you wrote yourself** need changes for 2.16. Until then TitleCardMaker starts without them and can't make
  their cards. The documentation says what to change.

## 2.16.5

**Make a backup before you update.** This is a big step for TitleCardMaker, and going back needs the backup.

### Check after updating
- **Webhooks have a new address.** If Sonarr, Plex or Tautulli calls TitleCardMaker, change `/api/webhooks/` to `/api/v2/webhooks/` there.
- **Card types you wrote yourself** may need changes, because TitleCardMaker's code has been reorganised.

### Changes to this app
- TitleCardMaker is now free for everyone, so the app uses its public image. You can remove the `ghcr.io` login from Home Assistant if nothing else uses it.
- The app has real version numbers, so Home Assistant offers updates. Before, it always said "latest".
- Your settings, series, fonts and cards stay where they are.
- The time zone, PUID and PGID options are gone, because they never had any effect. The time zone comes from Home Assistant.
- It now also runs on 64-bit ARM devices.
- A custom AppArmor profile lets the app write only its own data and temporary files.
- New description, introduction and documentation.

### Changes in TitleCardMaker
See **Settings → System** in TitleCardMaker for the full list. The project calls this release 2.16.1, but the program itself says 2.16.5.

[View on GitHub](https://github.com/TitleCardMaker/TitleCardMaker/releases)
