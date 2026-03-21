(define-module (schemata systems tenshi)
  #:use-module (schemata systems common)
  #:use-module (nongnu packages linux)
  #:use-module (nongnu system linux-initrd)
  #:use-module (gnu)
  #:use-module (guix))

(use-service-modules xorg vpn)

(define-public tenshi
  (operating-system
   (inherit base-workstation)
   (host-name "tenshi")
   (kernel linux)
   (initrd microcode-initrd)
   (firmware (list linux-firmware))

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

                 %workstation-users))

   (services (cons* (service xorg-server-service-type my-xorg)
                    (service mingetty-service-type
                      (mingetty-configuration
                       (tty "tty11")))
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
                    (modify-services %workstation-services
                      (delete console-font-service-type)
		              (guix-service-type
                       config => (guix-configuration
				                  (inherit config)
				                  (substitute-urls
				                   (cons* "https://substitutes.nonguix.org"
					                      %default-substitute-urls))
				                  (authorized-keys
				                   (cons* (local-file "./non-guix.pub")
					                      %default-authorized-guix-keys)))))))))

tenshi
