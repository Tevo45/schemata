(define-module (schemata systems chie)
  #:use-module (gnu))

(use-service-modules cups desktop networking ssh sysctl vpn xorg)

(define %nftables-configuration
  "
table ip nat {
  chain prerouting {
    type nat hook prerouting priority -100;
    tcp dport 25565 dnat to 10.1.0.3:25565
    udp dport 25565 dnat to 10.1.0.3
:25565
  }

  chain postrouting {
    type nat hook postrouting priority 100;
    masquerade
  }
}
")

(define-public chie
  (operating-system
   (locale "en_US.utf8")
   (timezone "UTC")
   (keyboard-layout (keyboard-layout "us" "altgr-intl" #:options '("ctrl:nocaps")))
   (host-name "chie.riajuu.net")

   (sudoers-file
    (plain-file "sudoers"
		        (string-append
                 (plain-file-content %sudoers-specification)
				 (format #f "tevo ALL = NOPASSWD: ALL~%"))))

   (users (cons* (user-account
                  (name "tevo")
                  (comment "Tevo")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio" "video" "kvm")))
                 %base-user-accounts))

   (services
    (cons* (service openssh-service-type)
           (service dhcpcd-service-type)
           (service ntp-service-type)
           (service wireguard-service-type
             (wireguard-configuration
              (addresses '("10.1.0.4/32"))
              (peers (list (wireguard-peer
                            (name "tenshi.riajuu.net")
                            (public-key "6fDmgPMOM6Vqva6zsh8/MNwG35ykJEAGKsgY1PCr8lc=")
                            (allowed-ips '("10.1.0.3/32")))
                           (wireguard-peer
                            (name "gmc.riajuu.net")
                            (public-key "RhN2suc5Fu1MWk1Qe/szN0PQaZgpC2O5BCKXEoqaHmI=")
                            (allowed-ips '("10.1.0.5/32")))))))
           (service nftables-service-type
             (nftables-configuration
              (ruleset (plain-file "nftables.conf" %nftables-configuration))))
           (modify-services %base-services
             (sysctl-service-type
              config => (sysctl-configuration
                         (settings (cons* '("net.ipv4.ip_forward" . "1")
                                          %default-sysctl-settings))))
             (guix-service-type
              config => (guix-configuration
                         (inherit config)
                         (authorized-keys
                          (cons* (local-file "/etc/guix/signing-key.pub")
                                 %default-authorized-guix-keys)))))))

   (bootloader (bootloader-configuration
                (bootloader grub-bootloader)
                (targets (list "/dev/vda"))
                (keyboard-layout keyboard-layout)))
   (swap-devices (list (swap-space (target (uuid "bcddaad4-7d10-4062-8684-d744824eafab")))))
   (file-systems (cons* (file-system
                         (mount-point "/")
                         (device (uuid "5dd92744-9f9a-4824-b019-2095f4938150" 'ext4))
                         (type "ext4"))
                        %base-file-systems))))

chie
