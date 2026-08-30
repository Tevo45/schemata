(define-module (schemata systems tenshi)
  #:use-module (schemata systems common)
  #:use-module (nongnu packages linux)
  #:use-module (nongnu system linux-initrd)
  #:use-module (gnu services)
  #:use-module (gnu)
  #:use-module (guix))

(use-package-modules admin file-systems linux)
(use-service-modules nix xorg vpn samba networking linux shepherd desktop monitoring)

(define-public tenshi
  (operating-system
   (inherit base-workstation)
   (host-name "tenshi")
   (kernel linux)
   (initrd microcode-initrd)
   (firmware (list linux-firmware))

   (bootloader (bootloader-configuration
                (bootloader grub-efi-removable-bootloader)
                (targets '("/boot/efi"))))

   (file-systems (let* ((subvolume (lambda (label subvol mount-point)
                                     (file-system
                                       (device (file-system-label label))
                                       (mount-point mount-point)
                                       (type "btrfs")
                                       (options (alist->file-system-options
                                                 `(("compress-force" . "zstd")
                                                   ("subvol" . ,subvol)))))))

                        (remilia (lambda (share mount-point dependencies)
                                   (file-system
                                     (device (string-append "remilia.riajuu.net:" share))
                                     (mount-point mount-point)
                                     (type "nfs")
                                     (options (alist->file-system-options
                                               `(("vers" . "3")
                                                 "nolock"
                                                 "udp")))
                                     (shepherd-requirements '(home-network-online))
                                     (dependencies dependencies)
                                     (mount-may-fail? #t))))

                        ;; ugh
                        (vault                       (remilia "/vault" "/mnt/vault" (list)))
                        (vault/home                  (remilia "/vault/home" "/mnt/vault/home" (list vault)))
                        (vault/backup                (remilia "/vault/backup" "/mnt/vault/backup" (list vault)))
                        (vault/backup/blanc          (remilia "/vault/backup/blanc" "/mnt/vault/backup/blanc" (list vault/backup)))
                        (vault/backup/blanc/old-home (remilia "/vault/backup/blanc/old-home" "/mnt/vault/backup/blanc/old-home" (list vault/backup/blanc))))
                   (cons* (subvolume "Guix" "@guix" "/")
                          (subvolume "Guix" "@home" "/home")
                          (subvolume "Guix" "@gnu"  "/gnu")
                          (subvolume "Guix" "@nix"  "/nix")

                          vault
                          vault/home
                          vault/backup
                          vault/backup/blanc
                          vault/backup/blanc/old-home

                          (remilia "/cellar" "/mnt/cellar" (list))

                          (file-system
                            (device "eirin.riajuu.net:/capsule")
                            (mount-point "/mnt/capsule")
                            (type "nfs")
                            (shepherd-requirements '(home-network-online))
                            (mount-may-fail? #t))

                          (file-system
                           (device (uuid "0b348ba2-2a03-43c3-b0d5-49ea581d122b"))
                           (mount-point "/mnt/hdd")
                           (type "btrfs")
                           (options (alist->file-system-options
                                     '(("compress-force" . "zstd")))))

                          (file-system
                            (device (file-system-label "ESP"))
                            (mount-point "/boot/efi")
                            (type "vfat"))

                          %base-file-systems)))

   (users (cons* (user-account
                  (name "tevo")
                  (comment "Tevo")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio" "video" "kvm" "docker")))

                 (user-account
                  (name "gmc")
                  (comment "Giovanni")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio"
                                          "video" "kvm" "docker")))

                 %base-user-accounts))

   (services (cons* (zram-service "16G")
                    (service nix-service-type)
                    (service wireguard-service-type
                      (wireguard-configuration
                        (addresses '("10.1.0.3/24"))
                        (peers (list (wireguard-peer
                                       (name "hana.riajuu.net")
                                       (public-key "7Iag6g3J5G/mdT+LwCAEol+s0asvt6uDXvWRnV+McWM=")
                                       (allowed-ips '("10.1.0.0/24"))
                                       (endpoint "hana.riajuu.net:4433")
                                       (keep-alive 25))
                                     (wireguard-peer
                                       (name "chie.riajuu.net")
                                       (public-key "oomfQp8tJn/m+274mPnD6YpY3upog7RcoJ6IYzXPx2g=")
                                       (allowed-ips '("10.1.0.0/24"))
                                       (endpoint "chie.riajuu.net:51820")
                                       (keep-alive 25))))))
                    ;; Avoids large packets being dropped when sent through the Wireguard interface
                    (simple-service 'set-wireguard-wg0-mtu shepherd-root-service-type
                                    (list (shepherd-service
                                            (provision '(wireguard-wg0-mtu))
                                            (requirement '(wireguard-wg0))
                                            (start #~(lambda _ (invoke #$(file-append iproute "bin/ip") "link" "set" "dev" "wg0" "mtu" "1280")))
                                            (one-shot? #t))))
                    (simple-service 'home-network-online shepherd-root-service-type
                                    (list (shepherd-service
                                           (requirement '(networking))
                                           (provision '(home-network-online))
                                           (documentation "Wait for the network to come up, and check whether this is my home network.")
                                           (start #~(lambda _
                                                     (let loop ((attempts 30))
                                                       (let ((result (system "/run/setuid-programs/ping -qc1 -W1 eirin.riajuu.net")))
                                                         (cond ((zero? (status:exit-val result)))
                                                               ((positive? attempts)
                                                                (sleep 1)
                                                                (loop (- attempts 1)))
                                                               (else
                                                                (format (current-error-port) "Eirin failed to respond, assuming this is not the home network.")
                                                                #f)))))))))
                    (service samba-service-type
                      (samba-configuration
                       (enable-smbd? #t)
                       (enable-nmbd? #t)
                       (config-file (local-file "tenshi/samba.conf"))))
                    (service inetd-service-type
                      (inetd-configuration
                       (entries (list (inetd-entry
                                       (name "telnet")
                                       (socket-type 'stream)
                                       (protocol "tcp")
                                       (wait? #f)
                                       (user "root")
                                       (program (file-append inetutils "/libexec/telnetd")))))))
                    (service prometheus-node-exporter-service-type)
                    (simple-service
                     'nonguix-substitutes guix-service-type
                     (guix-extension
                      (authorized-keys (list (local-file "./non-guix.pub")))
                      (substitute-urls (list "https://substitutes.nonguix.org"))))
                    (modify-services %workstation-services
                      (delete console-font-service-type))))))

tenshi
