# Changelog

## 5.3.1-7

qBittorrent 5.3.1 with libtorrent 2.1.3 ([upstream release notes](https://www.qbittorrent.org/news)).

### Fixes

- The desktop icon always opens the FygoOS window: the "Desktop icon opens" setting is removed, because FygoOS did not apply it. With External access on, the address with the port still opens qBittorrent in a browser. ([7911c8e](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/7911c8e))
- An update no longer rewrites the settings file. ([7911c8e](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/7911c8e))

### Core

- Shared gateway gateway-fygoos v1.3.0: the page shown while qBittorrent is unavailable reloads by itself until it answers. ([afd2534](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/afd2534))

## 5.3.1-6

qBittorrent 5.3.1 with libtorrent 2.1.3 ([upstream release notes](https://www.qbittorrent.org/news)).

### Core

- Security update of the shared gateway: gateway-fygoos v1.2.1. ([17b9568](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/17b9568))

## 5.3.1-5

qBittorrent 5.3.1 with libtorrent 2.1.3 ([upstream release notes](https://www.qbittorrent.org/news)).

### Fixes

- A reverse proxy installed on the NAS no longer lets its visitors in without a password. ([e1ac3f3](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/e1ac3f3))
- Apps on the NAS that connect without a password (Sonarr, Radarr...) now need the user admin and the password: add them in each app after the update. ([e1ac3f3](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/e1ac3f3))

### Core

- Shared gateway gateway-fygoos v1.2.0. ([71837b7](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/71837b7))

### CI/CD

- The FygoOS test and the gateway updates come from the shared repository ci-fygoos. ([0edf673](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/0edf673))

## 5.3.1-4

qBittorrent 5.3.1 with libtorrent 2.1.3 ([upstream release notes](https://www.qbittorrent.org/news)).

### Features

- qBittorrent in a FygoOS window that follows the FygoOS theme. ([e03c979](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/e03c979))
- Password chosen at install, optional window without login for administrators. ([efdb2fb](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/efdb2fb))
- Port for the other apps on the NAS, optional External access. ([c5fe6a2](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/c5fe6a2))

### Fixes

- Installation on FygoOS 1.2.1010, which refused the package. ([8573d70](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/8573d70))
- External access is shown as off in the install form when it is off. ([8573d70](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/8573d70))
- Requests from the FygoOS window are no longer refused with error 401. ([1756c32](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/1756c32))

### Core

- Shared gateway gateway-fygoos v1.1.3. ([1756c32](https://github.com/ValentinDoche/qbittorrent-fygoos/commit/1756c32))
