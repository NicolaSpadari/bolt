[
  "FROM" "AS" "RUN" "CMD" "LABEL" "EXPOSE" "ENV" "ADD" "COPY" "ENTRYPOINT" "VOLUME" "USER" "WORKDIR" "ARG" "ONBUILD" "STOPSIGNAL" "HEALTHCHECK" "SHELL" "MAINTAINER" "CROSS_BUILD"
  (heredoc_marker) (heredoc_end)
] @keyword
(comment) @comment
(image_name) @type
(image_tag) @string.special
(image_digest) @string.special
(image_alias) @label
(param) @attribute
(expose_port) @number
[(double_quoted_string) (single_quoted_string) (json_string) (heredoc_line)] @string
(env_pair name: (unquoted_string) @variable)
(variable) @variable
(expansion ["$" "{" "}"] @punctuation.special)
