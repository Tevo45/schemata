(define-module (schemata packages lisp)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system asdf)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages lisp)
  #:use-module (gnu packages lisp-xyz))

(define-public sbcl-si-kanren
  (package
    (name "sbcl-si-kanren")
    (version "0.3")
    (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/rgc69/si-kanren")
                    (commit (string-append "V" version))))
              (file-name (git-file-name "cl-si-kanren" version))
              (sha256 (base32 "0978q0bbhjx99n8wl4ha3bazhg0d3dw7w1jna001944hys22wpfi"))))
    (build-system asdf-build-system/sbcl)
    (arguments '(#:asd-systems '("si-kanren")))
    (synopsis "An implementation of microKanren in Common Lisp")
    (description "sī-Kanren is an implementation of microKanren in Common Lisp, with disequality, numbero, symbolo and absento constraints.")
    (home-page "https://github.com/rgc69/si-kanren")
    (license license:expat)))

(define-public sbcl-tassels
  (let ((commit "3014d3fadc9060a025c304e739ae17ff2513dbfb")
        (revision "1"))
    (package
      (name "tassels")
      (version (git-version "0.0" revision commit))
      (source (origin
                (method git-fetch)
                (uri (git-reference
                      (url "https://git.sr.ht/~tevo/tassels")
                      (commit commit)))
                (file-name (git-file-name "cl-tassels" version))
                (sha256 (base32 "08aprjxgqvhak338gyjm728hfk2wdwfs9m2qs7248crgvajda7y0"))))
      (build-system asdf-build-system/sbcl)
      (inputs (list sbcl-closer-mop sbcl-alexandria sbcl-serapeum sbcl-mgl-pax))
      (arguments '(#:asd-systems '("tassels")))
      (synopsis "Metaobject protocol utilities")
      (description "A set of utilities for the Common Lisp Metaobject Protocol")
      (home-page "https://sr.ht/~tevo/tassels")
      (license license:expat))))

(define-public sbcl-try
  ;; FIXME
  (let ((commit "91bd78de512c2f29d5f5d905f435432a3463ba6a")
        (revision "1"))
    (package
      (name "try")
      (version "0.0.8")
      (source (origin
                (method git-fetch)
                (uri (git-reference
                      (url "https://github.com/melisgl/try")
                      (commit commit)))
                (file-name (git-file-name "cl-try" version))
                (sha256 (base32 "0rd9bmlz9dxvhy0z1q7cy1f2aa3pvfqfvh41i3nxi9shbsn0hvph"))))
      (build-system asdf-build-system/sbcl)
      (inputs (list sbcl-alexandria sbcl-cl-ppcre sbcl-closer-mop
                    sbcl-ieee-floats sbcl-mgl-pax
                    sbcl-trivial-gray-streams))
      (arguments '(#:asd-systems '("try")))
      (synopsis "Try is an extensible test framework with equal support for interactive and non-interactive workflows.")
      (description "Try stays as close to normal Lisp evaluation rules as possible. Tests are functions that record the checks they perform as events. These events provide the means of customization of what to debug, print or rerun. There is a single fundamental check, the extensible IS macro. Everything else is built on top.")
      (home-page "https://github.com/melisgl/try")
      (license license:expat))))

(define-public sbcl-protocols
  (let ((commit "c9ac7e4caa36b7a5851470994798ddfd55ef8131")
        (revision "1"))
    (package
      (name "protocols")
      (version (git-version "0.0" revision commit))
      (source (origin
                (method git-fetch)
                (uri (git-reference
                      (url "https://git.sr.ht/~tevo/protocols")
                      (commit commit)))
                (file-name (git-file-name "cl-protocols" version))
                (sha256 (base32 "1xdikii113xlq9mnan0xm4m7b5prfm83ff5ra39jg3d61hgycpc4"))))
      (build-system asdf-build-system/sbcl)
      (inputs (list sbcl-alexandria sbcl-serapeum sbcl-mgl-pax sbcl-in-nomine))
      ;; (native-inputs (list sbcl-try))
      (arguments '(#:asd-systems '("protocols")
                   #:tests? #f))
      (synopsis "An easy-to-use reification of protocols in the context of Common Lisp")
      (description "Protocols is a library that allows Common Lisp protgrammers to specify and validate implementations of generic function protocols.")
      (home-page "https://sr.ht/~tevo/protocols")
      (license license:expat))))

(define-public sbcl-glass
  (package
    (name "glass")
    (version "1.0.2")
    (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/fjames86/glass")
                    (commit (string-append "glass-" version))))
              (file-name (git-file-name "cl-glass" version))
              (sha256 (base32 "1njhiyi0b8g9b18nmyynxym97hj4kf9zfqg28gnvfn3w0gkg8y9y"))))
    (build-system asdf-build-system/sbcl)
    (arguments '(#:asd-systems '("glass")))
    (synopsis "Common Lisp GSS layer")
    (description "General Lisp Authentication Security Services (glass) is a Common Lisp GSS-compatible API. It provides a set of generic functions which systems providing authentication services should specialize. Users wishing to consume these services should use these rather than functions exported directly from the providing packages.")
    (home-page "https://github.com/fjames86/glass")
    (license license:expat)))

