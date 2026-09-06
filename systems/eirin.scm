(define-module (schemata systems eirin)
  #:use-module (gnu packages admin)
  #:use-module (gnu services base)
  #:use-module (gnu services containers)
  #:use-module (gnu packages databases)
  #:use-module (gnu services dns)
  #:use-module (gnu services file-sharing)
  #:use-module (gnu packages linux)
  #:use-module (gnu services monitoring)
  #:use-module (gnu services networking)
  #:use-module (gnu services nfs)
  #:use-module (gnu services samba)
  #:use-module (gnu services shepherd)
  #:use-module (gnu services sysctl)
  #:use-module (gnu services virtualization)
  #:use-module (gnu services vpn)
  #:use-module (gnu services web)
  #:use-module (gnu services)
  #:use-module (gnu)
  #:use-module (guix)
  #:use-module (schemata systems common))

(define-public eirin
  (operating-system
   (inherit base-server)
   (host-name "eirin")

   (users (cons* (user-account
                  (name "tevo")
                  (comment "Tevo")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio" "video"
                                          "kvm" "docker" "libvirt" "transmission")))

                 (user-account
                  (name "gmc")
                  (comment "Giovanni")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio"
                                          "video" "kvm" "docker" "libvirt"
                                          "transmission")))

                 %base-user-accounts))

   (services
    (cons* (zram-service "32G")
           (service static-networking-service-type
             (list (static-networking
                    (links (list (network-link
                                  (name "br0")
                                  (type 'bridge)
                                  (arguments '()))
                                 (network-link
                                  (mac-address "0a:e0:af:a0:0b:4e")
                                  (arguments '((master . "br0")
                                               (up . #t))))))
                    (addresses (list (network-address
                                      (device "br0")
                                      (value "10.0.0.2/24"))
                                     (network-address
                                      (device "br0")
                                      (value "fd00:dead:cafe::2/64"))))
                    (routes (list (network-route
                                   (destination "default")
                                   (gateway "10.0.0.1"))))
                    (requirement '(udev))
                    (provision '(networking))
                    (name-servers '("127.0.0.1")))))
           (service dnsmasq-service-type
             (dnsmasq-configuration
              (conf-file (list (local-file "eirin/dnsmasq.conf")))))
           (service unbound-service-type
             (unbound-configuration
              (server (unbound-server
                       (interface '("127.0.0.1"))
                       (extra-options '((port . 5353)))))))
           (service virtlog-service-type)
           (service libvirt-service-type
             (libvirt-configuration
              (mdns-adv? #t)
              (mdns-name "eirin")))
           (service transmission-daemon-service-type
             (transmission-daemon-configuration
              (rpc-whitelist-enabled? #t)
              (rpc-whitelist (list "127.0.0.1" "::1" "10.0.0.*"))
              (rpc-host-whitelist-enabled? #f)
              (download-dir "/capsule/@transmission")
              (umask 002)))
           (service samba-service-type
             (samba-configuration
              (enable-smbd? #t)
              (enable-nmbd? #t)
              (config-file (local-file "eirin/samba.conf"))))
           (service nfs-service-type
             (nfs-configuration
              (nfs-versions '("4.2" "4.1" "4.0" "3"))
              (exports '(("/capsule" "10.0.0.0/24(rw)")))
              (nfsd-udp? #t)))
           (service nginx-service-type
             (nginx-configuration
              (extra-content (string-append "map $http_upgrade $connection_upgrade {"
                                            "  default upgrade;"
                                            "  '' close;"
                                            "}"))
              (server-blocks (let ((local-proxy (lambda (subdomain locations)
                                                  (nginx-server-configuration
                                                   (listen (list (string-append subdomain ".riajuu.net:80")))
                                                   (server-name (list (string-append subdomain ".riajuu.net")))
                                                   (locations locations))))
                                   (passthrough (lambda (target)
                                                  (nginx-location-configuration
                                                   (uri "/")
                                                   (body (list "proxy_set_header Host $host;"
                                                               (string-append "proxy_pass " target ";")))))))
                               (list (local-proxy "torrent" (list (passthrough "http://eirin.riajuu.net:9091")))
                                     (local-proxy "metrics" (list (passthrough "http://eirin.riajuu.net:9090")))
                                     (local-proxy "o11y"    (list (passthrough "http://eirin.riajuu.net:3000")
                                                                  (nginx-location-configuration
                                                                   (uri "/api/live")
                                                                   (body (list "proxy_http_version 1.1;"
                                                                               "proxy_set_header Upgrade $http_upgrade;"
                                                                               "proxy_set_header Connection $connection_upgrade;"
                                                                               "proxy_set_header Host $host;"
                                                                               "proxy_pass http://eirin.riajuu.net:3000;"))))))))))
           (simple-service 'oci-provisioning
                           oci-service-type
                           (oci-extension
                            (volumes (list (oci-volume-configuration
                                            (name "prometheus"))
                                           (oci-volume-configuration
                                            (name "grafana"))))
                            (containers (list (oci-container-configuration
                                               (image "prom/prometheus")
                                               (volumes `(("prometheus-data" . "/prometheus")
                                                          (,(local-file "eirin/prometheus.yml") . "/etc/prometheus/prometheus.yml")))
                                               (network "host")
                                               (provision "prometheus"))
                                              (oci-container-configuration
                                               (image "grafana/grafana")
                                               (volumes `(("grafana" . "/var/lib/grafana")
                                                          (,(local-file "eirin/grafana.ini") . "/etc/grafana/grafana.ini")))
                                               (network "host")
                                               (provision "grafana"))))))
           (service prometheus-node-exporter-service-type)
           (simple-service 'add-extra-hosts
                           hosts-service-type
                           (list (host "10.0.0.1" "kuroneko")
                                 (host "10.0.0.2" "eirin")
                                 (host "10.0.0.3" "shironeko")

                                 (host "10.1.0.2" "chie")))
           (modify-services %server-services
             (delete dhcpcd-service-type)
             (sysctl-service-type
              config => (sysctl-configuration
                         (settings (cons* '("net.ipv4.ip_forward" . "1")
                                          %default-sysctl-settings)))))))

   (essential-services
    (modify-services (operating-system-default-essential-services this-operating-system)
      (hosts-service-type
       config => (list (host "127.0.0.1" "localhost")
                       (host "::1" "localhost")))))

   (bootloader (bootloader-configuration
                (bootloader grub-efi-bootloader)
                (targets (list "/boot/efi"))
                (keyboard-layout my-keyboard)))

   (kernel-arguments (cons* "modprobe.blacklist=nouveau" %default-kernel-arguments))

   (packages (cons* netcat %base-packages)) ; for libvirtd

   (file-systems (cons* (file-system
                         (mount-point "/")
                         (device (uuid "bc6cee5e-b6b3-433e-bb95-969eef3bb88f" 'btrfs))
                         (type "btrfs")
                         (options (alist->file-system-options `(("compress-force" . "zstd")))))
                        (file-system
                         (mount-point "/capsule")
                         (device (file-system-label "capsule"))
                         (type "btrfs")
                         (options (alist->file-system-options `(("compress-force" . "zstd")))))
                        (file-system
                         (mount-point "/boot/efi")
                         (device (uuid "5DAB-4484" 'fat32))
                         (type "vfat"))
                        %base-file-systems))))

eirin
