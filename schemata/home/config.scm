(define-module (schemata home config)
  #:use-module (games packages minecraft)
  #:use-module (gnu home services desktop)
  #:use-module (gnu home services dotfiles)
  #:use-module (gnu home services fontutils)
  #:use-module (gnu home services gnupg)
  #:use-module (gnu home services niri)
  #:use-module (gnu home services shells)
  #:use-module (gnu home services sound)
  #:use-module (gnu home services syncthing)
  #:use-module (gnu home services xdg)
  #:use-module (gnu home services)
  #:use-module (gnu home)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages agda)
  #:use-module (gnu packages audio)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bittorrent)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages compton)
  #:use-module (gnu packages curl)
  #:use-module (gnu packages dns)
  #:use-module (gnu packages emacs)
  #:use-module (gnu packages fcitx5)
  #:use-module (gnu packages file)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gimp)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gnucash)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu packages gnustep)
  #:use-module (gnu packages graphviz)
  #:use-module (gnu packages haskell-apps)
  #:use-module (gnu packages image-viewers)
  #:use-module (gnu packages inkscape)
  #:use-module (gnu packages java)
  #:use-module (gnu packages kde-graphics)
  #:use-module (gnu packages libreoffice)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages lisp)
  #:use-module (gnu packages lxde)
  #:use-module (gnu packages music)
  #:use-module (gnu packages ncdu)
  #:use-module (gnu packages ncurses)
  #:use-module (gnu packages nicotine)
  #:use-module (gnu packages package-management)
  #:use-module (gnu packages password-utils)
  #:use-module (gnu packages pdf)
  #:use-module (gnu packages pulseaudio)
  #:use-module (gnu packages pv)
  #:use-module (gnu packages qt)
  #:use-module (gnu packages readline)
  #:use-module (gnu packages shellutils)
  #:use-module (gnu packages telegram)
  #:use-module (gnu packages terminals)
  #:use-module (gnu packages version-control)
  #:use-module (gnu packages video)
  #:use-module (gnu packages virtualization)
  #:use-module (gnu packages vnc)
  #:use-module (gnu packages web)
  #:use-module (gnu packages window-management)
  #:use-module (gnu packages wine)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages xorg)
  #:use-module (gnu)
  #:use-module (nongnu packages game-client)
  #:use-module (nongnu packages k8s)
  #:use-module (nongnu packages mozilla)
  #:use-module (nongnu packages wine)
  #:use-module (schemata home services emacs)
  #:use-module (schemata home services fcitx5)
  #:use-module (schemata home services nix))

(define %source-guix-profile "
eval \"$(guix package --search-paths \\
              -p ${XDG_CONFIG_HOME:-$HOME/.config}/guix/current \\
              -p $HOME/.guix-home/profile \\
              -p $HOME/.guix-profile \\
              -p /run/current-system/profile)\"

# Why can't I export this through home-environment-variables-service-type?
export PATH=$HOME/bin:/run/setuid-programs:$PATH")

(define-public home-config
  (home-environment
   (packages (list foot fuzzel awww
                   fcitx5-configtool
                   hicolor-icon-theme adwaita-icon-theme gnome-themes-extra
                   nsxiv ;; spacefm
                   pfetch tree
                   git fossil ;; darcs
                   htop rlwrap ncurses ncdu p7zip direnv
                   (list isc-bind "utils")
                   pv jq curl file gnupg pinentry-gtk2 graphviz
                   brightnessctl playerctl
                   sbcl
                   emacs-agda2-mode     ; bleh
                   lxappearance
                   zathura zathura-ps zathura-pdf-poppler zathura-djvu zathura-cb
                   telegram-desktop
                   keepassxc pavucontrol piper mpv ;; deadbeef
                   strawberry picard
                   audacity obs
                   krita gimp inkscape
                   libreoffice
                   gnucash (list gnucash "doc")
                   qtwayland
                   qemu virt-manager
                   (list transmission "gui") nicotine+
                   wine winetricks libiconv
                   firefox steam ;; discord
                   ;; TODO create multiple profiles with the appropriate Java versions such that I
                   ;; can simply point Prism Launcher to, say, ~/var/java/<version>/bin/java as
                   ;; appropriate.
                   openjdk17
                   prismlauncher
                   kubectl k9s
                   remmina
                   flatpak
                   toys))
   (services (cons* (service home-pipewire-service-type)
                    (service home-dbus-service-type)
                    (service home-niri-service-type)
                    (service home-syncthing-service-type)
                    (service home-nix-service-type
                      (home-nix-configuration
                       (options `((experimental-features "nix-command flakes")))))
                    (service home-gpg-agent-service-type
                      (home-gpg-agent-configuration
                       (pinentry-program (file-append pinentry-gtk2 "/bin/pinentry-gtk-2"))))
                    (simple-service 'well-hinted-fonts-service
                                    home-fontconfig-service-type
                                    (list
                                     '(fontconfig
                                       (dir "~/.guix-home/profile/share/fonts")
                                       (include (@ (prefix "xdg")) "fontconfig/well-hinted.conf"))))
                    (service home-emacs-server-service-type
                      (home-emacs-server-configuration
                       (package emacs-pgtk)))
                    (service home-fcitx5-service-type
                      (home-fcitx5-configuration
                       (addons (list fcitx5-anthy))
                       (wayland? #t)))
                    (simple-service 'my-environment-variables-service
                                    home-environment-variables-service-type
                                    '(("GUIX_PACKAGE_PATH" . "$HOME/src/guixisms/schemata")))
                    (service home-xdg-base-directories-service-type
                      (home-xdg-base-directories-configuration
                       (cache-home  "$HOME/tmp/cache")
                       (config-home "$HOME/lib/xdg")
                       (data-home   "$HOME/var/xdg/share")
                       (state-home  "$HOME/var/xdg/lib")))
                    (service home-xdg-user-directories-service-type
                      (home-xdg-user-directories-configuration
                       (desktop     "$HOME/doc/desktop")
                       (documents   "$HOME/doc")
                       (download    "$HOME/var/downloads")
                       (music       "$HOME/music")
                       (pictures    "$HOME/pic")
                       (publicshare "$HOME/doc/public")
                       (templates   "$HOME/lib/templates")
                       (videos      "$HOME/pic/videos")))
                    (simple-service 'profile.d-service
                                    home-shell-profile-service-type
                                    (list (plain-file "profile-prelude" ". ~/lib/prelude.sh; source_all ~/lib/profile.d")
                                          (plain-file "profile-guix" %source-guix-profile)))
                    (service home-bash-service-type
                      (home-bash-configuration
                        (bashrc (list (plain-file "bashrc-prelude" ". ~/lib/prelude.sh; source_all ~/lib/shrc.d")
                                      (plain-file "bashrc-direnv" "eval \"$(direnv hook bash)\"")))))
                    (service home-xdg-configuration-files-service-type
                      `(("xdg-desktop-portal/portals.conf" ,(local-file "portals.conf"))))
                    (service home-dotfiles-service-type
                      (home-dotfiles-configuration
                       (directories '("../../../../dotfiles"))
                       (layout 'stow)
                       (packages '("git" "sh" "niri" "foot" "fuzzel" "well-hinted"))
                       (excluded '("after.sh"))))
                    %base-home-services))))

home-config
