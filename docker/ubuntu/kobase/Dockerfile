# BOOTSTRAP {{{

RUN <<'EOF'
set -x
if [[ "${TARGETPLATFORM}" = 'linux/amd64' ]]; then
    dpkg --add-architecture i386
fi
EOF

RUN apt-get update
RUN apt-get upgrade -y

# Bare minimum.
RUN apt-get install --no-install-recommends -y \
    bash-completion \
    build-essential \
    bzip2 \
    ca-certificates \
    cmake \
    g++ \
    gcc \
    gettext \
    git \
    less \
    neovim \
    sudo \
    unzip \
    wget \
    xz-utils \
    zstd \
    ;

# Setup root user.
COPY ubuntu/kobase/bashrc /root/.bashrc

# Add dedicated user.
# NOTE: use the same UID as the one used by Github Actions to avoid permissions issues.
RUN useradd -m ${USER} -s /bin/bash -u 1001
RUN usermod -aG sudo ${USER}
RUN echo "${USER} ALL=(ALL:ALL) NOPASSWD:ALL" | EDITOR='tee -a' visudo
WORKDIR ${WORKDIR}
COPY --chown=${USER} ubuntu/kobase/bashrc .bashrc

# MAKE. {{{

ARG MAKE_VER="4.4.1"
RUN wget -nv -O - http://archive.ubuntu.com/ubuntu/pool/main/m/make-dfsg/make-dfsg_${MAKE_VER}.orig.tar.xz | tar xJ
WORKDIR make-${MAKE_VER}
RUN patch -p1 <<'EOF'
--- a/Makefile.in
+++ b/Makefile.in
@@ -530,9 +530,9 @@ top_builddir = @top_builddir@
 top_srcdir = @top_srcdir@
 AUTOMAKE_OPTIONS = dist-lzip silent-rules std-options subdir-objects nostdinc
 ACLOCAL_AMFLAGS = -I m4
-SUBDIRS = lib po doc
+SUBDIRS = lib po
 include_HEADERS = src/gnumake.h
-man_MANS = doc/make.1
+man_MANS =
 make_SRCS = src/ar.c src/arscan.c src/commands.c src/commands.h \
 		src/debug.h src/default.c src/dep.h src/dir.c src/expand.c \
 		src/file.c src/filedef.h src/function.c src/getopt.c \
--- a/configure
+++ b/configure
@@ -15212,7 +15212,7 @@ fi
 
 
 # Specify what files are to be created.
-ac_config_files="$ac_config_files build.cfg tests/config-flags.pm Makefile lib/Makefile doc/Makefile po/Makefile.in"
+ac_config_files="$ac_config_files build.cfg tests/config-flags.pm Makefile lib/Makefile po/Makefile.in"
 
 # We don't need this: the standard automake output suffices for POSIX systems.
 #mk/Posix.mk
EOF

RUN ./configure --disable-nls --without-guile
RUN make -j"$(nproc)"
RUN install -m755 --strip make /usr/local/bin/
RUN apt-get purge -y --auto-remove make
WORKDIR ..
RUN rm -rf make-*
RUN make --version

# }}}

# NINJA. {{{

ARG NINJA_VER="1.13.2"
RUN wget -nv -O - https://github.com/ninja-build/ninja/archive/refs/tags/v${NINJA_VER}.tar.gz | tar xz
WORKDIR ninja-${NINJA_VER}
# Tweak annoying "jobserver mode detected" status message.
RUN patch -p1 <<'EOF'
--- a/src/ninja.cc
+++ b/src/ninja.cc
@@ -1576,7 +1576,7 @@
     return result;
   }
 
