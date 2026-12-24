#!/usr/bin/env bash
# Exports the Web preset and publishes it to https://moo.ontwrpn.com.
# The site is a separate private repo (moo-web), checked out next to this one; a push
# there redeploys through Coolify. The build commit names this repo's commit, so a judge's or
# tester's note can be matched to the exact build.
# Re-running after any failure is safe.
set -euo pipefail

GAME="$(cd "$(dirname "$0")/.." && pwd)"
SITE="${SITE_REPO:-$GAME/../moo-web}"

SITE_URL="https://moo.ontwrpn.com"
# Webhook and host ids live outside git, in tools/publish.env (see publish.env.example).
HOOK_REPO="" MOO_HOOK_ID="${MOO_HOOK_ID:-}" MOO_APP_UUID="${MOO_APP_UUID:-}" COOLIFY=""
# shellcheck source=/dev/null
[ -f "$GAME/tools/publish.env" ] && . "$GAME/tools/publish.env"
HOOK_ID="$MOO_HOOK_ID"
APP_UUID="$MOO_APP_UUID"

if [ ! -d "$SITE/.git" ]; then
	echo "No site repo at $SITE (set SITE_REPO)" >&2
	exit 1
fi
# Any git repo would pass the check above, and the steps below empty its site/ folder and push.
if ! git -C "$SITE" remote get-url origin 2>/dev/null | grep -q 'moo-web'; then
	echo "$SITE is not the moo-web repo (set SITE_REPO)" >&2
	exit 1
fi
if [ "$(git -C "$SITE" rev-parse --abbrev-ref HEAD)" != main ]; then
	echo "Site repo is not on main; Coolify deploys main only" >&2
	exit 1
fi
if ! git -C "$SITE" rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
	echo "Site repo's main has no upstream; run: git -C \"$SITE\" push -u origin main" >&2
	exit 1
fi
# export.sh regenerates web/shell.html; a stale committed copy would dirty the tree mid-publish.
python3 "$GAME/tools/make_web_shell.py" --check || exit 1
# The same for NOTICES.txt, which export.sh regenerates from the engine.
"${GODOT_BIN:-godot}" --headless --path "$GAME" -s tools/make_notices.gd -- --check >/dev/null || exit 1
# Untracked files count too: an un-added script would be exported but missing from the named commit.
if [ -n "$(git -C "$GAME" status --porcelain)" ]; then
	echo "Uncommitted or untracked files in the game repo: commit first, so the build matches a commit" >&2
	exit 1
fi

REV="$(git -C "$GAME" rev-parse --short HEAD)"
"$GAME/tools/test.sh" >/dev/null || { echo "Tests fail at $REV: run tools/test.sh" >&2; exit 1; }
rm -rf "$GAME/build/web"
"$GAME/tools/export.sh" web
# Godot can exit 0 after logging errors (a missing export template, say): check the files that matter.
for f in index.html index.js index.pck index.wasm; do
	if [ ! -s "$GAME/build/web/$f" ]; then
		echo "Export produced no $f" >&2
		exit 1
	fi
done

# The build must be exactly the commit it is published as: nothing edited while it exported.
if [ -n "$(git -C "$GAME" status --porcelain)" ] || ! grep -q "^$REV " "$GAME/build/build.txt"; then
	echo "The game repo changed during the export (build/build.txt: $(cat "$GAME/build/build.txt" 2>/dev/null)); run again" >&2
	exit 1
fi

# The site/ folder is replaced by the new build.
mkdir -p "$SITE/site"
find "$SITE/site" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
cp "$GAME/build/web/"* "$SITE/site/"
git -C "$SITE" add -A site
if ! git -C "$SITE" diff --cached --quiet -- site; then
	git -C "$SITE" commit -q -m "build: c9-moo $REV" -- site
fi
# Push whenever the site is ahead of its remote, not only after a fresh commit: a push that failed
# last time would otherwise never reach the server.
PUSHED=0
if [ "$(git -C "$SITE" rev-list --count '@{u}..HEAD')" = 0 ]; then
	echo "Site repo already has this build ($REV); checking the live site serves it"
else
	git -C "$SITE" push -q
	PUSHED=1
	echo "Pushed $REV to the site repo"
