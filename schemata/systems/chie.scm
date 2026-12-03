(define-module (schemata systems chie)
  #:use-module (gnu)
  #:use-module (gnu packages linux)
  #:use-module (gnu services containers)
  #:use-module (gnu services cups)
  #:use-module (gnu services desktop)
  #:use-module (gnu services dns)
  #:use-module (gnu services messaging)
  #:use-module (gnu services monitoring)
  #:use-module (gnu services networking)
  #:use-module (gnu services shepherd)
  #:use-module (gnu services ssh)
  #:use-module (gnu services sysctl)
  #:use-module (gnu services vpn)
  #:use-module (gnu services xorg)
  #:use-module (schemata systems common))

(define-public chie
  (operating-system
    (inherit base-server)
    (host-name "chie")

    (users (cons* (user-account
                   (name "tevo")
                   (comment "Tevo")
                   (group "users")
                   (supplementary-groups '("wheel" "netdev" "audio" "video" "kvm" "docker")))

                  (user-account
                   (name "dysu")
                   (comment "Pedro")
                   (group "users")
                   (supplementary-groups '("wheel" "netdev" "audio" "video" "kvm" "docker")))

                  %base-user-accounts))

    (services
     (cons* (zram-service "2G")
            (service wireguard-service-type
              (wireguard-configuration
                (addresses '("10.1.0.2/32" "fd00:dead:cafe:ffff::2/128"))
                (peers (list (wireguard-peer
                              (name "kuroneko.riajuu.net")
                              (public-key "wRMf3MGhD5PH+vNvC8CVIYYeaq8aZRQ555p1AvWIagM=")
                              (allowed-ips '("10.1.0.1/32" "10.0.0.0/24"
                                             "fd00:dead:cafe:ffff::1/128" "fd00:dead:cafe::/64")))
                             (wireguard-peer
                              (name "hana.riajuu.net")
                              (public-key "7Iag6g3J5G/mdT+LwCAEol+s0asvt6uDXvWRnV+McWM=")
                              (allowed-ips '("10.1.0.3/32"
                                             "fd00:dead:cafe:ffff::3/128")))
                             (wireguard-peer
                              (name "shizuka.riajuu.net")
                              (public-key "rW4ma7tHvsstZa6u9MnLlNLKJyRAJDj9nf+VkSS7a1s=")
                              (allowed-ips '("10.1.0.4/32"
                                             "fd00:dead:cafe:ffff::4/128")))
                             (wireguard-peer
                              (name "pedro.riajuu.net")
                              (public-key "d5snwom+DGypE2i+F/7S1Wmc+u3Z2enzWzHyME912Fk=")
                              (allowed-ips '("10.1.0.5/32"
                                             "fd00:dead:cafe:ffff::5/128")))
                             (wireguard-peer
                              (name "alice.riajuu.net")
                              (public-key "42ALT6rpd27F9qPrrSGtp2+079w3uUL6dcbEcqBX9hA=")
                              (allowed-ips '("10.1.0.6/32"
                                             "fd00:dead:cafe:ffff::6/128")))))))
            (simple-service 'set-wireguard-wg0-mtu
                           shepherd-root-service-type
                           (list (shepherd-service
                                  (provision '(wireguard-wg0-mtu))
                                  (requirement '(wireguard-wg0))
                                  (start #~(lambda _ (invoke #$(file-append iproute "/sbin/ip") "link" "set" "dev" "wg0" "mtu" "1280")))
                                  (one-shot? #t))))
            (service nftables-service-type
              (nftables-configuration
               (ruleset (local-file "chie/nftables.conf"))))
            (service unbound-service-type
              (unbound-configuration
               (server (unbound-server
                        (interface '("127.0.0.1"))
                        (extra-options '((private-domain . "riajuu.net")
                                         (domain-insecure . "riajuu.net")))))
               (forward-zone (list (unbound-zone
                                    (name "riajuu.net.")
                                    (forward-addr '("10.0.0.2"))
                                    (extra-options '((forward-first . "yes"))))))))
            (service prometheus-node-exporter-service-type)
            (simple-service 'oci-provisioning
                            oci-service-type
                            (oci-extension
                             (containers (list (oci-container-configuration
                                                (image "cmyk-ux/noveau-ss")
                                                (network "host")
                                                (provision "noveau-ss")
                                                (log-file "/var/log/noveau-ss")
                                                (extra-arguments (list "--env-file" "/etc/noveau-ss/env")))
                                               (oci-container-configuration
                                                (image "livekit/livekit-server:v1.13.11")
                                                (network "host")
                                                (provision "livekit")
                                                (volumes `((,(local-file "chie/livekit.yaml") . "/etc/livekit.yaml")))
                                                (extra-arguments (list "--env-file" "/etc/livekit/env")))
                                               ;; TODO: replace with nginx
                                               (oci-container-configuration
                                                (image "docker.io/caddy:2")
                                                (network "host")
                                                (provision "caddy")
                                                (environment `(("DOMAIN" . "noveau.riajuu.net")))
                                                (volumes `((,(local-file "chie/Caddyfile") . "/etc/caddy/Caddyfile")
                                                           ("caddy-data"   . "/data")
                                                           ("caddy-config" . "/config"))))))))
            (simple-service 'eirin-signing-key
                            guix-service-type
                            (guix-extension
                             (authorized-keys (list (local-file "./eirin.pub")))))
            (service wireguard-service-type
              (wireguard-configuration
               (interface "wg-noveau")
               (addresses '("10.42.0.1/32"))
               (port 51821)o
               (private-key "/etc/wireguard/wg-noveau.key")
               (peers (list (wireguard-peer
                             (name "noveau")
                             (public-key "DZzgDAQTlbj78ZV618YzOsFT7X/W7jerL67IGJlMUG8=")
                             (allowed-ips '("10.42.0.2/32")))))))
            (simple-service 'set-wireguard-wg-noveau-mtu
                            shepherd-root-service-type
                            (list (shepherd-service
                                   (provision '(wireguard-wg-noveau-mtu))
                                   (requirement '(wireguard-wg-noveau))
                                   (start #~(lambda _ (invoke #$(file-append iproute "/sbin/ip") "link" "set" "dev" "wg-noveau" "mtu" "1280")))
                                   (one-shot? #t))))
            (modify-services %server-services
              (dhcpcd-service-type
               config => (dhcpcd-configuration
                          (inherit config)
                          (no-option '("nd_rdnss"
                                       "domain_name_servers"
                                       "dhcp6_name_servers"
                                       "domain_name"
                                       "domain_search"))
                          (static '("domain_name_servers=127.0.0.1"))))
              (sysctl-service-type
               config => (sysctl-configuration
                          (settings (cons* '("net.ipv4.ip_forward" . "1")
                                           '("net.ipv6.conf.all.forwarding" . "1")
                                           ;; TODO: move this (and Llivekit itself) to it's own service
                                           '("net.core.rmem_max" . "16777216")
                                           '("net.core.wmem_max" . "16777216")
                                           '("net.core.rmem_default" . "4194304")
                                           '("net.core.wmem_default" . "1048576")
                                           '("net.core.netdev_max_backlog" . "10000")
                                            %default-sysctl-settings)))))))

   (sudoers-file
     (plain-file "sudoers"
                 (string-append
                  (plain-file-content %sudoers-specification)
				  (format #f "tevo ALL = NOPASSWD: ALL~%")
                  (format #f "dysu ALL = NOPASSWD: ALL~%"))))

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
