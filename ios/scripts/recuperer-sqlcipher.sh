#!/bin/sh
# Recupere SQLCipher (Zetetic, version officielle du depot sqlcipher/SQLCipher.swift) et ne garde que
# les tranches iOS (appareil et simulateur) dans ios/Frameworks. Le binaire n'est PAS dans git.
#
#   ./ios/scripts/recuperer-sqlcipher.sh
#
# La somme SHA-256 est celle declaree dans le Package.swift de la version 5.0.0-rc.1 : le script
# s'arrete si le fichier telecharge ne correspond pas.
set -eu

VERSION="5.0.0-rc.1"
SOMME="14bcfef4c2a715ffd3d7f11fc3d2ecdaadf24edbc8e1ee1413f334e405e8f047"
URL="https://github.com/sqlcipher/SQLCipher.swift/releases/download/${VERSION}/SQLCipher.xcframework.zip"

RACINE="$(cd "$(dirname "$0")/.." && pwd)"
CIBLE="$RACINE/Frameworks"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if [ -d "$CIBLE/iphoneos/SQLCipher.framework" ] && [ -d "$CIBLE/iphonesimulator/SQLCipher.framework" ]; then
  echo "SQLCipher deja present dans $CIBLE"; exit 0
fi

echo "Telechargement de $URL"
curl -fL --progress-bar -o "$TMP/SQLCipher.xcframework.zip" "$URL"
ATTENDUE="$SOMME"; OBTENUE="$(shasum -a 256 "$TMP/SQLCipher.xcframework.zip" | cut -d' ' -f1)"
if [ "$ATTENDUE" != "$OBTENUE" ]; then
  echo "ERREUR : somme SHA-256 differente (attendue $ATTENDUE, obtenue $OBTENUE). Fichier refuse." >&2
  exit 1
fi
unzip -q "$TMP/SQLCipher.xcframework.zip" -d "$TMP"
mkdir -p "$CIBLE/iphoneos" "$CIBLE/iphonesimulator"
cp -R "$TMP/SQLCipher.xcframework/ios-arm64/SQLCipher.framework" "$CIBLE/iphoneos/"
cp -R "$TMP/SQLCipher.xcframework/ios-arm64_x86_64-simulator/SQLCipher.framework" "$CIBLE/iphonesimulator/"
echo "SQLCipher $VERSION installe dans $CIBLE"
