FROM ghcr.io/kivy/buildozer:latest

# 1. Wyłączenie wirtualnego środowiska z obrazu bazowego, aby `pip install --user` 
# w entrypoint.py działało poprawnie bez błędu virtualenv
ENV VIRTUAL_ENV=""
ENV PATH="/home/user/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# 2. Utworzenie użytkownika "user" (zgodnego z ENV USER="user" z obrazu bazowego)
# oraz nadanie mu uprawnień sudo bez hasła (wymagane przez entrypoint.py)
RUN groupadd -f -g 1001 user && \
    useradd -u 1001 -g user -d /home/user -s /bin/bash user && \
    chown -R user:user /home/user && \
    echo "user ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# 3. Instalacja pakietów systemowych
RUN apt-get update && \
    apt-get install -y --no-install-recommends software-properties-common && \
    rm -rf /var/lib/apt/lists/*

ARG CMAKE_VERSION=3.31.12

RUN apt-get update \
    && apt-get purge -y --auto-remove cmake cmake-data || true \
    && pip uninstall -y cmake 2>/dev/null || true \
    && rm -rf /usr/local/bin/cmake /usr/local/bin/ctest /usr/local/bin/cpack /usr/local/bin/ccmake \
              /usr/local/share/cmake-* \
              "${ANDROID_SDK_ROOT:-/root/.buildozer/android/platform/android-sdk}/cmake" \
    && apt-get install -y --no-install-recommends ca-certificates curl tar \
    && ARCH=$(uname -m) \
    && curl -fsSL "https://github.com/Kitware/CMake/releases/download/v${CMAKE_VERSION}/cmake-${CMAKE_VERSION}-linux-${ARCH}.tar.gz" \
        | tar -xz -C /usr/local --strip-components=1 \
    && hash -r \
    && rm -rf /var/lib/apt/lists/*
    
# 4. Wyciszenie ostrzeżeń sudo (setrlimit RLIMIT_CORE)
RUN echo "Set disable_coredump false" >> /etc/sudo.conf

# Wyłączenie buforowania logów Pythona w GitHub Actions
ENV PYTHONUNBUFFERED=1

RUN printf "[global]\nbreak-system-packages = true\n" > /etc/pip.conf

# 5. Kopiowanie skryptu akcji i nadanie praw wykonywania
COPY --chmod=755 entrypoint.py /action/entrypoint.py

# 6. Przełączenie na użytkownika "user" (wymagane przez Buildozer, który ostrzega przed rootem)
USER user

ENTRYPOINT ["/action/entrypoint.py"]
