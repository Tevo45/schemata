(define-module (schemata home services nix)
  #:use-module (gnu home services)
  #:use-module (gnu services configuration)
  #:use-module (guix gexp)
  #:use-module (ice-9 format)
  #:export (home-nix-configuration home-nix-service-type))

(define default-nix-channels '(("https://nixos.org/channels/nixpkgs-unstable" "nixpkgs")))

(define-configuration/no-serialization home-nix-configuration
  (channels (list default-nix-channels) "Channels to enable, as a list of url and channel name pairs")
  (options (list '()) "A list of name-value pairs that will form the contents of nix.conf"))

(define (home-nix-files config)
  `((".nix-channels"
     ,(plain-file "nix-channels" (format #f "~:{~a ~a~%~}" (home-nix-configuration-channels config))))))

(define (home-nix-xdg-configuration-files config)
  `(("nix/nix.conf"
     ,(plain-file "nix-conf" (format #f "~:{~a = ~a~%~}" (home-nix-configuration-options config))))))

(define home-nix-service-type
  (service-type
    (name 'home-nix)
    (description "User-level configuration for the Nix package manager")
    (extensions (list (service-extension
                       home-files-service-type
                       home-nix-files)
                      (service-extension
                       home-xdg-configuration-files-service-type
                       home-nix-xdg-configuration-files)))
    (default-value (home-nix-configuration))))
