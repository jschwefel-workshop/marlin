#!/bin/zsh
# Marlin — App Store submission driver. Wraps the proven fastlane lanes and the
# `produce` app-record creation, and STOPS only at the genuinely-manual steps (App Privacy publish, and the
# one-time Admin-key installer-cert origination) rather than
# pretending to automate them. Read docs/app-store/SUBMIT-STEPS.md alongside this.
#
# Usage:
#   scripts/submit-appstore.sh check     # preconditions only (safe, no changes)
#   scripts/submit-appstore.sh create    # create the ASC app record (once)
#   scripts/submit-appstore.sh submit    # build + upload + Submit for Review
#   scripts/submit-appstore.sh           # guided: check -> create -> pause -> submit
set -u
cd "$(dirname "$0")/.."

BUNDLE="io.github.jschwefel-workshop.marlin"
APP_NAME="Marlin: Text & Markdown Editor"
SKU="Marlin"
APPLE_ID="jschwefel@icloud.com"
TEAM="P46UWRKPX9"

pause() { print -n "\n>>> $1  (press Return to continue, Ctrl-C to stop) "; read _; }

check() {
  local ok=1
  print "=== preconditions ==="
  # 0a. credentials
  if [ -f fastlane/.env ] && grep -q ASC_KEY_ID fastlane/.env; then
    print "  [ok] fastlane/.env present (ASC_* credentials)"
  else
    print "  [MISSING] fastlane/.env — restore it (Step 0a in SUBMIT-STEPS.md):"
    print "            cp ../medit/fastlane/.env fastlane/.env"
    ok=0
  fi
  # the .p8 key exists
  local kp; kp=$(grep ASC_KEY_PATH fastlane/.env 2>/dev/null | sed 's/.*=//' | tr -d '"')
  kp="${kp/#\~/$HOME}"
  [ -n "$kp" ] && [ -f "$kp" ] && print "  [ok] ASC .p8 key present" || { print "  [MISSING] ASC .p8 at: $kp"; ok=0; }
  # metadata present
  [ -d fastlane/metadata/en-US ] && print "  [ok] metadata/en-US present" || { print "  [MISSING] fastlane/metadata/en-US"; ok=0; }
  # the demo video (attached by hand later, but confirm it exists)
  [ -f docs/app-store/appstore-demo.mov ] && print "  [ok] demo video present (uploaded by \047submit-appstore.sh video\047 — scripted)" || print "  [warn] docs/app-store/appstore-demo.mov not found"
  # signing identities — check the ACTUAL keychain, not a Matchfile.
  security find-identity -v 2>/dev/null | grep -q "Apple Distribution: JASON M SCHWEFEL" \
    && print "  [ok] Apple Distribution identity (signs the .app)" \
    || { print "  [MISSING] Apple Distribution identity — restore from iCloud .p12 escrow (Step 0c)"; ok=0; }
  security find-identity -v 2>/dev/null | grep -q "3rd Party Mac Developer Installer" \
    && print "  [ok] Mac Installer Distribution identity (signs the .pkg)" \
    || { print "  [MISSING] Mac Installer Distribution identity — restore/recreate (Step 0c: scripts/provision-installer-cert.sh)"; ok=0; }
  print ""
  [ "$ok" -eq 1 ] && print "preconditions OK" || { print "FIX the [MISSING] items above first."; return 1; }
}

