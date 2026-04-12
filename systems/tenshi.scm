(define-module (schemata systems tenshi)
  #:use-module (schemata systems common)
  #:use-module (nongnu packages linux)
  #:use-module (nongnu system linux-initrd)
  #:use-module (gnu services)
  #:use-module (gnu)
  #:use-module (guix))

(use-package-modules admin file-systems)
(use-service-modules nix xorg vpn samba networking linux shepherd)

(define %my-kernel linux)

(define %my-zfs
  (package
   (inherit zfs)
   (arguments (cons* #:linux %my-kernel
                     (package-arguments zfs)))))

;; stolen from reddit.com/r/GUIX/comments/s7qu25/guide_using_zfs_on_guix/
(define zfs-shepherd-services
  (let ((zpool (file-append %my-zfs "/sbin/zpool"))
        (zfs (file-append %my-zfs "/sbin/zfs"))
        (scheme-modules `((srfi srfi-1) (srfi srfi-34) (srfi srfi-35) (rnrs io ports) ,@%default-modules)))
    (define zfs-scan
      (shepherd-service
       (provision '(zfs-scan))
       (documentation "Scans for ZFS pools.")
       (requirement '(kernel-module-loader udev))
       (modules scheme-modules)
       (start #~(lambda _ (invoke/quiet #$zpool "import" "-a" "-N")))
       (stop #~(const #f))))
    (define zfs-automount
      (shepherd-service
       (provision '(zfs-automount))
       (documentation "Automounts ZFS data sets.")
       (requirement '(zfs-scan))
       (modules scheme-modules)
       (start #~(lambda _ (with-output-to-port (current-error-port) (lambda () (invoke #$zfs "mount" "-a" "-l")))))
       (stop #~(lambda _ (chdir "/") (invoke/quiet #$zfs "unmount" "-a" "-f") #f))))
    (list zfs-scan zfs-automount)))

(define-public tenshi
  (operating-system
   (inherit base-workstation)
   (host-name "tenshi")
   (kernel %my-kernel)
   (initrd microcode-initrd)
   (firmware (list linux-firmware))
   (kernel-loadable-modules `((,%my-zfs "module")))

   (bootloader (bootloader-configuration
                (bootloader grub-efi-bootloader)
                (targets '("/boot/efi"))))

   (file-systems (let ((subvolume (lambda (subvol mount-point)
                                    (file-system
                                     (device (file-system-label "Guix"))
                                     (mount-point mount-point)
                                     (type "btrfs")
                                     (options (alist->file-system-options
                                               `(("compress-force" . "zstd")
                                                 ("subvol" . ,subvol))))))))
                   (cons* (subvolume "@guix" "/")
                          (subvolume "@home" "/home")
                          (subvolume "@gnu"  "/gnu")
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
                  (name "gmc")
                  (comment "Giovanni")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio"
                                          "video" "kvm" "docker")))

                 %common-users))

   (packages (cons* %my-zfs %workstation-packages))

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
                    (simple-service 'set-wireguard-wg0-mtu
                                    shepherd-root-service-type
                                    (list (shepherd-service
                                            (provision '(wireguard-wg0-mtu))
                                            (requirement '(wireguard-wg0))
                                            (start #~(lambda _ (invoke (file-append iproute "bin/ip") "link" "set" "dev" "wg0" "mtu" "1280")))
                                            (one-shot? #t))))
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
                    ;; TODO `zfs-service-type`?
                    (simple-service
                     'zfs-loader kernel-module-loader-service-type
                     (list "zfs"))
                    ;; (simple-service
                    ;;  'zfs-shepherd-services shepherd-root-service-type
                    ;;  zfs-shepherd-services)
                    ;; (simple-service
                    ;;  'zfs-sheperd-services-user-processes user-processes-service-type
                    ;;  '(zfs-automount))
                    (simple-service
                     'nonguix-substitutes guix-service-type
                     (guix-extension
                      (authorized-keys (list (local-file "./non-guix.pub")))
                      (substitute-urls (list "https://substitutes.nonguix.org"))))
                    (modify-services %workstation-services
                      (delete console-font-service-type))))))

tenshi
