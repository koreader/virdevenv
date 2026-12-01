DEFAULT_IMAGE_BASE     = $(REGISTRY)/$(NAMESPACE)/kobase:6.0.0-22.04
DEFAULT_IMAGE_PLATFORM = x86_64
DEFAULT_IMAGE_SHELL    = bash -l
DEFAULT_IMAGE_USER     = ko
DEFAULT_IMAGE_WORKDIR  = /home/$(IMAGE_USER)

UBUNTU_IMAGE = docker.io/library/ubuntu:22.04

define DEFAULT_IMAGE_PRE
USER 0
WORKDIR /root
ARG DEBIAN_FRONTEND=noninteractive
ARG TARGETPLATFORM
SHELL ["/bin/bash", "-eo", "pipefail", "-c"]
endef

define DEFAULT_IMAGE_POST
RUN apt-get clean
RUN rm -vrf \
	/tmp/* \
	/usr/share/doc/ \
	/usr/share/fonts/ \
	/usr/share/info/ \
	/var/cache/* \
	/var/lib/apt/lists/* \
	/var/log/{alternatives,bootstrap,dpkg}.log \
	/var/tmp/* \
	;
RUN dpkg-query -W -f='$${Installed-Size;8}  $${Package}\n' | sort -n
endef

define DEFAULT_IMAGE_ENV
PATH=/opt/x-tools/bin:$${PATH}
endef
