((script_element (start_tag) @_tag (raw_text) @content)
  (#not-match? @_tag "lang=")
  (#set! language "javascript"))

(script_element
  (start_tag (attribute (attribute_name) @_name (quoted_attribute_value (attribute_value) @language)))
  (raw_text) @content
  (#eq? @_name "lang"))

((style_element (start_tag) @_tag (raw_text) @content)
  (#not-match? @_tag "lang=")
  (#set! language "css"))

(style_element
  (start_tag (attribute (attribute_name) @_name (quoted_attribute_value (attribute_value) @language)))
  (raw_text) @content
  (#eq? @_name "lang"))

((interpolation (raw_text) @content)
  (#set! language "typescript"))

((directive_attribute (quoted_attribute_value (attribute_value) @content))
  (#set! language "typescript"))
