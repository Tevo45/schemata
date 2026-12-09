(define-module (schemata packages emulators)
  #:use-module (guix download)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system cmake)
  #:use-module (guix build-system gnu)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages audio)
  #:use-module (gnu packages autotools)
  #:use-module (gnu packages backup)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages containers)
  #:use-module (gnu packages electronics)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages image)
  #:use-module (gnu packages perl)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages pulseaudio)
  #:use-module (gnu packages qt)
  #:use-module (gnu packages sdl)
  #:use-module (gnu packages vulkan)
  #:use-module (gnu packages xorg))

(define-public sheepshaver
  (let ((commit "720eb598404a7eaf0dc50e95e76918a0dd4bc92c")
        (revision "1"))
    (package
     (name "sheepshaver")
     (version (git-version "0.0" revision commit))
     (synopsis "Classic PowerPC Mac OS emulator")
     (description "SheepShaver is a Mac OS run-time environment that allows you to run classic PowerPC Mac OS applications on a different operating system, such as Mac OS X, Windows, Linux or BeOS. If you are using a PowerPC-based system, applications will run at native speed (i.e. with no emulation involved). There is also a built-in PowerPC emulator for non-PowerPC systems.")
     (home-page "https://sheepshaver.cebix.net/")
     (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/cebix/macemu")
                    (commit commit)))
              (sha256 (base32 "1b7c3yb0yy1h7iyg1dvcz61p29xad7lf3i6cq7gpnaw6mn4apj1k"))))
     (license license:gpl2)
     (build-system gnu-build-system)
     (arguments
      '(#:tests? #f ; no test suite
        #:configure-flags (list "--enable-sdl-video" "--enable-sdl-audio")
        #:phases
        (modify-phases %standard-phases
          (add-before 'configure 'setup-links
            (lambda _
              (with-directory-excursion "SheepShaver"
                (invoke "make" "links"))))
          (add-before 'configure 'autogen
            (lambda _
              (setenv "NO_CONFIGURE" "1")
              (chdir "SheepShaver/src/Unix")
              (invoke "./autogen.sh"))))))
     (inputs (list libpthread-stubs gtk+-2 libx11 sdl))
     (native-inputs (list perl pkg-config autoconf automake)))))

(define-public 86box
  (package
   (name "86box")
   (version "6.0")
   (synopsis "Emulator of x86-based machines")
   (description "86Box is a low level x86 emulator that runs older operating systems and software designed for IBM PC systems and compatibles from 1981 through fairly recent system designs based on the PCI bus.")
   (home-page "https://86box.net")
   (source (origin
            (method url-fetch)
            (uri (string-append "https://github.com/86Box/86Box/archive/refs/tags/v" version ".tar.gz"))
            (sha256 (base32 "0z5hz8cc9syy75z1837h9rayqzyk8fansmmbzvdnmb3xb2w54g4w"))))
   (license license:gpl2)
   (build-system cmake-build-system)
   (arguments
    '(#:tests? #f ; no test suite
      #:build-type "regular"))
   ;; TODO: package libvdeplug
   (inputs (list fluidsynth freetype libarchive libpng libslirp libsndfile rtmidi sdl2 zlib zstd openal libserialport vulkan-headers
                 qtbase-5 qttools-5 libxi))
   (native-inputs (list pkg-config))))
