# AMP Container Images

This repository contains application container (Docker/Podman) images for use with AMP by CubeCoders. These images are updated at least weekly.

These images are not designed to be run directly. Instead, they should be run via the AMP Instance Manager.

Currently maintained image tags:

| Tag                                                                                                  | Description                                                                                                                                                                                             |
| ---------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [debian](https://github.com/CubeCoders/dockerfiles/tree/master/base/Dockerfile), latest              | The primary AMP base image, used for most AMP instances that are run in Docker/Podman. Currently based on Debian 13. Usually updated to the current stable Debian release after the first point release |
| [debian-12](https://github.com/CubeCoders/dockerfiles/tree/master/base/Dockerfile)                   | An alternate AMP base image, based on Debian 12. This is available for applications that need oldstable Debian                                                                                          |
| [ubuntu](https://github.com/CubeCoders/dockerfiles/tree/master/base/Dockerfile)                      | An alternate AMP base image, currently based on Ubuntu 26.04. Usually updated to the current Ubuntu LTS release after the first point release                                                           |
| [ubuntu-24.04](https://github.com/CubeCoders/dockerfiles/tree/master/base/Dockerfile)                | An alternate AMP base image, based on Ubuntu 24.04. This is available for applications that need the previous LTS Ubuntu release                                                                                        |
| [java-lts](https://github.com/CubeCoders/dockerfiles/tree/master/java/Dockerfile), java              | An image based on the `debian` image, incorporating Adoptium Eclipse Temurin Java 8, 11, 17, 21 (default) and 25 LTS builds from https://adoptium.net                                                   |
| [java-25](https://github.com/CubeCoders/dockerfiles/tree/master/java/Dockerfile)                     | An image based on the `debian` image, incorporating Adoptium Eclipse Temurin Java 25 LTS build from https://adoptium.net                                                                                |
| [python-3](https://github.com/CubeCoders/dockerfiles/tree/master/python/Dockerfile.all), python3     | An image based on the `debian` image, incorporating official builds for Python 3.11, 3.12, 3.13 (default), 3.14 and 3.15                                                                          |
| [python-3.11](https://github.com/CubeCoders/dockerfiles/tree/master/python/Dockerfile)               | An image based on the `debian` image, incorporating the official build for Python 3.11                                                                                                                  |
| [python-3.12](https://github.com/CubeCoders/dockerfiles/tree/master/python/Dockerfile)               | An image based on the `debian` image, incorporating the official build for Python 3.12                                                                                                                  |
| [python-3.13](https://github.com/CubeCoders/dockerfiles/tree/master/python/Dockerfile)               | An image based on the `debian` image, incorporating the official build for Python 3.13                                                                                                                  |
| [python-3.14](https://github.com/CubeCoders/dockerfiles/tree/master/python/Dockerfile)               | An image based on the `debian` image, incorporating the official build for Python 3.14                                                                                                                  |
| [python-3.15](https://github.com/CubeCoders/dockerfiles/tree/master/python/Dockerfile)               | An image based on the `debian` image, incorporating the official build for Python 3.15                                                                                                                  |
| [mono-latest](https://github.com/CubeCoders/dockerfiles/tree/master/mono/Dockerfile), mono           | An image based on the `debian` image, incorporating Mono from the Debian archive                                                                                                                        |
| [wine-stable](https://github.com/CubeCoders/dockerfiles/tree/master/wine/Dockerfile), wine           | An image based on the `debian` image, incorporating the latest Wine stable build from https://winehq.org, rebuilt with NTSYNC support                                                                   |
| [wine-devel](https://github.com/CubeCoders/dockerfiles/tree/master/wine/Dockerfile)                  | An image based on the `debian` image, incorporating the latest Wine devel build from https://winehq.org, rebuilt with NTSYNC support                                                                    |
| [wine-staging](https://github.com/CubeCoders/dockerfiles/tree/master/wine/Dockerfile)                | An image based on the `debian` image, incorporating the latest Wine staging build from https://winehq.org, rebuilt with NTSYNC support                                                                  |
| [wine-11-stable](https://github.com/CubeCoders/dockerfiles/tree/master/wine/Dockerfile)              | An image based on the `debian` image, incorporating the latest Wine 11 stable build from https://winehq.org, rebuilt with NTSYNC support                                                                |
| [wine-10-stable](https://github.com/CubeCoders/dockerfiles/tree/master/wine/Dockerfile)              | Retired: now an alias of `wine-stable`, kept so templates that still name it keep working                                                                                                               |
| [postgresql](https://github.com/CubeCoders/dockerfiles/tree/master/apps/postgresql/Dockerfile)       | An image based on the `debian` image, incorporating specific dependencies required to build PostgreSQL from source                                                                                      |
| [redis](https://github.com/CubeCoders/dockerfiles/tree/master/apps/redis/Dockerfile)                 | An image based on the `ubuntu` image, incorporating specific dependencies required to build Redis from source                                                                                           |

All images are built for `linux/amd64` and `linux/arm64`. The `linux/arm64` builds include [box86](https://github.com/Pi-Apps-Coders/box86-debs) and [box64](https://github.com/Pi-Apps-Coders/box64-debs).

## Building locally

`images.json` is the tag list. Name canonical tags to build only those; with none, every image is built. Run from the repository root:

```bash
bash amp3/build-images.sh --file images.json [--runtime podman] [tag ...]
```