-  if (config_.verbosity > BuildConfig::NO_STATUS_UPDATE) {
+  if (config_.verbosity > BuildConfig::VERBOSE) {
     status->Info("Jobserver mode detected: %s", makeflags);
   }
 
EOF

RUN cmake -Bbuild -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Release
RUN make -C build -j"$(nproc)"
RUN install -m755 --strip build/ninja /usr/local/bin/
WORKDIR ..
RUN rm -rf ninja-*
RUN ninja --version

# }}}

# LUAJIT. {{{

ARG LUAJIT_VER="c6ffc141a8762b41703f9287d63d93622a13dd8f" # 2.1.1788856981
RUN git clone --branch v2.1 --depth 1 https://github.com/LuaJIT/LuaJIT.git luajit
WORKDIR luajit
RUN git fetch --depth 1 origin +${LUAJIT_VER}:refs/remotes/origin/${LUAJIT_VER}
RUN git checkout ${LUAJIT_VER}
RUN make -j"$(nproc)" amalg
RUN make install
RUN luajit -v
WORKDIR ..
RUN rm -rf luajit
RUN rm /usr/local/lib/libluajit-5.1.a
RUN luajit -v

# }}}

# LUAROCKS. {{{

# Install luarocks.
ARG LUAROCKS_VER="3.12.2"
RUN wget -nv https://luarocks.github.io/luarocks/releases/luarocks-${LUAROCKS_VER}.tar.gz
RUN tar xvf luarocks-${LUAROCKS_VER}.tar.gz
WORKDIR luarocks-${LUAROCKS_VER}
RUN ./configure
RUN make
RUN make install
WORKDIR ..
RUN rm -rf luarocks-${LUAROCKS_VER}*
# Configure.
RUN tee -a /usr/local/etc/luarocks/config-5.1.lua <<'EOF'
wrap_bin_scripts = false
EOF

# }}}

# LUA PACKAGES. {{{

# lfs
ARG LUAFILESYSTEM_VER="1.8.0-1"
RUN luarocks install luafilesystem ${LUAFILESYSTEM_VER}

# luacheck
ARG LUACHECK_VER="1.2.0-1"
RUN luarocks install luacheck ${LUACHECK_VER}
RUN sed -i 's/ lua$/ luajit/' "$(which luacheck)"

# lanes (for parallel luacheck)
ARG LANES_VER="3.17.1"
RUN wget -nv https://github.com/LuaLanes/lanes/archive/refs/tags/v${LANES_VER}.tar.gz
RUN tar -xf v${LANES_VER}.tar.gz
RUN rm v${LANES_VER}.tar.gz
WORKDIR lanes-${LANES_VER}
# Remove `pthread_create` root specific setting (unsupported in docker).
RUN patch -p1 <<'EOF'
diff --git a/src/threading.c b/src/threading.c
index 2464d03..44357cb 100644
--- a/src/threading.c
+++ b/src/threading.c
@@ -810,7 +810,7 @@ void THREAD_CREATE( THREAD_T* ref, THREAD_RETURN_T (*func)( void*), void* data,
     PT_CALL( pthread_attr_setstacksize( &a, _THREAD_STACK_SIZE));
 #endif

-    if (change_priority)
+    if (0)
     {
         struct sched_param sp;
         // "The specified scheduling parameters are only used if the scheduling
EOF

RUN luarocks make lanes-${LANES_VER}-0.rockspec
# Ensure lanes module is detected by luacheck.
RUN luacheck --version | grep "^LuaLanes: ${LANES_VER}"
WORKDIR ..
RUN rm -rf lanes-${LANES_VER}

# ldoc
ARG LDOC_VER="1.5.0-1"
RUN luarocks install ldoc ${LDOC_VER}

# luacov
ARG LUACOV_VER="0.16.0-1"
RUN luarocks install luacov ${LUACOV_VER}

# luacov-coveralls
ARG LUACOV_COVERALLS_VER="0.2.3-1"
RUN luarocks install luacov-coveralls ${LUACOV_COVERALLS_VER}

# }}}

# OTHER. {{{

# GLib meson build needs distutils.
ARG GLIB_DEPS="python3-distutils"
ARG MISC_TOOLS="\
    autoconf2.64 \
    automake \
    chrpath \
    cmake \
    curl \
    diffstat \
    dpkg-dev \
    fakeroot \
    hardlink \
    jq \
    libtool \
    nasm \
    openssh-client \
    p7zip-full \
    patch \
    pigz \
    pkgconf \
    python3 \
    python3-pip \
    zip \
    "
RUN apt-get install --no-install-recommends -y \
    $GLIB_DEPS \
    $MISC_TOOLS \
    ;
RUN <<'EOF'
set -x
if [[ "${TARGETPLATFORM}" = 'linux/amd64' ]]; then
    # NOTE: we don't install `gcc-multilib`, as it conflicts with cross-toolchains.
    # (Cf. https://bugs.launchpad.net/ubuntu/+source/gcc-defaults/+bug/1300211)
    apt-get install --no-install-recommends -y gcc-11-multilib g++-11-multilib
    # Fix `gcc -m32` inclusion of <asm/errno.h> et al: `/usr/include/asm` is
    # normally provided by `gcc-multilib`, and link to `x86_64-linux-gnu/asm`,
    # but because `/usr/include` is part of the default include directories of
    # cross-toolchains too we need another location only used by the native
    # toolchain: `/usr/local/include` to the rescue!
    ln -sf /usr/include/x86_64-linux-gnu/asm /usr/local/include/asm
fi
EOF

# ccache
ARG CCACHE_VER="4.14.2"
RUN <<'EOF'
set -x
case "${TARGETPLATFORM}" in
    linux/amd64) platform=linux-x86_64 ;;
    linux/arm/v7) platform= ;;
    linux/arm64) platform=linux-aarch64 ;;
    *) exit 1 ;;
