(define-module (schemata systems alice)
  #:use-module (schemata systems common)
  #:use-module (schemata packages genera)
  #:use-module (gnu)
  #:use-module (guix))

(use-service-modules desktop networking xorg)
(use-package-modules lisp wm)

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
"))))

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
                (menu-entries            ; no os-prober?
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

   (swap-devices (list ;; (swap-space
                  ;;  (target "/@swap/swapfile")
                  ;;  (dependencies
                  ;;   (filter
                  ;;    (file-system-mount-point-predicate "/@swap")
                  ;;    file-systems)))
                  ))

   (kernel-arguments (cons* ;; "resume=/@swap/swapfile"
                      ;; ;; TODO calculate automatically
                      ;; "resume_offset=10397093"
                      %default-kernel-arguments))

   (packages (cons* sbcl stumpwm (list stumpwm "lib")
                    jjachemich-vlm
                    %workstation-packages))

   (services (cons* (service gdm-service-type
                             (gdm-configuration
                              (xorg-configuration alice-xorg)))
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
                     (map (lambda (tty)
                            (service kmscon-service-type
                                     (kmscon-configuration
                                      (virtual-terminal tty)
                                      (keyboard-layout my-keyboard)
                                      (font-size 10))))
                          (list "tty1" "tty2" "tty3"
                                "tty4" "tty5" "tty6"))
                     (modify-services
                      %workstation-services
                      (delete gdm-service-type)
                      (delete mingetty-service-type)
                      (delete console-font-service-type)
                      (delete network-manager-service-type)))))))

alice
