{ lib, stdenvNoCC, fetchurl }:

let
  version = "1.2.1";
  assets = {
    aarch64-darwin = {
      url = "https://github.com/vectorize-io/hindsight/releases/download/v${version}/hindsight-darwin-arm64";
      hash = "sha256-S5KUTIwYOLnZJkogV91shStyg1IkAKRGqPqQfuXMWhI=";
    };
    x86_64-darwin = {
      url = "https://github.com/vectorize-io/hindsight/releases/download/v${version}/hindsight-darwin-amd64";
      hash = "sha256-3eeyb3qjEzX/KNRfHY5JRNxtXGRnv1twQSvbyWzvZT0=";
    };
  };
  asset = assets.${stdenvNoCC.hostPlatform.system}
    or (throw "hindsight: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "hindsight";
  inherit version;

  src = fetchurl {
    inherit (asset) url hash;
  };

  dontUnpack = true;
  dontStrip = true;

  installPhase = ''
    install -Dm755 $src $out/bin/hindsight
  '';

  meta = {
    description = "Command-line client for Hindsight agent memory";
    homepage = "https://github.com/vectorize-io/hindsight";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
    mainProgram = "hindsight";
  };
}
