# Tracktor

## Setting up

1. Start the app and click **Open Web UI**.
2. On the first visit, create your username and password.
3. Add your first vehicle.

## Web page

**Open Web UI** opens Tracktor on the port set under **Configuration → Network** (3000 unless you change it).

Tracktor can't be shown inside Home Assistant's own page, because its links only work at the top of an address.

## Options

- **Largest upload**: the biggest file you can attach to a vehicle, for example `50M`.

## Your data

Everything is in the app's own storage, so Home Assistant's backups include it:

- `/data/tracktor/tracktor.db`: the database
- `/data/tracktor/uploads`: attached files
- `/data/tracktor/app_secret`: a key made on the first start, which encrypts the passwords of notification services

When you update from 2.2.1 or earlier, the app first copies the database to `tracktor.db.before-official-image`
in the same folder.

The app has no access to your Home Assistant configuration or to other apps' files.

## If something doesn't work

- **Open Web UI doesn't open anything:** the port field under **Configuration → Network** may be empty. Enter a
  free port, for example 3339, and save.
- **The app doesn't start, and the log says a port is in use:** another app uses that port. Choose a different one.
- **A file is too big to attach:** raise **Largest upload** and restart the app.
