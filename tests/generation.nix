{ pkgs, system, name, configuration }:

let
  inherit (pkgs) lib;
  generation = configuration.config.system.build.toplevel;
  primaryUser = configuration.config.system.primaryUser;
  userHome = configuration.config.users.users.${primaryUser}.home;

  expectedCommands = [
    "aws"
    "bd"
    "bun"
    "claude-history"
    "colima"
    "difft"
    "direnv"
    "docker"
    "docker-compose"
    "dolt"
    "fzf"
    "gc"
    "git"
    "git-crypt"
    "go"
    "gopls"
    "graphify"
    "gwscli"
    "hindsight"
    "jq"
    "maestro"
    "mongosh"
    "netbird"
    "node"
    "npm"
    "pod"
    "rg"
    "rpk"
    "rtk"
    "skhd"
    "sops"
    "starship"
    "tmux"
    "uv"
    "zellij"
    "zoxide"
    "zsh"
  ] ++ lib.optional (name == "eamonjarrett-mann") "xcodegen";

  expectedAgents = [
    "org.nixos.colima"
    "org.nixos.colima-docker"
    "org.nixos.netbird-renew"
  ] ++ lib.optional (name == "eamon") "org.nixos.hindsight";

  unexpectedAgents = lib.optional (name != "eamon") "org.nixos.hindsight";
in
pkgs.runCommand "darwin-generation-${name}-test" {
  nativeBuildInputs = with pkgs; [ bash coreutils findutils ];
} ''
  set -euo pipefail

  generation=${generation}
  export HOME="$TMPDIR"

  fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
  }

  smoke() {
    printf 'smoke: %s\n' "$*"
    "$@" >/dev/null
  }

  # Building this test builds the complete generation and its package closure.
  [ -x "$generation/activate" ] || fail 'missing activate script'
  [ -x "$generation/activate-user" ] || fail 'missing activate-user script'
  [ -r "$generation/etc/zshrc" ] || fail 'missing generated zshrc'
  [ -r "$generation/etc/starship.toml" ] || fail 'missing starship config'
  [ -s "$generation/darwin-version.json" ] || fail 'missing version metadata'
  [ "$(cat "$generation/system")" = "${system}" ] || fail 'wrong system architecture'
  [ "$(cat "$generation/systemConfig")" = "$generation" ] || fail 'wrong systemConfig identity'

  # Syntax checking does not execute activation, Homebrew, or launchd actions.
  bash -n "$generation/activate"
  bash -n "$generation/activate-user"
  "$generation/sw/bin/zsh" -n "$generation/etc/zshrc"
  "$generation/sw/bin/jq" -e '
    (.darwinLabel | (type == "string" and length > 0)) and
    (.darwinRevision | (type == "string" and length > 0)) and
    (.nixpkgsRevision | (type == "string" and length > 0))
  ' "$generation/darwin-version.json" >/dev/null

  for command in ${lib.concatStringsSep " " expectedCommands}; do
    [ -x "$generation/sw/bin/$command" ] || fail "missing executable: $command"
  done

  # Execute non-interactive, network-free smoke tests through generation links.
  smoke "$generation/sw/bin/git" --version
  smoke "$generation/sw/bin/jq" -n -e '{ok: true} | .ok == true'
  smoke "$generation/sw/bin/zsh" -fc 'true'
  smoke "$generation/sw/bin/node" -e 'process.exit(0)'
  smoke "$generation/sw/bin/bun" -e 'void 0'
  smoke "$generation/sw/bin/go" version
  smoke "$generation/sw/bin/direnv" version
  smoke "$generation/sw/bin/docker" --version
  smoke env PATH="/usr/bin:/bin" "$generation/sw/bin/colima" version
  smoke "$generation/sw/bin/graphify" --help
  smoke "$generation/sw/bin/gwscli" version
  smoke "$generation/sw/bin/netbird" version
  smoke "$generation/sw/bin/rtk" --version

  # Validate every generated launchd plist with macOS's native parser.
  while IFS= read -r -d "" plist; do
    /usr/bin/plutil -lint "$plist" >/dev/null
  done < <(find -L "$generation/Library" "$generation/user/Library" -type f -name '*.plist' -print0)

  for label in ${lib.concatStringsSep " " expectedAgents}; do
    plist="$generation/user/Library/LaunchAgents/$label.plist"
    [ -f "$plist" ] || fail "missing launch agent: $label"

    actualLabel="$(/usr/bin/plutil -extract Label raw -o - "$plist")"
    [ "$actualLabel" = "$label" ] || fail "wrong launch agent label: $actualLabel"

    actualHome="$(/usr/bin/plutil -extract EnvironmentVariables.HOME raw -o - "$plist")"
    [ "$actualHome" = "${userHome}" ] || fail "wrong HOME for $label: $actualHome"

    program="$(/usr/bin/plutil -extract ProgramArguments.0 raw -o - "$plist")"
    case "$program" in
      /nix/store/*) [ -x "$program" ] || fail "non-executable program for $label: $program" ;;
    esac
  done

  for label in ${lib.concatStringsSep " " unexpectedAgents}; do
    [ ! -e "$generation/user/Library/LaunchAgents/$label.plist" ] || fail "unexpected launch agent: $label"
  done

  printf 'generation=%s\nhost=%s\nuser=%s\n' "$generation" '${name}' '${primaryUser}' > "$out"
''
