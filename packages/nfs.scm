(define-module (schemata packages nfs)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module (guix build-system asdf)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages lisp)
  #:use-module (gnu packages lisp-xyz)
  #:use-module (schemata packages lisp))

(define-public sbcl-nimble
  (let ((commit "92cfe41d8334a54e6b8f90b345d79bb5061c730f")
        (revision "1"))
    (package
      (name "nimble")
      (version (git-version "0.0" revision commit))
      (source (origin
                (method git-fetch)
                (uri (git-reference
                      (url "https://git.sr.ht/~tevo/nimble")
                      (commit commit)))
                (file-name (git-file-name "cl-nimble" version))
                (sha256 (base32 "0q0ia2zydd15cpq2msys9wbysykahr1mfa8agwh6c873q9znx9g0"))))
      (build-system asdf-build-system/sbcl)
      (inputs (list sbcl-alexandria sbcl-serapeum sbcl-protocols
                    sbcl-frpc sbcl-trivial-indent sbcl-dissect
                    sbcl-osicat sbcl-dynamic-mixins sbcl-adopt
                    sbcl-bordeaux-threads sbcl-with-user-abort))
      (arguments `(#:asd-systems '("nimble")
                   #:phases ,#~(modify-phases %standard-phases
                                 (add-after 'create-asdf-configuration 'build-executable
                                   (lambda* (#:key outputs #:allow-other-keys)
                                     (let ((bin (string-append (assoc-ref outputs "out") "/bin")))
                                       (mkdir-p bin)
                                       (build-program (string-append bin "/nimble")
                                                      outputs
                                                      #:entry-program '((nimble/server:main))
                                                      #:dependencies '("nimble"))))))))
      (synopsis "An NFSv2 server")
      (description "A userspace NFSv2 server. Because it sometimes comes in handy for interacting with older machines and software, but the NFSv2 situation under Linux has been getting increasingly dire, and none of the existing userspace NFS implementations seem to target v2.")
      (home-page "https://sr.ht/~tevo/nimble")
      (license license:expat))))
