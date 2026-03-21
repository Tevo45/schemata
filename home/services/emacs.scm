(define-module (schemata home services emacs)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu home services)
  #:use-module (gnu packages emacs)
  #:use-module (gnu services configuration)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (home-emacs-server-configuration
            home-emacs-server-service-type))

(define-configuration/no-serialization home-emacs-server-configuration
  (package (file-like emacs) "GNU Emacs package from which to launch a daemon")
  (default? (boolean #t) "Should this be set as the default editor?"))

(define (home-emacs-server-service config)
  (let ((package (home-emacs-server-configuration-package config)))
    (list (shepherd-service
           (documentation "Run a server for GNU Emacs")
           (provision '(emacs-server))
           (start #~(make-forkexec-constructor
                     (list #$(file-append package "/bin/emacs") "--fg-daemon")
                     #:log-file (string-append (getenv "HOME") "/var/log/emacs.log")))
           (stop #~(make-kill-destructor))))))

(define (home-emacs-server-variables config)
  (when (home-emacs-server-configuration-default? config)
    '(("EDITOR" . "emacsclient -c"))))

(define (home-emacs-server-packages config)
  (list (home-emacs-server-configuration-package config)))

(define home-emacs-server-service-type
  (service-type
   (name 'home-emacs-server)
   (extensions (list (service-extension
                      home-shepherd-service-type
                      home-emacs-server-service)
                     (service-extension
                      home-environment-variables-service-type
                      home-emacs-server-variables)
                     (service-extension
                      home-profile-service-type
                      home-emacs-server-packages)))
   (default-value (home-emacs-server-configuration))
   (description "The GNU Emacs user-level daemon")))
