# ByteStash

## Setting up

1. Start the app and click **Open Web UI**.
2. On the first visit, create your account. After that, nobody else can sign up unless you allow it.
3. Add your first snippet.

## Adding another person

1. Under **Configuration**, turn on **Allow new accounts**, save and restart the app.
2. Let them create their account on ByteStash's web page.
3. Turn the option off again, save and restart.

## Web page

**Open Web UI** opens ByteStash on the port set under **Configuration → Network** (5000 unless you change it).

ByteStash uses plain HTTP there. If you want to reach it from outside your home, put it behind a VPN or a reverse
proxy with HTTPS instead of opening the port.

## Your data

Accounts and snippets are in the app's own storage, under `/data/snippets`, so Home Assistant's backups include them.

The app has no access to your Home Assistant configuration, shared folders or other apps' files.

## If something doesn't work

- **Open Web UI doesn't open anything:** the port field under **Configuration → Network** may be empty. Enter a
  free port and save.
- **The app doesn't start, and the log says a port is in use:** another app uses that port. Choose a different one.
- **There is no way to sign up:** an account already exists. See **Adding another person** above.
