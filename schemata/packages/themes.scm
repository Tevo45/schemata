(define-module (schemata packages themes)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system copy)
  #:use-module (guix build-system trivial)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages gtk))

(define-public old-gnome2-icon-theme
  (package
   (name "old-gnome2-icon-theme")
   (version "0.0.1")
   (synopsis "Pre-tango GNOME 2 icon theme")
   (description "Pre-2.16 GNOME icon theme, modified and repackaged to work with modern GNOME desktops.")
   (home-page "https://www.deviantart.com/eqlovelace/art/Old-GNOME2-Icon-Theme-192943815")
   (license license:gpl2+)
   ;; Source is hosted on DeviantArt, I don't think we can download it
   ;; directly...
   (source (local-file "src/OldGNOME2.tar"))
   (build-system trivial-build-system)
   (arguments
    '(#:modules ((guix build utils))
      #:builder
      (begin
        (use-modules (guix build utils))
        (let* ((out (assoc-ref %outputs "out"))
               (src (assoc-ref %build-inputs "source"))
               (icons (string-append out "/share/icons")))
          (mkdir-p icons)
          (invoke
           (string-append (assoc-ref %build-inputs "tar") "/bin/tar")
           "xvf" src "-C" icons)))))
   (native-inputs (list tar))))

(define-public mist-redmond-green
  (package
   (name "mist-redmond-green")
   (version "v1.0.16")
   (synopsis "Simple, no-frills GTK+ theme with warm colors based on the  \"Mist-Redmond\" theme")
   (description "A simple, no-frills GTK+ 2/3 theme with warm gray tones based on the \"Mist-Redmond\" theme. The GTK+2 theme is nearly identical to Mist-Redmoind, except for the different theme color (green instead of blue). The GTK+3 theme was written from scratch, to match the GTK+2 theme. The GTK+3 decoration style is designed to resemble the Xfce \"Wallis\" window decoration theme.")
   (home-page "https://www.gnome-look.org/p/1013685/")
   (license license:gpl3)
   (source (origin
            (method git-fetch)
            (uri (git-reference
                  (url "https://github.com/dmuellner/mist-redmond-green")
                  (commit version)))
            (sha256 (base32 "0jg3klpi1jasqw05n82g21n1d173vdkl89p1qafw5b1vcslpaghf"))))
   (build-system copy-build-system)
   (arguments
    '(#:install-plan
      '(("." "share/themes/mist-redmond-green"))))
   (inputs (list gtk-engines))))

(define-public gtk-theme-raleigh
  (package
   (name "gtk-theme-raleigh")
   (version "1.2.1")
   (synopsis "A GTK+ 3 version of the old Raleigh theme for GTK+ 2")
   (description "Gtk-Theme-Raleigh is a re-creation of the original Raleigh theme, Red Hat's (and later the GTK Project's) default theme for GTK+ 2. Gtk-Theme-Raleigh brings a unique early-2000's experience to a modern GTK+ 3-based desktop. The primary focus of this theme is to authentically replicate the look-and-feel of the Raleigh theme as it appeared between the years 2001-2004, or replicate the appearance as authentically as possible.")
   (home-page "https://github.com/thesquash/gtk-theme-raleigh")
   (license license:lgpl3)
   (source (origin
            (method git-fetch)
            (uri (git-reference
                  (url "https://github.com/thesquash/gtk-theme-raleigh")
                  (commit version)))
            (sha256 (base32 "009qi8cdzj1ks4040kxc14wn2hq8v4m68s51zqxv94awip0yzc0c"))))
   (build-system trivial-build-system)
   (arguments
    '(#:modules ((guix build utils))
      #:builder
      (begin
        (use-modules (guix build utils))
        (let* ((out (assoc-ref %outputs "out"))
               (source (assoc-ref %build-inputs "source"))
               (bash (assoc-ref %build-inputs "bash"))
               (coreutils (assoc-ref %build-inputs "coreutils")))
          (setenv "PATH" (string-append coreutils "/bin:"
                                        bash "/bin:"))
          (setenv "PREFIX" out)
          (copy-recursively source (getcwd))
          (patch-shebang "install.sh")
          (invoke "./install.sh")
          #t))))
   (native-inputs (list bash coreutils))))
