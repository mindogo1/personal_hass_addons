# Wallos add-on

## 6.2.1

**Make a backup before you update.** This moves Wallos from 4.3.0 to 6.2.1, and going back needs the backup.

### Changes to this app
- Reminders, exchange rates and renewal dates now update by themselves. Before, Wallos's scheduled jobs never ran here.
- The app installs exactly the version it shows. Before, it could say 4.3.0 and run something else.
- Your subscriptions, accounts and logos stay where they are.
- Nothing in the data folder can be opened from the web page's address any more. That includes copies of the
  database that earlier versions of this app could leave there.
- The time zone and base URL options are gone. The time zone comes from Home Assistant, and Wallos doesn't use a base URL.
- A custom AppArmor profile keeps Wallos itself read-only.
- New description, introduction and documentation.

### Changes in Wallos
- A new design since 5.0, with more statistics, folders and a grid view.
- Since 6.0, importing data into an account replaces what is there. Wallos warns you first.

[View on GitHub](https://github.com/ellite/Wallos/releases/tag/v6.2.1)
