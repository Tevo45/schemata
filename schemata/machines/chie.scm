(define-module (schemata machines chie)
  #:use-module (gnu machine)
  #:use-module (gnu machine ssh)
  #:use-module (schemata systems chie))

(list (machine
       (operating-system chie)
       (environment managed-host-environment-type)
       (configuration (machine-ssh-configuration
                       (host-name "chie.riajuu.net")
                       (system "x86_64-linux")
                       (host-key "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMhHtbflju3D6PQqAoa2JMQRptnfyAS/ZeUy9+8KFKch")
                       (user "tevo")))))
