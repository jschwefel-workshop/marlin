#!/bin/zsh
# Provision (or RE-create) the "Mac Installer Distribution" signing certificate —
# the one that signs a Mac App Store .pkg installer. This is SEPARATE from Developer
# ID Installer (direct-download) and from Apple Distribution (signs the .app).
#
# You only need this when the cert does not already exist in the keychain
# (`security find-identity -v | grep "3rd Party Mac Developer Installer"` is empty).
# Once it exists + is escrowed, scripts/build-appstore.sh signs the .pkg with it and
# you never touch this again.
#
# REQUIRES AN ADMIN App Store Connect API key. The everyday App-Manager key
# (UU57HJ85V8, fastlane-appstore) CANNOT create certificates — the API returns 403.
# Generate a *temporary* Admin key (ASC → Users and Access → Integrations), run this,
# then REVOKE it. (A prior agent left "TEMP-admin-cert-origination" 53JMS944WU active;
# revoke stale Admin keys once done.)
#
# Usage:
#   ADMIN_KEY_ID=XXXXXXXXXX ADMIN_ISSUER_ID=<uuid> \
#   ADMIN_KEY_PATH=~/.appstoreconnect/private_keys/AuthKey_XXXXXXXXXX.p8 \
#   scripts/provision-installer-cert.sh
#
# On success it: creates the cert via the API, imports leaf+key into the login
# keychain, writes a .p12 escrow to iCloud Signing/, and prints the passphrase so you
# can store it in 1Password + the recovery README. It NEVER leaves key material in /tmp.
set -e
: "${ADMIN_KEY_ID:?set ADMIN_KEY_ID (an ADMIN ASC key — App-Manager cannot create certs)}"
: "${ADMIN_ISSUER_ID:?set ADMIN_ISSUER_ID}"
: "${ADMIN_KEY_PATH:?set ADMIN_KEY_PATH (path to the Admin .p8)}"
ADMIN_KEY_PATH="${ADMIN_KEY_PATH/#\~/$HOME}"
[[ -f "$ADMIN_KEY_PATH" ]] || { echo "no .p8 at $ADMIN_KEY_PATH"; exit 1; }

TEAM=P46UWRKPX9
SIGN="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Developer/Apple/Signing"
WORK="$(mktemp -d /tmp/marlin-installer-cert.XXXX)"
trap 'rm -rf "$WORK"' EXIT   # raw key + passphrase never linger

echo "==> generate CSR + private key"
openssl req -new -newkey rsa:2048 -nodes \
  -keyout "$WORK/installer.key" -out "$WORK/installer.csr" \
  -subj "/CN=Mac Installer Distribution/O=JASON M SCHWEFEL/C=US" >/dev/null 2>&1

echo "==> POST certificate (MAC_INSTALLER_DISTRIBUTION) via the ADMIN key"
ADMIN_KEY_ID="$ADMIN_KEY_ID" ADMIN_ISSUER_ID="$ADMIN_ISSUER_ID" \
ADMIN_KEY_PATH="$ADMIN_KEY_PATH" WORK="$WORK" python3 - <<'PY'
import os,time,json,base64,jwt,urllib.request,urllib.error
kid=os.environ['ADMIN_KEY_ID']; iss=os.environ['ADMIN_ISSUER_ID']
kp=os.environ['ADMIN_KEY_PATH']; work=os.environ['WORK']
tok=jwt.encode({"iss":iss,"iat":int(time.time()),"exp":int(time.time())+900,"aud":"appstoreconnect-v1"},
               open(kp).read(),algorithm="ES256",headers={"kid":kid,"typ":"JWT"})
def api(method,url,body=None):
    h={"Authorization":f"Bearer {tok}"}; data=None
    if body is not None: h["Content-Type"]="application/json"; data=json.dumps(body).encode()
    r=urllib.request.Request("https://api.appstoreconnect.apple.com/v1"+url,method=method,data=data,headers=h)
    try: resp=urllib.request.urlopen(r,timeout=60); return resp.status,resp.read()
    except urllib.error.HTTPError as e: return e.code,e.read()
csr=open(work+"/installer.csr").read()
sc,b=api("POST","/certificates",{"data":{"type":"certificates","attributes":{
    "certificateType":"MAC_INSTALLER_DISTRIBUTION","csrContent":csr}}})
d=json.loads(b)
if sc not in (200,201):
    print("  FAILED",sc,json.dumps(d)[:400]); raise SystemExit(1)
a=d["data"]["attributes"]
open(work+"/installer.cer","wb").write(base64.b64decode(a["certificateContent"]))
open(work+"/cert-facts.txt","w").write(
    f'id {d["data"]["id"]}\nserial {a.get("serialNumber")}\nexpires {a.get("expirationDate")}\n')
print("  created",a["certificateType"],"id",d["data"]["id"],"exp",a.get("expirationDate"))
PY

echo "==> build .p12 (leaf+key) and import into login keychain"
openssl x509 -inform DER -in "$WORK/installer.cer" -out "$WORK/installer.pem"
P12PASS="$(openssl rand -base64 27 | tr -d '/+=' | head -c 32)"
openssl pkcs12 -export -legacy \
  -inkey "$WORK/installer.key" -in "$WORK/installer.pem" \
  -name "3rd Party Mac Developer Installer: JASON M SCHWEFEL ($TEAM)" \
  -out "$WORK/MacInstallerDistribution-$TEAM.p12" -passout pass:"$P12PASS"
security import "$WORK/MacInstallerDistribution-$TEAM.p12" \
  -k "$HOME/Library/Keychains/login.keychain-db" -P "$P12PASS" \
  -T /usr/bin/productsign -T /usr/bin/productbuild

echo "==> escrow .p12 to iCloud Signing/"
DATE="$(date +%Y%m%d)"
mkdir -p "$SIGN"
cp "$WORK/MacInstallerDistribution-$TEAM.p12" "$SIGN/MacInstallerDistribution-$TEAM-$DATE.p12"
chmod 600 "$SIGN/MacInstallerDistribution-$TEAM-$DATE.p12"

echo ""
echo "==> DONE. Identity now in keychain:"
security find-identity -v | grep "3rd Party Mac Developer Installer" || true
echo ""
echo "    cert facts: $(cat "$WORK/cert-facts.txt" | tr '\n' ' ')"
echo "    escrow:     $SIGN/MacInstallerDistribution-$TEAM-$DATE.p12"
echo "    PASSPHRASE (store in 1Password + iCloud _key-recovery/ README):"
echo "        $P12PASS"
echo ""
echo "    THEN: revoke the temporary Admin key you used ($ADMIN_KEY_ID)."
