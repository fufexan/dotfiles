{
  config,
  inputs,
  pkgs,
  ...
}:
let
  browser = [ "zen" ];
  kopuz = inputs.kopuz.packages.${pkgs.stdenv.hostPlatform.system}.kopuz;
  # Routes URLs by host, mimeapps.list cannot. Falls back to the default browser.
  urlRouter = pkgs.writeShellScriptBin "url-router" ''
    case "$1" in
      ytmusic://*) set -- "https://''${1#ytmusic://}" ;;
    esac
    case "$1" in
      https://music.youtube.com/*)
        # Kopuz reads only kopuz:// links and hands them to its open window.
        # Track keys are YouTube video ids, so YouTube Music must be Kopuz's active source.
        video='[?&]v=([A-Za-z0-9_-]+)'
        list='[?&]list=([A-Za-z0-9_-]+)'
        if [[ "$1" =~ $video ]]; then
          exec ${kopuz}/bin/kopuz "kopuz://play/track/''${BASH_REMATCH[1]}"
        elif [[ "$1" =~ $list ]]; then
          exec ${kopuz}/bin/kopuz "kopuz://play/playlist/''${BASH_REMATCH[1]}"
        fi
        exec ${kopuz}/bin/kopuz ;;
      *) exec ${pkgs.gtk3}/bin/gtk-launch ${builtins.head browser} "$@" ;;
    esac
  '';
  imageViewer = [ "org.gnome.Loupe" ];
  videoPlayer = [ "io.github.celluloid_player.Celluloid" ];
  audioPlayer = [ "io.bassi.Amberol" ];

  xdgAssociations =
    type: program: list:
    builtins.listToAttrs (
      map (e: {
        name = "${type}/${e}";
        value = program;
      }) list
    );

  image = xdgAssociations "image" imageViewer [
    "png"
    "svg"
    "jpeg"
    "gif"
  ];
  video = xdgAssociations "video" videoPlayer [
    "mp4"
    "avi"
    "mkv"
  ];
  audio = xdgAssociations "audio" audioPlayer [
    "mp3"
    "flac"
    "wav"
    "aac"
  ];
  browserTypes =
    (xdgAssociations "application" browser [
      "json"
      "x-extension-htm"
      "x-extension-html"
      "x-extension-shtml"
      "x-extension-xht"
      "x-extension-xhtml"
      "xhtml+xml"
    ])
    // (xdgAssociations "x-scheme-handler" browser [
      "about"
      "chrome"
      "ftp"
      "unknown"
    ])
    // (xdgAssociations "x-scheme-handler"
      [ "url-router" ]
      [
        "http"
        "https"
        "ytmusic"
      ]
    );

  # XDG MIME types
  associations = builtins.mapAttrs (_: v: (map (e: "${e}.desktop") v)) (
    {
      "application/pdf" = [ "org.pwmt.zathura-pdf-mupdf" ];
      "text/html" = browser;
      "text/plain" = [ "Helix" ];
      "inode/directory" = [ "yazi" ];
      "x-scheme-handler/magnet" = [ "transmission-gtk" ];
      # Full entry is org.telegram.desktop.desktop
      "x-scheme-handler/tg" = [ "org.telegram.desktop" ];
      "x-scheme-handler/tonsite" = [ "org.telegram.desktop" ];
    }
    // image
    // video
    // audio
    // browserTypes
  );
in
{
  xdg = {
    enable = true;
    cacheHome = config.home.homeDirectory + "/.local/cache";

    desktopEntries.url-router = {
      name = "URL Router";
      exec = "${urlRouter}/bin/url-router %u";
      terminal = false;
      noDisplay = true;
      mimeType = [
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/ytmusic"
      ];
    };

    mimeApps = {
      enable = true;
      defaultApplications = associations;
    };

    userDirs = {
      enable = true;
      createDirectories = true;
      setSessionVariables = true;
      extraConfig = {
        SCREENSHOTS = "${config.xdg.userDirs.pictures}/Screenshots";
      };
    };
  };

  home.packages = [
    # used by `gio open` and xdp-gtk
    (pkgs.writeShellScriptBin "xdg-terminal-exec" ''
      foot "$@"
    '')
    pkgs.xdg-utils
  ];
}
