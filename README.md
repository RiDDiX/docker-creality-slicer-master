# RiDDiX/docker-creality-slicer

[![GitHub Stars](https://img.shields.io/github/stars/RiDDiX/docker-creality-slicer-master.svg?style=for-the-badge&logo=github)](https://github.com/RiDDiX/docker-creality-slicer-master)
[![GitHub Release](https://img.shields.io/github/release/RiDDiX/docker-creality-slicer-master.svg?style=for-the-badge&logo=github)](https://github.com/RiDDiX/docker-creality-slicer-master/releases)
[![GitHub Package](https://img.shields.io/badge/ghcr.io-RiDDiX%2Fdocker--creality--slicer--master-blue?style=for-the-badge&logo=github)](https://github.com/RiDDiX/docker-creality-slicer-master/pkgs/container/docker-creality-slicer-master)
[![Docker Build](https://img.shields.io/github/actions/workflow/status/RiDDiX/docker-creality-slicer-master/docker-build.yml?style=for-the-badge&logo=github-actions)](https://github.com/RiDDiX/docker-creality-slicer-master/actions)

> **Docker container for [Creality Print](https://github.com/CrealityOfficial/CrealityPrint)** with Intel/Nvidia GPU support and **automatic updates on every container restart**.

[Creality Print](https://github.com/CrealityOfficial/CrealityPrint) is Creality's official slicer for FDM 3D printers. This Docker container provides a web-based GUI to run Creality Print in your browser.

[![Creality](https://avatars.githubusercontent.com/u/44064182?s=200&v=4)](https://github.com/CrealityOfficial/CrealityPrint)

## Features

- **Automatic Updates**: Creality Print is automatically updated to the latest version on every container restart
- **Intel iGPU Support**: Pre-installed VA-API and Mesa drivers
- **Nvidia GPU Support**: Hardware acceleration through the Nvidia container toolkit
- **Automatic Restart**: Creality Print is started again when it crashes or is closed
- **Web-based GUI**: Access Creality Print from any browser via HTTPS
- **Optional VNC Access**: Use a native VNC client instead of the browser

## Available Tags

| Tag | Description |
|-----|-------------|
| `latest` | Latest stable Creality Print release (recommended) |
| `vX.X.X` | Image built for this version (e.g., `v7.3.3`). It still updates itself on start |

## Quick Start

The desktop has a terminal with root rights inside the container, so set a password. For Docker Compose, put it in a file named `.env` next to your `docker-compose.yml` (no spaces in the password):

```bash
PASSWORD=your-password
```

The default user name is `creality`. Set `CUSTOM_USER` in the same file to change it.

### Docker Compose (Recommended)

```yaml
services:
  crealityprint:
    image: ghcr.io/riddix/docker-creality-slicer-master:latest
    container_name: crealityprint
    environment:
      - PUID=1000
      - PGID=1000
      - TZ=Europe/Berlin
      - CUSTOM_USER=${CUSTOM_USER:-creality}
      - PASSWORD=${PASSWORD:?set PASSWORD in .env}
      - DRINODE=/dev/dri/renderD128
      - DRI_NODE=/dev/dri/renderD128
    volumes:
      - ./config:/config
    ports:
      - 3000:3000
      - 3001:3001
    devices:
      - /dev/dri:/dev/dri
    shm_size: 4gb
    restart: unless-stopped
```

### Docker CLI

```bash
docker run -d \
  --name=crealityprint \
  -e PUID=1000 \
  -e PGID=1000 \
  -e TZ=Europe/Berlin \
  -e CUSTOM_USER=creality \
  -e PASSWORD=your-password \
  -e DRINODE=/dev/dri/renderD128 \
  -e DRI_NODE=/dev/dri/renderD128 \
  -p 3000:3000 \
  -p 3001:3001 \
  -v /path/to/config:/config \
  --device /dev/dri:/dev/dri \
  --shm-size=4g \
  --restart unless-stopped \
  ghcr.io/riddix/docker-creality-slicer-master:latest
```

### Nvidia GPU Support

```yaml
services:
  crealityprint:
    image: ghcr.io/riddix/docker-creality-slicer-master:latest
    container_name: crealityprint
    environment:
      - PUID=1000
      - PGID=1000
      - TZ=Europe/Berlin
      - CUSTOM_USER=${CUSTOM_USER:-creality}
      - PASSWORD=${PASSWORD:?set PASSWORD in .env}
      - NVIDIA_VISIBLE_DEVICES=all
      - NVIDIA_DRIVER_CAPABILITIES=all
    volumes:
      - ./config:/config
    ports:
      - 3000:3000
      - 3001:3001
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: all
              capabilities: [gpu]
    shm_size: 4gb
    restart: unless-stopped
```

## Access

The application can be accessed at:
- **HTTPS (recommended)**: https://yourhost:3001/
- **HTTP**: http://yourhost:3000/

### VNC (Optional)

Set `VNC_PASSWORD` to also reach the desktop with a VNC client on port 5900. Without it, VNC stays off.

```yaml
    environment:
      - VNC_PASSWORD=${VNC_PASSWORD:-}
    ports:
      - 5900:5900   # not needed with network_mode: host
```

- The connection is encrypted by default, so the client has to support TLS (security type `TLSVnc`), for example [TigerVNC](https://tigervnc.org).
- For clients without TLS set `VNC_TLS=off`. Everything on the screen and every key press then goes over the network unencrypted, so only use it in a network you trust.
- VNC only checks the first 8 characters of the password, and TLS does not verify the server. Do not open the port to the internet.
- The desktop is 1024x768 until a browser changes it. Set `SELKIES_MANUAL_WIDTH` and `SELKIES_MANUAL_HEIGHT` for a fixed size, which then also applies to the browser.
- There is no sound over VNC.

## Persistent Storage

All Creality Print settings, including **printer configurations**, profiles, and preferences are automatically persisted in the `/config` volume:

```
/config/
├── .config/
│   ├── CrealityPrint/    # Printer settings, profiles, preferences
│   └── Creality/         # Alternative config location
├── .local/
│   └── share/
│       └── CrealityPrint/ # User data, custom profiles
└── .cache/               # Shader cache, temporary data
```

## Auto-Update Feature

This container automatically checks for and installs the latest Creality Print version **on every container restart**. The update process:

1. Looks up the newest Linux build of the latest release on GitHub
2. Compares it with the installed build
3. Downloads and extracts the new AppImage if there is a newer one
4. Starts Creality Print

The desktop opens after the update is done. If the update fails, for example without internet access, the installed version starts.

## Network Configuration for Printer Communication

Creality printers communicate via UDP broadcasts for file transfers and status updates. If you experience issues with:
- **File uploads hanging** at "Uploading" even though G-Code arrives
- **Printer not responding** to commands from the slicer
- **LAN printer discovery** not working

Use `network_mode: host` for proper UDP broadcast communication:

```yaml
services:
  crealityprint:
    image: ghcr.io/riddix/docker-creality-slicer-master:latest
    container_name: crealityprint
    network_mode: host  # Required for UDP broadcast to printers
    environment:
      - PUID=1000
      - PGID=1000
      - TZ=Europe/Berlin
      - CUSTOM_USER=${CUSTOM_USER:-creality}
      - PASSWORD=${PASSWORD:?set PASSWORD in .env}
      - DRINODE=/dev/dri/renderD128
      - DRI_NODE=/dev/dri/renderD128
    volumes:
      - ./config:/config
    # Note: ports mapping not needed with network_mode: host
    # Access via http://localhost:3000 and https://localhost:3001
    devices:
      - /dev/dri:/dev/dri
    shm_size: 4gb
    restart: unless-stopped
```

> **Note:** With `network_mode: host`, the container uses the host's network directly. Ports 3000 and 3001 are exposed on the host without explicit mapping.

## Automatic Restart

Creality Print is started again when it crashes or when you close it. Set `RESTART_APP=false` to turn this off.

## Memory Management

These defaults can be changed with `-e`.

### Memory Optimizations

| Optimization | Environment Variable | Effect |
|--------------|---------------------|--------|
| **malloc Trim Threshold** | `MALLOC_TRIM_THRESHOLD_=131072` | Forces glibc to return memory to OS more aggressively |
| **mmap Threshold** | `MALLOC_MMAP_THRESHOLD_=131072` | Uses mmap for smaller allocations (easier to free) |
| **Shader Cache Limit** | `MESA_SHADER_CACHE_MAX_SIZE=512M` | Prevents unbounded shader cache growth |
| **Threaded GL Disabled** | `mesa_glthread=false` | Avoids race conditions in GL driver |

### Shared Memory (shm_size)

WebGL and GPU acceleration require sufficient shared memory:

| Setting | Use Case |
|---------|----------|
| `shm_size: 1gb` | Basic usage, small models |
| `shm_size: 2gb` | **Recommended** - Normal usage |
| `shm_size: 4gb` | Large models, frequent settings changes |
| `shm_size: 8gb` | Heavy usage, multiple large projects |

**Out of memory crashes:** Increase `shm_size` in docker-compose.yml.

## Intel iGPU

### Pre-installed Drivers
- `intel-media-va-driver` - Modern Intel VA-API driver (iHD)
- `i965-va-driver` - Legacy Intel VA-API driver
- Mesa Vulkan and OpenGL drivers

Mesa and VA-API pick the matching driver for your GPU.

### Recommended Settings for Intel iGPU

```yaml
environment:
  - DRINODE=/dev/dri/renderD128
  - DRI_NODE=/dev/dri/renderD128
devices:
  - /dev/dri:/dev/dri
shm_size: 4gb
```

### Troubleshooting GPU Issues

| Issue | Solution |
|-------|----------|
| Creality Print hangs on settings change | Increase `shm_size` to `4gb` |
| Wrong OpenGL driver is used | Add `-e MESA_LOADER_DRIVER_OVERRIDE=<driver>`, e.g. `crocus` for Intel GPUs before Broadwell |
| Disable GPU acceleration | Add `-e DISABLE_ZINK=true -e DISABLE_DRI3=true` |

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PUID` | `1000` | User ID for file permissions |
| `PGID` | `1000` | Group ID for file permissions |
| `TZ` | `Etc/UTC` | Timezone |
| `DRINODE` | - | GPU render node for DRI3 (e.g., `/dev/dri/renderD128`) |
| `DRI_NODE` | - | GPU render node for VA-API encoding |
| `CUSTOM_USER` | `abc` | User name for the web login |
| `PASSWORD` | - | Password for the web login. Without it there is no login |
| `VNC_PASSWORD` | - | Turns on VNC access with this password (max. 8 characters) |
| `VNC_TLS` | `on` | Set to `off` for VNC clients without TLS, the connection is then not encrypted |
| `VNC_PORT` | `5900` | VNC port, e.g. when 5900 is already used with `network_mode: host` |
| `RESTART_APP` | `true` | Start Creality Print again when it exits |
| `LC_ALL` | - | Locale (e.g., `de_DE.UTF-8`) |

## Volumes

| Path | Description |
|------|-------------|
| `/config` | Creality Print configuration and user data |

## Ports

| Port | Description |
|------|-------------|
| `3000` | HTTP (requires proxy for full functionality) |
| `3001` | HTTPS (recommended) |
| `5900` | VNC, only with `VNC_PASSWORD` |

## Building Locally

```bash
git clone https://github.com/RiDDiX/docker-creality-slicer-master.git
cd docker-creality-slicer-master
docker build -t creality-print:local .
```

Tests:

```bash
bash tests/autoupdate.sh
bash tests/smoke.sh creality-print:local
```

## Credits

- Original OrcaSlicer container concept by [LinuxServer.io](https://linuxserver.io)
- [Creality Print](https://github.com/CrealityOfficial/CrealityPrint) by Creality
- Base image: [docker-baseimage-selkies](https://github.com/linuxserver/docker-baseimage-selkies)

## License

This project is licensed under the GPL-3.0 License - see the [LICENSE](LICENSE) file for details.

## Versions

- **22.12.26:** - Add optional VNC access
- **22.12.26:** - Fix crash on start and failing updates, ask for a login password, replace the watchdog with automatic restart, remove the pre-release image
- **16.01.26:** - Fork: Convert from OrcaSlicer to Creality Print with auto-update feature
- **15.01.26:** - Add Intel iGPU optimizations, VA-API drivers, stability watchdog, and memory management
- **01.01.26:** - Add wayland init
- **25.11.25:** - Update project repo name
- **15.09.25:** - Rebase to Ubuntu Noble and Selkies
