{ pkgs, lib, userConfig, ... }:

{
  environment.systemPackages = with pkgs; [
    # Core CLI tools
    git
    git-crypt
    gnupg
    sops
    jq
    ripgrep
    fzf
    wget
    htop
    tmux
    zellij
    difftastic
    mermaid-cli

    # Shell / prompt
    starship
    zoxide
    zsh-autosuggestions
    zinit

    # Dev tools
    bun
    nodejs_22         # node + npm; Tauri/vite/playwright pipeline (was nodejs_20; bumped 2026-07 — Node 20 EOL, nixpkgs marks insecure. CI still on Node 20.)
    go_1_26            # global baseline; devShells add project-specific GOFLAGS/deps
    gopls              # Go language server (LSP)
    pipx
    uv                 # fast Python package/project manager
    opencode
    granted           # `assume` CLI for AWS role assumption (common-fate)
    awscli2           # `aws` CLI
    influxdb2-cli     # `influx` CLI for InfluxDB v2
    mongosh           # MongoDB shell; connects to any MongoDB-compatible NoSQL db
    tflint            # Terraform linter
    gwscli            # Google Workspace CLI: Gmail/Calendar/Drive/Docs terminal client (custom derivation, pkgs/gwscli.nix)

    rustup            # iOS targets added at runtime: rustup target add aarch64-apple-ios{,-sim} x86_64-apple-ios
    cocoapods
    maestro           # mobile UI automation CLI (maestro.mobile.dev) — Layer 4 iOS regression flows

    # Containers
    docker-client     # CLI; daemon runs in colima VM
    colima            # docker daemon in a lightweight Linux VM
    docker-compose
    docker-buildx

    # Networking / misc
    netbird           # WireGuard mesh client; drives netbird-renew launch agent (nixpkgs lags tap: 0.79 vs 0.85)
    inetutils         # telnet, ftp, etc.
    speedtest-cli
    magic-wormhole
    terminal-notifier
    pay-respects      # thefuck replacement (thefuck removed from nixpkgs)
    atac              # API client TUI (postman-like)
    redpanda-client   # rpk: Redpanda/Kafka CLI (nixpkgs v25.3.10; brew tracks newer 26.x)

    # Graphics / docs
    graphviz

    # System utilities
    logrotate
    usbutils          # lsusb
    portaudio
    bottom             # btm system monitor

    # Games
    nethack
    nsnake
    myman

    # Tap-only packages (custom derivations in pkgs/)
    skhd-zig          # hotkey daemon (zig rewrite)
    claude-history    # Claude Code conversation history TUI
    bd                # beads issue tracker
    gascity           # gc CLI (Gas City supervisor); needs dolt + flock at runtime
    dolt              # required by gascity (>= 1.86.2)
    flock             # file locking; required by gascity
    graphify          # graphifyy: codebase → knowledge graph (Python/JS/Rust/C#/SQL only; other langs need tree-sitter-* grammars added to nixpkgs)
    hindsight         # agent memory CLI; connects to HINDSIGHT_API_URL (default http://localhost:8888)
    rtk               # Rust Token Killer: shell command output compressor (Claude Code hook via `rtk init -g`)
  ] ++ lib.optionals userConfig.installXcode [
    xcodegen          # regenerates src-tauri/gen/apple/project.yml for Tauri iOS builds; requires Xcode
  ];
}
