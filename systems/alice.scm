(define-module (schemata systems alice)
  #:use-module (schemata systems common)
  #:use-module (schemata packages gtk2)
  #:use-module (schemata packages genera)
  #:use-module (schemata packages themes)
  #:use-module (gnu)
  #:use-module (guix)
  #:use-module (guix gexp)
  #:use-module (guix derivations)
  #:use-module (gnu system setuid))

(use-service-modules desktop networking xorg)
(use-package-modules lisp wm gnustep lxde emacs gnome pulseaudio
                     xorg xdisorg commencement gcc gl video messaging)

(define alice-xorg
  (xorg-configuration
   (inherit my-xorg)
   (extra-config '("
Section \"Monitor\"
  Identifier \"LVDS-1\"
  Option \"Primary\" \"true\"
EndSection

Section \"Monitor\"
  Identifier \"VGA-1\"
  Modeline \"1280x960_70.00\"  120.00  1280 1368 1496 1712  960 963 967 1002 -hsync +vsync
  Option \"PreferredMode\" \"1280x960_70.00\"
  Option \"LeftOf\" \"LVDS-1\"
EndSection

Section \"Device\"
  Identifier \"Intel Graphics\"
  Driver \"intel\"
  Option \"TearFree\" \"true\"
EndSection
"))))

(define exec-wrapper
  (let ((wrapper (local-file "exec-wrapper.c"))
        (toolchain gcc-toolchain))
    (lambda (target)
      (computed-file
       "exec-wrapper"
       (with-imported-modules
        '((guix build utils))
        #~(begin
            (use-modules (guix build utils))
            (setenv "PATH" #$(file-append toolchain "/bin"))
            (setenv "LIBRARY_PATH"
                    #$(file-append toolchain "/lib"))
            (invoke #$(file-append toolchain "/bin/gcc") "-o"
                    #$output #$wrapper
                    (string-append "-DWRAPPED_FILE="
                                   #$target))))))))

(define-public alice
  (operating-system
   (inherit base-workstation)
   (host-name "alice")
   
   (bootloader (bootloader-configuration
                (bootloader grub-bootloader)
                (targets '("/dev/sda"))
                (theme (grub-theme
                        (inherit (grub-theme))
                        ;; It won't modeset either way :(
                        (gfxmode '("1366x768x32" "auto"))))
                (menu-entries ; no os-prober?
                 (list (menu-entry
                        (label "Windows")
                        (chain-loader "(hd0,msdos1)+1"))
                       (menu-entry
                        (label "Haiku")
                        (chain-loader "(hd0,msdos4)+1"))))))

   (file-systems (let ((btrfs-partition
                        (lambda (subvol mount-point)
                          (file-system
                           (device (file-system-label "Linux"))
                           (mount-point mount-point)
                           (type "btrfs")
                           (options (alist->file-system-options
                                     `(("compress" . "zstd")
                                       ("subvol" . ,subvol))))))))
                   (cons* (btrfs-partition "@guix" "/")
                          (btrfs-partition "@home" "/home")
                          (btrfs-partition "@swap" "/@swap")
                          %base-file-systems)))

   (packages (cons* windowmaker wmclock wmamixer
                    lxappearance
                    jjachemich-vlm
                    emacs-gtk2 sx
                    mist-redmond-green old-gnome2-icon-theme
                    gtk-theme-raleigh hicolor-icon-theme
                    pavucontrol arandr spacefm-gtk2 mpv hexchat
                    (filter (lambda (pkg) (not (eq? pkg emacs)))
                            %workstation-packages)))

   (services (cons* (service xorg-server-service-type alice-xorg)
                    (service mingetty-service-type
                             (mingetty-configuration
                              (tty "tty11")))
                    ;; Sometimes bellatrix falls over
                    (service static-networking-service-type
                             (list (static-networking
                                    (addresses
                                     (list (network-address
                                            (device "enp0s25")
                                            (value "10.0.0.156/24"))))
                                    (routes
                                     (list (network-route
                                            (destination "default")
                                            (gateway "10.0.0.1"))))
                                    (name-servers
                                     (list "10.0.0.127"
                                           "10.0.0.210")))))
                    (append
                     %genera-services
                     ;; (map (lambda (tty)
                     ;;        (service kmscon-service-type
                     ;;                 (kmscon-configuration
                     ;;                  (virtual-terminal tty)
                     ;;                  (keyboard-layout my-keyboard)
                     ;;                  (font-size 10))))
                     ;;      (list "tty1" "tty2" "tty3"
                     ;;            "tty4" "tty5" "tty6"))
                     (modify-services
                      %workstation-services
                      (delete gdm-service-type)
                      ;; (delete mingetty-service-type)
                      (delete console-font-service-type)
                      (delete network-manager-service-type)))))))

alice
