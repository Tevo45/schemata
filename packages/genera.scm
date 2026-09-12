(define-module (schemata packages genera)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system gnu)
  #:use-module (gnu packages crypto)
  #:use-module (gnu packages lisp)
  #:use-module (gnu packages xorg)
  #:use-module (gnu packages autotools))

(define-public linux-vlm
  (let ((commit "4157f06770e81684c98056a9591af1a68af84806")
        (revision "1"))
    (package
     (name "linux-vlm")
     (version (git-version "2.0" revision commit))
     (synopsis "Open Genera's Virtual Lisp Machine")
     (description "Linux port of Open Genera's Virtual Lisp Machine, with TUN/TAP support and miscellaneous fixes.")
     (home-page "https://github.com/jjachemich/linux-vlm")
     (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/jjachemich/linux-vlm")
                    (commit commit)))
              (sha256 (base32 "0xq9ys0yj5pb6wj5v4xpkql0yl41kwp021ggqd8nb4x6nvd2a9qd"))
              (patches (list (local-file "genera/linux-vlm/fix-crypt.patch")
                             (local-file "genera/linux-vlm/cast-computed-goto.patch")
                             (local-file "genera/linux-vlm/avoid-+=.patch")))))
     (build-system gnu-build-system)
     (arguments
      `(#:phases
        (modify-phases %standard-phases
          (add-after 'patch-source-shebangs 'autoreconf
            (lambda _ (invoke "autoreconf" "--install")))
          (add-after 'configure 'regenerate-c-emulator
            (lambda _ (with-directory-excursion "stub"
                   (invoke "clisp" "process.lisp")))))))
     (native-inputs (list clisp libx11 libxcrypt autoconf automake))
     (license ((@@ (guix licenses) license) "Proprietary" "" ""))
     (supported-systems (list "x86_64-linux")))))
