(define-module (schemata systems common)
  #:use-module (schemata packages fonts)
  #:use-module (gnu)
  #:use-module (gnu system setuid)
  #:use-module (guix))

(use-service-modules desktop xorg networking nfs linux)
(use-package-modules bootloaders certs emacs emacs-xyz xorg databases
                     fonts fontutils ssh plan9 autotools chromium
                     web-browsers)

(define-public my-keyboard
  (keyboard-layout "us" "altgr-intl" #:options '("ctrl:nocaps")))

(define-public my-xorg
  (xorg-configuration
   (keyboard-layout my-keyboard)))

(define-public %genera-services
  (list (service inetd-service-type
                 (inetd-configuration
                  (entries (let ((stream-and-dgram
                                  (lambda (service)
                                    (map (lambda (type protocol)
                                           (inetd-entry
                                            (name service)
                                            (socket-type type)
                                            (protocol protocol)
                                            (wait? #f)
                                            (user "nobody")))
                                         '(stream dgram)
                                         '("tcp" "udp")))))
                             (append (stream-and-dgram "daytime")
                                     (stream-and-dgram "time"))))))
        (service nfs-service-type
                 (nfs-configuration
                  (nfs-versions '("2.0" "3.0"))
                  (exports
                   '(("/" ; !!!
                      "*(rw,sync,no_root_squash,no_subtree_check)")
                     ("/home"
                      "*(rw,sync,no_root_squash,no_subtree_check)")))
                  (nfsd-udp? #t)))))

(define-public %workstation-packages
  (cons* emacs emacs-guix
         font-adobe-source-han-sans font-adobe-source-code-pro
         font-adobe-source-sans-pro font-adobe-source-serif-pro
         font-inconsolata font-inconsolata-lgc font-go
         ungoogled-chromium nyxt
         openssh drawterm
         xterm
         gnu-make
         recutils ; surprised it isn't on %base-packages
         nss-certs
         %base-packages))

(define-public %workstation-services
  (cons* (service enlightenment-desktop-service-type)
         ;; slim is janky, lightdm doesn't work, plain startx
         ;; doesn't work; do we have anything else?
         (service gdm-service-type
                  (gdm-configuration
                   (xorg-configuration my-xorg)))
         (service zram-device-service-type
                  (zram-device-configuration
                   (size "8G") ; TODO base on machine RAM
                   (compression-algorithm 'zstd)
                   (priority 32767)))
         (modify-services
          %desktop-services
          (delete gdm-service-type))))

(define-public base-workstation
  (operating-system
   (host-name "amnesiac")
   (timezone "UTC")
   (locale "en_US.utf8")

   (keyboard-layout my-keyboard)

   (bootloader (bootloader-configuration
                (bootloader grub-efi-bootloader)
                (targets '("/boot/efi"))
                (keyboard-layout my-keyboard)))

   (file-systems %base-file-systems)

   (users (cons* (user-account
                  (name "tevo")
                  (comment "Tevo")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio"
                                          "video" "kvm")))
                 %base-user-accounts))

   (packages %workstation-packages)
   (services %workstation-services)

   ;; For mDNS .local names
   (name-service-switch %mdns-host-lookup-nss)))

base-workstation
