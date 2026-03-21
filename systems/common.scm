(define-module (schemata systems common)
  #:use-module (schemata packages fonts)
  #:use-module (gnu)
  #:use-module (gnu services)
  #:use-module (gnu system setuid)
  #:use-module (guix))

(use-service-modules desktop xorg networking nfs linux dbus docker ssh)
(use-package-modules bootloaders certs emacs emacs-xyz xorg databases
                     fonts fontutils ssh plan9 autotools chromium
                     web-browsers gnome)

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
         font-adobe-source-sans font-adobe-source-serif
         font-inconsolata font-inconsolata-lgc font-go
         ;; ungoogled-chromium
         openssh drawterm
         xorg-server xterm
         gnu-make
         recutils ; surprised it isn't on %base-packages
         ;; nss-certs
         %base-packages))

(define-public %workstation-services
  (cons* (service startx-command-service-type my-xorg)
         (service zram-device-service-type
           (zram-device-configuration
            (size "8G") ; TODO base on machine RAM
            (compression-algorithm 'zstd)
            (priority 32767)))
         (service containerd-service-type)
         (service docker-service-type)
         (service openssh-service-type)
         (simple-service 'ratbagd dbus-root-service-type (list libratbag))
         (simple-service
          'guix-moe guix-service-type
          (guix-extension
           (authorized-keys
            (list (plain-file "guix-moe-old.pub"
                              "(public-key (ecc (curve Ed25519) (q #374EC58F5F2EC0412431723AF2D527AD626B049D657B5633AAAEBC694F3E33F9#)))")
                  ;; New key since 2025-10-29.
                  (plain-file "guix-moe.pub"
                              "(public-key (ecc (curve Ed25519) (q #552F670D5005D7EB6ACF05284A1066E52156B51D75DE3EBD3030CD046675D543#)))")))
           (substitute-urls
            '("https://cache-cdn.guix.moe"))))
         (modify-services
             %desktop-services
           (delete gdm-service-type))))

(define-public %workstation-users
  (cons* (user-account
          (name "tevo")
          (comment "Tevo")
          (group "users")
          (supplementary-groups '("wheel" "netdev" "audio"
                                  "video" "kvm" "docker")))
         %base-user-accounts))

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

   (users %workstation-users)

   (packages %workstation-packages)
   (services %workstation-services)

   ;; For mDNS .local names
   (name-service-switch %mdns-host-lookup-nss)))

base-workstation
