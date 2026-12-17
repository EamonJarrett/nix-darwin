{ lib, userConfig, ... }:

{
  # Let nix-darwin manage Homebrew declaratively.
  # It calls `brew install`/`brew uninstall` to converge state.
  homebrew = {
    enable = true;

    # On `darwin-rebuild switch`, converge Homebrew to the declared state:
    # install missing packages and uninstall anything not declared here.
    onActivation = {
      autoUpdate = false;        # don't run `brew update` on every rebuild
      cleanup = "uninstall";     # remove undeclared formulae and casks
    };

    # Third-party taps (only those still serving brew formulae or casks)
    # netbirdio/tap is untrusted under brew >= 7: run `brew trust netbirdio/tap`
    # once per machine or nix-darwin's `brew install` will refuse its cask.
    taps = [
      "netbirdio/tap"
      "oven-sh/bun"
    ];


    # All tap-only formulae migrated to nix (Phase 4) — none remaining
    # incus: client for colima's incus runtime; nixpkgs incus is Linux-only
    brews = [ "incus" ];

    # Mac App Store apps (nix-darwin installs `mas` automatically)
    masApps = lib.optionalAttrs userConfig.installXcode {
      Xcode = 497799835;
    };

    # GUI applications — all managed via brew cask
    casks = [
      "amethyst"
      "bruno"
      "cmux"
      "font-iosevka"
      "font-iosevka-term-nerd-font"
      "ghostty"
      "goland"
      "jetbrains-toolbox"
      "jordanbaird-ice"
      "kitty"
      "maccy"
      "macdown"
      "netbirdio/tap/netbird-ui" # fully-qualified: cask lives only in this tap, not core
      "ollama-app"
      "postman"
      "proxyman"
      "slack"
      "studio-3t"
      "tableplus"
      "vscodium"
      "wave"
      "wezterm"
      "zed"
      "zen"
      "zoom"
    ];
  };
}
