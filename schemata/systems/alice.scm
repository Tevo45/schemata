(define-module (schemata systems alice)
  #:use-module (schemata systems common)
  #:use-module (gnu services)
  #:use-module (gnu)
  #:use-module (guix))

(use-package-modules admin file-systems linux)
(use-service-modules nix xorg vpn samba networking linux shepherd desktop monitoring nfs cuirass)

(define (unsplice x)
  (if (not (unspecified? x)) (list x) '())) ; thanks scheme

(define-public alice
  (operating-system
    (inherit base-workstation)
    (host-name "alice")

    (bootloader (bootloader-configuration
		         (bootloader grub-bootloader)
		         (targets '("/dev/sda"))))

    (file-systems (let* ((subvolume (lambda (label subvol mount-point)
				                      (file-system
				                        (device (file-system-label label))
				                        (mount-point mount-point)
				                        (type "btrfs")
				                        (options (alist->file-system-options
						                          `(("compress-force" . "zstd")
						                            ,@(unsplice (when subvol `("subvol" . ,subvol))))))))))
		            (cons* (subvolume "Guix" "@guix" "/")
			               (subvolume "Guix" "@home" "/home")
			               (subvolume "Guix" "@gnu"  "/gnu")
			               (subvolume "Guix" "@nix"  "/nix")

                           (subvolume "Guix" #f "/mnt/root")

			               %base-file-systems)))

    (users (cons* (user-account
		           (name "tevo")
		           (comment "Tevo")
		           (group "users")
		           (supplementary-groups '("wheel" "netdev" "audio" "video" "kvm" "docker")))

		          %base-user-accounts))

    (services (cons* (zram-service "24G")
		             (service nix-service-type)
		             (service prometheus-node-exporter-service-type)
                     ;; TODO: nmconnection-service-type?
                     (simple-service 'wireguard-nmconnection
                                     activation-service-type
                                     (with-imported-modules '((guix build utils))
                                       #~(begin
                                           (use-modules (guix build utils)
                                                        (ice-9 rdelim))
                                           (let ((template #$(local-file "alice/WireGuard.nmconnection"))
                                                 (target "/etc/NetworkManager/system-connections/WireGuard.nmconnection")
                                                 (key (call-with-input-file "/etc/wireguard/private.key"
                                                        (lambda (f) (read-line f)))))
                                             (mkdir-p (dirname target))
                                             (copy-file template target)
                                             (substitute* target
                                               (("@@PRIVATE-KEY@@") key))
                                             (chmod target #o600)
                                             (chown target 0 0)))))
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
		             %workstation-services))))

alice
