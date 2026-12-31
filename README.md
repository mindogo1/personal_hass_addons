# Mindogo's Home Assistant Add-ons

A collection of custom Home Assistant add-ons (now called apps) maintained by **mindogo1**.

## Add-ons included

| Add-on | What it does | Version updates |
| --- | --- | --- |
| [ByteStash](./bytestash) | Keeps your code snippets, commands and config files in one searchable place, with [ByteStash](https://github.com/jordan-dalby/ByteStash) | Automatic |
| [Pi-hole (Official)](./pihole) | Blocks ads and trackers on every device in your home, with the official [Pi-hole](https://pi-hole.net) image | Automatic |
| [SinoTrack to Traccar](./sinotrack_traccar) | Shows your SinoTrack GPS tracker in [Traccar](https://www.traccar.org), live and with past trips | Manual |
| [TitleCardMaker (Web UI)](./tcm-webui) | Makes custom title cards for the episodes in Plex, Jellyfin and Emby, with [TitleCardMaker](https://titlecardmaker.com/) | Automatic |
| [Tracktor (Web UI)](./tracktor) | Keeps fuel, services, insurance, reminders and costs for your vehicles, with [Tracktor](https://github.com/javedh-dev/tracktor) | Automatic |
| [Wallos (Web UI)](./wallos) | Tracks your subscriptions, what they cost and when they renew, with [Wallos](https://wallosapp.com/) | Automatic |

## Installation

1. In Home Assistant, go to **Settings → Apps → App store**.
2. Open the three-dot menu, choose **Repositories** and add:

   ```text
   https://github.com/mindogo1/personal_hass_addons
   ```

3. Pick an add-on from the list, click **Install**, fill in its **Configuration** tab if it has one, then click **Start**.

## Updates

Add-ons marked "Automatic" have a workflow in [`.github/workflows`](./.github/workflows) that checks
for a new upstream release every day and bumps the version here. Home Assistant then offers the update.

## License

This repository is licensed under the MIT License.
