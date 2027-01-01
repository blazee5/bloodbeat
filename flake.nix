{
  description = "A small osu! client written in Blood";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      packages.x86_64-linux.default = pkgs.stdenv.mkDerivation (bloosu: {
        pname = "bloosu";
        version = "0.12.2";
        src = pkgs.fetchurl {
          url = "https://github.com/blazee5/bloosu/releases/download/v${bloosu.version}/Bloosu-${bloosu.version}-linux-x64.tar.gz";
          hash = "sha256-z/GG3C/0fCcjukWQrRLzwl5OrOKApAkK7vTyZjMm3Xk=";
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
          install -Dm755 bloosu $out/bin/bloosu
          wrapProgram $out/bin/bloosu --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.curl pkgs.xdg-utils ]}
          install -Dm644 Licenses.txt $out/share/doc/bloosu/Licenses.txt
          runHook postInstall
        '';
        meta = {
          homepage = "https://github.com/blazee5/bloosu";
          license = pkgs.lib.licenses.mit;
          mainProgram = "bloosu";
          platforms = [ "x86_64-linux" ];
          sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
        };
      });
    };
}
