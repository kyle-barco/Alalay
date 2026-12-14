#!/bin/bash
#
# Fetches ML Kit's Latin OCR model bundle (LatinOCRResources.bundle) into
# ios/MLKit/. google_mlkit_text_recognition is built with Swift Package
# Manager, which cannot copy the model files out of the binary framework, so
# the app must ship the bundle itself (Basahin OCR fails without it).
#
# Runs from the Runner "Copy ML Kit resources" build phase when the bundle is
# missing, and in CI. Safe to run again: it does nothing when the bundle is
# already there. The download is checked against a pinned SHA-256.
#
# Bump VERSION and SHA256 together with google_mlkit_text_recognition (see its
# README: "ML Kit Resource Bundle").

set -euo pipefail

VERSION="9.0.3"
SHA256="c790283599f67708c06fd93de61d96823ce2ad984ad00bfda5922afda0861758"
BUNDLE="LatinOCRResources.bundle"
URL="https://github.com/d-date/google-mlkit-swiftpm/releases/download/${VERSION}/${BUNDLE}.zip"
DEST_DIR="$(cd "$(dirname "$0")/.." && pwd)/MLKit"

if [ -d "${DEST_DIR}/${BUNDLE}" ]; then
  exit 0
fi

echo "Fetching ML Kit ${BUNDLE} ${VERSION} ..."
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
curl -fsSL -o "${TMP}/bundle.zip" "${URL}"
ACTUAL="$(shasum -a 256 "${TMP}/bundle.zip" | awk '{print $1}')"
if [ "${ACTUAL}" != "${SHA256}" ]; then
  echo "error: ${BUNDLE}.zip checksum mismatch (got ${ACTUAL})" >&2
  exit 1
fi
mkdir -p "${DEST_DIR}"
unzip -q -o "${TMP}/bundle.zip" -d "${DEST_DIR}"
echo "ML Kit bundle ready in ${DEST_DIR}/${BUNDLE}"
