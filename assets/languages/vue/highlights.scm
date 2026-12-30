(comment) @comment
(tag_name) @tag
((tag_name) @type (#match? @type "^[A-Z]"))
(attribute_name) @attribute
(directive_name) @keyword.directive
(directive_argument) @attribute
(directive_dynamic_argument_value) @variable
(directive_modifier) @attribute
(quoted_attribute_value) @string
(directive_attribute (quoted_attribute_value (attribute_value) @embedded))
(raw_text) @embedded
"=" @operator
[ "<" ">" "</" "/>" ] @punctuation.bracket
(interpolation [ "{{" "}}" ] @punctuation.special)
