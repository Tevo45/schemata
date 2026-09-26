(define-module (schemata packages video)
  #:use-module (guix packages)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system cmake)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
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
                      (local-file "video/v4l2rtspserver/live555-add-pkgconfig-file.patch")
                      (origin-patches (package-source parent))))))))

(define-public v4l2rtspserver
  (package
   (name "v4l2rtspserver")
   (version "0.3.13")
   (synopsis "RTSP Server for V4L2 device capture")
   (description "An RTSP Server for V4L2 device capture which supports supporting HEVC/H264/JPEG/VP8/VP9")
   (home-page "https://github.com/mpromonet/v4l2rtspserver")
   (source (origin
            (method git-fetch)
            (uri (git-reference
                  (url "https://github.com/mpromonet/v4l2rtspserver")
                  (commit (string-append "v" version))
                  (recursive? #t)))
            (sha256 (base32 "0q3c87m8ldg5cjx8hq7py1jjr0s8wdxwjg3p5w5f9ljir36yildf"))))
   (license license:unlicense)
   (build-system cmake-build-system)
   (native-inputs (list gcc pkg-config))
   (inputs (list openssl (patch-livemedia-utils livemedia-utils)))))
