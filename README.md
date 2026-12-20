<div align="center">

<img src="package/ICON_256.PNG" width="96" alt="qBittorrent icon">

# qBittorrent for FygoOS

[qBittorrent](https://www.qbittorrent.org) with its Web UI, packaged for the FygoOS (fnOS) App Center.

[![Release](https://img.shields.io/github/v/release/ValentinDoche/qbittorrent-fygoos?include_prereleases&label=release)](../../releases/latest)

</div>

## Features

- **Opens in a FygoOS window** through the system gateway: no port to open, FygoOS login required. Optionally without the qBittorrent login (see [Login](#login)).
- **API for other apps on the NAS** at `http://127.0.0.1:<port>` (qui, Sonarr, Radarr...), always on.
- **Optional external access** on the same port, for other devices, remote access or a reverse proxy, and the choice to open the desktop icon in a FygoOS window or a new browser tab. Changes apply within 5 seconds.
- **No Docker**: static qbittorrent-nox builds plus a small gateway. One package for ARM64 and x86-64.
- **Data in a shared folder**: settings, torrents and logs in the `qBittorrent` shared folder, downloads in its `Downloads` subfolder by default.
- **Follows the FygoOS theme**: with the Web UI's color scheme on auto (the default), the window switches between light and dark with FygoOS.
- **Admin-only** desktop entry.

## Install

1. Download `qbittorrent-nox.fpk` from the [latest release](../../releases/latest), or [build it](#build).
2. In FygoOS, open **App Center → Manual install** and pick the file. The package is unsigned, so FygoOS shows a warning.
3. Choose the password of the `admin` user, then open **qBittorrent** from the desktop.

The app is named `qbittorrent-nox` so it never shares its data folder with the official FygoOS qBittorrent package (`qBittorrent`). Don't run both: they would compete for the torrent port.

## Login

qBittorrent's user is `admin`, with the password chosen at install. Change it in **Tools → Options → Web UI**.

**Open without login in the FygoOS window** (on by default, in the install form and in **App Settings → Settings**) skips the qBittorrent login in the FygoOS window, which already requires the FygoOS admin login. It turns on qBittorrent's "Bypass authentication for clients on localhost":

- the window reaches qBittorrent as a local client: no login;
- other devices on the port (External access) are seen with their own address: login required, and a forged `X-Forwarded-For` header is ignored;
- **apps on the NAS itself also skip the login**, including a reverse proxy running on the NAS that points to `127.0.0.1:<port>`. Turn the option off if you publish qBittorrent through such a proxy, or point the proxy to `http://<NAS IP>:<port>` instead.

Forgot the password? Turn the option on, open the window and set a new one in **Tools → Options → Web UI**.

## Port and external access

The desktop window uses the FygoOS gateway at `/app/qbittorrent-nox/`, so it needs no port. The Web UI also has a port (default 8080), set in **App Settings → Settings → Edit**:

- **External access off**: the port only answers on the NAS itself. Other apps on the NAS can use qBittorrent's API at `http://127.0.0.1:<port>`.
- **External access on**: other devices, remote access or a reverse proxy can reach the Web UI on the port. You can then choose whether the desktop icon opens a FygoOS window or a new browser tab.

Changes apply within 5 seconds. Don't change the Web UI address or port in qBittorrent's own options: the package sets them back at each start.

The **torrent port** (for peers) is picked at random on first start; see **Tools → Options → Connection**. UPnP / NAT-PMP is on by default; otherwise forward that port on your router.

### Security

- The FygoOS window runs on the FygoOS origin: a flaw in the Web UI could act with your FygoOS session. qBittorrent's own Content-Security-Policy applies (it allows inline scripts, which the Web UI needs).
- The new browser tab is plain HTTP. Beyond your LAN, put HTTPS in front with a reverse proxy.
- `qBittorrent.conf` (with the password hash) is in the `qBittorrent` shared folder: anyone who can open that folder in Files can read it.

Behind a reverse proxy, point it to `http://<NAS IP>:<port>` and keep the `Host` header (nginx: `proxy_set_header Host $host`): qBittorrent compares it with the browser's `Origin` and rejects logins and changes otherwise.

## Updates

qbittorrent-nox has no updater: the binary lives in the package and is replaced when you install a newer package. A GitHub workflow checks for new static builds every 8 hours and opens an issue when one is out.

## Build

Requirements: Go, Python 3, curl and [fnpack](https://developer.fnnas.com/docs/cli/fnpack/).

```bash
FNPACK=/path/to/fnpack ./build.sh
```

The script downloads the qbittorrent-nox builds matching `version` in `package/manifest` (and `LIBTORRENT_VERSION` in `build.sh`), checks them against the SHA-256 published by GitHub, compiles the gateway and packs `dist/qbittorrent-nox.fpk` (unsigned, for local install).

## How it works

qBittorrent can't listen on a Unix socket, which the FygoOS gateway needs, and has no base URL setting. So the Web UI listens on `127.0.0.1:48080`, and a gateway built on [gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos) forwards to it from the gateway socket and the chosen port, removing the `/app/qbittorrent-nox` prefix. qBittorrent itself is never exposed directly.

At each start, the package sets in `qBittorrent.conf`: Web UI on `127.0.0.1:48080`, reverse proxy support trusting `127.0.0.1` (the gateway sends the client address), Host header validation off (it rejects any port but the internal one), and the login-free window option. CSRF and clickjacking protections stay on: the window is same-origin.

| Path | Content |
|---|---|
| `src/go.mod` | Pins the [gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos) version that `build.sh` compiles. |
| `package/app/scripts/fygoos.js` | Injected by the gateway: makes the Web UI's main window its own `window.parent` in a FygoOS window (the Web UI expects to be the top window). |
| `package/manifest` | App metadata. |
| `package/cmd/` | Lifecycle scripts. `main` starts, stops and checks qBittorrent and the gateway; `common` prepares `qBittorrent.conf`; the callbacks save the settings and the password hash. |
| `package/wizard/` | Install, settings and uninstall forms. |
| `package/app/ui/config` | Desktop entry using the FygoOS gateway (`/app/qbittorrent-nox`). |
| `tests/integration.sh` | Installs and runs the x86 package, checks access, login and settings. |
| `tools/fixperms.py` | Sets file owners and modes in the `.fpk` (needed when building on Windows). |

The `qBittorrent` shared folder holds qBittorrent's profile (`qBittorrent/config`, `qBittorrent/data` with torrents and logs) and `Downloads`. Uninstalling can delete the profile; downloads are always kept.

## Credits

[qBittorrent](https://github.com/qbittorrent/qBittorrent) by the qBittorrent project, GPL-2.0-or-later (binaries: GPL-3.0-or-later, see `licenses/qBittorrent-COPYING`). The binaries are the static builds by [userdocs/qbittorrent-nox-static](https://github.com/userdocs/qbittorrent-nox-static), unmodified. The icon is qBittorrent's. This repository adds the FygoOS packaging.
