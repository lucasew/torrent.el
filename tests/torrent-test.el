;;; torrent-test.el --- Tests for torrent.el

(require 'ert)
(require 'cl-lib)

;; Add project root to load-path
(add-to-list 'load-path (expand-file-name ".." (file-name-directory (or load-file-name buffer-file-name))))
(require 'torrent)

(ert-deftest torrent-test-parse-query-string ()
  "Test parsing query strings."
  (should (equal (torrent--parse-query-string "http://example.com?q=test" "q") "test"))
  (should (equal (torrent--parse-query-string "http://example.com?q=test&other=1" "q") "test"))
  (should (equal (torrent--parse-query-string "http://example.com?other=1&q=test" "q") "test"))
  (should (equal (torrent--parse-query-string "http://example.com?q=http%3A%2F%2Fmagnet-link.com" "q") "http://magnet-link.com"))
  (should (equal (torrent--parse-query-string "http://example.com?q=" "q") nil)))

(ert-deftest torrent-test-search-google-links ()
  "Test extracting Google links."
  (cl-letf (((symbol-function 'torrent--fetch-url)
             (lambda (url)
               (with-current-buffer (get-buffer-create "*test-torrent-google*")
                 (erase-buffer)
                 (insert "<html><body><a href=\"/url?q=http%3A%2F%2Fmagnet-link.com&sa=U\">Link</a></body></html>")
                 (current-buffer)))))
    (let ((links (torrent--search-google-links "test")))
      (should (equal links '("http://magnet-link.com"))))))

(ert-deftest torrent-test-search-ddg-links ()
  "Test extracting DDG links."
  (cl-letf (((symbol-function 'torrent--fetch-url)
             (lambda (url)
               (with-current-buffer (get-buffer-create "*test-torrent-ddg*")
                 (erase-buffer)
                 (insert "<html><body><a href=\"/l/?uddg=http%3A%2F%2Fmagnet-link.com\">Link</a></body></html>")
                 (current-buffer)))))
    (let ((links (torrent--search-ddg-links "test")))
      (should (equal links '("http://magnet-link.com"))))))

(ert-deftest torrent-test-find-magnets-in-page ()
  "Test finding magnet links in a page."
  (cl-letf (((symbol-function 'torrent--fetch-url)
             (lambda (url)
               (with-current-buffer (get-buffer-create "*test-torrent-page*")
                 (erase-buffer)
                 (insert "<html><body><a href=\"magnet:?xt=urn:btih:12345\">Magnet Link</a></body></html>")
                 (current-buffer)))))
    (let ((magnets (torrent--find-magnets-in-page "http://example.com")))
      (should (equal magnets '("magnet:?xt=urn:btih:12345"))))))