# Small python helper: run an authenticated ASC API call. Prints the requested field(s).
# $1 = "app_id" | "bundle_id" | "register_bundle". Auth from fastlane/.env (or defaults).
_asc() {
  set -a; source fastlane/.env 2>/dev/null; set +a
  ASC_ACTION="$1" \
  KID="${ASC_KEY_ID:-UU57HJ85V8}" ISS="${ASC_ISSUER_ID:-c496b8e1-2e58-434c-8972-8eab97ec6db0}" \
  KP="${ASC_KEY_PATH:-$HOME/.appstoreconnect/private_keys/AuthKey_UU57HJ85V8.p8}" \
  BUNDLE="$BUNDLE" python3 - <<'PY'
import os,time,json,jwt,urllib.request,urllib.error
kid=os.environ['KID']; iss=os.environ['ISS']; kp=os.path.expanduser(os.environ['KP'])
bundle=os.environ['BUNDLE']; action=os.environ['ASC_ACTION']
def tok(): return jwt.encode({"iss":iss,"iat":int(time.time()),"exp":int(time.time())+900,"aud":"appstoreconnect-v1"},
                             open(kp).read(),algorithm="ES256",headers={"kid":kid,"typ":"JWT"})
BASE="https://api.appstoreconnect.apple.com/v1"
def api(method,url,body=None):
    h={"Authorization":f"Bearer {tok()}"}; data=None
    if body is not None: h["Content-Type"]="application/json"; data=json.dumps(body).encode()
    r=urllib.request.Request(url if url.startswith("http") else BASE+url,method=method,data=data,headers=h)
    try: resp=urllib.request.urlopen(r,timeout=60); return resp.status,resp.read()
    except urllib.error.HTTPError as e: return e.code,e.read()
if action=="app_id":
    sc,b=api("GET",f"/apps?filter[bundleId]={bundle}")
    d=json.loads(b).get("data",[]) if sc==200 else []
    print(d[0]["id"] if d else "")
elif action=="bundle_id":
    sc,b=api("GET",f"/bundleIds?filter[identifier]={bundle}")
    d=json.loads(b).get("data",[]) if sc==200 else []
    print(d[0]["id"] if d else "")
elif action=="register_bundle":
    sc,b=api("GET",f"/bundleIds?filter[identifier]={bundle}")
    if json.loads(b).get("data"): print("exists"); raise SystemExit(0)
    sc,b=api("POST","/bundleIds",{"data":{"type":"bundleIds","attributes":{
        "identifier":bundle,"name":"Marlin","platform":"MAC_OS","seedId":os.environ.get("TEAM","P46UWRKPX9")}}})
    print("registered" if sc in (200,201) else f"FAILED {sc} "+b.decode()[:200])
PY
}

# True (0) iff the App Store Connect App record exists. The API cannot CREATE it
# (Apple returns 403 by design — app records are website-only, once per app), so this is
# the real gate the pipeline branches on.
app_exists() { [ -n "$(_asc app_id)" ]; }

ensure_prereqs() {
  print "=== app-record prerequisites ==="
  # Bundle id IS API-registrable (unlike the app record). Ensure it, quietly.
  local r; r="$(_asc register_bundle)"
  print "  bundle id: $r"
  if app_exists; then
    print "  ✅ App Store Connect app record exists (id $(_asc app_id)). Nothing to create."
    return 0
  fi
  return 1   # caller handles the one-time manual creation
}

submit() {
  print "=== build + upload + SUBMIT FOR REVIEW (fastlane mac submit) ==="
  print "    Builds the App-Store .pkg (upload-only; Gatekeeper rejects it locally —"
  print "    never install it), uploads, pushes metadata/age-rating/pricing, submits."
  cd fastlane && fastlane mac submit
}

