{
  description = "A small rhythm game written in Blood";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      packages.x86_64-linux.default = pkgs.stdenv.mkDerivation (bloodbeat: {
        pname = "bloodbeat";
        version = "0.14.0";
        src = pkgs.fetchurl {
          url = "https://github.com/blazee5/bloodbeat/releases/download/v${bloodbeat.version}/Bloodbeat-${bloodbeat.version}-linux-x64.tar.gz";
          hash = "sha256-BBHyZrhOIaGl240eeqITQCzg8iTzCJi/swO2MuVEPJ4=";
        };
        nativeBuildInputs = [
          pkgs.autoPatchelfHook
          pkgs.makeWrapper
        ];
        buildInputs = with pkgs; [
          alsa-lib
          dbus
          libdecor
          libdrm
          libgbm
          libglvnd
          libpulseaudio
          libx11
          libxcursor
          libxext
          libxfixes
          libxi
          libxkbcommon
          libxrandr
          libxscrnsaver
          libxtst
          pipewire
          udev
          wayland
        ];
        autoPatchelfIgnoreMissingDeps = [
          "libGLES_CM.so.1"
          "libjack.so.0"
          "libsteam_api.so"
          "libvulkan.so.1"
        ];
        installPhase = ''
          runHook preInstall
          install -Dm755 bloodbeat $out/bin/bloodbeat
          wrapProgram $out/bin/bloodbeat --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.curl pkgs.xdg-utils ]}
          install -Dm644 Licenses.txt $out/share/doc/bloodbeat/Licenses.txt
          runHook postInstall
        '';
        meta = {
          homepage = "https://github.com/blazee5/bloodbeat";
          license = pkgs.lib.licenses.mit;
          mainProgram = "bloodbeat";
          platforms = [ "x86_64-linux" ];
          sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
        };
      });
    };
}