(define-public sbcl-pounds
  (package
    (name "pounds")
    (version "0.2.1")
    (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/fjames86/pounds")
                    (commit (string-append "pounds-" version))))
              (file-name (git-file-name "cl-pounds" version))
              (sha256 (base32 "14r5cz69r5zbhdjjzyqmdjx3kqccbwdm85rd10l7l3cjlpnwd6wc"))))
    (build-system asdf-build-system/sbcl)
    (inputs (list sbcl-cffi sbcl-trivial-gray-streams sbcl-nibbles
                  sbcl-babel sbcl-bordeaux-threads))
    (arguments '(#:asd-systems '("pounds")))
    (synopsis "Lisp block storage")
    (description "Pounds is intended to provide a collection of tools for operations on block storage. At present its only useful features is a stream class over the top of mmaped files and (yet another) logging system which writes to a circular mmaped log.")
    (home-page "https://github.com/fjames86/pounds")
    (license license:expat)))

(define-public sbcl-cerberus
  (package
    (name "cerberus")
    (version "1.1.0")
    (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/fjames86/cerberus")
                    (commit (string-append "cerberus-" version))))
              (file-name (git-file-name "cl-cerberus" version))
              (sha256 (base32 "16mggjl2x47bmjnnvnn6mpf2i1fhspsysz30a8ssmyk6cw5m988k"))))
    (build-system asdf-build-system/sbcl)
    (inputs (list sbcl-alexandria sbcl-nibbles sbcl-flexi-streams
                  sbcl-babel sbcl-ironclad sbcl-usocket sbcl-glass))
    (arguments '(#:asd-systems '("cerberus")))
    (synopsis "Common Lisp Kerberos v5 implementation")
    (description "This is an implementation of the Kerberos v5 authentication protocol in Common Lisp. The intention is to provide a robust, reliable and portable (across both Lisp implementations and host OSs) Kerberos authentication system. It has been developed/tested against the Windows KDC (i.e. active directory) running on SBCL under both Windows and Linux.")
    (home-page "https://github.com/fjames86/cerberus")
    (license license:expat)))

(define-public sbcl-frpc
  (package
    (name "frpc")
    (version "1.3.2")
    (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/fjames86/frpc")
                    (commit (string-append "frpc-" version))))
              (file-name (git-file-name "cl-frpc" version))
              (sha256 (base32 "0s9gv3gpkh9mymyfb3f401m91riz90njnmfxbp7z40bjgnn93xrx"))))
    (build-system asdf-build-system/sbcl)
    (inputs (list sbcl-alexandria sbcl-nibbles sbcl-flexi-streams
                  sbcl-usocket sbcl-bordeaux-threads sbcl-pounds
                  sbcl-babel sbcl-glass sbcl-ironclad sbcl-cerberus))
    (arguments '(#:asd-systems '("frpc" "frpc-des" "frpc-gss")))
    (synopsis "An ONC-RPC implementation")
    (description "An implementation of the ONC-RPC (\"SunRPC\") protocol in Common Lisp. It provides both a generalized eXtensible Data Representation (XDR) serializer and a flexible Remote Procedure Call (RPC) framework to build robust, secure networked services. It supports the most commonly used authentication flavours (see below) including RPCSEC_GSS (i.e. Kerberos).")
    (home-page "https://github.com/fjames86/frpc")
    (license license:expat)))
