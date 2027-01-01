kompass_greeter_sources = files(
  'application.vala',
  'greeter.vala',
  'login.vala',
  'main.vala',
  'power.vala',
  'sessions.vala',
  'state.vala',
  'users.vala',
)

executable('kompass-greeter',
  kompass_greeter_sources + kompass_greeter_resources,
  dependencies: libkompass_deps + [
    libkompass_dep,
    meson.get_compiler('vala').find_library('posix'),
    dependency('astal-battery-0.1'),
    dependency('astal-greet-0.1'),
    # used by the vapi of astal-greet
    dependency('json-glib-1.0'),
  ],
  c_args: ['-DGETTEXT_PACKAGE="kompass"'],
  install: true,
)
