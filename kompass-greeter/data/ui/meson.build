kompass_greeter_blueprints = custom_target('blueprints',
  input: files('greeter.blp'),
  output: 'greeter.ui',
  command: [
    find_program('blueprint-compiler'),
    'compile',
    '--typelib-path', '@BUILD_ROOT@/libkompass/src/',
    '--output', '@OUTPUT@',
    '@INPUT@'
  ],
  depends: [libkompass_typelib_file],
)
