# ByteStash

Keep your code snippets, commands and config files in one searchable place.

This app runs the official [ByteStash](https://github.com/jordan-dalby/ByteStash) image on your own Home
Assistant, so your snippets stay with you.

## What you get

- **Snippets with several files each**, with highlighting for many languages
- **Search and filters** by language, category and content
- **Sharing** through a link, or a public page for the snippets you choose
- **A recycle bin** for snippets you delete by mistake
- **Access for other tools** with an API key, including AI assistants that support MCP

## What you need

- A free port for the web page, 5000 unless you change it

## Security

- Runs exactly the ByteStash release shown as this app's version
- Private snippets open only after logging in, and new accounts are off unless you allow them
- A custom AppArmor profile lets it write only its own data and temporary files
- No access to Home Assistant, shared folders or other apps' files

Setup takes a minute. The steps are on the **Documentation** tab.

This is an unofficial package, not made by the ByteStash project.
