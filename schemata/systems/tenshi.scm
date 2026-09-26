(define-module (schemata systems tenshi)
  #:use-module (schemata systems common)
  #:use-module (nongnu packages linux)
  #:use-module (nongnu system linux-initrd)
  #:use-module (gnu services)
  #:use-module (gnu)
  #:use-module (guix))

(use-package-modules admin file-systems linux)
(use-service-modules nix xorg vpn samba networking linux shepherd desktop monitoring nfs cuirass)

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
                    (simple-service 'home-network-online?
                                    shepherd-root-service-type
                                    (list (shepherd-service
                                           (requirement '(networking))
                                           (provision '(home-network-online))
                                           (documentation "Wait for the network to come up, and check whether this is my home network.")
                                           (start (make-host-poller 30 "eirin.riajuu.net")))))
                    (service samba-service-type
                      (samba-configuration
                       (enable-smbd? #t)
                       (enable-nmbd? #t)
                       (config-file (local-file "tenshi/samba.conf"))))
                    (service inetd-service-type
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
                                          (stream-and-dgram "time")
                                          (list (inetd-entry
                                                 (name "telnet")
                                                 (socket-type 'stream)
                                                 (protocol "tcp")
                                                 (wait? #f)
                                                 (user "root")
                                                 (program (file-append inetutils "/libexec/telnetd")))))))))
                    (service rpcbind-service-type)
                    (simple-service 'vlm-hosts
                                    hosts-service-type
                                    (list (host "10.0.1.1" "toori")
                                          (host "10.0.1.2" "nue")))
                    (service prometheus-node-exporter-service-type)
                    (service cuirass-remote-worker-service-type
                      (cuirass-remote-worker-configuration))
                    (simple-service 'eirin-substitutes
                                    guix-service-type
                                    (guix-extension
                                     (authorized-keys (list (local-file "./eirin.pub")))
                                     (substitute-urls (list "http://substitutes.riajuu.net"))))
                    (simple-service 'nonguix-substitutes
                                    guix-service-type
                                    (guix-extension
                                     (authorized-keys (list (local-file "./non-guix.pub")))
                                     (substitute-urls (list "https://substitutes.nonguix.org"))))
                    (modify-services %workstation-services
                      (delete console-font-service-type))))))

tenshi
