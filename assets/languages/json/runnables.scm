; The scripts of a `package.json`.
(document
  (object
    (pair
      key: (string (string_content) @_list)
      value: (object
        (pair key: (string) @name))))
  (#eq? @_list "scripts"))
