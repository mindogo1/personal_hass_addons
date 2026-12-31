# Tracktor

Runs the official [Tracktor](https://github.com/javedh-dev/tracktor) image, at the exact release shown as this app's version.

## Web page

**Open Web UI** opens Tracktor on the port set under **Configuration → Network** (3000 unless you change it).
If that field is empty, the button can't work: enter a free port, for example 3339, and save.

Tracktor can't be shown inside Home Assistant's own page, because its links only work at the top of an address.

## Options

- **Largest upload** (`body_size_limit`): the biggest file you can attach, for example `50M`.

## Your data

Everything is in the app's own storage, so Home Assistant's backups include it:

- `/data/tracktor/tracktor.db`: the database
- `/data/tracktor/uploads`: attached files
- `/data/tracktor/app_secret`: a key made on the first start, which encrypts the passwords of notification services

When you update from 2.2.1 or earlier, the app first copies the database to `tracktor.db.before-official-image`
in the same folder.

The app has no access to your Home Assistant configuration or to other apps' files.
