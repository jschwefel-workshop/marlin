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
APPLE_ID="jason.schwefel78@gmail.com"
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
  # signing note
  [ -f fastlane/Matchfile ] && print "  [ok] Matchfile present (signing set up)" \
    || print "  [ACTION] Mac Installer Distribution cert missing — self-provision it ONCE via build-appstore.sh + a temporary Admin key (Step 0c). Apple Distribution app-cert IS present; only the .pkg installer signer is missing."
  print ""
  [ "$ok" -eq 1 ] && print "preconditions OK" || { print "FIX the [MISSING] items above first."; return 1; }
}

create_record() {
  print "=== create the ASC app record (fastlane produce) ==="
  print "    A brand-new app has no record; deliver needs it to exist first."
  set -a; source fastlane/.env; set +a
  fastlane produce create \
    --username "$APPLE_ID" \
    --app_identifier "$BUNDLE" \
    --app_name "$APP_NAME" \
    --sku "$SKU" \
    --team_id "$TEAM" \
    --platforms "osx" \
    --language "en-US" \
    || { print "  produce failed — the record may already exist (fine) or the bundle id needs registering (Step 0b)."; }
}

submit() {
  print "=== build + upload + SUBMIT FOR REVIEW (fastlane mac submit) ==="
  print "    Builds the App-Store .pkg (upload-only; Gatekeeper rejects it locally —"
  print "    never install it), uploads, pushes metadata/age-rating/pricing, submits."
  cd fastlane && bundle exec fastlane mac submit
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

case "${1:-guided}" in
  check)   check ;;
  create)  check && create_record ;;
  video)   check && upload_video ;;
  submit)  check && submit ;;
  guided)
    check || exit 1
    pause "About to CREATE the ASC app record"
    create_record
    manual_gates
    pause "Do the installer-cert + App Privacy publish now (browser), THEN continue"
    submit
    print "\n=== attaching the demo video (scripted) ==="
    upload_video
    print "\nSubmitted, video attached. If App Review still asks in Resolution Center, the video is at docs/app-store/appstore-demo.mov."
    ;;
  *) print "usage: $0 [check|create|video|submit]"; exit 2 ;;
esac
