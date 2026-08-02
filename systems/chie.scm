(define-module (schemata systems chie)
  #:use-module (gnu)
  #:use-module (schemata systems common))

(use-service-modules containers cups desktop networking ssh sysctl vpn xorg)

(define-public chie
  (operating-system
    (inherit base-server)
    (host-name "chie")

    (services
     (cons* (zram-service "2G")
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
                               (allowed-ips '("10.1.0.5/32")))
                             (wireguard-peer
                               (name "eirin.riajuu.net")
                               (public-key "8+4olqRgVgdPxZCjFYanFnSv766Z/IXFRUxc9aA4e3U=")
                               (allowed-ips '("10.1.0.6/32")))))))
            (simple-service 'oci-provisioning
                            oci-service-type
                            (oci-extension
                             (containers (list (oci-container-configuration
                                                 (image "prom/prometheus")
                                                 (network "host")
                                                 (ports '(("9090" . "9090"))))
                                               (oci-container-configuration
                                                 (image "grafana/grafana")
                                                 (network "host")
                                                 (volumes '("/var/lib/grafana:/var/lib/grafana")))))))
            (service nftables-service-type
              (nftables-configuration
                (ruleset (local-file "chie/nftables.conf"))))
            (modify-services %server-services
              (sysctl-service-type
               config => (sysctl-configuration
                           (settings (cons* '("net.ipv4.ip_forward" . "1")
                                            %default-sysctl-settings)))))))

    (bootloader (bootloader-configuration
                  (bootloader grub-bootloader)
                  (targets (list "/dev/vda"))
                  (keyboard-layout my-keyboard)))
    (swap-devices (list (swap-space (target (uuid "bcddaad4-7d10-4062-8684-d744824eafab")))))
    (file-systems (cons* (file-system
                           (mount-point "/")
                           (device (uuid "5dd92744-9f9a-4824-b019-2095f4938150" 'ext4))
                           (type "ext4"))
                         %base-file-systems))))

chie
