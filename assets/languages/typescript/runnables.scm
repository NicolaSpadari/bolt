; A test or a group of them: `it('adds')`, `describe.skip('sums')`, `test.each(table)('of %s')`.
(call_expression
  function: (_) @_call
  arguments: (arguments . [(string) (identifier)] @name)
  (#match? @_call "^(it|test|describe|context|suite)([.][a-zA-Z]+)*([.](each|for|skipIf|runIf|if|todoIf)[(`](.|\n)*)?$"))
