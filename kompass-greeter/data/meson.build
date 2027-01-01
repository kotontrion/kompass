subdir('scss')
subdir('ui')

kompass_greeter_resources = gnome.compile_resources(
  'kompass-greeter-resources',
  'kompass-greeter.gresource.xml',
  dependencies: [kompass_greeter_blueprints, kompass_greeter_scss],
  source_dir: meson.current_build_dir(),
  c_name: 'kompass_greeter'
)

install_data('kompass-greeter.tmpfiles',
  rename: 'kompass-greeter.conf',
  install_dir: get_option('prefix') / 'lib' / 'tmpfiles.d',
)
