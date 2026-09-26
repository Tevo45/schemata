(define-module (schemata home services fcitx5)
  #:use-module (gnu home services desktop)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu home services)
  #:use-module (gnu packages fcitx5)
  #:use-module (gnu services configuration)
  #:use-module (guix gexp)
  #:use-module (schemata home services wayland)
  #:use-module (srfi srfi-1)
  #:export (home-fcitx5-configuration
            home-fcitx5-service-type))

(define toolkit-packages
  `((gtk ,fcitx5-gtk (,fcitx5-gtk "gtk2") (,fcitx5-gtk "gtk3") ,fcitx5-gtk4)
    (qt  ,fcitx5-qt)))

(define-configuration/no-serialization home-fcitx5-configuration
  (package (file-like fcitx5) "The core fcitx5 package")
  (toolkits (list toolkit-packages) "Toolkit support packages")
  (addons list "A list of addon (input methods, etc) packages to enable")
  (x11? (boolean #t) "Whether to enable X11 support")
  (wayland? (boolean #f) "Whether to enable Wayland support"))

(define (home-fcitx5-service config)
  (let ((package (home-fcitx5-configuration-package config))
        (addons (home-fcitx5-configuration-addons config))
        (x11? (home-fcitx5-configuration-x11? config))
        (wayland? (home-fcitx5-configuration-wayland? config)))
    (list (shepherd-service
           (documentation "The fcitx5 server")
           (provision '(fcitx5))
           (requirement (remove unspecified?
                                (list 'dbus
                                      (when x11? 'x11-display)
                                      (when wayland? 'wayland-display))))
           (start #~(lambda _
                      (fork+exec-command
                       (list #$(file-append package "/bin/fcitx5") "-r")
                       #:log-file (string-append (getenv "HOME") "/var/log/fcitx5.log")
                       #:environment-variables
                       (cons* (string-append
                               "FCITX_ADDON_DIRS=" (string-join
                                                    '#$(map (lambda (addon)
                                                              (file-append addon "/lib/fcitx5"))
                                                            (cons package addons))
                                                    ":"))
                              #$@(remove unspecified?
                                         (list (when x11? #~(string-append "DISPLAY=" (getenv "DISPLAY")))
                                               (when wayland? #~(string-append "WAYLAND_DISPLAY=" (getenv "WAYLAND_DISPLAY")))))
                              (default-environment-variables)))))
           (stop #~(make-kill-destructor))))))

(define toolkit-variables
  `((gtk ("GTK_IM_MODULE" . "fcitx"))
    (qt  ("QT_IM_MODULE" . "fcitx"))))

(define (home-fcitx5-variables config)
  `(("XMODIFIERS" . "@im=fcitx")
    ("SDL_IM_MODULE" . "fcitx")
    ,@(append-map
       (lambda (toolkit)
         (cdr (assoc (car toolkit) toolkit-variables)))
       (home-fcitx5-configuration-toolkits config))))

(define (home-fcitx5-packages config)
  ;; Do I really need all of those in the user environment?
  (append (list (home-fcitx5-configuration-package config))
          (append-map cdr (home-fcitx5-configuration-toolkits config))
          (home-fcitx5-configuration-addons config)))

(define home-fcitx5-service-type
  (service-type
   (name 'home-fcitx5)
   (extensions (list (service-extension
                      home-shepherd-service-type
                      home-fcitx5-service)
                     (service-extension
                      home-environment-variables-service-type
                      home-fcitx5-variables)
                     (service-extension
                      home-profile-service-type
                      home-fcitx5-packages)
                     (service-extension ; can this be conditional?
                      home-x11-service-type
                      (const #t))
                     (service-extension ; ditto.
                      home-wayland-service-type
                      (const #t))))
   (default-value #f)
   (description "The fcitx5 input method framework")))