esac
if [[ -z "${platform}" ]]; then
    apt-get install --no-install-recommends -y ccache
else
    wget -nv -O - "https://github.com/ccache/ccache/releases/download/v${CCACHE_VER}/ccache-${CCACHE_VER}-${platform}-glibc.tar.xz" | tar -C /usr/local/bin --strip-components=1 -xJ "ccache-${CCACHE_VER}-${platform}-glibc/ccache"
    chmod 755 /usr/local/bin/ccache
fi
ccache --version
EOF

# cmake-lint
ARG CMAKE_LINT_VER="1.4.3"
RUN pip install --no-cache-dir cmakelint==${CMAKE_LINT_VER}

# meson
ARG MESON_VER="1.4.1"
RUN pip install --no-cache-dir meson==${MESON_VER}

# ninjatracing
ARG NINJATRACING_VER="fc2924576c9338ff0721f539e6dfa2f3983ae2db"
RUN wget -nv -O ninjatracing.zip https://github.com/nico/ninjatracing/archive/${NINJATRACING_VER}.zip
RUN unzip -j ninjatracing.zip '*/ninjatracing'
RUN install -m755 ninjatracing /usr/local/bin/
RUN rm ninjatracing*

# SDL {{{

# Install runtime & build requirements.
ARG SDL_DEPS="\
    libdbus-1-3 \
    libdecor-0-0 \
    libdrm2 \
    libegl1 \
    libgbm1 \
    libgles2 \
    libopengl0 \
    libudev1 \
    liburing2 \
    libvulkan1 \
    libwayland-client0 \
    libwayland-cursor0 \
    libwayland-egl1 \
    libx11-6 \
    libxcursor1 \
    libxext6 \
    libxfixes3 \
    libxi6 \
    libxkbcommon0 \
    libxrandr2 \
    libxss1 \
    "
ARG SDL_BUILD_DEPS="\
    libdbus-1-dev \
    libdecor-0-dev \
    libdrm-dev \
    libegl1-mesa-dev \
    libgbm-dev \
    libgl1-mesa-dev \
    libgles2-mesa-dev \
    libibus-1.0-dev \
    libudev-dev \
    liburing-dev \
    libwayland-dev \
    libx11-dev \
    libxcursor-dev \
    libxext-dev \
    libxfixes-dev \
    libxi-dev \
    libxkbcommon-dev \
    libxrandr-dev \
    libxss-dev \
    libxtst-dev \
    "
RUN apt-get install --no-install-recommends -y $SDL_DEPS $SDL_BUILD_DEPS

# Fetch and extract.
ARG SDL_VER="3.4.20"
RUN wget -nv -O - https://github.com/libsdl-org/SDL/releases/download/release-${SDL_VER}/SDL3-${SDL_VER}.tar.gz | tar xz
WORKDIR SDL3-${SDL_VER}

# Build & install.
ARG SDL_CMAKE_ARGS="\
    -Bbuild -GNinja -DCMAKE_BUILD_TYPE=Release \
    -DSDL_ANDROID_JAR=OFF \
    -DSDL_AUDIO=OFF \
    -DSDL_CAMERA=OFF \
    -DSDL_DIALOG=OFF \
    -DSDL_EXAMPLES=OFF \
    -DSDL_GPU=OFF \
    -DSDL_HAPTIC=OFF \
    -DSDL_INSTALL_CPACK=OFF \
    -DSDL_INSTALL_DOCS=OFF \
    -DSDL_KMSDRM=OFF \
    -DSDL_LIBTHAI=OFF \
    -DSDL_ROCKCHIP=OFF \
    -DSDL_RPATH=OFF \
    -DSDL_SENSOR=OFF \
    -DSDL_SHARED=ON \
    -DSDL_STATIC=OFF \
    -DSDL_TEST_LIBRARY=OFF \
    -DSDL_TRAY=OFF \
    "
RUN cmake $SDL_CMAKE_ARGS
RUN ninja -C build -j"$(nproc)"
# We only need the library.
RUN strip build/libSDL3.so*
RUN mv build/libSDL3.so* "/usr/lib/$(gcc -dumpmachine)/"

# Build (x86 32bits).
ARG SDL_X32_DEPS="\
    libdbus-1-3:i386 \
    libdrm2:i386 \
    libegl1:i386 \
    libgbm1:i386 \
    libgles2:i386 \
    libopengl0:i386 \
    libudev1:i386 \
    libvulkan1:i386 \
    libwayland-client0:i386 \
    libwayland-cursor0:i386 \
    libwayland-egl1:i386 \
    libx11-6:i386 \
    libxcursor1:i386 \
    libxext6:i386 \
    libxfixes3:i386 \
    libxi6:i386 \
    libxkbcommon0:i386 \
    libxrandr2:i386 \
    libxss1:i386 \
    "
