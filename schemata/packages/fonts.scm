(define-module (schemata packages fonts)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix build-system font)
  #:use-module ((guix licenses) #:prefix license:))

;; Could likely be submitted upstream instead
(define-public font-inconsolata-lgc
  (package
   (name "font-inconsolata-lgc")
   (version "1.3.0")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/MihailJP/Inconsolata-LGC/releases/download/LGC-"
                  version "/InconsolataLGC-OT-"
                  version ".tar.xz"))
            (sha256 "0y6smvn8rss8vsrxnsyppnj677jqk2ip103jf9cgx50saj14pjy3")))
   (build-system font-build-system)
   (home-page "https://github.com/MihailJP/Inconsolata-LGC")
   (synopsis "Inconsolata LGC extension")
   (description "A modified version of Inconsolata with added support for the Cyrillic and modern Greek alphabets.")
   (license license:silofl1.1)))
