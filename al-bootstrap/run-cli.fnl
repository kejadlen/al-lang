;; fennel run-cli.fnl ARGS...
;;
;; What bin/al runs: calls the Al CLI (al-bootstrap/cli.fnl, compiled from
;; programs/cli.al.fnl) with the command line, and exits with the code it
;; returns. Glue, like driver.fnl, not an Al program.
(local cli (require :cli))
(os.exit (cli arg) true)
