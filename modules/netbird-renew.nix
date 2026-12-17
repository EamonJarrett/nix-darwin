{ pkgs, userConfig, ... }:

let
  inherit (userConfig) home;

  # NetBird enforces peer-login expiration (org policy) by forcing a fresh
  # SSO flow every ~12h. The IdP session usually outlives that, so re-running
  # the flow is a hands-free pass-through: `netbird up` prints the auth URL,
  # we `open` it, Auth0/IdP redirects straight back to localhost:53000.
  # When the daemon is already connected, `netbird up` prints "Already
  # connected" and exits 0 — the URL match is the expiry signal.
  netbird-renew = pkgs.writeShellScript "netbird-renew" ''
    set -u

    LOCK="/tmp/netbird-renew.lock"
    # nix-managed CLI: resolve via PATH (agent PATH includes /run/current-system/sw/bin)
    NETBIRD="$(command -v netbird)" || {
      echo "$(date -u +%FT%TZ) netbird not found in PATH" >&2
      exit 1
    }

    # A previous run already opened a login tab and `netbird up` is still
    # parked waiting for the browser callback — don't stack more tabs.
    if [ -e "$LOCK" ]; then
      age=$(( $(date +%s) - $(stat -f %m "$LOCK") ))
      if [ "$age" -lt 900 ]; then
        exit 0
      fi
    fi

    # `netbird up` blocks until the login callback fires, so run it in the
    # background and poll its output for the authorize URL.
    TMP="$(mktemp -t netbird-up)"
    "$NETBIRD" up >"$TMP" 2>&1 &
    UP_PID=$!

    url=""
    for _ in $(seq 1 30); do
      kill -0 "$UP_PID" 2>/dev/null || break  # exited = already connected
      url="$(grep -o 'https://login\.netbird\.io/authorize[^[:space:]]*' "$TMP" | head -1)"
      [ -n "$url" ] && break
      sleep 1
    done

    if [ -n "$url" ]; then
      touch "$LOCK"
      # Automated: headless Brave + cloned JumpCloud Go profile completes SSO
      # hands-free, no window or focus change. Falls back to a manual tab.
      if ! /opt/homebrew/bin/node "$HOME/.config/netbird-sso/login.js" "$url"; then
        # Cooldown: don't spam a manual tab every 30 min while automation is broken.
        STAMP="/tmp/netbird-renew-manual-tab"
        if [ ! -e "$STAMP" ] || [ $(( $(date +%s) - $(stat -f %m "$STAMP") )) -ge 2700 ]; then
          echo "$(date -u +%FT%TZ) auto-login failed; opening manual tab"
          /usr/bin/open "$url"
          touch "$STAMP"
        else
          echo "$(date -u +%FT%TZ) auto-login failed; manual tab already opened recently"
        fi
      else
        echo "$(date -u +%FT%TZ) renewed via automated SSO"
      fi
      rm -f "$LOCK"
    fi

    wait "$UP_PID" 2>/dev/null || true
    rm -f "$TMP"
  '';
in
{
  launchd.user.agents.netbird-renew = {
    serviceConfig = {
      ProgramArguments = [ "${netbird-renew}" ];
      RunAtLoad = true;
      StartInterval = 1800; # every 30 min; no-op while session is valid
      StandardOutPath = "${home}/Library/Logs/netbird-renew.log";
      StandardErrorPath = "${home}/Library/Logs/netbird-renew.log";
      EnvironmentVariables = {
        PATH = "/run/current-system/sw/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin";
        HOME = home;
      };
    };
  };
}
