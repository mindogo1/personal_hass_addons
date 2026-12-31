# Wallos

Track your subscriptions, see what they cost and get reminded before they renew.

This app runs the official [Wallos](https://wallosapp.com/) image on your own Home Assistant, so your
spending stays with you.

## What you get

- **All subscriptions in one list**, with price, renewal date, category and logo
- **Reminders** before a payment or a cancellation date, by email, Telegram, ntfy, Gotify, webhook and more
- **Statistics and a calendar** that show where the money goes and what is due
- **Several currencies**, converted to yours with a free exchange-rate key
- **Your whole household**, with a payer for each subscription

## What you need

- A free port for the web page, 8282 unless you change it

## Security

- Runs exactly the Wallos version shown as this app's version
- Everything needs a login, and nobody else can sign up unless you allow it
- The database can't be downloaded from the web page's address
- A custom AppArmor profile keeps Wallos itself read-only, and lets it write only its own data and temporary files
- No access to Home Assistant or other apps' files

Setup takes a few minutes. The steps are on the **Documentation** tab.

This is an unofficial package, not made by the Wallos project.