ARG SDL_X32_BUILD_DEPS="\
    libdbus-1-dev:i386 \
    libdrm-dev:i386 \
    libegl1-mesa-dev:i386 \
    libgbm-dev:i386 \
    libgl1-mesa-dev:i386 \
    libgles2-mesa-dev:i386 \
    libudev-dev:i386 \
    libwayland-dev:i386 \
    libx11-dev:i386 \
    libxcursor-dev:i386 \
    libxext-dev:i386 \
    libxfixes-dev:i386 \
    libxi-dev:i386 \
    libxkbcommon-dev:i386 \
    libxrandr-dev:i386 \
    libxss-dev:i386 \
    libxtst-dev:i386 \
    "
RUN <<'EOF'
set -x
if [[ "${TARGETPLATFORM}" = 'linux/amd64' ]]; then
    rm -rf build
    apt-get install --no-install-recommends -y $SDL_X32_DEPS $SDL_X32_BUILD_DEPS
    cmake $SDL_CMAKE_ARGS -DCMAKE_C_FLAGS=-m32 -DCMAKE_CROSSCOMPILING=FALSE -DCMAKE_SYSTEM_PROCESSOR=i386
    ninja -C build -j"$(nproc)"
    strip build/libSDL3.so*
    mv build/libSDL3.so* /usr/lib/i386-linux-gnu/
fi
EOF

# Cleanup.
WORKDIR ..
RUN rm -rf SDL3*
RUN apt-get purge -y --auto-remove $SDL_BUILD_DEPS
RUN <<'EOF'
set -x
if [[ "${TARGETPLATFORM}" = 'linux/amd64' ]]; then
    apt-get purge -y --auto-remove $SDL_X32_BUILD_DEPS
fi
EOF

# }}}

# shellcheck
ARG SHELLCHECK_VERSION="0.11.0"
RUN <<'EOF'
set -x
case "${TARGETPLATFORM}" in
    linux/amd64) platform=linux.x86_64 ;;
    linux/arm/v7) platform=linux.armv6hf ;;
    linux/arm64) platform=linux.aarch64 ;;
    *) exit 1 ;;
esac
wget -nv -O - "https://github.com/koalaman/shellcheck/releases/download/v${SHELLCHECK_VERSION}/shellcheck-v${SHELLCHECK_VERSION}.${platform}.tar.xz" | tar -C /usr/local/bin --strip-components=1 -xJ "shellcheck-v${SHELLCHECK_VERSION}/shellcheck"
chmod 755 /usr/local/bin/shellcheck
shellcheck --version
EOF

# shfmt
ARG SHFMT_VER="3.14.1"
RUN <<'EOF'
set -x
case "${TARGETPLATFORM}" in
    linux/amd64) platform=linux_amd64 ;;
    linux/arm/v7) platform=linux_arm ;;
    linux/arm64) platform=linux_arm64 ;;
    *) exit 1 ;;
esac
wget -nv -O /usr/local/bin/shfmt https://github.com/mvdan/sh/releases/download/v${SHFMT_VER}/shfmt_v${SHFMT_VER}_${platform}
chmod 755 /usr/local/bin/shfmt
shfmt --version
EOF

# }}}

# ffi-cdecl
ARG FFI_CDECL_REV="42b562188aee7ae536b481aa34f49731cb1be351"
RUN wget -nv -O - https://github.com/koreader/koreader-base/archive/${FFI_CDECL_REV}.tar.gz | tar xz
WORKDIR koreader-base-${FFI_CDECL_REV}
RUN mkdir -p thirdparty/kpvcrlib/crengine/cr3gui/data/dict
RUN make -j"$(nproc)" OUTPUT_DIR=../../build -C ffi-cdecl/appimage appdir
RUN mv build/AppDir /opt/ffi-cdecl
RUN chmod og=rX -R /opt/ffi-cdecl
RUN ln -s /opt/ffi-cdecl/AppRun /usr/local/bin/ffi-cdecl
WORKDIR ..
RUN rm -rf koreader-base-*
RUN ffi-cdecl -v

# }}}

# Cleanup.
RUN apt-get purge -y --auto-remove python3-pip
RUN rm -rf \
    ~${USER}/.cache \
    ~root/.cache \
    /usr/bin/{cpack,ctest} \
    /usr/local/lib/luarocks/rocks-5.1/*/*/docs \
    /usr/share/cmake-*/Help \
    /usr/share/doc \
    /usr/share/nvim/runtime/doc \
    /var/cache/debconf/*-old \
    /var/cache/luarocks \
    ;

# vim: sw=4
