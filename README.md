<div align="center">

<img src="package/ICON_256.PNG" width="96" alt="qBittorrent icon">

# qBittorrent for FygoOS

[qBittorrent](https://www.qbittorrent.org) downloads torrents, and you control it from its web page. This package installs it on FygoOS (fnOS), without Docker.

[![Release](https://img.shields.io/github/v/release/ValentinDoche/qbittorrent-fygoos?label=release)](../../releases/latest)
[![Support me on Ko-fi](https://img.shields.io/badge/Ko--fi-Support_me-2EA44F?logo=kofi&logoColor=white)](https://ko-fi.com/valentindoche/donate)

<img src="docs/screenshots/hero-5.3.1-4.png" width="860" alt="qBittorrent running in a FygoOS window">

</div>

## Features

- Opens in a window on the FygoOS desktop, for administrators.
- Closed to your network by default.
- Can be opened to other devices if you want.
- Follows the light or dark theme of FygoOS, when qBittorrent's color scheme is on auto (the default).
- Works on ARM64 and x86-64 NAS, with the same package.
- Keeps its settings and downloads in a `qBittorrent` shared folder, visible in Files.

## Install

You need **FygoOS 1.2.1010 or later** (System Settings → Device Information shows your version).

1. Download `qbittorrent-nox.fpk` from the [latest release](../../releases/latest).
2. In FygoOS, open **App Center → Manual install** and pick the file. FygoOS shows a warning because the package is not signed.
3. Choose the password of the `admin` user.
4. Open **qBittorrent** from the desktop.

Downloads go to the `Downloads` folder of the `qBittorrent` shared folder, unless you change it.

FygoOS also has an official qBittorrent package. Don't run both: they would use the same torrent port. This one is named `qbittorrent-nox`, so their data stays separate.

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/install-5.3.1-4.png" alt="Install form"></td>
    <td width="50%"><img src="docs/screenshots/app-center-5.3.1-4.png" alt="qBittorrent in the App Center"></td>
  </tr>
  <tr>
    <td align="center"><sub>Install form</sub></td>
    <td align="center"><sub>qBittorrent in the App Center</sub></td>
  </tr>
</table>

## Login

The user is `admin`, with the password you chose at install. To change it, open **Tools → Options → Web UI** in qBittorrent.

By default, the FygoOS window doesn't ask for this password, because you are already signed in to FygoOS as an administrator. The setting is **Open without login in the FygoOS window**. When it is on:

| From | Password needed |
|---|---|
| FygoOS window | No |
| Other apps on the NAS | Yes |
| Other devices on your network | Yes |

**To connect another app on the NAS** (Sonarr, Radarr...), use the address `http://127.0.0.1:8080`, the user `admin` and the password. If the app runs in Docker, turn on [External access](#who-can-open-qbittorrent) and use `http://<NAS IP>:8080` instead.

**If you forgot the password**, turn the setting on, open the FygoOS window and set a new password in **Tools → Options → Web UI**.

## Who can open qBittorrent

After the install, only FygoOS administrators can open qBittorrent, from the desktop. Nothing is open on your network.

To open it from other devices, turn on **External access** in **App Settings → Settings → Edit**. Then go to `http://<NAS IP>:8080`, for example `http://192.168.1.20:8080`, and sign in as `admin`.

| | External access off | External access on |
|---|---|---|
| FygoOS desktop | Yes | Yes |
| Other apps on the NAS, at `http://127.0.0.1:8080` | Yes, with the password | Yes, with the password |
| Other devices on your network | No | Yes, with the password |

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/settings-5.3.1-4.png" alt="External access and port"></td>
    <td width="50%"><img src="docs/screenshots/settings-general-5.3.1-4.png" alt="Address in FygoOS, no port"></td>
  </tr>
  <tr>
    <td align="center"><sub>External access and port</sub></td>
    <td align="center"><sub>Address in FygoOS, no port</sub></td>
  </tr>
</table>

### Other settings

You find these in **App Settings → Settings → Edit** too:

- **Port**: 8080 by default. Change it if another app already uses it.
- **Desktop icon opens**: a FygoOS window, or a new browser tab. The tab only works with External access on.
- **Open without login in the FygoOS window**: see [Login](#login).

Don't change the address or port in qBittorrent's own options: the package sets them back at each start.

### Torrent port

To exchange with other people, qBittorrent also uses a torrent port. It is separate from port 8080 and chosen at random on the first start. You find it in **Tools → Options → Connection**.

qBittorrent asks your router to open it (UPnP / NAT-PMP). If your router doesn't support that, forward the port yourself.

### Reverse proxy

To use qBittorrent from the internet, put a reverse proxy with HTTPS in front of it:

- If the proxy is on the NAS, outside Docker, point it to `http://127.0.0.1:8080`. External access can stay off.
- If the proxy runs in Docker or on another device, turn on External access and point it to `http://<NAS IP>:8080`.
- Visitors sign in as `admin` with the password.
- With a proxy on the NAS, after 5 wrong passwords qBittorrent refuses new logins for an hour, for the proxy's visitors and the other apps on the NAS together. The FygoOS window keeps working.
- Keep the `Host` header, or qBittorrent refuses logins (nginx: `proxy_set_header Host $host`).

### Security

- Port 8080 uses HTTP, without encryption. On the internet, only use it through a reverse proxy with HTTPS.
- The FygoOS window shares its address with FygoOS, so a security flaw in qBittorrent could reach your FygoOS session. Opening qBittorrent in a new browser tab avoids it.
- The `qBittorrent` shared folder contains the settings, with the password in encrypted form (hash). Only share it with people you trust.

## Updates

- Install the new `.fpk` over the old one: your data stays.
- From this version, apps on the NAS that connect without a password (Sonarr, Radarr...) need the user `admin` and the password. Add them in each app, or it stops connecting after the update.
- If you uninstall, you can delete the settings; your downloads are always kept.
- This repository checks for new qBittorrent versions every 8 hours.

## For developers

### Build

You need Go, Python 3, curl and [fnpack](https://developer.fnnas.com/docs/cli/fnpack/).

```bash
FNPACK=/path/to/fnpack ./build.sh
```

The result is `dist/qbittorrent-nox.fpk`. The script downloads the qBittorrent version set in `package/manifest` (and `LIBTORRENT_VERSION` in `build.sh`), checks it and adds the gateway.

### How it works

Two programs run on the NAS:

1. **qBittorrent**, on port 48080. This port only answers on the NAS itself, even with External access on. While the FygoOS window opens without login, a program on the NAS that calls port 48080 directly doesn't need the password either.
2. **The gateway** ([gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos)), which receives the visits from the FygoOS window and from the qBittorrent port, and passes them to qBittorrent.

FygoOS serves the app under `/app/qbittorrent-nox`, which qBittorrent doesn't support: the gateway removes it before passing the visit on.

At each start, the package sets in `qBittorrent.conf`: the internal address and port, trust in the gateway (which sends the visitor's address, or a placeholder for programs on the NAS, so that they must log in), Host header validation off (it refuses any port but the internal one) and the login setting. The CSRF and clickjacking protections stay on.

| Path | Content |
|---|---|
| `package/` | What FygoOS installs: app details, start and stop scripts, settings forms, icons. |
| `package/app/scripts/fygoos.js` | Added to the page by the gateway, so that it works inside a FygoOS window. |
| `src/go.mod` | The gateway version. |
| `tests/integration.sh` | Installs and runs the package, then checks it. |
| `tools/` | Scripts used by `build.sh`. |

## Credits

[qBittorrent](https://github.com/qbittorrent/qBittorrent) is made by the qBittorrent project (GPL-2.0-or-later license; the programs in this package are under GPL-3.0-or-later, see `app/licenses/qBittorrent-COPYING` in the package), and so is the icon. This package contains the unmodified builds of [userdocs/qbittorrent-nox-static](https://github.com/userdocs/qbittorrent-nox-static). This repository only adds what FygoOS needs.
