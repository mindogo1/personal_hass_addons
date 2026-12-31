# TitleCardMaker

Make custom title cards for the episodes in your Plex, Jellyfin or Emby library.

This app runs the official [TitleCardMaker](https://titlecardmaker.com) image on your own Home Assistant. It
makes a picture for each episode, with the title and episode number in the style you choose, and puts it in
your media server.

## What you get

- **Many card styles**, with your own fonts, colours and templates
- **Automatic cards** for new episodes, on a schedule
- **Series lists from Sonarr** or straight from your media server
- **Pictures** from TMDb, TVDb or your media server
- **Ready-made designs** shared by other people, called Blueprints

## What you need

- Plex, Jellyfin or Emby
- A free port for the web page, 4242 unless you change it
- Optionally Sonarr, and a free TMDb account for pictures

You no longer need to be a supporter of the project or have a GitHub login.

## Security

- Runs exactly the TitleCardMaker release shown as this app's version
- TitleCardMaker doesn't run as root
- A custom AppArmor profile lets it write only its own data and temporary files
- No access to Home Assistant or to other apps' files

**Anyone on your network can open TitleCardMaker until you turn on its login.** The **Documentation** tab shows how.

This is an unofficial package, not made by the TitleCardMaker project.
