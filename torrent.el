;;; torrent.el --- Find torrents using Google or DuckDuckGo without leaving emacs. -*- lexical-binding: t; -*-

(require 'url)
(require 's)

;;; Constants

(defconst torrent--google-base-url "http://www.google.com/search?q="
  "Base URL for Google search.")

(defconst torrent--ddg-base-url "https://duckduckgo.com/html?q="
  "Base URL for DuckDuckGo search.")

(defconst torrent--google-link-regexp "/url\\?q=.[^\"]*"
  "Regexp to match links in Google search results.")

(defconst torrent--ddg-link-regexp "href=\"\\([^\"]*\\)"
  "Regexp to match links in DuckDuckGo search results.")

(defconst torrent--magnet-regexp "\\(magnet:\\?[^\"' ]*\\)"
  "Regexp to match magnet links.")

;;; Helpers

(defun torrent--fetch-url (url)
  "Utility function used for HTTP requests."
  (message "Request '%s'" url)
  (url-retrieve-synchronously url t t 0.5))

(defun torrent--parse-query-string (url key)
  "Parse query string from URL for KEY."
  (let ((match (car (s-match-strings-all (concat key "=\\([^&]*\\)") url))))
    (if match
        (let ((parsed (url-unhex-string (cadr match))))
          (if (> (length parsed) 0) parsed nil))
      nil)))

;;; Core Logic

(defun torrent--find-magnets-in-page (url)
  "Find magnet links in the page at URL."
  (let* ((page (torrent--fetch-url url))
         (page-content (with-current-buffer page (buffer-string)))
         (magnets (s-match-strings-all torrent--magnet-regexp page-content)))
    (mapcar #'car magnets)))

(defun torrent--search-engine-links (url-base query link-regexp extractor-fn)
  "Generic search engine logic to fetch and extract links."
  (ignore-errors
    (let* ((search (torrent--fetch-url (concat url-base (url-hexify-string query))))
           (search-content (with-current-buffer search (buffer-string)))
           (links-unnormalized (s-match-strings-all link-regexp search-content)))
      (delq nil (mapcar extractor-fn links-unnormalized)))))

(defun torrent--search-google-links (query)
  "Search QUERY on Google and return a list of links of the first page."
  (torrent--search-engine-links
   torrent--google-base-url
   query
   torrent--google-link-regexp
   (lambda (link) (torrent--parse-query-string (car link) "q"))))

(defun torrent--search-ddg-links (query)
  "Search QUERY on DuckDuckGo and return a list of links of the first page."
  (torrent--search-engine-links
   torrent--ddg-base-url
   query
   torrent--ddg-link-regexp
   (lambda (link) (torrent--parse-query-string (cadr link) "uddg"))))

(defun torrent--handle-found (magnet)
  "Insert found MAGNET link into the current buffer."
  (when magnet
    (insert (concat "\n\n\t"
                    (s-replace-regexp "+" " " (or (torrent--parse-query-string magnet "dn") "* no name *"))
                    "\n"
                    magnet))))

(defun torrent--crawl-links (links query)
  "Crawl torrent LINKS for QUERY and display results in a new buffer."
  (let ((buf (get-buffer-create (concat "*torrent* " query))))
    (with-current-buffer buf
      (erase-buffer)
      (switch-to-buffer buf)
      (insert "RESULTS FOUND\n")
      (dolist (link links)
        (when link
          (message "Searching for magnets in '%s'\n" link)
          (let ((magnets (ignore-errors (torrent--find-magnets-in-page link))))
            (when magnets
              (insert (concat "\n\nSource: " link "\n"))
              (dolist (magnet magnets)
                (torrent--handle-found magnet))))))
      (message "Done. If there are no results, kill this buffer and rerun with another query."))))

;;; Interactive Commands

;;;###autoload
(defun torrent-search-google (query)
  "Search Google for a QUERY and output the torrent links in a new buffer."
  (interactive "sQuery to search for: ")
  (torrent--crawl-links (torrent--search-google-links query) query))

;;;###autoload
(defun torrent-search-duckduckgo (query)
  "Search DuckDuckGo for a QUERY and output the torrent links in a new buffer."
  (interactive "sQuery to search for: ")
  (torrent--crawl-links (torrent--search-ddg-links query) query))

(provide 'torrent)
;;; torrent.el ends here
