# Pi-hole

Block ads and trackers on every device in your home, including phones and TVs, without installing
anything on them.

This app runs the official [Pi-hole](https://pi-hole.net) image on your Home Assistant. Your devices ask
Pi-hole for the address of each website, and it leaves out the ones on its blocklists.

## What you get

- **Ad blocking for the whole network**, once your router hands out Pi-hole as the DNS server
- **Pi-hole's own web page**, with statistics, blocklists and exceptions
- **Names for your own devices**, one at a time or with a wildcard such as `*.home.example`
- **Blocklists that refresh every week** by themselves

## What you need

- A fixed IP address for your Home Assistant
- Port 53 free on it: no other DNS server or ad blocker may be using it
- Access to your router's DNS settings

## Security

- Runs exactly the Pi-hole release shown as this app's version
- Pi-hole's DNS server doesn't run as root
- A custom AppArmor profile lets it write only its own data, logs and temporary files
- No access to Home Assistant or to other apps' files

Don't open ports 53 and 9080 to the internet.

Setup takes a few minutes. The steps are on the **Documentation** tab.

This is an unofficial package, not made by the Pi-hole project.
