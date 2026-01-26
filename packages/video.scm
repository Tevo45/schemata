(define-module (schemata packages video)
  #:use-module (guix packages)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system cmake)
  #:use-module (gnu packages video)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages tls))

(define (patch-livemedia-utils parent)
  (package
   (inherit parent)
   (source (origin
            (inherit (package-source parent))
            (patches (cons*
                      ;; courtesy of VLC, slightly modified
                      (local-file "live555-add-pkgconfig-file.patch")
                      (origin-patches (package-source parent))))))))

(define-public v4l2rtspserver
  (package
   (name "v4l2rtspserver")
   (version "0.3.12")
   (synopsys "")
   (description "")
   (home-page "")
   (source (origin
            (method git-fetch)
            (uri (git-reference
                  (url "https://github.com/mpromonet/v4l2rtspserver")
                  (commit (string-append "v" version))))))
   (license license:unlicense)
   (build-system cmake-build-system)
   (native-inputs (list gcc pkg-config))
   (inputs (list openssl (patch-livemedia-utils livemedia-utils)))))
