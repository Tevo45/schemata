(define-module (schemata systems eirin)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages databases)
  #:use-module (gnu packages docker)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages nfs)
  #:use-module (gnu services avahi)
  #:use-module (gnu services base)
  #:use-module (gnu services cgit)
  #:use-module (gnu services containers)
  #:use-module (gnu services cuirass)
  #:use-module (gnu services databases)
  #:use-module (gnu services dns)
  #:use-module (gnu services file-sharing)
  #:use-module (gnu services monitoring)
  #:use-module (gnu services networking)
  #:use-module (gnu services nfs)
  #:use-module (gnu services samba)
  #:use-module (gnu services shepherd)
  #:use-module (gnu services sysctl)
  #:use-module (gnu services version-control)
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

                 (user-account
                  (name "dysu")
                  (comment "Pedro")
                  (group "users")
                  (supplementary-groups '("wheel" "netdev" "audio" "video"
                                          "kvm" "docker" "libvirt" "transmission")))

                 (user-account
                  (name "slskd")
                  (uid 512)             ; FIXME
                  (comment "slskd daemon user")
                  (group "slskd")
                  (system? #t)
                  (home-directory "/var/empty")
                  (create-home-directory? #f)
                  (shell "/sbin/nologin"))

                 %base-user-accounts))

   (groups (cons* (user-group
                   (name "slskd")
                   (id 512)             ; FIXME
                   (system? #t))

                  %base-groups))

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
           (simple-service 'ethertypes
                           etc-service-type
                           (list (list "ethertypes" (file-append iptables "/etc/ethertypes"))))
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
                                                   (listen '("80"))
                                                   (server-name (list (string-append subdomain ".riajuu.net")))
                                                   (locations locations))))
                                   (passthrough (lambda (target)
                                                  (nginx-location-configuration
                                                   (uri "/")
                                                   (body (list "proxy_set_header Host $host;"
                                                               "proxy_set_header Upgrade $http_upgrade;"
                                                               "proxy_set_header Connection $connection_upgrade;"
                                                               (string-append "proxy_pass " target ";")))))))
                               (list (local-proxy "torrent"     (list (passthrough "http://eirin.riajuu.net:9091")))
                                     (local-proxy "soulseek"    (list (passthrough "http://eirin.riajuu.net:5030")))
                                     (local-proxy "radio"       (list (passthrough "http://eirin.riajuu.net:4533")))
                                     (local-proxy "metrics"     (list (passthrough "http://eirin.riajuu.net:9090")))
                                     (local-proxy "o11y"        (list (passthrough "http://eirin.riajuu.net:3000")))
                                     (local-proxy "builds"      (list (passthrough "http://eirin.riajuu.net:8081")))
                                     (local-proxy "substitutes" (list (passthrough "http://eirin.riajuu.net:2785"))))))))
           (service cuirass-service-type
             (cuirass-configuration
              (host "eirin.riajuu.net")
              (remote-server (cuirass-remote-server-configuration))
              (specifications #~(list (specification
                                       (name 'schemata)
                                       (build '(channels schemata))
                                       (channels (cons* (channel
                                                         (name 'schemata)
                                                         (url "https://git.sr.ht/~tevo/schemata"))
                                                        %default-channels)))))))
           (service cuirass-remote-worker-service-type
             (cuirass-remote-worker-configuration))
           (service postgresql-service-type
             (postgresql-configuration
              (postgresql postgresql-17)))
           (service avahi-service-type)
           (service guix-publish-service-type
             (guix-publish-configuration
               (host "eirin.riajuu.net")
               (port 2785)
               (advertise? #t)
               (cache "/var/cache/guix-publish")))
           (service gitolite-service-type
             (gitolite-configuration
               (rc-file (gitolite-rc-file
                          (umask #o0020)
                          (git-config-keys "gitweb\\.(owner|description|category)")))
               (git-config (gitolite-git-configuration
                             (name "Nanashi")
                             (email "git@eirin.riajuu.net")
                             (default-branch "master")))
               (admin-pubkey (plain-file "tevo.pub" "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILDESVVxJLPvnpynaFJfvXTzW2A92GvH/GCYmNC8ZBHl tevo@tenshi.riajuu.net"))))
           (service cgit-service-type
             (cgit-configuration
               (repository-directory "/var/lib/gitolite/repositories")
               (enable-git-config? #t)
               (extra-options '("project-list=/var/lib/gitolite/projects.list"))
               (nginx (list (nginx-server-configuration
                              (inherit %cgit-configuration-nginx)
                              (server-name '("git.riajuu.net"))
                              ;; Is there a better way of doing this?
                              (locations (cons* (nginx-location-configuration
                                                  (uri "= /share/cgit/cgit.css")
                                                  (body (list #~(string-append "alias " #$(local-file "eirin/cgit.css") ";"))))
                                                (nginx-location-configuration
                                                  (uri "= /share/cgit/cgit.png")
                                                  (body (list #~(string-append "alias " #$(local-file "eirin/starmoon-colored-gray.png") ";"))))
                                                (nginx-server-configuration-locations %cgit-configuration-nginx))))))))
           (service fcgiwrap-service-type
             (fcgiwrap-configuration
               (group "git")))
           (simple-service 'oci-provisioning
                           oci-service-type
                           (oci-extension
                            (volumes (list (oci-volume-configuration
                                            (name "prometheus"))
                                           (oci-volume-configuration
                                            (name "grafana"))
                                           (oci-volume-configuration
                                            (name "slskd"))
                                           (oci-volume-configuration
                                            (name "navidrome"))))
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
                                               (provision "grafana"))
                                              (oci-container-configuration
                                               (image "slskd/slskd")
                                               (container-user "512:512") ; FIXME
                                               (volumes `(("slskd" . "/app")
                                                          ;; This has passwords in it, so I can't store it here :(
                                                          ;; (,(local-file "eirin/slskd.yml") . "/app/slskd.yml")
                                                          ("/capsule/@soulseek" . "/mnt/soulseek")
                                                          ("/mnt/cellar/alice" . "/mnt/alice")
                                                          ("/mnt/cellar/music" . "/mnt/cellar")
                                                          ("/mnt/vault/backup/blanc/old-home/eutopian/Music" . "/mnt/blanc")
                                                          ("/mnt/vault/home/tevo/music" . "/mnt/vault")))
                                               (environment '(("SLSKD_REMOTE_CONFIGURATION" . "true")
                                                              ("SLSKD_UMASK" . "000")))
                                               (network "host")
                                               (requirement '(file-system-/capsule
                                                              file-system-/mnt/cellar
                                                              file-system-/mnt/vault/backup/blanc/old-home
                                                              file-system-/mnt/vault/home))
                                               (provision "slskd"))
                                              (oci-container-configuration
                                               (image "deluan/navidrome")
                                               (volumes `(("navidrome" . "/data")
                                                          (,(local-file "eirin/navidrome.toml") . "/data/navidrome.toml")
                                                          ("/capsule/@soulseek" . "/music/soulseek")
                                                          ("/mnt/cellar/alice" . "/music/alice")
                                                          ("/mnt/cellar/music" . "/music/cellar")
                                                          ("/mnt/vault/backup/blanc/old-home/eutopian/Music" . "/music/blanc")
                                                          ("/mnt/vault/home/tevo/music" . "/music/vault")))
                                               (shepherd-actions (list (shepherd-action
                                                                        (name 'rescan)
                                                                        (documentation "Asks navidrome to rescan the current library.")
                                                                        (procedure #~(lambda (running . _)
                                                                                       (if running
                                                                                           (system* #$(file-append docker-cli "/bin/docker") "kill" "--signal=SIGUSR1" "navidrome")
                                                                                           (format (error-port) "Service is not up, disregarding."))
                                                                                       running)))))
                                               (requirement '(file-system-/capsule
                                                              file-system-/mnt/cellar
                                                              file-system-/mnt/vault/backup/blanc/old-home
                                                              file-system-/mnt/vault/home))
                                               (environment '(("ND_CONFIGFILE" . "/data/navidrome.toml")))
                                               (network "host")
                                               (provision "navidrome")
                                               (extra-arguments '("--env-file" "/etc/navidrome/secrets.env")))))))
           (service prometheus-node-exporter-service-type)
           (simple-service 'add-extra-hosts
                           hosts-service-type
                           (list (host "10.0.0.1" "kuroneko")
                                 (host "10.0.0.2" "eirin")
                                 (host "10.0.0.3" "shironeko")

                                 (host "fd00:dead:cafe::1" "kuroneko")
                                 (host "fd00:dead:cafe::2" "eirin")

                                 (host "10.1.0.2" "chie")
                                 (host "10.1.0.3" "hana")

                                 (host "fd00:dead:cafe:ffff::2" "chie")
                                 (host "fd00:dead:cafe:ffff::3" "hana")))
           (simple-service 'remilia-online
                           shepherd-root-service-type
                           (list (shepherd-service
                                  (requirement '(networking libvirtd))
                                  (provision '(remilia-online))
                                  (documentation "Wait for Remilia to come up")
                                  (start (make-host-poller 300 "remilia.riajuu.net")))))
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

   (packages (cons* netcat nfs-utils %base-packages))

   (sudoers-file
     (plain-file "sudoers"
                 (string-append
                  (plain-file-content %sudoers-specification)
				  (format #f "tevo ALL = NOPASSWD: ALL~%")
                  (format #f "dysu ALL = NOPASSWD: ALL~%"))))

   (file-systems (let* ((remilia (lambda (share mount-point dependencies)
                                   (file-system
                                     (device (string-append "remilia.riajuu.net:" share))
                                     (mount-point mount-point)
                                     (type "nfs")
                                     (options (alist->file-system-options
                                               `(("vers" . "3")
                                                 "nolock"
                                                 "udp")))
                                     (shepherd-requirements '(remilia-online))
                                     (dependencies dependencies)
                                     (mount-may-fail? #f))))

                        ;; ugh
                        (vault                       (remilia "/vault" "/mnt/vault" (list)))
                        (vault/home                  (remilia "/vault/home" "/mnt/vault/home" (list vault)))
                        (vault/backup                (remilia "/vault/backup" "/mnt/vault/backup" (list vault)))
                        (vault/backup/blanc          (remilia "/vault/backup/blanc" "/mnt/vault/backup/blanc" (list vault/backup)))
                        (vault/backup/blanc/old-home (remilia "/vault/backup/blanc/old-home" "/mnt/vault/backup/blanc/old-home" (list vault/backup/blanc))))
                   (cons* (file-system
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

                          vault
                          vault/home
                          vault/backup
                          vault/backup/blanc
                          vault/backup/blanc/old-home

                          (remilia "/cellar" "/mnt/cellar" (list))

                          %base-file-systems)))))

eirin
