#!/usr/bin/env bash
# Make our own identity, not the base image's, the one that reads back: libostree
# builds each boot entry's title from PRETTY_NAME and appends the deployed version
# only when PRETTY_NAME does not already contain it. VERSION and OSTREE_VERSION are
# image content nothing rewrites, so they kept upstream's variant verbatim.
# OS_RELEASE is the test seam; a real image always uses /usr/lib/os-release.
OS_RELEASE="${OS_RELEASE:-/usr/lib/os-release}"

# Our variant comes from the VARIANT build-arg. CANONICAL_TAG carries the branch
# prefix, sometimes doubled depending on the build environment, so strip it once.
VARIANT="${VARIANT:-stable}"
OSTREE_VERSION="${CANONICAL_TAG:-}"
OSTREE_VERSION="${OSTREE_VERSION#"${VARIANT}"-}"
# A bare spec (`image:stable`) carries no version of ours, so keep the base image's.
if [ -z "$OSTREE_VERSION" ] || [ "$OSTREE_VERSION" = "$VARIANT" ]; then
  IMAGE_VERSION="$(sed -n "s/^OSTREE_VERSION='\([^']*\)'.*/\1/p" "$OS_RELEASE")"
else
  IMAGE_VERSION="${VARIANT}-${OSTREE_VERSION}"
fi

if [ -z "$IMAGE_VERSION" ]; then
  echo "No version to write: neither CANONICAL_TAG nor $OS_RELEASE gave one" >&2
  return 0
fi

# The base image's device variant ("Kinoite"), kept so deck/nvidia entries stay
# distinguishable from plain bazzite ones.
BASE_VARIANT="$(grep -oP '(?<=VARIANT=")[^"]+' "$OS_RELEASE" || true)"
DEVICE_SUFFIX="${BASE_VARIANT:+ (${BASE_VARIANT})}"

sed -i \
  -e "s|^VERSION=.*|VERSION=\"${IMAGE_VERSION}${DEVICE_SUFFIX}\"|" \
  -e "s|^PRETTY_NAME=.*|PRETTY_NAME=\"Bazzite-Nix ${IMAGE_VERSION}${DEVICE_SUFFIX}\"|" \
  -e "s|^OSTREE_VERSION=.*|OSTREE_VERSION='${IMAGE_VERSION}'|" \
  "$OS_RELEASE"
