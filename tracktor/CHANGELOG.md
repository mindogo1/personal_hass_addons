# Tracktor add-on

## 2.2.5.2

- A custom AppArmor profile now lets the app write only its own data and temporary files. This also raises its security rating.
- New description, introduction and setup steps.
- Tracktor itself and your data haven't changed.

## 2.2.5.1

- **Open Web UI** now opens Tracktor directly, instead of showing "404: Not Found". Tracktor can't run inside Home Assistant's own page, so its sidebar entry is gone.
- The button needs a port. If the one under **Configuration → Network** is empty, enter a free port, for example 3339, and save.

## 2.2.5

**Update as soon as you can.** Tracktor 2.2.2 closed a hole that let people read your data without logging in.

### Changes to this app
- It now runs the official Tracktor image at exactly the version shown. Before, it was built from Tracktor's unfinished development code, and an update could leave the old code running.
- Your vehicles, files and login stay as they are. On the first start the database is also copied to `tracktor.db.before-official-image`.
- The app can no longer reach your Home Assistant configuration, other apps' folders, share or media.
- Notification services can now be set up. They need a secret key, which the app makes by itself.

### Changes in Tracktor since 2.2.1
- 2.2.2: encoded or language-prefixed addresses could reach the data without logging in; a vehicle's page data could be read without logging in.
- 2.2.3: safer notification services, and changing your password logs out your other sessions. Webhook and Gotify addresses no longer follow redirects.
- 2.2.4: the "Add vehicle" form fits on phones, and the dashboard shows your chosen fuel units.
- 2.2.5: security update of a dependency.

[View on GitHub](https://github.com/javedh-dev/tracktor/releases)
