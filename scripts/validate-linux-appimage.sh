#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "usage: $0 <arch> <root_dir> <build_dir>" >&2
  exit 1
fi

ARCH_INPUT="$1"
ROOT_DIR="$2"
BUILD_DIR="$3"
APPIMAGE="${ROOT_DIR}/dist/cryptexqt_linux_${ARCH_INPUT}.AppImage"

if [[ ! -x "${BUILD_DIR}/cryptexd_linux" ]]; then
  echo "missing daemon binary: ${BUILD_DIR}/cryptexd_linux" >&2
  exit 1
fi

if [[ ! -x "${BUILD_DIR}/cryptexqt_linux" ]]; then
  echo "missing Qt binary: ${BUILD_DIR}/cryptexqt_linux" >&2
  exit 1
fi

if [[ ! -x "${BUILD_DIR}/cryptex_powminer_linux" ]]; then
  echo "missing PoW miner binary: ${BUILD_DIR}/cryptex_powminer_linux" >&2
  exit 1
fi

if [[ ! -x "${APPIMAGE}" ]]; then
  echo "missing AppImage: ${APPIMAGE}" >&2
  exit 1
fi

help_log="$(mktemp)"
trap 'rm -f "${help_log}"; rm -rf "${tmpdir:-}"' EXIT

if ! "${BUILD_DIR}/cryptexd_linux" --help >"${help_log}" 2>&1; then
  if ! grep -q "cryptex-client commands:" "${help_log}"; then
    cat "${help_log}" >&2
    exit 1
  fi
fi

tmpdir="$(mktemp -d)"
normalized_appimage="${tmpdir}/validate.AppImage"
squashfs_image="${tmpdir}/payload.squashfs"

(
  cd "${tmpdir}"
  cp "${APPIMAGE}" "${normalized_appimage}"
  chmod +x "${normalized_appimage}"

  # AppImage type-2 stores its magic bytes in the ELF ident padding, which
  # some emulated loaders reject with "ELF file ABI version invalid" or
  # "Exec format error". A temporary normalized copy keeps release validation
  # deterministic without changing the shipped artifact.
  printf '\0\0\0' | dd of="${normalized_appimage}" bs=1 seek=8 conv=notrunc status=none

  # Validate the runtime entrypoint directly on the normalized copy.
  "${normalized_appimage}" --appimage-version >/dev/null
  squashfs_offset="$("${normalized_appimage}" --appimage-offset)"
  if [[ -z "${squashfs_offset}" ]]; then
    echo "failed to locate embedded SquashFS payload" >&2
    exit 1
  fi
  dd if="${APPIMAGE}" of="${squashfs_image}" bs=1 skip="${squashfs_offset}" status=none
  unsquashfs -l "${squashfs_image}" >/dev/null
  unsquashfs -d "${tmpdir}/squashfs-root" "${squashfs_image}" >/dev/null
  test -x "${tmpdir}/squashfs-root/usr/bin/cryptexqt_linux"
  test -x "${tmpdir}/squashfs-root/usr/bin/cryptexd_linux"
  test -x "${tmpdir}/squashfs-root/usr/bin/cryptex_powminer_linux"
)
