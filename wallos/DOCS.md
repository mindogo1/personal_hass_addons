# Wallos

## Setting up

1. Start the app and click **Open Web UI**.
2. Create your account and choose your main currency. The first account is the administrator. After that, nobody else
   can sign up unless you allow it on the **Admin** page.
3. Add your first subscription.

## Reminders

1. In Wallos, open **Settings** and fill in at least one way to be notified.
2. In each subscription, turn on notifications.

Wallos sends reminders at 9:00 and cancellation reminders at 8:00, in Home Assistant's time zone.

Wallos doesn't send anything to addresses in your own network until you allow them. To use Home Assistant, Gotify or
ntfy at home, open **Admin → Security Settings** and add their addresses, separated by commas.

## Several currencies

To convert prices to your main currency, get a free key from Fixer and enter it in Wallos's **Settings**. Rates are
updated once a day.

## Web page

**Open Web UI** opens Wallos on the port set under **Configuration → Network** (8282 unless you change it).

Wallos uses plain HTTP there. If you want to reach it from outside your home, put it behind a VPN or a reverse
proxy with HTTPS instead of opening the port.

## Your data

The database (`wallos.db`) and your logos (`logos`) are in this app's own configuration folder, so Home Assistant's
backups include them. With the Samba app you find it under `addon_configs`, in the folder ending in `wallos`.

## Moving from another Wallos

1. In the old Wallos, open **Admin** and download a backup.
2. Start this app, open its web page and choose **Restore Database** before you create an account.
3. Choose the file, and enter the setup token. You find it in this app's **Log**, after "Setup token for database
   restore".

## If something doesn't work

- **Open Web UI doesn't open anything:** the port field under **Configuration → Network** may be empty. Enter a
  free port and save.
- **The app doesn't start, and the log says a port is in use:** another app uses that port. Choose a different one.
- **A reminder to a device at home doesn't arrive:** its address isn't allowed yet. See **Reminders** above.
