# Pi-hole

## Setting up

1. Under **Configuration**, enter a **Password** and save. If you leave it empty, the first start makes up a
   password and shows it in the **Log** tab.
2. Start the app and click **Open Web UI**. Log in with that password.
3. In your router's DHCP or LAN settings, set the DNS server to your Home Assistant's IP address. Don't add a
   second DNS server there, because devices would use it to get around Pi-hole.
4. Reconnect a device, or restart it, and check that its requests show up on Pi-hole's **Query Log** page.

If Home Assistant is off, your devices can't look up websites until you change the router's setting back.

## Options

Anything you leave empty stays as it is set on Pi-hole's web page.

| Option | What it does |
| --- | --- |
| **Password** | The password for the web page. While it is set here, it can't be changed on the web page. |
| **DNS servers** | Where Pi-hole looks up addresses it doesn't block, for example `1.1.1.1` or `192.168.0.1#5335` for another port. |
| **Wildcard addresses** | Sends a name and everything below it to one device, for example `*.home.example=192.168.0.10`. |

A single name set under **Settings → Local DNS Records** on the web page wins over a wildcard.

Everything else is on Pi-hole's web page: the theme, conditional forwarding, blocklists and exceptions.

## Ports

| Port | Used for |
| --- | --- |
| 53 | DNS. Your devices always use 53, so don't change it. |
| 9080 | The web page. You can change it under **Configuration → Network**. |

This app can't be your DHCP server. Keep using your router for that.

## Your data

Settings, blocklists and statistics are in the app's own storage, so Home Assistant's backups include them.

## If something doesn't work

- **The app doesn't start, and the log says a port is in use:** another app is using port 53 or 9080.
- **Forgotten password:** enter a new one under **Configuration**, save and restart the app.
- **A website is blocked by mistake:** find it on the **Query Log** page and allow it there.
- **A wildcard doesn't work:** look for a line starting with `[pihole-app]` in the log. It names entries that were skipped.
