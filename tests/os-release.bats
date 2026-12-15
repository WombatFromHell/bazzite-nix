#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# tests/os-release.bats — the variant-bearing fields must carry OUR variant, and
# PRETTY_NAME must contain the deployed version, because ostree appends that
# version to the boot entry title only when PRETTY_NAME lacks it.
# Run with: bats tests/os-release.bats

setup() {
  fixture="$BATS_TEST_TMPDIR/os-release"
  cat >"$fixture" <<'EOF'
NAME="Bazzite"
VERSION="testing-45.20261211 (Kinoite)"
RELEASE_TYPE=stable
ID=bazzite
VERSION_ID=45
VERSION_CODENAME="Kinoite"
PRETTY_NAME="Bazzite (Kinoite)"
VARIANT="Kinoite"
VARIANT_ID=bazzite
OSTREE_VERSION='testing-45.20261211'
EOF
}

field() { grep "^$1=" "$fixture"; }

rewrite() {
  export VARIANT="$1" CANONICAL_TAG="$2" OS_RELEASE="$fixture"
  source "$BATS_TEST_DIRNAME/../build_files/os-release.sh"
}

@test "each variant writes its own version into VERSION, PRETTY_NAME and OSTREE_VERSION" {
  rewrite stable "stable-45.20261207"
  [ "$(field VERSION)" = 'VERSION="stable-45.20261207 (Kinoite)"' ]
  [ "$(field PRETTY_NAME)" = 'PRETTY_NAME="Bazzite-Nix stable-45.20261207 (Kinoite)"' ]
  [ "$(field OSTREE_VERSION)" = "OSTREE_VERSION='stable-45.20261207'" ]
}

@test "PRETTY_NAME already carries the version, so ostree appends nothing" {
  rewrite testing "testing-45.20261211"
  version="$(field OSTREE_VERSION | sed "s/^OSTREE_VERSION='//; s/'$//")"
  [[ "$(field PRETTY_NAME)" == *"$version"* ]]
}

@test "a collision bump keeps one branch prefix" {
  rewrite testing "testing-45.20261211.1"
  [ "$(field VERSION)" = 'VERSION="testing-45.20261211.1 (Kinoite)"' ]
}

@test "no CANONICAL_TAG falls back to the base image version" {
  rewrite testing ""
  [ "$(field VERSION)" = 'VERSION="testing-45.20261211 (Kinoite)"' ]
}

@test "a bare spec keeps the base image's version" {
  rewrite stable "stable"
  [ "$(field VERSION)" = 'VERSION="testing-45.20261211 (Kinoite)"' ]
  [ "$(field OSTREE_VERSION)" = "OSTREE_VERSION='testing-45.20261211'" ]
}
@test "untouched fields survive" {
  rewrite stable "stable-45.20261207"
  [ "$(field VERSION_ID)" = "VERSION_ID=45" ]
  [ "$(field VERSION_CODENAME)" = 'VERSION_CODENAME="Kinoite"' ]
  [ "$(field VARIANT)" = 'VARIANT="Kinoite"' ]
  [ "$(field VARIANT_ID)" = "VARIANT_ID=bazzite" ]
}

@test "a base image with no device variant gets no suffix" {
  fixture="$BATS_TEST_TMPDIR/os-release-bare"
  grep -v '^VARIANT=' "$BATS_TEST_TMPDIR/os-release" >"$fixture"
  rewrite deck "deck-45.20261207"
  [ "$(field VERSION)" = 'VERSION="deck-45.20261207"' ]
  [ "$(field PRETTY_NAME)" = 'PRETTY_NAME="Bazzite-Nix deck-45.20261207"' ]
}

@test "a base image with no version leaves os-release alone" {
  fixture="$BATS_TEST_TMPDIR/os-release-versionless"
  grep -v '^OSTREE_VERSION=' "$BATS_TEST_TMPDIR/os-release" >"$fixture"
  before="$(cat "$fixture")"
  rewrite testing ""
  [ "$(cat "$fixture")" = "$before" ]
}
