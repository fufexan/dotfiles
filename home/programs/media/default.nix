{
  pkgs,
  self,
  inputs,
  ...
}:
# media - control and enjoy audio/video
{
  imports = [
    ./mpv.nix
  ];

  home.packages = with pkgs; [
    # audio control
    pulsemixer
    pwvucontrol
    crosspipe

    # audio
    amberol
    inputs.kopuz.packages.${pkgs.stdenv.hostPlatform.system}.kopuz

    # images
    loupe

    # videos
    celluloid
    self.packages.${pkgs.stdenv.hostPlatform.system}.stremio-linux-shell

    # torrents
    transmission_4-gtk
  ];
}
