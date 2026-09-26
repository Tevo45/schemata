(define-module (schemata machines eirin)
  #:use-module (gnu machine)
  #:use-module (gnu machine ssh)
  #:use-module (schemata systems eirin))

(list (machine
       (operating-system eirin)
       (environment managed-host-environment-type)
       (configuration (machine-ssh-configuration
                       (host-name "10.0.0.2")
                       (system "x86_64-linux")
                       (host-key "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIPCsPY2hvCMnMtB/ZiS3IdJFGYfL4GqLY3S706Ml/9Y")
                       (user "tevo")))))
