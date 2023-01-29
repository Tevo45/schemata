(define-module (schemata packages gtk2)
  #:use-module (guix packages)
  #:use-module (guix utils)
  #:use-module (guix gexp)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages lxde)
  #:use-module (gnu packages emacs))

(define-public emacs-gtk2
  (package
   (inherit emacs)
   (name "emacs-gtk2")
   (arguments
    (substitute-keyword-arguments (package-arguments emacs)
      ((#:configure-flags flags)
       #~(cons "--with-x-toolkit=gtk2" #$flags))))
   (inputs
    (modify-inputs (package-inputs emacs)
      (delete gtk+)
      (prepend gtk+-2)))))

(define-public spacefm-gtk2
  (package
   (inherit spacefm)
   (name "spacefm-gtk2")
   (inputs
    (modify-inputs (package-inputs spacefm)
      (delete gtk+)
      (prepend gtk+-2)))))
