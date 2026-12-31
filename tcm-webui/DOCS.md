# TitleCardMaker

## Setting up

1. Start the app and click **Open Web UI**. The first start can take a few minutes.
2. Turn on the login, as described below.
3. On the **Connections** page, add your media server and, if you use them, Sonarr and TMDb.
4. Add a series and make your first cards. The
   [official guide](https://titlecardmaker.com/getting_started/) goes through each step.

## Turning on the login

Until you do this, anyone on your network can open TitleCardMaker and change its settings.

1. In TitleCardMaker, open **Connections** and turn on **Require Authentication**.
2. Log in with the temporary name `admin` and password `password`.
3. Go back to the same place and change both straight away.

## Webhooks

If Sonarr, Plex or Tautulli tells TitleCardMaker about new episodes, the address starts with
`http://<your Home Assistant>:4242/api/v2/webhooks/`. Before 2.16 it was `/api/webhooks/`, so older ones need changing.

## Your data

Settings, cards, fonts and pictures are in this app's own configuration folder, so Home Assistant's backups include
them. With the Samba app you find it under `addon_configs`, in the folder ending in `tcm_webui`.

TitleCardMaker makes a copy of its database in the `backups` folder there before an update changes it.

## If something doesn't work

- **Open Web UI doesn't open anything:** wait a few minutes after a start, then check that the port under
  **Configuration → Network** isn't empty.
- **"No route to host" in the log:** TitleCardMaker can't reach one of your servers. Check its address on the
  **Connections** page, and that it is switched on.
- **The app doesn't start, and the log says a port is in use:** another app uses that port. Choose a different one.
