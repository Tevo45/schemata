(use-modules (gnu)
             (gnu home)
             (gnu packages)
             (gnu services)
             (guix gexp)
             (guix utils)
             (guix packages)
             (gnu home services)
             (gnu home services shells)
             (gnu home services xdg))
(use-package-modules emacs emacs-xyz lisp lisp-xyz wm web-browsers pdf
                     version-control gstreamer xdisorg image-viewers
                     compression shellutils)

;; Essentially copytyped from stumpwm+slynk, lots of sharp edges. I
;; wonder if there is a better way...
(define my-stumpwm
  (let* ((libs `(("stumpwm" ,stumpwm "lib")
                 ("slynk" ,sbcl-slynk)
                 ("serapeum" ,sbcl-serapeum)
                 ("swm-gaps" ,sbcl-stumpwm-swm-gaps)
                 ("ttf-fonts" ,sbcl-stumpwm-ttf-fonts)))
         (systems (map car libs)))
    (package
     (inherit stumpwm)
     (name "my-stumpwm")
     (outputs '("out"))
     (inputs libs)
     (arguments
      (substitute-keyword-arguments (package-arguments stumpwm)
        ((#:phases phases)
         `(modify-phases ,phases
            (replace 'build-program
              (lambda* (#:key inputs outputs #:allow-other-keys)
                (let* ((out (assoc-ref outputs "out"))
                       (program (string-append out "/bin/stumpwm")))
                  (setenv "HOME" "/tmp")
                  (build-program program outputs
                                 #:entry-program '((stumpwm:stumpwm) 0)
                                 #:dependencies ',systems
                                 #:dependency-prefixes
                                 (map (lambda (input) (assoc-ref inputs input))
                                      ',systems))
                  #t)))
            (delete 'copy-source)
            (delete 'build)
            (delete 'check)
            (delete 'cleanup))))))))

;; TODO
;; - Emacs daemon
;; - Auto-setup i.e. schemata under ~/lib/guix
;; - fontconfig
;; - StumpWM

(home-environment
 (packages (list emacs emacs-guix
                 sbcl ; my-stumpwm
                 hsetroot feh
                 nyxt
                 ;; Nyxt doesn't explicitly depend on those, but
                 ;; ramdomly crashes without.
                 gst-plugins-good gst-plugins-bad gst-plugins-ugly
                 zathura zathura-cb zathura-ps zathura-djvu
                 zathura-pdf-poppler
                 git direnv
                 p7zip))

 ;; Below is the list of Home services.  To search for available
 ;; services, run 'guix home search KEYWORD' in a terminal.
 (services
  (list (simple-service 'xdg-environment-variables
                        home-environment-variables-service-type
                        '(("XDG_DATA_HOME"     . "$HOME/var/xdg/share")
                          ("XDG_STATE_HOME"    . "$HOME/var/xdg/state")
                          ("XDG_CONFIG_HOME"   . "$HOME/lib/xdg")
                          ("XDG_CACHE_HOME"    . "$HOME/tmp/cache")
                          ("PATH"              . "$HOME/bin:$PATH")
                          ("GUIX_PACKAGE_PATH" . "$HOME/lib/guix")))
        (service home-xdg-user-directories-service-type
                 (home-xdg-user-directories-configuration
                  (desktop     "$HOME/doc/desktop")
                  (documents   "$HOME/doc")
                  (download    "$HOME/var/downloads")
                  (music       "$HOME/music")
                  (pictures    "$HOME/pic")
                  (publicshare "$HOME/doc/public")
                  (templates   "$HOME/lib/templates")
                  (videos      "$HOME/pic/videos")))
        ;; (service home-channels-service-type)
        (service home-bash-service-type
                 (home-bash-configuration
                  (bashrc (list (local-file "./.bashrc" "bashrc")))
                  (bash-profile (list (local-file "./.bash_profile"
                                                  "bash_profile"))))))))
