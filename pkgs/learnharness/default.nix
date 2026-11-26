# LearnHarness: la AppImage oficial de GitHub, que no está en nixpkgs
{
  appimageTools,
  fetchurl,
}:

let
  pname = "learnharness";
  version = "0.7.0";

  src = fetchurl {
    url = "https://github.com/amosblomqvist/learnharness/releases/download/v${version}/LearnHarness-${version}-x86_64.AppImage";
    hash = "sha256-dyteBNOAy+inKnXb/yaa62pH9NRFJxGx2oBZqHIGdhM=";
  };

  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm644 ${contents}/learnharness.desktop $out/share/applications/learnharness.desktop
    substituteInPlace $out/share/applications/learnharness.desktop \
      --replace-fail "Exec=AppRun" "Exec=$out/bin/learnharness"
    cp -r ${contents}/usr/share/icons $out/share/
  '';

  meta = {
    description = "Agent harness for learning difficult things";
    homepage = "https://github.com/amosblomqvist/learnharness";
    platforms = [ "x86_64-linux" ];
    mainProgram = "learnharness";
  };
}
