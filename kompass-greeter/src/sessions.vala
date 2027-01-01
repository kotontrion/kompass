namespace KompassGreeter {
/** A wayland session which can be started after the login. */
public class Session : Object {
  public string id { get; construct; }
  public string name { get; construct; }
  public string[] command { get; private set; }
  public string[] environment { get; private set; }

  public static Session? from_file(string path) {
    DesktopAppInfo? info = new DesktopAppInfo.from_filename(path);
    if (info == null || info.get_is_hidden() || info.get_nodisplay()) {
      return null;
    }

    string[] argv;
    try {
      Shell.parse_argv(info.get_commandline() ?? "", out argv);
    } catch (ShellError e) {
      warning("ignoring session %s: %s\n", path, e.message);
      return null;
    }

    string[] command = {};
    foreach (unowned var arg in argv) {
      if (arg.length == 2 && arg[0] == '%' && arg[1] != '%') {
        continue;
      }
      command += arg.replace("%%", "%");
    }

    var id = Path.get_basename(path);
    id = id.substring(0, id.length - ".desktop".length);

    string[] environment = { "XDG_SESSION_TYPE=wayland", @"DESKTOP_SESSION=$id" };
    string[] desktops = info.get_string_list("DesktopNames");
    if (desktops.length > 0) {
      environment += "XDG_CURRENT_DESKTOP=" + string.joinv(":", desktops);
      environment += @"XDG_SESSION_DESKTOP=$(desktops[0])";
    }

    var session = (Session)Object.new(typeof(Session), "id", id, "name", info.get_name());
    session.command = command;
    session.environment = environment;
    return session;
  }

  public static GenericArray<Session> list() {
    var sessions = new GenericArray<Session>();
    var seen = new GenericSet<string>(str_hash, str_equal);

    foreach (unowned var data_dir in Environment.get_system_data_dirs()) {
      var path = Path.build_filename(data_dir, "wayland-sessions");
      try {
        var dir = Dir.open(path);
        unowned string? file;
        while ((file = dir.read_name()) != null) {
          if (!file.has_suffix(".desktop") || !seen.add(file)) {
            continue;
          }
          var session = Session.from_file(Path.build_filename(path, file));
          if (session != null) {
            sessions.add(session);
          }
        }
      } catch (FileError e) {
        debug("could not read %s: %s\n", path, e.message);
      }
    }

    sessions.sort((a, b) => a.name.collate(b.name));
    return sessions;
  }
}
}
