{ lib, stdenvNoCC, fetchurl }:

# Google Workspace CLI (`gwscli`): unified terminal client for Google
# Workspace services (Gmail, Calendar, Drive, Docs, Sheets, Chat...).
# Not the community `gws` tool (github.com/googleworkspace/cli).
#
# Upstream ships an unversioned download URL; the hash pins the build.
# Re-pin after `gwscli version` bumps upstream:
#   nix store prefetch-file https://dl.google.com/workspace-cli/<asset>/gwscli
let
  version = "1.0.24.1047115588";
  assets = {
    aarch64-darwin = {
      url = "https://dl.google.com/workspace-cli/macos_silicon/gwscli";
      hash = "sha256-opM0HOKm5L3n3eA6uff5TkoZgbdXjpASOGTqniLOcRc=";
    };
    x86_64-darwin = {
      url = "https://dl.google.com/workspace-cli/macos_intel/gwscli";
      hash = "sha256-nzbfdBmasDmdR1PgNrwxr7xwT+IzmxZynfQwrX0+oPg=";
    };
  };
  asset = assets.${stdenvNoCC.hostPlatform.system}
    or (throw "gwscli: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "gwscli";
  inherit version;

  src = fetchurl {
    inherit (asset) url hash;
  };

  # Raw prebuilt binary, not an archive.
  dontUnpack = true;

  # fetchurl downloads carry no com.apple.quarantine xattr, so no
  # Gatekeeper fixup (upstream manual install needs `xattr -d`).
  installPhase = ''
    install -Dm755 $src $out/bin/gwscli
  '';

  meta = {
    description = "Google Workspace CLI: unified terminal client for Google Workspace services";
    homepage = "https://developers.google.com/workspace/guides/workspace-cli";
    license = lib.licenses.unfree;
    platforms = lib.platforms.darwin;
    mainProgram = "gwscli";
  };
}