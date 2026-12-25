#!/bin/bash
# Creates (or restores) the self-signed code-signing identity used by scripts/release.sh.
#
# Nothing here is stored in the repository. The identity lives in a dedicated keychain:
#   ~/.ikona/signing/iKona-signing.p12           key + certificate — BACK THIS UP
#   ~/.ikona/signing/p12-password                password of the .p12 — BACK THIS UP
#   ~/.ikona/signing/iKona-signing.keychain-db   keychain that codesign reads
#   ~/.ikona/signing/keychain-password           random password of that keychain
#
# Every release must be signed with the same certificate: the app's designated requirement names it,
# so macOS keeps Accessibility and other permissions across updates. A new certificate makes every
# user grant them again.
#
# Usage:
#   scripts/create-signing-identity.sh   first run: creates the certificate and the keychain.
#                                        if the .p12 and its password are already in the folder
#                                        (restored from a backup), rebuilds the keychain from them.
# Environment: IKONA_SIGNING_DIR overrides ~/.ikona/signing.
set -euo pipefail

readonly IDENTITY_NAME="iKona Self-Signed"
readonly SIGNING_DIR="${IKONA_SIGNING_DIR:-$HOME/.ikona/signing}"
readonly KEYCHAIN="$SIGNING_DIR/iKona-signing.keychain-db"
readonly KEYCHAIN_PASSWORD_FILE="$SIGNING_DIR/keychain-password"
readonly P12="$SIGNING_DIR/iKona-signing.p12"
readonly P12_PASSWORD_FILE="$SIGNING_DIR/p12-password"
# LibreSSL ships with macOS and writes a PKCS#12 file that `security import` reads.
readonly OPENSSL=/usr/bin/openssl

if [[ -e "$KEYCHAIN" ]]; then
    echo "The signing keychain already exists: $KEYCHAIN" >&2
    exit 1
fi

mkdir -p "$SIGNING_DIR"
chmod 700 "$SIGNING_DIR"
umask 077
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT

if [[ -e "$P12" ]]; then
    if [[ ! -e "$P12_PASSWORD_FILE" ]]; then
        echo "Found $P12 but not its password file $P12_PASSWORD_FILE." >&2
        exit 1
    fi
    echo "Restoring \"$IDENTITY_NAME\" from $P12..."
else
    cat > "$work_dir/cert.cnf" <<EOF
[req]
distinguished_name = subject
x509_extensions = code_signing
prompt = no

[subject]
CN = $IDENTITY_NAME

[code_signing]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
subjectKeyIdentifier = hash
EOF
    echo "Creating the key and a 20-year certificate for \"$IDENTITY_NAME\"..."
    "$OPENSSL" req -x509 -newkey rsa:3072 -sha256 -days 7300 -nodes \
        -config "$work_dir/cert.cnf" -keyout "$work_dir/key.pem" -out "$work_dir/cert.pem" 2>/dev/null
    "$OPENSSL" rand -hex 24 > "$P12_PASSWORD_FILE"
    "$OPENSSL" pkcs12 -export -name "$IDENTITY_NAME" \
        -inkey "$work_dir/key.pem" -in "$work_dir/cert.pem" \
        -out "$P12" -passout "file:$P12_PASSWORD_FILE"
fi

"$OPENSSL" rand -hex 24 > "$KEYCHAIN_PASSWORD_FILE"
keychain_password=$(<"$KEYCHAIN_PASSWORD_FILE")
p12_password=$(<"$P12_PASSWORD_FILE")

echo "Importing it into $KEYCHAIN..."
security create-keychain -p "$keychain_password" "$KEYCHAIN"
# No auto-lock, so a long build does not stop at a password prompt.
security set-keychain-settings "$KEYCHAIN"
security unlock-keychain -p "$keychain_password" "$KEYCHAIN"
security import "$P12" -k "$KEYCHAIN" -f pkcs12 -P "$p12_password" -T /usr/bin/codesign >/dev/null
# Lets codesign use the key without a GUI prompt.
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$keychain_password" \
    "$KEYCHAIN" >/dev/null

fingerprint=$(security find-certificate -c "$IDENTITY_NAME" -Z "$KEYCHAIN" | awk '/SHA-1 hash:/ { print $3 }')

cat <<EOF

Ready: "$IDENTITY_NAME" (SHA-1 $fingerprint) in $KEYCHAIN

Back up these two files somewhere safe (a password manager or an encrypted drive) and never commit them:
  $P12
  $P12_PASSWORD_FILE
To restore on another Mac, copy both into $SIGNING_DIR and run this script again.

Next: scripts/release.sh
EOF
