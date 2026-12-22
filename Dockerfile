# syntax=docker/dockerfile:1

FROM ghcr.io/linuxserver/baseimage-selkies:ubuntunoble

# set version label
ARG BUILD_DATE
ARG VERSION
LABEL build_version="RiDDiX Creality Slicer version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL maintainer="RiDDiX"

# title
ENV TITLE="Creality Print" \
    SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    NO_GAMEPAD=true \
    # Let the base image restart the app when it exits
    RESTART_APP=true \
    # OpenGL settings
    INTEL_DEBUG=norbc \
    vblank_mode=0 \
    MESA_GL_VERSION_OVERRIDE=4.5 \
    MESA_GLSL_VERSION_OVERRIDE=450 \
    # Memory management for OpenGL stability
    MALLOC_TRIM_THRESHOLD_=131072 \
    MALLOC_MMAP_THRESHOLD_=131072 \
    # Reduce Mesa shader cache memory pressure
    MESA_SHADER_CACHE_MAX_SIZE=512M \
    # Creality Print installation path
    CREALITY_INSTALL_DIR=/opt/crealityprint

RUN \
  echo "**** install Intel iGPU packages ****" && \
  apt-get update && \
  DEBIAN_FRONTEND=noninteractive \
  apt-get install --no-install-recommends -y \
    intel-media-va-driver \
    i965-va-driver \
    vainfo \
    intel-gpu-tools \
    libva2 \
    libva-drm2 \
    libva-x11-2 \
    libvdpau-va-gl1 \
    mesa-va-drivers \
    mesa-vulkan-drivers \
    libgl1-mesa-dri \
    libglx-mesa0 \
    libegl-mesa0 \
    mesa-utils && \
  echo "**** install Mozilla Firefox from official repo ****" && \
  install -d -m 0755 /etc/apt/keyrings && \
  curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg | gpg --dearmor -o /etc/apt/keyrings/packages.mozilla.org.gpg && \
  echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.gpg] https://packages.mozilla.org/apt mozilla main" > /etc/apt/sources.list.d/mozilla.list && \
  echo 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000' > /etc/apt/preferences.d/mozilla && \
  apt-get update && \
  DEBIAN_FRONTEND=noninteractive \
  apt-get install --no-install-recommends -y \
    firefox \
    gstreamer1.0-alsa \
    gstreamer1.0-gl \
    gstreamer1.0-gtk3 \
    gstreamer1.0-libav \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-ugly \
    gstreamer1.0-pulseaudio \
    gstreamer1.0-tools \
    gstreamer1.0-x \
    libgstreamer-plugins-bad1.0 \
    libwebkit2gtk-4.1-0 \
    tigervnc-scraping-server \
    tigervnc-tools \
    jq && \
  localedef -i en_GB -f UTF-8 en_GB.UTF-8 && \
  printf "RiDDiX Creality Slicer version: ${VERSION}\nBuild-date: ${BUILD_DATE}" > /build_version && \
  echo "**** cleanup ****" && \
  apt-get autoclean && \
  rm -rf \
    /config/.cache \
    /config/.launchpadlib \
    /var/lib/apt/lists/* \
    /var/tmp/* \
    /tmp/*

# add local files
COPY /root /

# The stream port 8082 listens on all interfaces and skips the nginx login,
# which exposes the desktop with network_mode: host. nginx only needs it on localhost.
RUN \
  sed -i '/ws_async.serve(/,/self.port/s/"0.0.0.0"/"127.0.0.1"/' \
    /lsiopy/lib/python3*/site-packages/selkies/selkies.py

RUN --mount=type=secret,id=github_token,env=GITHUB_TOKEN \
  echo "**** install Creality Print from AppImage ****" && \
  creality-autoupdate && \
  cp /opt/crealityprint/CrealityPrint.png /usr/share/selkies/www/icon.png && \
  rm -rf /tmp/*

# ports and volumes
EXPOSE 3001 5900
VOLUME /config