fi
if [ "$(git -C "$GAME" rev-list --count '@{u}..HEAD' 2>/dev/null || echo 0)" != 0 ]; then
	echo "Note: $REV is not pushed to the game repo's remote yet" >&2
fi

# A push only asks for a deploy, and pushes have gone missing before on this server. So the script
# checks the webhook's answer, asks Coolify directly when no deploy was queued, and reports success
# only once the live site serves the very index.pck just exported.
WANT_MD5="$(md5 -q "$GAME/build/web/index.pck" 2>/dev/null || md5sum "$GAME/build/web/index.pck" | cut -d' ' -f1)"
SITE_SHA="$(git -C "$SITE" rev-parse HEAD)"

live_md5() {
	curl -fsS -H 'Cache-Control: no-cache' "$SITE_URL/index.pck?v=$(date +%s)" 2>/dev/null \
		| { md5 -q 2>/dev/null || md5sum | cut -d' ' -f1; }
}

# Waits up to $1 seconds for the live site to serve this build.
wait_for_site() {
	local deadline=$((SECONDS + $1))
	while [ "$SECONDS" -lt "$deadline" ]; do
		if [ "$(live_md5)" = "$WANT_MD5" ]; then
			return 0
		fi
		sleep 15
	done
	return 1
}

# Asks Coolify to deploy. The API sits behind Cloudflare Access: the service-token headers are required.
coolify_deploy() {
	local token_file="$HOME/.coolify_token" code
	if [ -z "$APP_UUID" ] || [ -z "$COOLIFY" ] || [ ! -s "$token_file" ]; then
		echo "Cannot reach the Coolify API from here; deploy by hand: Coolify -> moo-web -> Redeploy" >&2
		return 1
	fi
	code="$(curl -s -o /dev/null -w '%{http_code}' \
		-X POST -H "Authorization: Bearer $(tr -d '[:space:]' < "$token_file")" \
		-H "CF-Access-Client-Id: $(cat "$HOME/.cf_access_coolify_id")" \
		-H "CF-Access-Client-Secret: $(cat "$HOME/.cf_access_coolify_secret")" \
		"$COOLIFY/deploy?uuid=$APP_UUID")"
	case "$code" in
		200|201) echo "Asked Coolify to deploy" ;;
		*) echo "Coolify API answered $code" >&2; return 1 ;;
	esac
}

# Did GitHub deliver this push, and did Coolify queue a deploy for it? Polls for up to a minute.
webhook_queued() {
	command -v gh >/dev/null && [ -n "$HOOK_ID" ] && [ -n "$HOOK_REPO" ] || return 1
	local deadline=$((SECONDS + 60)) id
	while [ "$SECONDS" -lt "$deadline" ]; do
		# Ids straight from the raw JSON: they pass 2^53, and --jq would round them to ids that 404.
		for id in $(gh api "repos/$HOOK_REPO/hooks/$HOOK_ID/deliveries?per_page=10" 2>/dev/null | grep -oE '"id":[0-9]+' | cut -d: -f2); do
			if gh api "repos/$HOOK_REPO/hooks/$HOOK_ID/deliveries/$id" \
				--jq "select(.request.payload.after == \"$SITE_SHA\") | .response.payload" 2>/dev/null \
				| grep -q 'Deployment queued'; then
				return 0
			fi
		done
		sleep 10
	done
	return 1
}

if [ "$(live_md5)" = "$WANT_MD5" ]; then
	echo "Live: $SITE_URL serves $REV"
	exit 0
fi
if [ "$PUSHED" = 1 ] && webhook_queued; then
	echo "Webhook queued a deploy"
else
	echo "No deploy queued by the webhook; asking Coolify directly"
	coolify_deploy || exit 1
fi
if ! wait_for_site 300; then
	echo "Site still serves an old build after 5 minutes; asking Coolify once more"
	coolify_deploy || exit 1
	if ! wait_for_site 300; then
		echo "FAILED: $SITE_URL does not serve $REV. Check Coolify -> moo-web -> Deployments" >&2
		exit 1
	fi
fi
echo "Live: $SITE_URL serves $REV"