upload_video() {
  # Attach the demo video as an appStoreReviewAttachment (verified scriptable against
  # the live API): create (fileName+fileSize+appStoreReviewDetail rel) -> PUT bytes to
  # the returned uploadOperations -> PATCH uploaded:true + md5.
  local mov="docs/app-store/appstore-demo.mov"
  [ -f "$mov" ] || { print "  no video at $mov"; return 1; }
  set -a; source fastlane/.env; set +a
  BUNDLE="$BUNDLE" MOV="$mov" python3 - <<'PY'
import os,json,time,hashlib,jwt,urllib.request,urllib.error
kid=os.environ['ASC_KEY_ID']; iss=os.environ['ASC_ISSUER_ID']; kp=os.path.expanduser(os.environ['ASC_KEY_PATH'])
bundle=os.environ['BUNDLE']; mov=os.environ['MOV']
def tok(): return jwt.encode({"iss":iss,"iat":int(time.time()),"exp":int(time.time())+900,"aud":"appstoreconnect-v1"},
                             open(kp).read(),algorithm="ES256",headers={"kid":kid,"typ":"JWT"})
BASE="https://api.appstoreconnect.apple.com/v1"
def api(method,url,body=None,raw=None,headers=None):
    h={"Authorization":f"Bearer {tok()}"}; h.update(headers or {})
    if body is not None: h["Content-Type"]="application/json"; data=json.dumps(body).encode()
    else: data=raw
    r=urllib.request.Request(url if url.startswith("http") else BASE+url,method=method,data=data,headers=h)
    try:
        resp=urllib.request.urlopen(r,timeout=120); return resp.status,resp.read()
    except urllib.error.HTTPError as e: return e.code,e.read()

# 1. find the app -> its editable version -> appStoreReviewDetail id
_,b=api("GET",f"/apps?filter[bundleId]={bundle}"); app=json.loads(b)["data"][0]["id"]
_,b=api("GET",f"/apps/{app}/appStoreVersions?limit=1"); ver=json.loads(b)["data"][0]["id"]
sc,b=api("GET",f"/appStoreVersions/{ver}/appStoreReviewDetail")
detail=json.loads(b).get("data")
if not detail:
    # create the review detail if absent
    sc,b=api("POST","/appStoreReviewDetails",{"data":{"type":"appStoreReviewDetails",
        "relationships":{"appStoreVersion":{"data":{"type":"appStoreVersions","id":ver}}}}})
    detail=json.loads(b)["data"]
detail_id=detail["id"]
data=open(mov,"rb").read(); size=len(data)
# 2. create the attachment
sc,b=api("POST","/appStoreReviewAttachments",{"data":{"type":"appStoreReviewAttachments",
    "attributes":{"fileName":os.path.basename(mov),"fileSize":size},
    "relationships":{"appStoreReviewDetail":{"data":{"type":"appStoreReviewDetails","id":detail_id}}}}})
if sc not in (200,201): print("  create failed",sc,b[:300]); raise SystemExit(1)
att=json.loads(b)["data"]; aid=att["id"]; ops=att["attributes"]["uploadOperations"]
# 3. PUT each upload operation's slice
for op in ops:
    hdrs={h["name"]:h["value"] for h in op.get("requestHeaders",[])}
    chunk=data[op["offset"]:op["offset"]+op["length"]]
    sc,_=api(op["method"],op["url"],raw=chunk,headers=hdrs)
    if sc not in (200,201): print("  PUT failed",sc); raise SystemExit(1)
# 4. commit
md5=hashlib.md5(data).hexdigest()
sc,b=api("PATCH",f"/appStoreReviewAttachments/{aid}",{"data":{"type":"appStoreReviewAttachments","id":aid,
    "attributes":{"uploaded":True,"sourceFileChecksum":md5}}})
print("  video attachment committed" if sc in (200,201) else f"  commit failed {sc} {b[:200]}")
PY
}

manual_gates() {
  cat <<'EOF'

=== MANUAL GATES — no API, do these in the browser ===
  * Installer cert (ONE time): generate a TEMPORARY Admin ASC key, run
    scripts/build-appstore.sh (self-provisions Mac Installer Distribution via
    -allowProvisioningUpdates), then REVOKE the Admin key. Without this the .pkg
    build cannot sign. (Apple Distribution app-cert is already present.)
  * App Privacy: ASC -> Marlin -> App Store -> Trust & Safety -> App Privacy ->
    "Data Not Collected" -> PUBLISH.  (Submission fails without it.)
  (Notes items 2-7 and the demo video are pushed by the API — no manual step.)
(After approval — and only then — tag: git tag v1.0.0 && git push origin v1.0.0)
EOF
}

# This is a toolbox of verbs called by scripts/ship-it.sh (the orchestrator). Run
# ship-it.sh for the full flow; the verbs below are for resuming a single stage.
case "${1:-}" in
  check)     check ;;
  appcheck)  app_exists && print "app record EXISTS" || { print "app record DOES NOT EXIST (create it once — see SUBMIT-STEPS.md)"; exit 1; } ;;
  prereqs)   check && ensure_prereqs ;;
  video)     check && upload_video ;;
  submit)    check && submit ;;
  *) print "usage: $0 [check|appcheck|prereqs|video|submit]  (or run scripts/ship-it.sh for the full flow)"; exit 2 ;;
esac
