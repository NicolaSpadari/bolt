[(string) (raw_string) (ansi_c_string) (heredoc_body) (heredoc_start) (heredoc_end)] @string
(command_name) @function
(variable_name) @variable
(special_variable_name) @variable.special
(number) @number

[
  "case" "do" "done" "elif" "else" "esac" "fi" "for" "function" "if" "in" "select" "then" "until" "while"
  "export" "unset" "declare" "local" "readonly" "typeset"
] @keyword

(comment) @comment
(function_definition name: (word) @function)
(file_descriptor) @number
(regex) @string.regex
[(expansion) (simple_expansion)] @embedded
(simple_expansion (variable_name) @variable)
(expansion (variable_name) @variable)
["$" "${" "}" "$(" "&&" "||" ">" ">>" "<" "|" "=" "+=" "==" "!="] @operator
((command argument: (word) @attribute) (#match? @attribute "^-"))
((command_name (word) @function.builtin)
 (#any-of? @function.builtin "cd" "echo" "exit" "eval" "exec" "printf" "read" "return" "set" "shift" "source" "test" "trap" "true" "false" "." ":"))
